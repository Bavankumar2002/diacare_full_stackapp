<?php
$pageTitle  = 'Reports & Clinical Analytics';
$activePage = 'analytics';
require __DIR__ . '/../components/layout_start.php';
?>

<div class="stats-grid">
    <div class="stat-card anim-fade-up anim-delay-1">
        <div class="stat-top"><div class="stat-label">Food Database Items</div><div class="stat-icon">🥗</div></div>
        <div class="stat-value" id="anFoodItems">0</div>
        <div class="stat-sub">Available meal items • <a href="food_items.php" style="color:var(--primary);font-weight:600;text-decoration:none;">Manage &amp; Edit →</a></div>
    </div>
    <div class="stat-card anim-fade-up anim-delay-2">
        <div class="stat-top"><div class="stat-label">Health Tips</div><div class="stat-icon green">💡</div></div>
        <div class="stat-value" id="anHealthTips">0</div>
        <div class="stat-sub">Curated daily tips</div>
    </div>
    <div class="stat-card anim-fade-up anim-delay-3">
        <div class="stat-top"><div class="stat-label">Active Reminders</div><div class="stat-icon blue">⏰</div></div>
        <div class="stat-value" id="anReminders">0</div>
        <div class="stat-sub">Patient alerts</div>
    </div>
</div>

<div class="grid-3">
    <div class="card anim-fade-up anim-delay-2">
        <div class="card-header"><h3 class="card-title">Glucose Classification</h3></div>
        <div id="anSugarChart"><div class="skeleton" style="height:110px;"></div></div>
    </div>
    <div class="card anim-fade-up anim-delay-3">
        <div class="card-header"><h3 class="card-title">Patient Diabetes Types</h3></div>
        <div id="anDiabetesChart"><div class="skeleton" style="height:110px;"></div></div>
    </div>
    <div class="card anim-fade-up anim-delay-4">
        <div class="card-header"><h3 class="card-title">Meal Logs by Type</h3></div>
        <div id="anMealChart"><div class="skeleton" style="height:110px;"></div></div>
    </div>
</div>

<div class="card anim-fade-up anim-delay-4">
    <div class="card-header"><h3 class="card-title">Doctor Consultation Activity</h3></div>
    <div class="table-wrap">
        <table>
            <thead><tr><th>Doctor</th><th>Specialization</th><th>Hospital</th><th>Total Appointments</th><th>Completed</th></tr></thead>
            <tbody id="anTopDoctors"><tr><td colspan="5"><div class="skeleton"></div></td></tr></tbody>
        </table>
    </div>
</div>

<script>
document.addEventListener('DOMContentLoaded', async () => {
    try {
        const d = await AdminUI.api('analytics.php');
        AdminUI.animateCounter('anFoodItems', d.food_items_count);
        AdminUI.animateCounter('anHealthTips', d.health_tips_count);
        AdminUI.animateCounter('anReminders', d.reminders_count);

        AdminUI.renderDonutChart('anSugarChart', d.sugar_summary, 'reading_status', 'cnt');
        AdminUI.renderBarChart('anDiabetesChart', d.diabetes_types, 'diabetes_type', 'cnt', '#0C828E');
        AdminUI.renderBarChart('anMealChart', d.meal_breakdown, 'meal_type', 'cnt', '#0284C7');

        document.getElementById('anTopDoctors').innerHTML = d.top_doctors.length
            ? d.top_doctors.map(doc => `
                <tr>
                    <td><strong>${AdminUI.esc(doc.name || 'Unnamed')}</strong></td>
                    <td>${AdminUI.esc(doc.specialization || '—')}</td>
                    <td>${AdminUI.esc(doc.hospital_name || '—')}</td>
                    <td>${doc.total_appointments}</td>
                    <td>${doc.completed_count}</td>
                </tr>`).join('')
            : '<tr><td colspan="5">No doctor records found.</td></tr>';
    } catch (err) { AdminUI.toast(err.message, true); }
});
</script>

<?php require __DIR__ . '/../components/layout_end.php'; ?>
