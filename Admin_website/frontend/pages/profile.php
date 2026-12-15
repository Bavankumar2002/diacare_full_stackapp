<?php
$pageTitle  = 'Admin Profile & Security';
$activePage = 'profile';
require __DIR__ . '/../components/layout_start.php';
?>

<div class="grid-2">
    <div class="card anim-fade-up anim-delay-1">
        <div class="card-header"><h3 class="card-title">Administrator Profile</h3></div>
        <form id="adminProfileForm">
            <div class="form-group">
                <label>Full Name</label>
                <input type="text" name="full_name" id="profFullName" required>
            </div>
            <div class="form-group">
                <label>Username</label>
                <input type="text" name="username" id="profUsername" required>
            </div>
            <div class="form-group">
                <label>Email</label>
                <input type="email" name="email" id="profEmail" required>
            </div>
            <button type="submit" class="btn btn-primary">Save Profile</button>
        </form>
    </div>

    <div class="card anim-fade-up anim-delay-1">
        <div class="card-header"><h3 class="card-title">Change Password</h3></div>
        <form id="adminPasswordForm">
            <div class="form-group">
                <label>Current Password</label>
                <input type="password" name="current_password" required>
            </div>
            <div class="form-group">
                <label>New Password (min 8 chars)</label>
                <input type="password" name="new_password" minlength="8" required>
            </div>
            <div class="form-group">
                <label>Confirm New Password</label>
                <input type="password" name="confirm_password" minlength="8" required>
            </div>
            <button type="submit" class="btn btn-warning">Update Password</button>
        </form>
    </div>
</div>

<script>
document.addEventListener('DOMContentLoaded', async () => {
    try {
        const d = await AdminUI.api('profile.php');
        const p = d.profile;
        document.getElementById('profFullName').value = p.full_name || '';
        document.getElementById('profUsername').value = p.username || '';
        document.getElementById('profEmail').value = p.email || '';
    } catch (err) { AdminUI.toast(err.message, true); }
});

document.getElementById('adminProfileForm').addEventListener('submit', async (e) => {
    e.preventDefault();
    const payload = { action: 'update_profile', ...Object.fromEntries(new FormData(e.target).entries()) };
    try {
        await AdminUI.api('profile.php', { method: 'PUT', body: JSON.stringify(payload) });
        AdminUI.toast('Admin profile updated.');
    } catch (err) { AdminUI.toast(err.message, true); }
});

document.getElementById('adminPasswordForm').addEventListener('submit', async (e) => {
    e.preventDefault();
    const payload = { action: 'change_password', ...Object.fromEntries(new FormData(e.target).entries()) };
    try {
        await AdminUI.api('profile.php', { method: 'PUT', body: JSON.stringify(payload) });
        AdminUI.toast('Password changed successfully.');
        e.target.reset();
    } catch (err) { AdminUI.toast(err.message, true); }
});
</script>

<?php require __DIR__ . '/../components/layout_end.php'; ?>
