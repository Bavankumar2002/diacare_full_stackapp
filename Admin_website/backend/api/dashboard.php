<?php
require_once __DIR__ . '/../middleware/auth_middleware.php';
require_once __DIR__ . '/../models/DashboardModel.php';
require_once __DIR__ . '/../models/AdminModel.php';

$admin = require_admin_api(false);
if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'GET') {
    ResponseHelper::error('Method not allowed.', 405);
}

try {
    $pdo = AdminDatabase::getConnection();
    $summary = DashboardModel::getSummary($pdo);
    $summary['audit_logs'] = AdminModel::getRecentAuditLogs($pdo, 8);
    ResponseHelper::success('Dashboard loaded.', $summary);
} catch (Throwable $e) {
    ResponseHelper::error('Failed to load dashboard: ' . $e->getMessage(), 500);
}
