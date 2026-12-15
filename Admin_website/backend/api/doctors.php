<?php
require_once __DIR__ . '/../middleware/auth_middleware.php';
require_once __DIR__ . '/../models/DoctorModel.php';
require_once __DIR__ . '/../models/AdminModel.php';

$admin = require_admin_api(true);
$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

try {
    $pdo = AdminDatabase::getConnection();

    if ($method === 'GET') {
        $id = isset($_GET['id']) ? (int)$_GET['id'] : 0;
        if ($id > 0) {
            $detail = DoctorModel::getDoctorDetail($pdo, $id);
            if (!$detail) ResponseHelper::error('Doctor not found.', 404);
            ResponseHelper::success('Doctor detail loaded.', $detail);
        }
        $search   = admin_sanitize((string)($_GET['q'] ?? ''));
        $approval = admin_sanitize((string)($_GET['approval'] ?? 'all'));
        $active   = admin_sanitize((string)($_GET['active'] ?? 'all'));
        $page     = max(1, (int)($_GET['page'] ?? 1));
        $perPage  = min(50, max(5, (int)($_GET['per_page'] ?? 12)));
        ResponseHelper::success('Doctors loaded.', DoctorModel::listDoctors($pdo, $search, $approval, $active, $page, $perPage));
    }

    $body = ResponseHelper::getJsonBody();
    $action = admin_sanitize((string)($body['action'] ?? ''));

    if ($method === 'POST' || $method === 'PUT') {
        $id = (int)($body['id'] ?? $_GET['id'] ?? 0);
        if ($id <= 0) ResponseHelper::error('Doctor ID is required.', 422);

        if ($action === 'approve' || $action === 'reject' || $action === 'pending') {
            $status = $action === 'approve' ? 'approved' : ($action === 'reject' ? 'rejected' : 'pending');
            $reason = isset($body['reason']) ? (string)$body['reason'] : null;
            DoctorModel::setApprovalStatus($pdo, $id, $status, $reason, (int)$admin['id']);
            ResponseHelper::success("Doctor status updated to $status.");
        }

        if ($action === 'toggle_status') {
            $isActive = !empty($body['is_active']);
            DoctorModel::setActiveStatus($pdo, $id, $isActive, (int)$admin['id']);
            ResponseHelper::success($isActive ? 'Doctor activated.' : 'Doctor deactivated.');
        }

        $updated = DoctorModel::updateDoctor($pdo, $id, $body, (int)$admin['id']);
        ResponseHelper::success('Doctor updated successfully.', $updated);
    }

    ResponseHelper::error('Method not allowed.', 405);
} catch (InvalidArgumentException $e) {
    ResponseHelper::error($e->getMessage(), 422);
} catch (Throwable $e) {
    ResponseHelper::error('Doctor operation failed: ' . $e->getMessage(), 500);
}
