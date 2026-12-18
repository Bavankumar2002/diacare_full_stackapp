<?php
require_once __DIR__ . '/../middleware/auth_middleware.php';
require_once __DIR__ . '/../models/AppSettingsModel.php';
require_once __DIR__ . '/../models/AdminModel.php';

$admin  = require_admin_api(true);
$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

try {
    $pdo = AdminDatabase::getConnection();

    if ($method === 'GET') {
        ResponseHelper::success('App banner settings loaded.', AppSettingsModel::getAllBanners($pdo));
    }

    if ($method === 'POST' || $method === 'PUT') {
        $body    = ResponseHelper::getJsonBody();
        $file    = $_FILES['image_file'] ?? null;
        $section = (string)($body['section'] ?? 'login_banner');

        if ($section === 'dashboard_ad') {
            $updated = AppSettingsModel::updateDashboardAd($pdo, $body, $_FILES, (int)$admin['id']);
            ResponseHelper::success('Dashboard ad banner updated successfully.', $updated);
        }

        $updated = AppSettingsModel::updateLoginBanner($pdo, $body, $file, (int)$admin['id']);
        ResponseHelper::success('Login banner updated successfully.', $updated);
    }

    ResponseHelper::error('Method not allowed.', 405);
} catch (InvalidArgumentException $e) {
    ResponseHelper::error($e->getMessage(), 422);
} catch (Throwable $e) {
    ResponseHelper::error('App settings operation failed: ' . $e->getMessage(), 500);
}
