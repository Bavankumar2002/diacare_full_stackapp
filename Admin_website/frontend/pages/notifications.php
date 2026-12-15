<?php
$pageTitle  = 'Notification Management';
$activePage = 'notifications';
require __DIR__ . '/../components/layout_start.php';
?>

<div class="grid-2">
    <div class="card anim-fade-up anim-delay-1">
        <div class="card-header"><h3 class="card-title">Send Customer Notification</h3></div>
        <form id="sendNotifForm">
            <div class="form-group">
                <label>Recipient</label>
                <select name="user_id" id="notifRecipient">
                    <option value="">All Registered Customers (Broadcast)</option>
                </select>
            </div>
            <div class="form-group">
                <label>Notification Type</label>
                <select name="type">
                    <option value="general">General</option>
                    <option value="reminder">Reminder</option>
                    <option value="health_tip">Health Tip</option>
                    <option value="appointment">Appointment</option>
                </select>
            </div>
            <div class="form-group">
                <label>Title</label>
                <input type="text" name="title" placeholder="e.g., Weekly Glucose Check-in" required>
            </div>
            <div class="form-group">
                <label>Message</label>
                <textarea name="message" rows="3" placeholder="Write the notification message..." required></textarea>
            </div>
            <button type="submit" class="btn btn-primary">Send Notification</button>
        </form>
    </div>

    <div class="card anim-fade-up anim-delay-1">
        <div class="card-header"><h3 class="card-title">Recent Notifications</h3></div>
        <div class="table-wrap">
            <table>
                <thead><tr><th>Customer</th><th>Title &amp; Message</th><th>Status</th><th>Action</th></tr></thead>
                <tbody id="notifBody"><tr><td colspan="4">Loading...</td></tr></tbody>
            </table>
        </div>
    </div>
</div>

<script>
async function loadNotifications() {
    try {
        const [items, custs] = await Promise.all([
            AdminUI.api('notifications.php'),
            AdminUI.api('customers.php?per_page=50'),
        ]);
        const sel = document.getElementById('notifRecipient');
        sel.innerHTML = `<option value="">All Registered Customers (Broadcast)</option>` +
            custs.items.map(c => `<option value="${c.id}">${AdminUI.esc(c.name)} (${AdminUI.esc(c.phone)})</option>`).join('');

        document.getElementById('notifBody').innerHTML = items.length ? items.map(n => `
            <tr>
                <td><strong>${AdminUI.esc(n.customer_name || 'User #' + n.user_id)}</strong><br><small style="color:#64748B;">${AdminUI.esc(n.customer_phone || '')}</small></td>
                <td><strong>${AdminUI.esc(n.title)}</strong><br><small>${AdminUI.esc(n.message)}</small></td>
                <td>${AdminUI.statusBadge(Number(n.is_read) === 1 ? 'Read' : 'Unread')}</td>
                <td><button class="btn btn-sm btn-danger" onclick="deleteNotif(${n.id})">Delete</button></td>
            </tr>
        `).join('') : '<tr><td colspan="4">No notifications found.</td></tr>';
    } catch (err) { AdminUI.toast(err.message, true); }
}

document.getElementById('sendNotifForm').addEventListener('submit', async (e) => {
    e.preventDefault();
    const payload = Object.fromEntries(new FormData(e.target).entries());
    try {
        await AdminUI.api('notifications.php', { method: 'POST', body: JSON.stringify(payload) });
        AdminUI.toast('Notification sent.');
        e.target.reset();
        loadNotifications();
    } catch (err) { AdminUI.toast(err.message, true); }
});

function deleteNotif(id) {
    AdminUI.confirmAction('Delete Notification', 'Remove this notification?', async () => {
        await AdminUI.api('notifications.php', { method: 'DELETE', body: JSON.stringify({ id }) });
        AdminUI.toast('Notification deleted.');
        loadNotifications();
    }, true);
}

document.addEventListener('DOMContentLoaded', loadNotifications);
</script>

<?php require __DIR__ . '/../components/layout_end.php'; ?>
