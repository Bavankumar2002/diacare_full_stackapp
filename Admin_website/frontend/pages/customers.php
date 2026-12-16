<?php
$pageTitle  = 'Customer Management';
$activePage = 'customers';
require __DIR__ . '/../components/layout_start.php';
?>

<div class="card anim-fade-up">
    <div class="card-header">
        <h3 class="card-title">Registered Customers</h3>
    </div>
    <div class="toolbar">
        <input type="text" id="custSearch" placeholder="Search name, phone, or email...">
        <select id="custStatus">
            <option value="all">All Statuses</option>
            <option value="active">Active</option>
            <option value="inactive">Inactive</option>
        </select>
        <button class="btn btn-primary" onclick="loadCustomers(1)">Search</button>
    </div>

    <div class="table-wrap">
        <table>
            <thead>
                <tr>
                    <th>Customer</th>
                    <th>Phone</th>
                    <th>Clinical Profile</th>
                    <th>Logs / Visits</th>
                    <th>Status</th>
                    <th>Actions</th>
                </tr>
            </thead>
            <tbody id="custTableBody"><tr><td colspan="6">Loading...</td></tr></tbody>
        </table>
    </div>
    <div class="pagination" id="custPagination"></div>
</div>

<script>
let custPage = 1;

async function loadCustomers(page = 1) {
    custPage = page;
    const q = encodeURIComponent(document.getElementById('custSearch').value.trim());
    const st = encodeURIComponent(document.getElementById('custStatus').value);
    try {
        const data = await AdminUI.api(`customers.php?q=${q}&status=${st}&page=${page}`);
        const tbody = document.getElementById('custTableBody');
        tbody.innerHTML = data.items.length ? data.items.map(c => {
            const active = Number(c.is_active) === 1;
            return `
                <tr>
                    <td><strong>${AdminUI.esc(c.name)}</strong><br><small style="color:#64748B;">${AdminUI.esc(c.email)}</small></td>
                    <td>${AdminUI.esc(c.phone)}</td>
                    <td>${AdminUI.esc(c.diabetes_type || 'Not set')}${c.age ? ` • ${c.age} yrs` : ''}${c.bmi ? ` • BMI ${c.bmi}` : ''}</td>
                    <td>${c.sugar_count} glucose • ${c.appointment_count} visits</td>
                    <td>${AdminUI.statusBadge(active ? 'Active' : 'Inactive')}</td>
                    <td>
                        <div class="table-actions">
                            <button class="btn btn-sm btn-secondary" onclick="viewCustomer(${c.id})">View</button>
                            <button class="btn btn-sm btn-primary" onclick="editCustomer(${c.id})">Edit</button>
                            <button class="btn btn-sm ${active ? 'btn-warning' : 'btn-success'}" onclick="toggleCustomer(${c.id}, ${!active})">${active ? 'Deactivate' : 'Activate'}</button>
                            <button class="btn btn-sm btn-danger" onclick="deleteCustomer(${c.id}, '${AdminUI.esc(c.name)}')">Delete</button>
                        </div>
                    </td>
                </tr>`;
        }).join('') : '<tr><td colspan="6">No customers match your filter.</td></tr>';

        const pag = document.getElementById('custPagination');
        pag.innerHTML = `
            <span style="color:#64748B;font-size:13px;">Page ${data.page} of ${data.total_pages} (${data.total} total)</span>
            <button class="btn btn-sm btn-secondary" ${data.page <= 1 ? 'disabled' : ''} onclick="loadCustomers(${data.page - 1})">Prev</button>
            <button class="btn btn-sm btn-secondary" ${data.page >= data.total_pages ? 'disabled' : ''} onclick="loadCustomers(${data.page + 1})">Next</button>
        `;
    } catch (err) {
        AdminUI.toast(err.message, true);
    }
}

async function viewCustomer(id) {
    try {
        const d = await AdminUI.api(`customers.php?id=${id}`);
        const c = d.customer;
        const sugars = d.sugar_logs.map(s => `<li>${AdminUI.esc(s.measured_at)}: <strong>${s.reading_value} mg/dL</strong> (${AdminUI.esc(s.reading_status)})</li>`).join('') || '<li>No glucose logs</li>';
        const appts = d.appointments.map(a => `<li>${AdminUI.esc(a.appointment_date)} with <strong>${AdminUI.esc(a.doctor_name)}</strong> — ${AdminUI.esc(a.status)}</li>`).join('') || '<li>No appointments</li>';
        AdminUI.openModal(`Customer: ${c.name}`, `
            <div style="display:grid;gap:12px;">
                <div><strong>Email:</strong> ${AdminUI.esc(c.email)} | <strong>Phone:</strong> ${AdminUI.esc(c.phone)}</div>
                <div><strong>Diabetes:</strong> ${AdminUI.esc(c.diabetes_type || 'N/A')} | <strong>Calorie Goal:</strong> ${c.daily_calorie_goal || 'N/A'} kcal</div>
                <div><strong>Doctor:</strong> ${AdminUI.esc(c.doctor_name || 'N/A')} (${AdminUI.esc(c.doctor_hospital || 'N/A')})</div>
                <div><strong>Recent Glucose Logs:</strong><ul style="margin-left:18px;margin-top:4px;">${sugars}</ul></div>
                <div><strong>Appointment History:</strong><ul style="margin-left:18px;margin-top:4px;">${appts}</ul></div>
            </div>
        `);
    } catch (err) { AdminUI.toast(err.message, true); }
}

async function editCustomer(id) {
    try {
        const d = await AdminUI.api(`customers.php?id=${id}`);
        const c = d.customer;
        AdminUI.openModal(`Edit Customer: ${c.name}`, `
            <form id="editCustForm">
                <div class="form-row">
                    <div class="form-group"><label>Name</label><input type="text" name="name" value="${AdminUI.esc(c.name)}" required></div>
                    <div class="form-group"><label>Phone</label><input type="text" name="phone" value="${AdminUI.esc(c.phone)}" required></div>
                </div>
                <div class="form-row">
                    <div class="form-group"><label>Email</label><input type="email" name="email" value="${AdminUI.esc(c.email)}" required></div>
                    <div class="form-group"><label>Diabetes Type</label>
                        <select name="diabetes_type">
                            ${['Type 1','Type 2','Gestational','Pre-diabetes'].map(t => `<option ${c.diabetes_type === t ? 'selected' : ''}>${t}</option>`).join('')}
                        </select>
                    </div>
                </div>
                <div class="form-group"><label>Admin Notes</label><textarea name="admin_notes" rows="2">${AdminUI.esc(c.admin_notes || '')}</textarea></div>
            </form>
        `, `
            <button class="btn btn-secondary" onclick="AdminUI.closeModal()">Cancel</button>
            <button class="btn btn-primary" onclick="saveCustomer(${id})">Save Changes</button>
        `);
    } catch (err) { AdminUI.toast(err.message, true); }
}

async function saveCustomer(id) {
    const form = document.getElementById('editCustForm');
    const payload = { id, ...Object.fromEntries(new FormData(form).entries()) };
    try {
        await AdminUI.api('customers.php', { method: 'PUT', body: JSON.stringify(payload) });
        AdminUI.closeModal();
        AdminUI.toast('Customer updated.');
        loadCustomers(custPage);
    } catch (err) { AdminUI.toast(err.message, true); }
}

function toggleCustomer(id, isActive) {
    AdminUI.confirmAction(
        isActive ? 'Activate Customer' : 'Deactivate Customer',
        `Are you sure you want to ${isActive ? 'activate' : 'deactivate'} this customer account?`,
        async () => {
            await AdminUI.api('customers.php', { method: 'POST', body: JSON.stringify({ action: 'toggle_status', id, is_active: isActive }) });
            AdminUI.toast('Customer status updated.');
            loadCustomers(custPage);
        },
        !isActive
    );
}

function deleteCustomer(id, name) {
    AdminUI.confirmAction(
        'Delete Customer Account',
        `Permanently delete ${name} and all their associated tracking records? This cannot be undone.`,
        async () => {
            await AdminUI.api('customers.php', { method: 'DELETE', body: JSON.stringify({ id }) });
            AdminUI.toast('Customer deleted.');
            loadCustomers(custPage);
        },
        true
    );
}

document.getElementById('custSearch').addEventListener('keydown', e => { if (e.key === 'Enter') loadCustomers(1); });
document.addEventListener('DOMContentLoaded', () => loadCustomers(1));
</script>

<?php require __DIR__ . '/../components/layout_end.php'; ?>
