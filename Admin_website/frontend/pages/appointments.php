<?php
$pageTitle  = 'Appointment Management';
$activePage = 'appointments';
require __DIR__ . '/../components/layout_start.php';
?>

<div class="card anim-fade-up">
    <div class="card-header">
        <h3 class="card-title">Consultations &amp; Appointments</h3>
        <button class="btn btn-primary" onclick="openCreateAppointment()">+ Schedule Appointment</button>
    </div>

    <div class="toolbar">
        <input type="text" id="apptSearch" placeholder="Search customer or doctor name...">
        <input type="date" id="apptDate">
        <select id="apptStatus">
            <option value="all">All Statuses</option>
            <option value="pending">Pending</option>
            <option value="confirmed">Confirmed</option>
            <option value="completed">Completed</option>
            <option value="cancelled">Cancelled</option>
        </select>
        <button class="btn btn-primary" onclick="loadAppointments(1)">Filter</button>
        <button class="btn btn-secondary" onclick="resetApptFilters()">Reset</button>
    </div>

    <div class="table-wrap">
        <table>
            <thead>
                <tr>
                    <th>Customer</th>
                    <th>Doctor</th>
                    <th>Date &amp; Slot</th>
                    <th>Fee / Payment</th>
                    <th>Status</th>
                    <th>Actions</th>
                </tr>
            </thead>
            <tbody id="apptTableBody"><tr><td colspan="6">Loading...</td></tr></tbody>
        </table>
    </div>
    <div class="pagination" id="apptPagination"></div>
</div>

<script>
let apptPage = 1;

function resetApptFilters() {
    document.getElementById('apptSearch').value = '';
    document.getElementById('apptDate').value = '';
    document.getElementById('apptStatus').value = 'all';
    loadAppointments(1);
}

async function loadAppointments(page = 1) {
    apptPage = page;
    const q = encodeURIComponent(document.getElementById('apptSearch').value.trim());
    const dt = encodeURIComponent(document.getElementById('apptDate').value);
    const st = encodeURIComponent(document.getElementById('apptStatus').value);
    try {
        const data = await AdminUI.api(`appointments.php?q=${q}&date=${dt}&status=${st}&page=${page}`);
        document.getElementById('apptTableBody').innerHTML = data.items.length ? data.items.map(a => `
            <tr>
                <td><strong>${AdminUI.esc(a.customer_name)}</strong><br><small style="color:#64748B;">${AdminUI.esc(a.customer_phone)}</small></td>
                <td><strong>${AdminUI.esc(a.doctor_name)}</strong><br><small style="color:#64748B;">${AdminUI.esc(a.doctor_specialization || '')} • ${AdminUI.esc(a.hospital_name || '')}</small></td>
                <td>${AdminUI.esc(a.appointment_date)}<br><small>${AdminUI.esc(a.appointment_time)} (${AdminUI.esc(a.slot_type)})</small></td>
                <td>₹${Number(a.consultation_fee || 0).toFixed(0)}<br>${AdminUI.statusBadge(a.payment_status)}</td>
                <td>${AdminUI.statusBadge(a.status)}</td>
                <td>
                    <div class="table-actions">
                        ${a.status === 'pending' ? `<button class="btn btn-sm btn-primary" onclick="updateApptStatus(${a.id}, 'confirmed')">Confirm</button>` : ''}
                        ${['pending','confirmed'].includes(a.status) ? `<button class="btn btn-sm btn-success" onclick="updateApptStatus(${a.id}, 'completed', 'paid')">Complete</button>` : ''}
                        ${a.status !== 'cancelled' && a.status !== 'completed' ? `<button class="btn btn-sm btn-warning" onclick="updateApptStatus(${a.id}, 'cancelled')">Cancel</button>` : ''}
                        <button class="btn btn-sm btn-danger" onclick="deleteAppt(${a.id})">Delete</button>
                    </div>
                </td>
            </tr>
        `).join('') : '<tr><td colspan="6">No appointments found.</td></tr>';

        document.getElementById('apptPagination').innerHTML = `
            <span style="color:#64748B;font-size:13px;">Page ${data.page} of ${data.total_pages} (${data.total} total)</span>
            <button class="btn btn-sm btn-secondary" ${data.page <= 1 ? 'disabled' : ''} onclick="loadAppointments(${data.page - 1})">Prev</button>
            <button class="btn btn-sm btn-secondary" ${data.page >= data.total_pages ? 'disabled' : ''} onclick="loadAppointments(${data.page + 1})">Next</button>
        `;
    } catch (err) { AdminUI.toast(err.message, true); }
}

async function openCreateAppointment() {
    try {
        const [custData, docData] = await Promise.all([
            AdminUI.api('customers.php?per_page=50'),
            AdminUI.api('doctors.php?per_page=50'),
        ]);
        const custOpts = custData.items.map(c => `<option value="${c.id}">${AdminUI.esc(c.name)} (${AdminUI.esc(c.phone)})</option>`).join('');
        const docOpts = docData.items.map(d => `<option value="${d.id}">${AdminUI.esc(d.name || d.phone)} — ${AdminUI.esc(d.specialization || 'General')}</option>`).join('');
        const today = new Date().toISOString().split('T')[0];

        AdminUI.openModal('Schedule New Appointment', `
            <form id="createApptForm">
                <div class="form-row">
                    <div class="form-group"><label>Customer</label><select name="user_id" required>${custOpts}</select></div>
                    <div class="form-group"><label>Doctor</label><select name="doctor_id" required>${docOpts}</select></div>
                </div>
                <div class="form-row">
                    <div class="form-group"><label>Date</label><input type="date" name="appointment_date" value="${today}" required></div>
                    <div class="form-group"><label>Time</label><input type="text" name="appointment_time" value="10:30 AM" required></div>
                </div>
                <div class="form-row">
                    <div class="form-group"><label>Slot</label><select name="slot_type"><option value="morning">Morning</option><option value="evening">Evening</option></select></div>
                    <div class="form-group"><label>Fee (₹)</label><input type="number" name="consultation_fee" value="500" min="0"></div>
                </div>
                <div class="form-group"><label>Reason</label><input type="text" name="reason" placeholder="Diabetes follow-up consultation"></div>
            </form>
        `, `
            <button class="btn btn-secondary" onclick="AdminUI.closeModal()">Cancel</button>
            <button class="btn btn-primary" onclick="submitCreateAppt()">Create Appointment</button>
        `);
    } catch (err) { AdminUI.toast(err.message, true); }
}

async function submitCreateAppt() {
    const payload = Object.fromEntries(new FormData(document.getElementById('createApptForm')).entries());
    try {
        await AdminUI.api('appointments.php', { method: 'POST', body: JSON.stringify(payload) });
        AdminUI.closeModal();
        AdminUI.toast('Appointment scheduled.');
        loadAppointments(1);
    } catch (err) { AdminUI.toast(err.message, true); }
}

async function updateApptStatus(id, status, paymentStatus = null) {
    try {
        await AdminUI.api('appointments.php', {
            method: 'PUT',
            body: JSON.stringify({ id, status, payment_status: paymentStatus }),
        });
        AdminUI.toast(`Appointment marked ${status}.`);
        loadAppointments(apptPage);
    } catch (err) { AdminUI.toast(err.message, true); }
}

function deleteAppt(id) {
    AdminUI.confirmAction('Delete Appointment', 'Are you sure you want to delete this appointment?', async () => {
        await AdminUI.api('appointments.php', { method: 'DELETE', body: JSON.stringify({ id }) });
        AdminUI.toast('Appointment deleted.');
        loadAppointments(apptPage);
    }, true);
}

document.getElementById('apptSearch').addEventListener('keydown', e => { if (e.key === 'Enter') loadAppointments(1); });
document.addEventListener('DOMContentLoaded', () => loadAppointments(1));
</script>

<?php require __DIR__ . '/../components/layout_end.php'; ?>
