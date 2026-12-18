<?php
require_once __DIR__ . '/../middleware/auth_middleware.php';
require_once __DIR__ . '/../models/FoodItemModel.php';
require_once __DIR__ . '/../models/AdminModel.php';

$admin  = require_admin_api(true);
$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

try {
    $pdo = AdminDatabase::getConnection();

    if ($method === 'GET') {
        $id = isset($_GET['id']) ? (int)$_GET['id'] : 0;
        if ($id > 0) {
            $item = FoodItemModel::getFoodItem($pdo, $id);
            if (!$item) {
                ResponseHelper::error('Food item not found.', 404);
            }
            ResponseHelper::success('Food item loaded.', $item);
        }

        $search   = admin_sanitize((string)($_GET['q'] ?? ''));
        $category = admin_sanitize((string)($_GET['category'] ?? 'all'));
        $type     = admin_sanitize((string)($_GET['type'] ?? 'all'));
        $page     = max(1, (int)($_GET['page'] ?? 1));
        $perPage  = min(50, max(5, (int)($_GET['per_page'] ?? 15)));

        ResponseHelper::success(
            'Food items loaded.',
            FoodItemModel::listFoodItems($pdo, $search, $category, $type, $page, $perPage)
        );
    }

    $body = ResponseHelper::getJsonBody();
    $effectiveMethod = $method;
    if ($method === 'POST' && strtoupper((string)($body['_method'] ?? '')) === 'PUT') {
        $effectiveMethod = 'PUT';
    }

    if (in_array($effectiveMethod, ['POST', 'PUT'], true)
        && isset($_FILES['image_file'])
        && (int)($_FILES['image_file']['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_NO_FILE
    ) {
        $body['image_url'] = FoodItemModel::saveUploadedImage($_FILES['image_file']);
    }

    if ($effectiveMethod === 'POST') {
        $created = FoodItemModel::createFoodItem($pdo, $body, (int)$admin['id']);
        ResponseHelper::success('Food item added successfully.', $created, 201);
    }

    if ($effectiveMethod === 'PUT') {
        $id = (int)($body['id'] ?? $_GET['id'] ?? 0);
        if ($id <= 0) {
            ResponseHelper::error('Food item ID is required.', 422);
        }
        $updated = FoodItemModel::updateFoodItem($pdo, $id, $body, (int)$admin['id']);
        ResponseHelper::success('Food item updated successfully.', $updated);
    }

    if ($method === 'DELETE') {
        $id = (int)($body['id'] ?? $_GET['id'] ?? 0);
        if ($id <= 0) {
            ResponseHelper::error('Food item ID is required.', 422);
        }
        FoodItemModel::deleteFoodItem($pdo, $id, (int)$admin['id']);
        ResponseHelper::success('Food item deleted successfully.');
    }

    ResponseHelper::error('Method not allowed.', 405);
} catch (InvalidArgumentException $e) {
    ResponseHelper::error($e->getMessage(), 422);
} catch (Throwable $e) {
    ResponseHelper::error('Food item operation failed: ' . $e->getMessage(), 500);
}
