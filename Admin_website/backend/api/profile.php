<?php
require_once __DIR__ . '/../middleware/auth_middleware.php';
require_once __DIR__ . '/../models/AdminModel.php';

$admin = require_admin_api(true);
$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

try {
    $pdo = AdminDatabase::getConnection();

    if ($method === 'GET') {
        $profile = AdminModel::getById($pdo, (int)$admin['id']);
        ResponseHelper::success('Admin profile loaded.', ['profile' => $profile]);
    }

    $body = ResponseHelper::getJsonBody();
    $action = admin_sanitize((string)($body['action'] ?? 'update_profile'));

    if ($method === 'POST' || $method === 'PUT') {
        if ($action === 'change_password') {
            $current = (string)($body['current_password'] ?? '');
            $newPass = (string)($body['new_password'] ?? '');
            $confirm = (string)($body['confirm_password'] ?? '');
            if ($current === '' || strlen($newPass) < 8) {
                ResponseHelper::error('New password must be at least 8 characters.', 422);
            }
            if ($newPass !== $confirm) {
                ResponseHelper::error('New password and confirmation do not match.', 422);
            }
            AdminModel::changePassword($pdo, (int)$admin['id'], $current, $newPass);
            ResponseHelper::success('Password updated successfully.');
        }

        $fullName = admin_sanitize((string)($body['full_name'] ?? ''));
        $email    = admin_sanitize((string)($body['email'] ?? ''));
        $username = admin_sanitize((string)($body['username'] ?? ''));
        if ($fullName === '' || !filter_var($email, FILTER_VALIDATE_EMAIL) || $username === '') {
            ResponseHelper::error('Valid full name, email, and username are required.', 422);
        }

        $updated = AdminModel::updateProfile($pdo, (int)$admin['id'], $fullName, $email, $username);
        $_SESSION['admin_user']['full_name'] = $updated['full_name'];
        $_SESSION['admin_user']['email']     = $updated['email'];
        $_SESSION['admin_user']['username']  = $updated['username'];

        ResponseHelper::success('Profile updated successfully.', ['profile' => $updated]);
    }

    ResponseHelper::error('Method not allowed.', 405);
} catch (InvalidArgumentException $e) {
    ResponseHelper::error($e->getMessage(), 422);
} catch (Throwable $e) {
    ResponseHelper::error('Profile update failed: ' . $e->getMessage(), 500);
}
