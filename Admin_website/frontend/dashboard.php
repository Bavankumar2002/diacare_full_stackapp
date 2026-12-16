<?php
$pageTitle  = 'Dashboard Overview';
$activePage = 'overview';
require __DIR__ . '/components/layout_start.php';
?>

<div class="hero-banner anim-fade-up">
    <div class="hero-grid-overlay" aria-hidden="true"></div>
    <div class="hero-content">
        <div class="hero-badge">
            <span class="live-dot"></span>
            <span>LIVE CLINICAL TELEMETRY</span>
        </div>
        <h2>Clinical Command Center</h2>
        <p>Real-time operational overview across Customer App &amp; Doctor App (diacare_db)</p>
    </div>
    <div class="hero-actions">
        <a href="pages/doctors.php" class="btn btn-primary btn-sm">
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><polyline points="16 11 18 13 22 9"/></svg>
            <span>Review Doctors</span>
        </a>
        <a href="pages/appointments.php" class="btn btn-glass btn-sm">
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg>
            <span>Manage Visits</span>
        </a>
        <a href="pages/notifications.php" class="btn btn-glass btn-sm">
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 8a6 6 0 0 1 12 0c0 7 3 9 3 9H3s3-2 3-9"/><path d="M10.3 21a1.94 1.94 0 0 0 3.4 0"/></svg>
            <span>Send Alert</span>
        </a>
    </div>
</div>

<div class="stats-grid" id="kpiGrid">
    <div class="stat-card anim-fade-up anim-delay-1">
        <div class="stat-top">
            <div class="stat-label">Total Customers</div>
            <div class="stat-icon">
                <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M22 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg>
            </div>
        </div>
        <div class="stat-value" id="kpiCustomers">0</div>
        <div class="stat-sub">Registered patients</div>
    </div>

    <div class="stat-card anim-fade-up anim-delay-2" data-accent="green">
        <div class="stat-top">
            <div class="stat-label">Total Doctors</div>
            <div class="stat-icon green">
                <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4.8 2.3A.3.3 0 1 0 5 2H4a2 2 0 0 0-2 2v5a6 6 0 0 0 6 6v0a6 6 0 0 0 6-6V4a2 2 0 0 0-2-2h-1a.2.2 0 1 0 .3.3"/><path d="M8 15v1a6 6 0 0 0 6 6v0a6 6 0 0 0 6-6v-4"/><circle cx="20" cy="10" r="2"/></svg>
            </div>
        </div>
        <div class="stat-value" id="kpiDoctors">0</div>
        <div class="stat-sub"><span id="kpiActiveDoctors">0</span> active doctors</div>
    </div>

    <div class="stat-card anim-fade-up anim-delay-3" data-accent="amber">
        <div class="stat-top">
            <div class="stat-label">Pending Approvals</div>
            <div class="stat-icon amber">
                <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><polyline points="12 6 12 12 16 14"/></svg>
            </div>
        </div>
        <div class="stat-value" id="kpiPendingDocs">0</div>
        <div class="stat-sub">Awaiting verification</div>
    </div>

    <div class="stat-card anim-fade-up anim-delay-4" data-accent="blue">
        <div class="stat-top">
            <div class="stat-label">Total Appointments</div>
            <div class="stat-icon blue">
                <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg>
            </div>
        </div>
        <div class="stat-value" id="kpiAppts">0</div>
        <div class="stat-sub"><span id="kpiCompleted">0</span> completed • <span id="kpiCancelled">0</span> cancelled</div>
    </div>

    <div class="stat-card anim-fade-up anim-delay-5" data-accent="teal">
        <div class="stat-top">
            <div class="stat-label">Total Revenue</div>
            <div class="stat-icon">
                <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 3h12"/><path d="M6 8h12"/><path d="m6 13 8.5 8"/><path d="M6 13h3"/><path d="M9 13c6.667 0 6.667-10 0-10"/></svg>
            </div>
        </div>
        <div class="stat-value" id="kpiRevenue">₹0</div>
        <div class="stat-sub">Paid consultations</div>
    </div>
</div>

<div class="grid-3">
    <div class="card anim-fade-up anim-delay-2">
        <div class="card-header">
            <h3 class="card-title">Appointment Breakdown</h3>
            <span class="card-chip">Live</span>
        </div>
        <div id="chartApptDonut"><div class="skeleton" style="height:110px;"></div></div>
    </div>
    <div class="card anim-fade-up anim-delay-3">
        <div class="card-header">
            <h3 class="card-title">Glucose Readings</h3>
            <span class="card-chip">Telemetry</span>
        </div>
        <div id="chartSugarDist"><div class="skeleton" style="height:110px;"></div></div>
    </div>
    <div class="card anim-fade-up anim-delay-4">
        <div class="card-header">
            <h3 class="card-title">Doctor Specializations</h3>
            <span class="card-chip">Network</span>
        </div>
        <div id="chartSpecs"><div class="skeleton" style="height:110px;"></div></div>
    </div>
</div>

<div class="grid-2">
    <div class="card anim-fade-up anim-delay-3">
        <div class="card-header">
            <h3 class="card-title">Recent Customers</h3>
            <a href="pages/customers.php" class="btn btn-sm btn-secondary">View All</a>
        </div>
        <div class="table-wrap">
            <table>
                <thead><tr><th>Name</th><th>Phone</th><th>Diabetes Type</th><th>Status</th></tr></thead>
                <tbody id="recentCustomersBody"><tr><td colspan="4"><div class="skeleton"></div></td></tr></tbody>
            </table>
        </div>
    </div>

    <div class="card anim-fade-up anim-delay-4">
        <div class="card-header">
            <h3 class="card-title">Recent Doctors</h3>
            <a href="pages/doctors.php" class="btn btn-sm btn-secondary">View All</a>
        </div>
        <div class="table-wrap">
            <table>
                <thead><tr><th>Doctor</th><th>Specialization</th><th>Hospital</th><th>Approval</th></tr></thead>
                <tbody id="recentDoctorsBody"><tr><td colspan="4"><div class="skeleton"></div></td></tr></tbody>
            </table>
        </div>
    </div>
</div>

<div class="grid-2">
    <div class="card anim-fade-up anim-delay-4">
        <div class="card-header">
            <h3 class="card-title">Recent Appointments</h3>
            <a href="pages/appointments.php" class="btn btn-sm btn-secondary">Manage</a>
        </div>
        <div class="table-wrap">
            <table>
                <thead><tr><th>Customer</th><th>Doctor</th><th>Date &amp; Time</th><th>Status</th></tr></thead>
                <tbody id="recentApptsBody"><tr><td colspan="4"><div class="skeleton"></div></td></tr></tbody>
            </table>
        </div>
    </div>

    <div class="card anim-fade-up anim-delay-5">
        <div class="card-header">
            <h3 class="card-title">Recent Admin Activity</h3>
            <span class="card-chip">Audit</span>
        </div>
        <div class="table-wrap">
            <table>
                <thead><tr><th>Action</th><th>Details</th><th>Time</th></tr></thead>
                <tbody id="auditLogsBody"><tr><td colspan="3"><div class="skeleton"></div></td></tr></tbody>
            </table>
        </div>
    </div>
</div>

<script>
document.addEventListener('DOMContentLoaded', async () => {
    try {
        const data = await AdminUI.api('dashboard.php');
        const k = data.kpis;
        AdminUI.animateCounter('kpiCustomers', k.total_customers);
        AdminUI.animateCounter('kpiDoctors', k.total_doctors);
        AdminUI.animateCounter('kpiActiveDoctors', k.active_doctors);
        AdminUI.animateCounter('kpiPendingDocs', k.pending_approvals);
        AdminUI.animateCounter('kpiAppts', k.total_appointments);
        AdminUI.animateCounter('kpiCompleted', k.completed_consultations);
        AdminUI.animateCounter('kpiCancelled', k.cancelled_appointments);
        AdminUI.animateCounter('kpiRevenue', k.total_revenue || 0, { prefix: '₹' });

        AdminUI.renderDonutChart('chartApptDonut', data.charts.appointment_status, 'label', 'cnt');
        AdminUI.renderBarChart('chartSugarDist', data.charts.sugar_distribution, 'reading_status', 'cnt', 'linear-gradient(90deg, #0FA3B1, #2DD4BF)');
        AdminUI.renderBarChart('chartSpecs', data.charts.specializations, 'label', 'cnt', 'linear-gradient(90deg, #0284C7, #38BDF8)');

        document.getElementById('recentCustomersBody').innerHTML = data.recent_customers.length
            ? data.recent_customers.map(c => `
                <tr>
                    <td><strong>${AdminUI.esc(c.name)}</strong><br><small style="color:var(--text-muted);">${AdminUI.esc(c.email)}</small></td>
                    <td>${AdminUI.esc(c.phone)}</td>
                    <td>${AdminUI.esc(c.diabetes_type || '—')}</td>
                    <td>${AdminUI.statusBadge(Number(c.is_active) === 1 ? 'Active' : 'Inactive')}</td>
                </tr>`).join('')
            : '<tr><td colspan="4" class="empty-cell">No customers found.</td></tr>';

        document.getElementById('recentDoctorsBody').innerHTML = data.recent_doctors.length
            ? data.recent_doctors.map(d => `
                <tr>
                    <td><strong>${AdminUI.esc(d.name || 'Incomplete Profile')}</strong><br><small style="color:var(--text-muted);">${AdminUI.esc(d.country_code + ' ' + d.phone)}</small></td>
                    <td>${AdminUI.esc(d.specialization || '—')}</td>
                    <td>${AdminUI.esc(d.hospital_name || '—')}</td>
                    <td>${AdminUI.statusBadge(d.approval_status)}</td>
                </tr>`).join('')
            : '<tr><td colspan="4" class="empty-cell">No doctors found.</td></tr>';

        document.getElementById('recentApptsBody').innerHTML = data.recent_appointments.length
            ? data.recent_appointments.map(a => `
                <tr>
                    <td>${AdminUI.esc(a.customer_name)}</td>
                    <td>${AdminUI.esc(a.doctor_name)}</td>
                    <td>${AdminUI.esc(a.appointment_date)} • ${AdminUI.esc(a.appointment_time)}</td>
                    <td>${AdminUI.statusBadge(a.status)}</td>
                </tr>`).join('')
            : '<tr><td colspan="4" class="empty-cell">No appointments scheduled yet.</td></tr>';

        const logs = data.audit_logs || [];
        document.getElementById('auditLogsBody').innerHTML = logs.length
            ? logs.map(l => `
                <tr>
                    <td><span class="badge badge-teal">${AdminUI.esc(l.action)}</span></td>
                    <td><small>${AdminUI.esc(l.details || '')}</small></td>
                    <td><small style="color:var(--text-muted);">${AdminUI.esc(l.created_at)}</small></td>
                </tr>`).join('')
            : '<tr><td colspan="3" class="empty-cell">No audit events recorded yet.</td></tr>';
    } catch (err) {
        AdminUI.toast(err.message, true);
    }
});
</script>

<?php require __DIR__ . '/components/layout_end.php'; ?>
