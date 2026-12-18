<?php
// =============================================================================
// DiaCare Admin - FoodItemModel (Food Database Catalog CRUD)
// =============================================================================

class FoodItemModel {
    private static ?bool $hasImageColumn = null;

    private static function supportsImageUrl(PDO $pdo): bool {
        if (self::$hasImageColumn === null) {
            $stmt = $pdo->query("SHOW COLUMNS FROM food_items LIKE 'image_url'");
            self::$hasImageColumn = (bool)$stmt->fetch();
        }
        return self::$hasImageColumn;
    }

    public static function listFoodItems(
        PDO $pdo,
        string $search = '',
        string $category = 'all',
        string $type = 'all',
        int $page = 1,
        int $perPage = 15
    ): array {
        $where = [];
        $params = [];

        if ($search !== '') {
            $where[] = "(name LIKE :q1 OR category LIKE :q2 OR serving_size LIKE :q3)";
            $like = '%' . $search . '%';
            $params[':q1'] = $like;
            $params[':q2'] = $like;
            $params[':q3'] = $like;
        }

        if ($category !== '' && $category !== 'all') {
            $where[] = "category = :category";
            $params[':category'] = $category;
        }

        if ($type === 'standard') {
            $where[] = "is_custom = 0";
        } elseif ($type === 'custom') {
            $where[] = "is_custom = 1";
        }

        $whereSql = $where ? ('WHERE ' . implode(' AND ', $where)) : '';

        $cStmt = $pdo->prepare("SELECT COUNT(*) FROM food_items $whereSql");
        $cStmt->execute($params);
        $total = (int)$cStmt->fetchColumn();

        $offset = max(0, ($page - 1) * $perPage);
        $imageCol = self::supportsImageUrl($pdo) ? ', image_url' : '';

        $sql = "SELECT id, name, category, serving_size, calories, carbs_g, protein_g, fat_g, is_custom, created_by$imageCol
                FROM food_items
                $whereSql
                ORDER BY id DESC
                LIMIT :limit OFFSET :offset";

        $stmt = $pdo->prepare($sql);
        foreach ($params as $k => $v) {
            $stmt->bindValue($k, $v);
        }
        $stmt->bindValue(':limit', $perPage, PDO::PARAM_INT);
        $stmt->bindValue(':offset', $offset, PDO::PARAM_INT);
        $stmt->execute();

        $categories = $pdo->query(
            "SELECT DISTINCT category FROM food_items WHERE category IS NOT NULL AND category != '' ORDER BY category ASC"
        )->fetchAll(PDO::FETCH_COLUMN);

        return [
            'items'       => $stmt->fetchAll(),
            'categories'  => $categories,
            'total'       => $total,
            'page'        => $page,
            'per_page'    => $perPage,
            'total_pages' => max(1, (int)ceil($total / $perPage)),
        ];
    }

    public static function getFoodItem(PDO $pdo, int $id): ?array {
        $imageCol = self::supportsImageUrl($pdo) ? ', image_url' : '';
        $stmt = $pdo->prepare(
            "SELECT id, name, category, serving_size, calories, carbs_g, protein_g, fat_g, is_custom, created_by$imageCol
             FROM food_items
             WHERE id = ?"
        );
        $stmt->execute([$id]);
        $item = $stmt->fetch();
        return $item ?: null;
    }

    private static function validatePayload(array $data): array {
        $name        = admin_sanitize((string)($data['name'] ?? ''));
        $category    = admin_sanitize((string)($data['category'] ?? ''));
        $servingSize = admin_sanitize((string)($data['serving_size'] ?? ''));

        if ($name === '' || $category === '' || $servingSize === '') {
            throw new InvalidArgumentException('Name, category, and serving size are required.');
        }
        if (mb_strlen($name) > 120) {
            throw new InvalidArgumentException('Food name must be 120 characters or fewer.');
        }
        if (mb_strlen($category) > 50) {
            throw new InvalidArgumentException('Category must be 50 characters or fewer.');
        }
        if (mb_strlen($servingSize) > 80) {
            throw new InvalidArgumentException('Serving size must be 80 characters or fewer.');
        }

        if (!isset($data['calories']) || $data['calories'] === '' || !is_numeric($data['calories'])) {
            throw new InvalidArgumentException('Calories must be a valid number.');
        }
        $calories = (int)round((float)$data['calories']);
        if ($calories < 0 || $calories > 10000) {
            throw new InvalidArgumentException('Calories must be between 0 and 10,000.');
        }

        $carbs   = self::parseMacro($data['carbs_g'] ?? null, 'Carbs');
        $protein = self::parseMacro($data['protein_g'] ?? null, 'Protein');
        $fat     = self::parseMacro($data['fat_g'] ?? null, 'Fat');

        $imageUrl = trim((string)($data['image_url'] ?? ''));
        if ($imageUrl !== '') {
            $isLocalUpload = str_starts_with($imageUrl, ADMIN_BASE_PATH . '/uploads/');
            if (!$isLocalUpload && !filter_var($imageUrl, FILTER_VALIDATE_URL)) {
                throw new InvalidArgumentException('Image URL must be a valid URL.');
            }
        }

        $isCustom = !empty($data['is_custom']) ? 1 : 0;

        return [
            'name'         => $name,
            'category'     => $category,
            'serving_size' => $servingSize,
            'calories'     => $calories,
            'carbs_g'      => $carbs,
            'protein_g'    => $protein,
            'fat_g'        => $fat,
            'image_url'    => $imageUrl !== '' ? $imageUrl : null,
            'is_custom'    => $isCustom,
        ];
    }

    private static function parseMacro(mixed $raw, string $label): float {
        if ($raw === null || $raw === '' || !is_numeric($raw)) {
            throw new InvalidArgumentException("$label (g) must be a valid number.");
        }
        $val = round((float)$raw, 1);
        if ($val < 0 || $val > 1000) {
            throw new InvalidArgumentException("$label (g) must be between 0 and 1,000.");
        }
        return $val;
    }

    public static function createFoodItem(PDO $pdo, array $data, int $adminId): array {
        $v = self::validatePayload($data);

        if (self::supportsImageUrl($pdo)) {
            $stmt = $pdo->prepare(
                "INSERT INTO food_items (name, category, serving_size, calories, carbs_g, protein_g, fat_g, is_custom, image_url)
                 VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)"
            );
            $stmt->execute([
                $v['name'],
                $v['category'],
                $v['serving_size'],
                $v['calories'],
                $v['carbs_g'],
                $v['protein_g'],
                $v['fat_g'],
                $v['is_custom'],
                $v['image_url'],
            ]);
        } else {
            $stmt = $pdo->prepare(
                "INSERT INTO food_items (name, category, serving_size, calories, carbs_g, protein_g, fat_g, is_custom)
                 VALUES (?, ?, ?, ?, ?, ?, ?, ?)"
            );
            $stmt->execute([
                $v['name'],
                $v['category'],
                $v['serving_size'],
                $v['calories'],
                $v['carbs_g'],
                $v['protein_g'],
                $v['fat_g'],
                $v['is_custom'],
            ]);
        }

        $newId = (int)$pdo->lastInsertId();
        AdminModel::logAction(
            $pdo,
            $adminId,
            'create_food_item',
            'food_item',
            $newId,
            "Added food item '{$v['name']}' ({$v['category']})"
        );

        return self::getFoodItem($pdo, $newId) ?? [];
    }

    public static function updateFoodItem(PDO $pdo, int $id, array $data, int $adminId): array {
        $existing = self::getFoodItem($pdo, $id);
        if (!$existing) {
            throw new InvalidArgumentException('Food item not found.');
        }

        $v = self::validatePayload($data);

        if (self::supportsImageUrl($pdo)) {
            $stmt = $pdo->prepare(
                "UPDATE food_items
                 SET name = ?, category = ?, serving_size = ?, calories = ?, carbs_g = ?, protein_g = ?, fat_g = ?, is_custom = ?, image_url = ?
                 WHERE id = ?"
            );
            $stmt->execute([
                $v['name'],
                $v['category'],
                $v['serving_size'],
                $v['calories'],
                $v['carbs_g'],
                $v['protein_g'],
                $v['fat_g'],
                $v['is_custom'],
                $v['image_url'],
                $id,
            ]);
        } else {
            $stmt = $pdo->prepare(
                "UPDATE food_items
                 SET name = ?, category = ?, serving_size = ?, calories = ?, carbs_g = ?, protein_g = ?, fat_g = ?, is_custom = ?
                 WHERE id = ?"
            );
            $stmt->execute([
                $v['name'],
                $v['category'],
                $v['serving_size'],
                $v['calories'],
                $v['carbs_g'],
                $v['protein_g'],
                $v['fat_g'],
                $v['is_custom'],
                $id,
            ]);
        }

        AdminModel::logAction(
            $pdo,
            $adminId,
            'update_food_item',
            'food_item',
            $id,
            "Updated food item #$id ('{$v['name']}')"
        );

        return self::getFoodItem($pdo, $id) ?? [];
    }

    public static function deleteFoodItem(PDO $pdo, int $id, int $adminId): void {
        $existing = self::getFoodItem($pdo, $id);
        if (!$existing) {
            throw new InvalidArgumentException('Food item not found.');
        }

        $pdo->prepare("DELETE FROM food_items WHERE id = ?")->execute([$id]);

        AdminModel::logAction(
            $pdo,
            $adminId,
            'delete_food_item',
            'food_item',
            $id,
            "Deleted food item #$id ('{$existing['name']}')"
        );
    }

    public static function saveUploadedImage(array $file): string {
        $err = (int)($file['error'] ?? UPLOAD_ERR_NO_FILE);
        if ($err !== UPLOAD_ERR_OK) {
            throw new InvalidArgumentException('Image upload failed (error code ' . $err . ').');
        }

        $maxBytes = 5 * 1024 * 1024; // 5 MB
        $size = (int)($file['size'] ?? 0);
        if ($size <= 0 || $size > $maxBytes) {
            throw new InvalidArgumentException('Uploaded image must be under 5 MB.');
        }

        $tmpName = (string)($file['tmp_name'] ?? '');
        if ($tmpName === '' || !is_uploaded_file($tmpName)) {
            throw new InvalidArgumentException('Invalid uploaded file.');
        }

        $origName = (string)($file['name'] ?? 'food.jpg');
        $ext = strtolower(pathinfo($origName, PATHINFO_EXTENSION) ?: 'jpg');
        if ($ext === 'jpeg') {
            $ext = 'jpg';
        }
        $allowedExts = ['jpg', 'png', 'webp'];
        if (!in_array($ext, $allowedExts, true)) {
            throw new InvalidArgumentException('Unsupported image format. Please upload JPG, PNG, or WEBP.');
        }

        if (@getimagesize($tmpName) === false) {
            throw new InvalidArgumentException('Uploaded file is not a valid image.');
        }

        $uploadDir = dirname(__DIR__, 2) . DIRECTORY_SEPARATOR . 'uploads' . DIRECTORY_SEPARATOR . 'foods';
        if (!is_dir($uploadDir) && !mkdir($uploadDir, 0775, true)) {
            throw new RuntimeException('Failed to create food upload directory.');
        }

        $fileName = 'food_' . time() . '_' . bin2hex(random_bytes(4)) . '.' . $ext;
        $destPath = $uploadDir . DIRECTORY_SEPARATOR . $fileName;
        if (!move_uploaded_file($tmpName, $destPath)) {
            throw new RuntimeException('Failed to save uploaded image.');
        }

        return ADMIN_BASE_PATH . '/uploads/foods/' . $fileName;
    }
}
