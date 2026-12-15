<?php
$pageTitle  = 'Hospitals & Specializations';
$activePage = 'hospitals';
require __DIR__ . '/../components/layout_start.php';
?>

<div class="grid-2">
    <div class="card anim-fade-up anim-delay-1">
        <div class="card-header"><h3 class="card-title">Registered Hospitals &amp; Clinics</h3></div>
        <div class="table-wrap">
            <table>
                <thead><tr><th>Hospital Name</th><th>Doctors</th><th>Specializations</th></tr></thead>
                <tbody id="hospitalsBody"><tr><td colspan="3">Loading...</td></tr></tbody>
            </table>
        </div>
    </div>

    <div class="card anim-fade-up anim-delay-1">
        <div class="card-header"><h3 class="card-title">Medical Specializations</h3></div>
        <div class="table-wrap">
            <table>
                <thead><tr><th>Specialization</th><th>Doctors</th></tr></thead>
                <tbody id="specsBody"><tr><td colspan="2">Loading...</td></tr></tbody>
            </table>
        </div>
    </div>
</div>

<script>
document.addEventListener('DOMContentLoaded', async () => {
    try {
        const data = await AdminUI.api('hospitals.php');
        document.getElementById('hospitalsBody').innerHTML = data.hospitals.length
            ? data.hospitals.map(h => `<tr><td><strong>${AdminUI.esc(h.hospital_name)}</strong></td><td>${h.doctor_count}</td><td>${AdminUI.esc(h.specializations || '—')}</td></tr>`).join('')
            : '<tr><td colspan="3">No hospitals found.</td></tr>';
        document.getElementById('specsBody').innerHTML = data.specializations.length
            ? data.specializations.map(s => `<tr><td><strong>${AdminUI.esc(s.specialization)}</strong></td><td>${s.doctor_count}</td></tr>`).join('')
            : '<tr><td colspan="2">No specializations found.</td></tr>';
    } catch (err) { AdminUI.toast(err.message, true); }
});
</script>

<?php require __DIR__ . '/../components/layout_end.php'; ?>
