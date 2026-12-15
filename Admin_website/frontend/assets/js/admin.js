// ============================================================================
// DiaCare Admin Website - Shared API Client, UI Helpers & Chart Renderers
// ============================================================================

const AdminUI = (() => {
  const getBasePath = () => window.ADMIN_BASE_PATH || '/diacare_full_stack/Admin_website';
  const getCsrf = () => document.querySelector('meta[name="csrf-token"]')?.content || '';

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

  function toast(message, isError = false) {
    const container = document.getElementById('toastContainer');
    if (!container) return;
    const el = document.createElement('div');
    el.className = `toast ${isError ? 'error' : ''}`;
    el.textContent = message;
    container.appendChild(el);
    setTimeout(() => el.remove(), 3500);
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
      `<p style="color:#475569;font-size:14.5px;">${esc(message)}</p>`,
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
      el.innerHTML = `<p style="color:#64748B;">No records available yet.</p>`;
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
          <div class="bar-track"><div class="bar-fill" style="width:${pct}%;${fillStyle}"></div></div>
          <span style="text-align:right;font-weight:700;">${val}</span>
        </div>
      `;
    }).join('')}</div>`;
  }

  function statusBadge(status) {
    const s = String(status || '').toLowerCase();
    if (['approved', 'completed', 'active', 'normal', 'paid'].includes(s)) return `<span class="badge badge-success">${esc(status)}</span>`;
    if (['pending', 'warning'].includes(s)) return `<span class="badge badge-warning">${esc(status)}</span>`;
    if (['rejected', 'cancelled', 'inactive', 'high', 'danger', 'refunded'].includes(s)) return `<span class="badge badge-danger">${esc(status)}</span>`;
    if (['confirmed', 'low'].includes(s)) return `<span class="badge badge-info">${esc(status)}</span>`;
    return `<span class="badge badge-teal">${esc(status || 'N/A')}</span>`;
  }

  function toggleSidebar() {
    document.getElementById('adminSidebar')?.classList.toggle('open');
  }

  return {
    api, toast, esc, openModal, closeModal, confirmAction, renderBarChart, statusBadge, toggleSidebar,
  };
})();
