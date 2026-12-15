<?php
$pageTitle  = 'Dashboard Overview';
$activePage = 'overview';
require __DIR__ . '/components/layout_start.php';
?>

<div class="stats-grid" id="kpiGrid">
    <div class="stat-card"><div class="stat-label">Total Customers</div><div class="stat-value" id="kpiCustomers">—</div><div class="stat-sub">Registered patients</div></div>
    <div class="stat-card"><div class="stat-label">Total Doctors</div><div class="stat-value" id="kpiDoctors">—</div><div class="stat-sub"><span id="kpiActiveDoctors">0</span> active</div></div>
    <div class="stat-card"><div class="stat-label">Pending Approvals</div><div class="stat-value" id="kpiPendingDocs">—</div><div class="stat-sub">Doctor verification</div></div>
    <div class="stat-card"><div class="stat-label">Total Appointments</div><div class="stat-value" id="kpiAppts">—</div><div class="stat-sub"><span id="kpiCompleted">0</span> completed • <span id="kpiCancelled">0</span> cancelled</div></div>
    <div class="stat-card"><div class="stat-label">Total Revenue</div><div class="stat-value" id="kpiRevenue">₹0</div><div class="stat-sub">Paid consultations</div></div>
</div>

<div class="grid-3">
    <div class="card">
        <div class="card-header"><h3 class="card-title">Appointment Status</h3></div>
        <div id="chartApptStatus">Loading...</div>
    </div>
    <div class="card">
        <div class="card-header"><h3 class="card-title">Glucose Readings</h3></div>
        <div id="chartSugarDist">Loading...</div>
    </div>
    <div class="card">
        <div class="card-header"><h3 class="card-title">Doctor Specializations</h3></div>
        <div id="chartSpecs">Loading...</div>
    </div>
</div>

<div class="grid-2">
    <div class="card">
        <div class="card-header">
            <h3 class="card-title">Recent Customers</h3>
            <a href="pages/customers.php" class="btn btn-sm btn-secondary">View All</a>
        </div>
        <div class="table-wrap">
            <table>
                <thead><tr><th>Name</th><th>Phone</th><th>Diabetes Type</th><th>Status</th></tr></thead>
                <tbody id="recentCustomersBody"><tr><td colspan="4">Loading...</td></tr></tbody>
            </table>
        </div>
    </div>

    <div class="card">
        <div class="card-header">
            <h3 class="card-title">Recent Doctors</h3>
            <a href="pages/doctors.php" class="btn btn-sm btn-secondary">View All</a>
        </div>
        <div class="table-wrap">
            <table>
                <thead><tr><th>Doctor</th><th>Specialization</th><th>Hospital</th><th>Approval</th></tr></thead>
                <tbody id="recentDoctorsBody"><tr><td colspan="4">Loading...</td></tr></tbody>
            </table>
        </div>
    </div>
</div>

<div class="card">
    <div class="card-header">
        <h3 class="card-title">Recent Appointments</h3>
        <a href="pages/appointments.php" class="btn btn-sm btn-secondary">Manage Appointments</a>
    </div>
    <div class="table-wrap">
        <table>
            <thead><tr><th>Customer</th><th>Doctor</th><th>Date &amp; Time</th><th>Fee</th><th>Status</th></tr></thead>
            <tbody id="recentApptsBody"><tr><td colspan="5">Loading...</td></tr></tbody>
        </table>
    </div>
</div>

<script>
document.addEventListener('DOMContentLoaded', async () => {
    try {
        const data = await AdminUI.api('dashboard.php');
        const k = data.kpis;
        document.getElementById('kpiCustomers').textContent = k.total_customers;
        document.getElementById('kpiDoctors').textContent = k.total_doctors;
        document.getElementById('kpiActiveDoctors').textContent = k.active_doctors;
        document.getElementById('kpiPendingDocs').textContent = k.pending_approvals;
        document.getElementById('kpiAppts').textContent = k.total_appointments;
        document.getElementById('kpiCompleted').textContent = k.completed_consultations;
        document.getElementById('kpiCancelled').textContent = k.cancelled_appointments;
        document.getElementById('kpiRevenue').textContent = `₹${Number(k.total_revenue || 0).toLocaleString('en-IN')}`;

        AdminUI.renderBarChart('chartApptStatus', data.charts.appointment_status, 'label', 'cnt');
        AdminUI.renderBarChart('chartSugarDist', data.charts.sugar_distribution, 'reading_status', 'cnt', '#0C828E');
        AdminUI.renderBarChart('chartSpecs', data.charts.specializations, 'label', 'cnt', '#0284C7');

        document.getElementById('recentCustomersBody').innerHTML = data.recent_customers.length
            ? data.recent_customers.map(c => `
                <tr>
                    <td><strong>${AdminUI.esc(c.name)}</strong><br><small style="color:#64748B;">${AdminUI.esc(c.email)}</small></td>
                    <td>${AdminUI.esc(c.phone)}</td>
                    <td>${AdminUI.esc(c.diabetes_type || '—')}</td>
                    <td>${AdminUI.statusBadge(Number(c.is_active) === 1 ? 'Active' : 'Inactive')}</td>
                </tr>`).join('')
            : '<tr><td colspan="4">No customers found.</td></tr>';

        document.getElementById('recentDoctorsBody').innerHTML = data.recent_doctors.length
            ? data.recent_doctors.map(d => `
                <tr>
                    <td><strong>${AdminUI.esc(d.name || 'Incomplete Profile')}</strong><br><small style="color:#64748B;">${AdminUI.esc(d.country_code + ' ' + d.phone)}</small></td>
                    <td>${AdminUI.esc(d.specialization || '—')}</td>
                    <td>${AdminUI.esc(d.hospital_name || '—')}</td>
                    <td>${AdminUI.statusBadge(d.approval_status)}</td>
                </tr>`).join('')
            : '<tr><td colspan="4">No doctors found.</td></tr>';

        document.getElementById('recentApptsBody').innerHTML = data.recent_appointments.length
            ? data.recent_appointments.map(a => `
                <tr>
                    <td>${AdminUI.esc(a.customer_name)}</td>
                    <td>${AdminUI.esc(a.doctor_name)}<br><small style="color:#64748B;">${AdminUI.esc(a.doctor_specialization || '')}</small></td>
                    <td>${AdminUI.esc(a.appointment_date)} • ${AdminUI.esc(a.appointment_time)}</td>
                    <td>₹${Number(a.consultation_fee || 0).toFixed(0)}</td>
                    <td>${AdminUI.statusBadge(a.status)}</td>
                </tr>`).join('')
            : '<tr><td colspan="5">No appointments scheduled yet.</td></tr>';
    } catch (err) {
        AdminUI.toast(err.message, true);
    }
});
</script>

<?php require __DIR__ . '/components/layout_end.php'; ?>
