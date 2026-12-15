<?php
// =============================================================================
// DiaCare Admin Auth - Logout Endpoint
// =============================================================================

require_once __DIR__ . '/../middleware/auth_middleware.php';
require_once __DIR__ . '/../models/AdminModel.php';

admin_start_session();
$admin = $_SESSION['admin_user'] ?? null;

if ($admin) {
    try {
        $pdo = AdminDatabase::getConnection();
        AdminModel::logAction($pdo, (int)$admin['id'], 'admin_logout', 'admin', (int)$admin['id'], 'Admin signed out');
    } catch (Throwable) {
        // Ignore logging errors on logout
    }
}

$_SESSION = [];
if (ini_get('session.use_cookies')) {
    $params = session_get_cookie_params();
    setcookie(session_name(), '', time() - 42000, $params['path'], $params['domain'], $params['secure'], $params['httponly']);
}
session_destroy();

$acceptsJson = str_contains($_SERVER['HTTP_ACCEPT'] ?? '', 'application/json')
    || ($_SERVER['REQUEST_METHOD'] ?? '') === 'POST';

if ($acceptsJson) {
    ResponseHelper::success('Logged out successfully.');
}

header('Location: ' . ADMIN_BASE_PATH . '/frontend/login.php');
exit;
