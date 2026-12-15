<?php
require_once __DIR__ . '/../middleware/auth_middleware.php';
require_once __DIR__ . '/../models/AppointmentModel.php';
require_once __DIR__ . '/../models/AdminModel.php';

$admin = require_admin_api(true);
$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

try {
    $pdo = AdminDatabase::getConnection();

    if ($method === 'GET') {
        $search  = admin_sanitize((string)($_GET['q'] ?? ''));
        $status  = admin_sanitize((string)($_GET['status'] ?? 'all'));
        $date    = admin_sanitize((string)($_GET['date'] ?? ''));
        $page    = max(1, (int)($_GET['page'] ?? 1));
        $perPage = min(50, max(5, (int)($_GET['per_page'] ?? 12)));
        ResponseHelper::success(
            'Appointments loaded.',
            AppointmentModel::listAppointments($pdo, $search, $status, $date, $page, $perPage)
        );
    }

    $body = ResponseHelper::getJsonBody();
    $action = admin_sanitize((string)($body['action'] ?? ''));

    if ($method === 'POST') {
        if ($action === 'update_status') {
            $id = (int)($body['id'] ?? 0);
            $status = admin_sanitize((string)($body['status'] ?? ''));
            $pay = isset($body['payment_status']) ? admin_sanitize((string)$body['payment_status']) : null;
            if ($id <= 0) ResponseHelper::error('Appointment ID is required.', 422);
            AppointmentModel::updateStatus($pdo, $id, $status, $pay, (int)$admin['id']);
            ResponseHelper::success('Appointment updated.');
        }

        $newId = AppointmentModel::createAppointment($pdo, $body, (int)$admin['id']);
        ResponseHelper::success('Appointment created successfully.', ['id' => $newId], 201);
    }

    if ($method === 'PUT') {
        $id = (int)($body['id'] ?? $_GET['id'] ?? 0);
        $status = admin_sanitize((string)($body['status'] ?? ''));
        $pay = isset($body['payment_status']) ? admin_sanitize((string)$body['payment_status']) : null;
        if ($id <= 0) ResponseHelper::error('Appointment ID is required.', 422);
        AppointmentModel::updateStatus($pdo, $id, $status, $pay, (int)$admin['id']);
        ResponseHelper::success('Appointment updated.');
    }

    if ($method === 'DELETE') {
        $id = (int)($body['id'] ?? $_GET['id'] ?? 0);
        if ($id <= 0) ResponseHelper::error('Appointment ID is required.', 422);
        AppointmentModel::deleteAppointment($pdo, $id, (int)$admin['id']);
        ResponseHelper::success('Appointment deleted.');
    }

    ResponseHelper::error('Method not allowed.', 405);
} catch (InvalidArgumentException $e) {
    ResponseHelper::error($e->getMessage(), 422);
} catch (Throwable $e) {
    ResponseHelper::error('Appointment operation failed: ' . $e->getMessage(), 500);
}
