// ============================================================================
// DiaCare Admin Website - Animated UI Helpers, Charts & Theme Controller
// ============================================================================

const AdminUI = (() => {
  const getBasePath = () => window.ADMIN_BASE_PATH || '/diacare_full_stack/Admin_website';
  const getCsrf = () => document.querySelector('meta[name="csrf-token"]')?.content || '';

  const SUN_SVG = '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="4"/><path d="M12 2v2"/><path d="M12 20v2"/><path d="m4.93 4.93 1.41 1.41"/><path d="m17.66 17.66 1.41 1.41"/><path d="M2 12h2"/><path d="M20 12h2"/><path d="m6.34 17.66-1.41 1.41"/><path d="m19.07 4.93-1.41 1.41"/></svg>';
  const MOON_SVG = '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z"/></svg>';

  function syncThemeIcon(isDark) {
    const btn = document.getElementById('themeToggleBtn');
    if (!btn) return;
    btn.innerHTML = isDark ? SUN_SVG : MOON_SVG;
  }

  // Initialize persisted dark/light mode immediately
  (() => {
    try {
      const isDark = localStorage.getItem('diacare_admin_dark') === '1';
      if (isDark) document.documentElement.classList.add('dark');
      document.addEventListener('DOMContentLoaded', () => syncThemeIcon(isDark));
    } catch (_) {}
  })();

  function toggleTheme() {
    const isDark = document.documentElement.classList.toggle('dark');
    try {
      localStorage.setItem('diacare_admin_dark', isDark ? '1' : '0');
    } catch (_) {}
    const btn = document.getElementById('themeToggleBtn');
    if (btn) {
      btn.classList.add('spin-once');
      syncThemeIcon(isDark);
      setTimeout(() => btn.classList.remove('spin-once'), 360);
    }
  }

  // Staggered table row entrance observer across all pages
  document.addEventListener('DOMContentLoaded', () => {
    syncThemeIcon(document.documentElement.classList.contains('dark'));

    const applyRowStagger = (tbody) => {
      const rows = tbody.querySelectorAll('tr');
      rows.forEach((tr, idx) => {
        if (tr.querySelector('.skeleton')) return;
        tr.classList.remove('anim-row');
        void tr.offsetWidth;
        tr.style.animationDelay = `${Math.min(idx * 35, 350)}ms`;
        tr.classList.add('anim-row');
      });
    };

    const observer = new MutationObserver((mutations) => {
      mutations.forEach((m) => {
        if (m.target && m.target.tagName === 'TBODY') {
          applyRowStagger(m.target);
        }
      });
    });

    document.querySelectorAll('tbody').forEach((tbody) => {
      observer.observe(tbody, { childList: true });
    });
  });

  async function api(endpoint, options = {}) {
    const method = (options.method || 'GET').toUpperCase();
    const headers = {
      'Accept': 'application/json',
      ...(options.headers || {}),
    };

    if (['POST', 'PUT', 'PATCH', 'DELETE'].includes(method)) {
      headers['X-CSRF-Token'] = getCsrf();
      if (!(options.body instanceof FormData) && !headers['Content-Type']) {
        headers['Content-Type'] = 'application/json';
      }
    }

    const res = await fetch(`${getBasePath()}/backend/api/${endpoint}`, {
      ...options,
      method,
      headers,
    });

    const rawText = await res.text();
    let json;
    try {
      json = JSON.parse(rawText);
    } catch (_) {
      json = {
        status: 'error',
        message: `Unexpected server response (HTTP ${res.status})`,
      };
    }

    if (res.status === 401) {
      window.location.href = `${getBasePath()}/frontend/login.php`;
      throw new Error('Session expired.');
    }

    if (!res.ok || json.status !== 'success') {
      throw new Error(json.message || 'Request failed');
    }

    return json.data;
  }

  function animateCounter(elOrId, targetValue, { prefix = '', suffix = '', duration = 750 } = {}) {
    const el = typeof elOrId === 'string' ? document.getElementById(elOrId) : elOrId;
    if (!el) return;
    const end = Number(targetValue || 0);
    if (!Number.isFinite(end)) {
      el.textContent = `${prefix}${targetValue}${suffix}`;
      return;
    }
    const startTime = performance.now();
    const step = (now) => {
      const progress = Math.min(1, (now - startTime) / duration);
      const eased = 1 - Math.pow(1 - progress, 4);
      const current = Math.round(end * eased);
      el.textContent = `${prefix}${current.toLocaleString('en-IN')}${suffix}`;
      if (progress < 1) requestAnimationFrame(step);
    };
    requestAnimationFrame(step);
  }

  function toast(message, isError = false) {
    const container = document.getElementById('toastContainer');
    if (!container) return;
    const icon = isError
      ? '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="15" y1="9" x2="9" y2="15"/><line x1="9" y1="9" x2="15" y2="15"/></svg>'
      : '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"/><polyline points="22 4 12 14.01 9 11.01"/></svg>';
    const el = document.createElement('div');
    el.className = `toast ${isError ? 'error' : ''}`;
    el.innerHTML = `<span class="toast-icon">${icon}</span><span>${esc(message)}</span>`;
    container.appendChild(el);
    setTimeout(() => {
      el.style.transition = 'opacity 0.25s ease, transform 0.25s ease';
      el.style.opacity = '0';
      el.style.transform = 'translateX(24px) scale(0.96)';
      setTimeout(() => el.remove(), 260);
    }, 3400);
  }

  function esc(str) {
    const div = document.createElement('div');
    div.textContent = str ?? '';
    return div.innerHTML;
  }

  function openModal(title, bodyHtml, footerHtml = '') {
    const backdrop = document.getElementById('globalModal');
    document.getElementById('globalModalTitle').textContent = title;
    document.getElementById('globalModalBody').innerHTML = bodyHtml;
    document.getElementById('globalModalFoot').innerHTML = footerHtml ||
      `<button class="btn btn-secondary" onclick="AdminUI.closeModal()">Close</button>`;
    backdrop.classList.remove('hidden');
  }

  function closeModal() {
    document.getElementById('globalModal')?.classList.add('hidden');
  }

  function confirmAction(title, message, onConfirm, danger = false) {
    openModal(
      title,
      `<p style="color:var(--text-muted);font-size:14.5px;line-height:1.6;">${esc(message)}</p>`,
      `
        <button class="btn btn-secondary" onclick="AdminUI.closeModal()">Cancel</button>
        <button class="btn ${danger ? 'btn-danger' : 'btn-primary'}" id="confirmActionBtn">Confirm</button>
      `
    );
    document.getElementById('confirmActionBtn').onclick = async () => {
      closeModal();
      await onConfirm();
    };
  }

  function renderBarChart(containerId, items, labelKey = 'label', valueKey = 'cnt', color = null) {
    const el = document.getElementById(containerId);
    if (!el) return;
    if (!items || items.length === 0) {
      el.innerHTML = `<p class="empty-state-text">No records available yet.</p>`;
      return;
    }
    const maxVal = Math.max(1, ...items.map(i => Number(i[valueKey] || 0)));
    el.innerHTML = `<div class="chart-bars">${items.map((item, idx) => {
      const val = Number(item[valueKey] || 0);
      const pct = Math.round((val / maxVal) * 100);
      const fillStyle = color ? `background:${color};` : '';
      return `
        <div class="bar-row" style="animation-delay:${idx * 60}ms">
          <span class="bar-label">${esc(item[labelKey])}</span>
          <div class="bar-track"><div class="bar-fill" data-target-width="${pct}%" style="${fillStyle}transition-delay:${idx * 70}ms;"></div></div>
          <span class="bar-val">${val}</span>
        </div>
      `;
    }).join('')}</div>`;

    requestAnimationFrame(() => {
      requestAnimationFrame(() => {
        el.querySelectorAll('.bar-fill').forEach(bar => {
          bar.style.width = bar.dataset.targetWidth || '0%';
        });
      });
    });
  }

  function renderDonutChart(containerId, items, labelKey = 'label', valueKey = 'cnt') {
    const el = document.getElementById(containerId);
    if (!el) return;
    const total = (items || []).reduce((sum, i) => sum + Number(i[valueKey] || 0), 0);
    if (!items || items.length === 0 || total === 0) {
      el.innerHTML = `<p class="empty-state-text">No records available yet.</p>`;
      return;
    }

    const palette = ['#0FA3B1', '#10B981', '#F59E0B', '#EF4444', '#0284C7', '#8B5CF6'];
    const r = 46;
    const c = 2 * Math.PI * r;
    let offset = 0;

    const circles = items.map((item, idx) => {
      const val = Number(item[valueKey] || 0);
      const frac = val / total;
      const segLen = frac * c;
      const dashOffset = -offset;
      offset += segLen;
      const color = palette[idx % palette.length];
      return `<circle class="donut-seg" cx="62" cy="62" r="${r}" fill="transparent"
        stroke="${color}" stroke-width="14" stroke-linecap="round"
        stroke-dasharray="${segLen} ${c}"
        stroke-dashoffset="${c}"
        data-target-offset="${dashOffset}"></circle>`;
    }).join('');

    const legend = items.map((item, idx) => {
      const color = palette[idx % palette.length];
      return `
        <div class="legend-item">
          <span><span class="legend-dot" style="background:${color};"></span>${esc(item[labelKey])}</span>
          <strong>${Number(item[valueKey] || 0)}</strong>
        </div>
      `;
    }).join('');

    el.innerHTML = `
      <div class="donut-wrap">
        <div style="position:relative;width:124px;height:124px;">
          <svg class="donut-svg" viewBox="0 0 124 124">
            <circle cx="62" cy="62" r="${r}" fill="transparent" stroke="var(--border)" stroke-width="14"></circle>
            ${circles}
          </svg>
          <div style="position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;pointer-events:none;">
            <strong style="font-size:20px;line-height:1;font-variant-numeric:tabular-nums;">${total}</strong>
            <small style="font-size:10px;color:var(--text-muted);letter-spacing:0.6px;margin-top:2px;">TOTAL</small>
          </div>
        </div>
        <div class="donut-legend">${legend}</div>
      </div>
    `;

    requestAnimationFrame(() => {
      requestAnimationFrame(() => {
        el.querySelectorAll('.donut-seg').forEach(seg => {
          seg.style.strokeDashoffset = seg.dataset.targetOffset || '0';
        });
      });
    });
  }

  function statusBadge(status) {
    const s = String(status || '').toLowerCase();
    if (['approved', 'completed', 'active', 'normal', 'paid', 'read'].includes(s)) return `<span class="badge badge-success">${esc(status)}</span>`;
    if (['pending', 'warning', 'unread'].includes(s)) return `<span class="badge badge-warning">${esc(status)}</span>`;
    if (['rejected', 'cancelled', 'inactive', 'high', 'danger', 'refunded'].includes(s)) return `<span class="badge badge-danger">${esc(status)}</span>`;
    if (['confirmed', 'low'].includes(s)) return `<span class="badge badge-info">${esc(status)}</span>`;
    return `<span class="badge badge-teal">${esc(status || 'N/A')}</span>`;
  }

  function toggleSidebar() {
    document.getElementById('adminSidebar')?.classList.toggle('open');
    document.getElementById('sidebarOverlay')?.classList.toggle('open');
  }

  return {
    api,
    toggleTheme,
    animateCounter,
    toast,
    esc,
    openModal,
    closeModal,
    confirmAction,
    renderBarChart,
    renderDonutChart,
    statusBadge,
    toggleSidebar,
  };
})();
