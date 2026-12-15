<?php
// =============================================================================
// DiaCare Admin Website - Session, Role & CSRF Protection Middleware
// =============================================================================

require_once __DIR__ . '/../config/app.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../controllers/ResponseHelper.php';

function admin_start_session(): void {
    if (session_status() === PHP_SESSION_NONE) {
        session_name('DIACARE_ADMIN_SESS');
        session_set_cookie_params([
            'lifetime' => 0,
            'path'     => '/',
            'httponly' => true,
            'samesite' => 'Lax',
        ]);
        session_start();
    }
}

function admin_csrf_token(): string {
    admin_start_session();
    if (empty($_SESSION['admin_csrf_token'])) {
        $_SESSION['admin_csrf_token'] = bin2hex(random_bytes(32));
    }
    return $_SESSION['admin_csrf_token'];
}

function admin_verify_csrf(?string $token): bool {
    admin_start_session();
    $sessionToken = $_SESSION['admin_csrf_token'] ?? '';
    return $token !== null && $sessionToken !== '' && hash_equals($sessionToken, $token);
}

function admin_current_user(): ?array {
    admin_start_session();
    return $_SESSION['admin_user'] ?? null;
}

function require_admin_page(): array {
    admin_start_session();
    $admin = $_SESSION['admin_user'] ?? null;
    if (!$admin) {
        header('Location: ' . ADMIN_BASE_PATH . '/frontend/login.php');
        exit;
    }
    return $admin;
}

function require_admin_api(bool $verifyCsrfForWrite = true): array {
    admin_start_session();
    $admin = $_SESSION['admin_user'] ?? null;
    if (!$admin) {
        ResponseHelper::error('Unauthorized. Please sign in as an administrator.', 401);
    }

    $method = $_SERVER['REQUEST_METHOD'] ?? 'GET';
    if ($verifyCsrfForWrite && in_array($method, ['POST', 'PUT', 'PATCH', 'DELETE'], true)) {
        $headerToken = $_SERVER['HTTP_X_CSRF_TOKEN'] ?? null;
        $body = ResponseHelper::getJsonBody();
        $token = $headerToken ?? ($body['csrf_token'] ?? ($_POST['csrf_token'] ?? null));
        if (!admin_verify_csrf(is_string($token) ? $token : null)) {
            ResponseHelper::error('Invalid or missing CSRF token. Please refresh the page.', 403);
        }
    }

    return $admin;
}

function require_admin_role(array $admin, array $allowedRoles): void {
    if (!in_array($admin['role'] ?? '', $allowedRoles, true)) {
        ResponseHelper::error('Forbidden. Insufficient administrator role permissions.', 403);
    }
}
