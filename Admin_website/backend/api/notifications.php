<?php
require_once __DIR__ . '/../middleware/auth_middleware.php';
require_once __DIR__ . '/../models/SystemModel.php';
require_once __DIR__ . '/../models/AdminModel.php';

$admin = require_admin_api(true);
$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

try {
    $pdo = AdminDatabase::getConnection();

    if ($method === 'GET') {
        ResponseHelper::success('Notifications loaded.', SystemModel::listNotifications($pdo, 50));
    }

    $body = ResponseHelper::getJsonBody();
    if ($method === 'POST') {
        $userId  = !empty($body['user_id']) ? (int)$body['user_id'] : null;
        $title   = admin_sanitize((string)($body['title'] ?? ''));
        $message = admin_sanitize((string)($body['message'] ?? ''));
        $type    = admin_sanitize((string)($body['type'] ?? 'general'));
        $sent    = SystemModel::sendNotification($pdo, $userId, $title, $message, $type, (int)$admin['id']);
        ResponseHelper::success("Notification sent to $sent customer(s).", ['sent_count' => $sent], 201);
    }

    if ($method === 'DELETE') {
        $id = (int)($body['id'] ?? $_GET['id'] ?? 0);
        if ($id <= 0) ResponseHelper::error('Notification ID is required.', 422);
        SystemModel::deleteNotification($pdo, $id, (int)$admin['id']);
        ResponseHelper::success('Notification deleted.');
    }

    ResponseHelper::error('Method not allowed.', 405);
} catch (InvalidArgumentException $e) {
    ResponseHelper::error($e->getMessage(), 422);
} catch (Throwable $e) {
    ResponseHelper::error('Notification operation failed: ' . $e->getMessage(), 500);
}
