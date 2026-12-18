<?php
// =============================================================================
// DiaCare Backend - Public Customer App Dashboard Top Ad Endpoint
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
         WHERE setting_key IN (
            'dashboard_ad_image',
            'dashboard_ad_images',
            'dashboard_ad_title',
            'dashboard_ad_subtitle',
            'dashboard_ad_cta',
            'dashboard_ad_mode'
         )"
    );
    $stmt->execute();
    $rows = $stmt->fetchAll(PDO::FETCH_KEY_PAIR);

    $scheme = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off') ? 'https' : 'http';
    $host = $_SERVER['HTTP_HOST'] ?? '';
    $resolveUrl = static function (string $u) use ($scheme, $host): string {
        $u = trim($u);
        if ($u !== '' && str_starts_with($u, '/') && $host !== '') {
            return $scheme . '://' . $host . $u;
        }
        return $u;
    };

    $images = [];
    $rawJson = trim((string)($rows['dashboard_ad_images'] ?? ''));
    if ($rawJson !== '') {
        $decoded = json_decode($rawJson, true);
        if (is_array($decoded)) {
            foreach ($decoded as $u) {
                $resolved = $resolveUrl((string)$u);
                if ($resolved !== '') {
                    $images[] = $resolved;
                }
            }
        }
    }

    $single = $resolveUrl((string)($rows['dashboard_ad_image'] ?? ''));
    if (empty($images) && $single !== '') {
        $images[] = $single;
    }

    $title    = trim((string)($rows['dashboard_ad_title'] ?? '')) ?: 'Your Exclusive 2026 Deal Is Here!';
    $subtitle = trim((string)($rows['dashboard_ad_subtitle'] ?? '')) ?: 'Claim your benefits now';
    $cta      = trim((string)($rows['dashboard_ad_cta'] ?? '')) ?: 'Unlock Deal';
    $mode     = trim((string)($rows['dashboard_ad_mode'] ?? 'image_only'));
    if (!in_array($mode, ['image_only', 'overlay'], true)) {
        $mode = 'image_only';
    }

    sendSuccess('Dashboard ad retrieved.', [
        'image_url'    => $images[0] ?? '',
        'images'       => $images,
        'title'        => $title,
        'subtitle'     => $subtitle,
        'cta_text'     => $cta,
        'display_mode' => $mode,
    ]);
} catch (Throwable $e) {
    sendError('Failed to load dashboard ad: ' . $e->getMessage(), 500);
}
