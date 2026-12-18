<?php
require_once __DIR__ . '/../../backend/middleware/auth_middleware.php';

$currentAdmin = require_admin_page();
$csrfToken    = admin_csrf_token();
$pageTitle    = $pageTitle ?? 'Dashboard';
$activePage   = $activePage ?? 'overview';

$navIcons = [
    'overview'      => '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="7" height="9" rx="1.5"/><rect x="14" y="3" width="7" height="5" rx="1.5"/><rect x="14" y="12" width="7" height="9" rx="1.5"/><rect x="3" y="16" width="7" height="5" rx="1.5"/></svg>',
    'analytics'     => '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 3v18h18"/><path d="m19 9-5 5-4-4-3 3"/></svg>',
    'customers'     => '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M22 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg>',
    'doctors'       => '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4.8 2.3A.3.3 0 1 0 5 2H4a2 2 0 0 0-2 2v5a6 6 0 0 0 6 6v0a6 6 0 0 0 6-6V4a2 2 0 0 0-2-2h-1a.2.2 0 1 0 .3.3"/><path d="M8 15v1a6 6 0 0 0 6 6v0a6 6 0 0 0 6-6v-4"/><circle cx="20" cy="10" r="2"/></svg>',
    'appointments'  => '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/><path d="M8 14h.01"/><path d="M12 14h.01"/><path d="M16 14h.01"/><path d="M8 18h.01"/><path d="M12 18h.01"/></svg>',
    'hospitals'     => '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 6v4"/><path d="M14 14h-4"/><path d="M14 18h-4"/><path d="M14 8h-4"/><path d="M18 12h2a2 2 0 0 1 2 2v6a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2v-9a2 2 0 0 1 2-2h2"/><path d="M18 22V4a2 2 0 0 0-2-2H8a2 2 0 0 0-2 2v18"/></svg>',
    'food_items'    => '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 2v7c0 1.1.9 2 2 2h4a2 2 0 0 0 2-2V2"/><path d="M7 2v20"/><path d="M21 15V2v0a5 5 0 0 0-5 5v6c0 1.1.9 2 2 2h3Zm0 0v7"/></svg>',
    'app_settings'  => '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2"/><circle cx="9" cy="9" r="2"/><path d="m21 15-3.086-3.086a2 2 0 0 0-2.828 0L6 21"/></svg>',
    'notifications' => '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 8a6 6 0 0 1 12 0c0 7 3 9 3 9H3s3-2 3-9"/><path d="M10.3 21a1.94 1.94 0 0 0 3.4 0"/></svg>',
    'profile'       => '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/><path d="m9 12 2 2 4-4"/></svg>',
];

$navItems = [
    'MAIN' => [
        ['id' => 'overview',      'label' => 'Dashboard',     'href' => 'dashboard.php'],
        ['id' => 'analytics',     'label' => 'Analytics',     'href' => 'pages/analytics.php'],
    ],
    'OPERATIONS' => [
        ['id' => 'customers',     'label' => 'Customers',     'href' => 'pages/customers.php'],
        ['id' => 'doctors',       'label' => 'Doctors',       'href' => 'pages/doctors.php'],
        ['id' => 'appointments',  'label' => 'Appointments',  'href' => 'pages/appointments.php'],
        ['id' => 'hospitals',     'label' => 'Hospitals',     'href' => 'pages/hospitals.php'],
        ['id' => 'food_items',    'label' => 'Food Items',    'href' => 'pages/food_items.php'],
        ['id' => 'app_settings',  'label' => 'Banners & Ads', 'href' => 'pages/app_settings.php'],
        ['id' => 'notifications', 'label' => 'Notifications', 'href' => 'pages/notifications.php'],
    ],
    'ACCOUNT' => [
        ['id' => 'profile',       'label' => 'Admin Profile', 'href' => 'pages/profile.php'],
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
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
    <script>
        try { if (localStorage.getItem('diacare_admin_dark') === '1') document.documentElement.classList.add('dark'); } catch (_) {}
        window.ADMIN_BASE_PATH = <?= json_encode(ADMIN_BASE_PATH) ?>;
    </script>
    <link rel="stylesheet" href="<?= admin_escape($frontBase) ?>/assets/css/admin.css?v=<?= @filemtime(__DIR__ . '/../assets/css/admin.css') ?: time() ?>">
</head>
<body>
<div class="app-shell">
    <div class="ambient-bg" aria-hidden="true">
        <div class="ambient-orb one"></div>
        <div class="ambient-orb two"></div>
    </div>
    <div id="sidebarOverlay" class="sidebar-overlay" onclick="AdminUI.toggleSidebar()"></div>

    <aside id="adminSidebar" class="sidebar">
        <div class="sidebar-header">
            <div class="sidebar-logo">
                <span>DC</span>
                <span class="logo-ring"></span>
            </div>
            <div>
                <div class="sidebar-title">DiaCare<span>.</span></div>
                <div class="sidebar-sub">Clinical Admin</div>
            </div>
        </div>

        <nav class="sidebar-nav">
            <?php foreach ($navItems as $section => $links): ?>
                <div class="nav-section"><?= admin_escape($section) ?></div>
                <?php foreach ($links as $item): ?>
                    <a class="nav-link <?= $activePage === $item['id'] ? 'active' : '' ?>"
                       href="<?= admin_escape($frontBase . '/' . $item['href']) ?>">
                        <span class="nav-icon"><?= $navIcons[$item['id']] ?? '' ?></span>
                        <span class="nav-label"><?= admin_escape($item['label']) ?></span>
                        <?php if ($activePage === $item['id']): ?>
                            <span class="nav-active-dot"></span>
                        <?php endif; ?>
                    </a>
                <?php endforeach; ?>
            <?php endforeach; ?>
        </nav>

        <div class="sidebar-footer">
            <div class="sidebar-user">
                <div class="sidebar-user-avatar">
                    <?= admin_escape(strtoupper(substr($currentAdmin['full_name'], 0, 1))) ?>
                </div>
                <div style="min-width:0;">
                    <div class="sidebar-user-name">
                        <?= admin_escape($currentAdmin['full_name']) ?>
                    </div>
                    <div class="sidebar-user-role">
                        <?= admin_escape($currentAdmin['role']) ?>
                    </div>
                </div>
            </div>
            <a href="<?= admin_escape(ADMIN_BASE_PATH) ?>/backend/auth/logout.php"
               class="btn-logout" title="Sign Out">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><polyline points="16 17 21 12 16 7"/><line x1="21" y1="12" x2="9" y2="12"/></svg>
            </a>
        </div>
    </aside>

    <div class="main-area">
        <header class="topbar">
            <div class="topbar-left">
                <button class="menu-toggle" type="button" onclick="AdminUI.toggleSidebar()" aria-label="Toggle Menu">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="3" y1="12" x2="21" y2="12"/><line x1="3" y1="6" x2="21" y2="6"/><line x1="3" y1="18" x2="21" y2="18"/></svg>
                </button>
                <div>
                    <div class="topbar-title"><?= admin_escape($pageTitle) ?></div>
                    <div class="topbar-sub">DiaCare Clinical Operations Suite</div>
                </div>
            </div>
            <div class="topbar-right">
                <span class="live-pill">
                    <span class="live-dot"></span>
                    <span>diacare_db Connected</span>
                </span>
                <button type="button" id="themeToggleBtn" class="icon-btn" title="Toggle Dark/Light Theme" onclick="AdminUI.toggleTheme()" aria-label="Toggle Theme"></button>
                <div class="admin-pill">
                    <div class="admin-avatar">
                        <?= admin_escape(strtoupper(substr($currentAdmin['full_name'], 0, 1))) ?>
                    </div>
                    <span class="admin-pill-name"><?= admin_escape($currentAdmin['username']) ?></span>
                </div>
            </div>
        </header>
        <main class="content-wrap">
