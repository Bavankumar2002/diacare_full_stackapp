<?php
require_once __DIR__ . '/../middleware/auth_middleware.php';
require_once __DIR__ . '/../models/SystemModel.php';

$admin = require_admin_api(false);
if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'GET') {
    ResponseHelper::error('Method not allowed.', 405);
}

try {
    $pdo = AdminDatabase::getConnection();
    ResponseHelper::success('Analytics loaded.', SystemModel::getAnalytics($pdo));
} catch (Throwable $e) {
    ResponseHelper::error('Failed to load analytics: ' . $e->getMessage(), 500);
}
