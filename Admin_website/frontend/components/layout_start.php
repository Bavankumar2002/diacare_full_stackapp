<?php
require_once __DIR__ . '/../../backend/middleware/auth_middleware.php';

$currentAdmin = require_admin_page();
$csrfToken    = admin_csrf_token();
$pageTitle    = $pageTitle ?? 'Dashboard';
$activePage   = $activePage ?? 'overview';

$navItems = [
    'MAIN' => [
        ['id' => 'overview',      'label' => 'Dashboard',     'href' => 'dashboard.php',               'icon' => '📊'],
        ['id' => 'analytics',     'label' => 'Analytics',     'href' => 'pages/analytics.php',         'icon' => '📈'],
    ],
    'OPERATIONS' => [
        ['id' => 'customers',     'label' => 'Customers',     'href' => 'pages/customers.php',         'icon' => '👥'],
        ['id' => 'doctors',       'label' => 'Doctors',       'href' => 'pages/doctors.php',           'icon' => '🩺'],
        ['id' => 'appointments',  'label' => 'Appointments',  'href' => 'pages/appointments.php',      'icon' => '📅'],
        ['id' => 'hospitals',     'label' => 'Hospitals',     'href' => 'pages/hospitals.php',         'icon' => '🏥'],
        ['id' => 'notifications', 'label' => 'Notifications', 'href' => 'pages/notifications.php',     'icon' => '🔔'],
    ],
    'ACCOUNT' => [
        ['id' => 'profile',       'label' => 'Admin Profile', 'href' => 'pages/profile.php',           'icon' => '🔐'],
    ],
];
$frontBase = ADMIN_BASE_PATH . '/frontend';
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <meta name="csrf-token" content="<?= admin_escape($csrfToken) ?>">
    <title><?= admin_escape($pageTitle) ?> — <?= admin_escape(ADMIN_APP_NAME) ?></title>
    <script>
        try { if (localStorage.getItem('diacare_admin_dark') === '1') document.documentElement.classList.add('dark'); } catch (_) {}
        window.ADMIN_BASE_PATH = <?= json_encode(ADMIN_BASE_PATH) ?>;
    </script>
    <link rel="stylesheet" href="<?= admin_escape($frontBase) ?>/assets/css/admin.css">
</head>
<body>
<div class="app-shell">
    <div id="sidebarOverlay" class="sidebar-overlay" onclick="AdminUI.toggleSidebar()"></div>

    <aside id="adminSidebar" class="sidebar">
        <div class="sidebar-header">
            <div class="sidebar-logo">DC</div>
            <div>
                <div class="sidebar-title">DiaCare<span>.</span></div>
                <div class="sidebar-sub">Admin Portal</div>
            </div>
        </div>

        <nav class="sidebar-nav">
            <?php foreach ($navItems as $section => $links): ?>
                <div class="nav-section"><?= admin_escape($section) ?></div>
                <?php foreach ($links as $item): ?>
                    <a class="nav-link <?= $activePage === $item['id'] ? 'active' : '' ?>"
                       href="<?= admin_escape($frontBase . '/' . $item['href']) ?>">
                        <span><?= $item['icon'] ?></span>
                        <span><?= admin_escape($item['label']) ?></span>
                    </a>
                <?php endforeach; ?>
            <?php endforeach; ?>
        </nav>

        <div class="sidebar-footer">
            <div style="min-width:0;">
                <div style="font-weight:700;font-size:13px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">
                    <?= admin_escape($currentAdmin['full_name']) ?>
                </div>
                <div style="font-size:11px;color:#94A3B8;text-transform:uppercase;">
                    <?= admin_escape($currentAdmin['role']) ?>
                </div>
            </div>
            <a href="<?= admin_escape(ADMIN_BASE_PATH) ?>/backend/auth/logout.php"
               class="btn btn-sm btn-danger" title="Sign Out">Logout</a>
        </div>
    </aside>

    <div class="main-area">
        <header class="topbar">
            <div class="topbar-left">
                <button class="menu-toggle" type="button" onclick="AdminUI.toggleSidebar()">☰</button>
                <div class="topbar-title"><?= admin_escape($pageTitle) ?></div>
            </div>
            <div class="topbar-right">
                <span class="live-pill"><span class="live-dot"></span>diacare_db Connected</span>
                <button type="button" id="themeToggleBtn" class="icon-btn" title="Toggle Dark/Light Theme" onclick="AdminUI.toggleTheme()">🌙</button>
                <div class="admin-pill">
                    <div class="admin-avatar">
                        <?= admin_escape(strtoupper(substr($currentAdmin['full_name'], 0, 1))) ?>
                    </div>
                    <span style="font-weight:600;font-size:13px;"><?= admin_escape($currentAdmin['username']) ?></span>
                </div>
            </div>
        </header>
        <script>
            (function () {
                var btn = document.getElementById('themeToggleBtn');
                if (btn && document.documentElement.classList.contains('dark')) btn.textContent = '☀️';
            })();
        </script>
        <main class="content-wrap">
