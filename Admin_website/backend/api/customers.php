<?php
require_once __DIR__ . '/../middleware/auth_middleware.php';
require_once __DIR__ . '/../models/CustomerModel.php';
require_once __DIR__ . '/../models/AdminModel.php';

$admin = require_admin_api(true);
$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

try {
    $pdo = AdminDatabase::getConnection();

    if ($method === 'GET') {
        $id = isset($_GET['id']) ? (int)$_GET['id'] : 0;
        if ($id > 0) {
            $detail = CustomerModel::getCustomerDetail($pdo, $id);
            if (!$detail) ResponseHelper::error('Customer not found.', 404);
            ResponseHelper::success('Customer detail loaded.', $detail);
        }
        $search  = admin_sanitize((string)($_GET['q'] ?? ''));
        $status  = admin_sanitize((string)($_GET['status'] ?? 'all'));
        $page    = max(1, (int)($_GET['page'] ?? 1));
        $perPage = min(50, max(5, (int)($_GET['per_page'] ?? 12)));
        ResponseHelper::success('Customers loaded.', CustomerModel::listCustomers($pdo, $search, $status, $page, $perPage));
    }

    $body = ResponseHelper::getJsonBody();
    $action = admin_sanitize((string)($body['action'] ?? ''));

    if ($method === 'POST' || $method === 'PUT') {
        $id = (int)($body['id'] ?? $_GET['id'] ?? 0);
        if ($id <= 0) ResponseHelper::error('Customer ID is required.', 422);

        if ($action === 'toggle_status') {
            $isActive = !empty($body['is_active']);
            CustomerModel::setCustomerStatus($pdo, $id, $isActive, (int)$admin['id']);
            ResponseHelper::success($isActive ? 'Customer activated.' : 'Customer deactivated.');
        }

        $updated = CustomerModel::updateCustomer($pdo, $id, $body, (int)$admin['id']);
        ResponseHelper::success('Customer updated successfully.', $updated);
    }

    if ($method === 'DELETE') {
        require_admin_role($admin, ['super_admin', 'admin']);
        $id = (int)($body['id'] ?? $_GET['id'] ?? 0);
        if ($id <= 0) ResponseHelper::error('Customer ID is required.', 422);
        CustomerModel::deleteCustomer($pdo, $id, (int)$admin['id']);
        ResponseHelper::success('Customer deleted successfully.');
    }

    ResponseHelper::error('Method not allowed.', 405);
} catch (InvalidArgumentException $e) {
    ResponseHelper::error($e->getMessage(), 422);
} catch (Throwable $e) {
    ResponseHelper::error('Customer operation failed: ' . $e->getMessage(), 500);
}
