<?php
// =============================================================================
// DiaCare Backend - Public Customer App Login Banner Endpoint
// =============================================================================

require_once __DIR__ . '/../../config/db.php';
require_once __DIR__ . '/../../utils/response.php';

try {
    $pdo = Database::getConnection();

    $pdo->exec(
        "CREATE TABLE IF NOT EXISTS `app_settings` (
            `setting_key` VARCHAR(100) PRIMARY KEY,
            `setting_value` TEXT NULL,
            `updated_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci"
    );

    $stmt = $pdo->prepare(
        "SELECT setting_key, setting_value
         FROM app_settings
         WHERE setting_key IN ('login_banner_image', 'login_banner_title')"
    );
    $stmt->execute();
    $rows = $stmt->fetchAll(PDO::FETCH_KEY_PAIR);

    $imageUrl = trim((string)($rows['login_banner_image'] ?? ''));
    if ($imageUrl !== '' && str_starts_with($imageUrl, '/')) {
        $scheme = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off') ? 'https' : 'http';
        $host = $_SERVER['HTTP_HOST'] ?? '';
        if ($host !== '') {
            $imageUrl = $scheme . '://' . $host . $imageUrl;
        }
    }

    $title = trim((string)($rows['login_banner_title'] ?? ''));
    if ($title === '') {
        $title = 'Diabetes Care Backed by Science';
    }

    sendSuccess('Login banner retrieved.', [
        'image_url' => $imageUrl,
        'title'     => $title,
    ]);
} catch (Throwable $e) {
    sendError('Failed to load login banner: ' . $e->getMessage(), 500);
}
