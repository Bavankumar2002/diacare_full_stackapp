// ============================================================================
// DiaCare Admin Website - Animated UI Helpers, Charts & Theme Controller
// ============================================================================

const AdminUI = (() => {
  const getBasePath = () => window.ADMIN_BASE_PATH || '/diacare_full_stack/Admin_website';
  const getCsrf = () => document.querySelector('meta[name="csrf-token"]')?.content || '';

  // Initialize persisted dark/light mode immediately
  (() => {
    try {
      if (localStorage.getItem('diacare_admin_dark') === '1') {
        document.documentElement.classList.add('dark');
      }
    } catch (_) {}
  })();

  function toggleTheme() {
    const isDark = document.documentElement.classList.toggle('dark');
    try {
      localStorage.setItem('diacare_admin_dark', isDark ? '1' : '0');
    } catch (_) {}
    const btn = document.getElementById('themeToggleBtn');
    if (btn) btn.textContent = isDark ? '☀️' : '🌙';
  }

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

    const json = await res.json().catch(() => ({
      status: 'error',
      message: `Unexpected server response (HTTP ${res.status})`,
    }));

    if (res.status === 401) {
      window.location.href = `${getBasePath()}/frontend/login.php`;
      throw new Error('Session expired.');
    }

    if (!res.ok || json.status !== 'success') {
      throw new Error(json.message || 'Request failed');
    }

    return json.data;
  }

  function animateCounter(elOrId, targetValue, { prefix = '', suffix = '', duration = 650 } = {}) {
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
      const eased = 1 - Math.pow(1 - progress, 3);
      const current = Math.round(end * eased);
      el.textContent = `${prefix}${current.toLocaleString('en-IN')}${suffix}`;
      if (progress < 1) requestAnimationFrame(step);
    };
    requestAnimationFrame(step);
  }

  function toast(message, isError = false) {
    const container = document.getElementById('toastContainer');
    if (!container) return;
    const el = document.createElement('div');
    el.className = `toast ${isError ? 'error' : ''}`;
    el.textContent = message;
    container.appendChild(el);
    setTimeout(() => {
      el.style.transition = 'opacity 0.25s ease, transform 0.25s ease';
      el.style.opacity = '0';
      el.style.transform = 'translateX(20px)';
      setTimeout(() => el.remove(), 260);
    }, 3200);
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
      `<p style="color:var(--text-muted);font-size:14.5px;">${esc(message)}</p>`,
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
      el.innerHTML = `<p style="color:var(--text-muted);">No records available yet.</p>`;
      return;
    }
    const maxVal = Math.max(1, ...items.map(i => Number(i[valueKey] || 0)));
    el.innerHTML = `<div class="chart-bars">${items.map(item => {
      const val = Number(item[valueKey] || 0);
      const pct = Math.round((val / maxVal) * 100);
      const fillStyle = color ? `background:${color};` : '';
      return `
        <div class="bar-row">
          <span style="font-weight:600;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${esc(item[labelKey])}</span>
          <div class="bar-track"><div class="bar-fill" data-target-width="${pct}%" style="${fillStyle}"></div></div>
          <span style="text-align:right;font-weight:700;">${val}</span>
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
      el.innerHTML = `<p style="color:var(--text-muted);">No records available yet.</p>`;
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
        stroke="${color}" stroke-width="15"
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
            <circle cx="62" cy="62" r="${r}" fill="transparent" stroke="var(--border)" stroke-width="15"></circle>
            ${circles}
          </svg>
          <div style="position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;pointer-events:none;">
            <strong style="font-size:18px;line-height:1;">${total}</strong>
            <small style="font-size:10px;color:var(--text-muted);">TOTAL</small>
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
