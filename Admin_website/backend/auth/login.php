<?php
// =============================================================================
// DiaCare Admin Auth - Login Endpoint (POST)
// =============================================================================

require_once __DIR__ . '/../middleware/auth_middleware.php';
require_once __DIR__ . '/../models/AdminModel.php';

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    ResponseHelper::error('Method not allowed. Use POST.', 405);
}

$body = ResponseHelper::getJsonBody();
$csrf = $body['csrf_token'] ?? ($_SERVER['HTTP_X_CSRF_TOKEN'] ?? null);
if (!admin_verify_csrf(is_string($csrf) ? $csrf : null)) {
    ResponseHelper::error('Invalid CSRF token. Please reload the login page.', 403);
}

$identifier = admin_sanitize((string)($body['identifier'] ?? $body['username'] ?? $body['email'] ?? ''));
$password   = (string)($body['password'] ?? '');

if ($identifier === '' || $password === '') {
    ResponseHelper::error('Username/email and password are required.', 422);
}

try {
    $pdo = AdminDatabase::getConnection();
    $stmt = $pdo->prepare(
        "SELECT id, username, email, full_name, password_hash, role, is_active, last_login_at
         FROM admins
         WHERE (username = :id1 OR email = :id2)
         LIMIT 1"
    );
    $stmt->execute([':id1' => $identifier, ':id2' => $identifier]);
    $admin = $stmt->fetch();

    if (!$admin || !password_verify($password, $admin['password_hash'])) {
        ResponseHelper::error('Invalid administrator credentials.', 401);
    }

    if ((int)$admin['is_active'] !== 1) {
        ResponseHelper::error('This administrator account is deactivated.', 403);
    }

    admin_start_session();
    session_regenerate_id(true);

    $sessionUser = [
        'id'        => (int)$admin['id'],
        'username'  => $admin['username'],
        'email'     => $admin['email'],
        'full_name' => $admin['full_name'],
        'role'      => $admin['role'],
    ];
    $_SESSION['admin_user'] = $sessionUser;

    $pdo->prepare("UPDATE admins SET last_login_at = NOW() WHERE id = ?")->execute([$admin['id']]);
    AdminModel::logAction($pdo, (int)$admin['id'], 'admin_login', 'admin', (int)$admin['id'], 'Admin signed in');

    ResponseHelper::success('Login successful.', [
        'admin'      => $sessionUser,
        'csrf_token' => admin_csrf_token(),
    ]);
} catch (Throwable $e) {
    ResponseHelper::error('Login failed: ' . $e->getMessage(), 500);
}
