<?php
// =============================================================================
// DiaCare Admin - AppSettingsModel (Customer App Login Banner & Dashboard Ads)
// =============================================================================

class AppSettingsModel {
    public const DEFAULT_LOGIN_TITLE = 'Diabetes Care Backed by Science';
    public const DEFAULT_AD_TITLE    = 'Your Exclusive 2026 Deal Is Here!';
    public const DEFAULT_AD_SUBTITLE = 'Claim your benefits now';
    public const DEFAULT_AD_CTA      = 'Unlock Deal';

    public static function ensureTable(PDO $pdo): void {
        $pdo->exec(
            "CREATE TABLE IF NOT EXISTS `app_settings` (
                `setting_key` VARCHAR(100) PRIMARY KEY,
                `setting_value` TEXT NULL,
                `updated_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci"
        );
    }

    private static function getSettingsMap(PDO $pdo, array $keys): array {
        self::ensureTable($pdo);
        $placeholders = implode(',', array_fill(0, count($keys), '?'));
        $stmt = $pdo->prepare(
            "SELECT setting_key, setting_value FROM app_settings WHERE setting_key IN ($placeholders)"
        );
        $stmt->execute($keys);
        return $stmt->fetchAll(PDO::FETCH_KEY_PAIR);
    }

    private static function measureLocalImage(string $imageUrl): array {
        if ($imageUrl === '' || !str_starts_with($imageUrl, ADMIN_BASE_PATH . '/uploads/')) {
            return ['width' => null, 'height' => null, 'file_size_kb' => null];
        }
        $rel = substr($imageUrl, strlen(ADMIN_BASE_PATH . '/'));
        $fullPath = dirname(__DIR__, 2) . DIRECTORY_SEPARATOR . str_replace('/', DIRECTORY_SEPARATOR, $rel);
        if (!is_file($fullPath)) {
            return ['width' => null, 'height' => null, 'file_size_kb' => null];
        }
        $info = @getimagesize($fullPath);
        $bytes = @filesize($fullPath);
        return [
            'width'        => is_array($info) ? (int)$info[0] : null,
            'height'       => is_array($info) ? (int)$info[1] : null,
            'file_size_kb' => $bytes !== false ? (int)round($bytes / 1024) : null,
        ];
    }

    public static function getAllBanners(PDO $pdo): array {
        return [
            'login_banner' => self::getLoginBanner($pdo),
            'dashboard_ad' => self::getDashboardAd($pdo),
        ];
    }

    public static function getLoginBanner(PDO $pdo): array {
        $rows = self::getSettingsMap($pdo, ['login_banner_image', 'login_banner_title']);
        $imageUrl = (string)($rows['login_banner_image'] ?? '');
        $dims = self::measureLocalImage($imageUrl);

        return [
            'image_url'        => $imageUrl,
            'title'            => trim((string)($rows['login_banner_title'] ?? '')) !== ''
                ? (string)$rows['login_banner_title']
                : self::DEFAULT_LOGIN_TITLE,
            'recommended_size' => '1080 × 680 px (16:10)',
            'width'            => $dims['width'],
            'height'           => $dims['height'],
            'file_size_kb'     => $dims['file_size_kb'],
        ];
    }

    public static function getDashboardAd(PDO $pdo): array {
        $rows = self::getSettingsMap($pdo, [
            'dashboard_ad_image',
            'dashboard_ad_images',
            'dashboard_ad_title',
            'dashboard_ad_subtitle',
            'dashboard_ad_cta',
            'dashboard_ad_mode',
        ]);

        $images = [];
        $rawJson = trim((string)($rows['dashboard_ad_images'] ?? ''));
        if ($rawJson !== '') {
            $decoded = json_decode($rawJson, true);
            if (is_array($decoded)) {
                foreach ($decoded as $u) {
                    $u = trim((string)$u);
                    if ($u !== '') {
                        $images[] = $u;
                    }
                }
            }
        }
        $single = trim((string)($rows['dashboard_ad_image'] ?? ''));
        if (empty($images) && $single !== '') {
            $images[] = $single;
        }

        $imageItems = [];
        foreach ($images as $u) {
            $dims = self::measureLocalImage($u);
            $imageItems[] = [
                'url'          => $u,
                'width'        => $dims['width'],
                'height'       => $dims['height'],
                'file_size_kb' => $dims['file_size_kb'],
            ];
        }

        $firstUrl = $images[0] ?? '';
        $firstDims = $imageItems[0] ?? ['width' => null, 'height' => null, 'file_size_kb' => null];
        $mode = (string)($rows['dashboard_ad_mode'] ?? 'image_only');
        if (!in_array($mode, ['image_only', 'overlay'], true)) {
            $mode = 'image_only';
        }

        return [
            'image_url'        => $firstUrl,
            'images'           => $images,
            'image_items'      => $imageItems,
            'title'            => trim((string)($rows['dashboard_ad_title'] ?? '')) !== ''
                ? (string)$rows['dashboard_ad_title']
                : self::DEFAULT_AD_TITLE,
            'subtitle'         => trim((string)($rows['dashboard_ad_subtitle'] ?? '')) !== ''
                ? (string)$rows['dashboard_ad_subtitle']
                : self::DEFAULT_AD_SUBTITLE,
            'cta_text'         => trim((string)($rows['dashboard_ad_cta'] ?? '')) !== ''
                ? (string)$rows['dashboard_ad_cta']
                : self::DEFAULT_AD_CTA,
            'display_mode'     => $mode,
            'recommended_size' => '1080 × 450 px (12:5)',
            'width'            => $firstDims['width'],
            'height'           => $firstDims['height'],
            'file_size_kb'     => $firstDims['file_size_kb'],
        ];
    }

    public static function updateLoginBanner(PDO $pdo, array $data, ?array $file, int $adminId): array {
        self::ensureTable($pdo);

        $imageUrl = self::resolveImageInput($data, $file, 'login_banner');

        $title = admin_sanitize((string)($data['title'] ?? self::DEFAULT_LOGIN_TITLE));
        if ($title === '') {
            $title = self::DEFAULT_LOGIN_TITLE;
        }
        if (mb_strlen($title) > 120) {
            throw new InvalidArgumentException('Headline title must be 120 characters or fewer.');
        }

        $upsert = $pdo->prepare(
            "INSERT INTO app_settings (setting_key, setting_value)
             VALUES (?, ?)
             ON DUPLICATE KEY UPDATE setting_value = VALUES(setting_value)"
        );
        $upsert->execute(['login_banner_image', $imageUrl]);
        $upsert->execute(['login_banner_title', $title]);

        AdminModel::logAction($pdo, $adminId, 'update_login_banner', 'app_settings', null, 'Updated customer app login banner');
        return self::getLoginBanner($pdo);
    }

    public static function updateDashboardAd(PDO $pdo, array $data, array $files, int $adminId): array {
        self::ensureTable($pdo);

        $images = [];

        // 1. Existing/URL list passed as JSON or newline-separated string
        if (isset($data['images_json'])) {
            $decoded = json_decode((string)$data['images_json'], true);
            if (is_array($decoded)) {
                foreach ($decoded as $u) {
                    $u = trim((string)$u);
                    if ($u !== '') {
                        self::validateImageUrl($u);
                        $images[] = $u;
                    }
                }
            }
        } elseif (!empty($data['image_url'])) {
            $u = trim((string)$data['image_url']);
            self::validateImageUrl($u);
            $images[] = $u;
        }

        // 2. Uploaded files (image_files[] or single image_file)
        if (!empty($files['image_files']) && is_array($files['image_files']['name'] ?? null)) {
            $count = count($files['image_files']['name']);
            for ($i = 0; $i < $count; $i++) {
                $err = (int)($files['image_files']['error'][$i] ?? UPLOAD_ERR_NO_FILE);
                if ($err === UPLOAD_ERR_NO_FILE) {
                    continue;
                }
                $singleFile = [
                    'name'     => $files['image_files']['name'][$i] ?? '',
                    'type'     => $files['image_files']['type'][$i] ?? '',
                    'tmp_name' => $files['image_files']['tmp_name'][$i] ?? '',
                    'error'    => $err,
                    'size'     => $files['image_files']['size'][$i] ?? 0,
                ];
                $images[] = self::saveUploadedBannerImage($singleFile, 'dashboard_ad');
            }
        } elseif (!empty($files['image_file']) && (int)($files['image_file']['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_NO_FILE) {
            $images[] = self::saveUploadedBannerImage($files['image_file'], 'dashboard_ad');
        }

        $images = array_values(array_unique($images));

        $title    = admin_sanitize((string)($data['title'] ?? self::DEFAULT_AD_TITLE));
        $subtitle = admin_sanitize((string)($data['subtitle'] ?? self::DEFAULT_AD_SUBTITLE));
        $cta      = admin_sanitize((string)($data['cta_text'] ?? self::DEFAULT_AD_CTA));
        $mode     = (string)($data['display_mode'] ?? 'image_only');
        if (!in_array($mode, ['image_only', 'overlay'], true)) {
            $mode = 'image_only';
        }

        if ($title === '') $title = self::DEFAULT_AD_TITLE;
        if ($subtitle === '') $subtitle = self::DEFAULT_AD_SUBTITLE;
        if ($cta === '') $cta = self::DEFAULT_AD_CTA;

        $upsert = $pdo->prepare(
            "INSERT INTO app_settings (setting_key, setting_value)
             VALUES (?, ?)
             ON DUPLICATE KEY UPDATE setting_value = VALUES(setting_value)"
        );
        $upsert->execute(['dashboard_ad_images', json_encode($images, JSON_UNESCAPED_SLASHES)]);
        $upsert->execute(['dashboard_ad_image', $images[0] ?? '']);
        $upsert->execute(['dashboard_ad_title', $title]);
        $upsert->execute(['dashboard_ad_subtitle', $subtitle]);
        $upsert->execute(['dashboard_ad_cta', $cta]);
        $upsert->execute(['dashboard_ad_mode', $mode]);

        AdminModel::logAction(
            $pdo,
            $adminId,
            'update_dashboard_ad',
            'app_settings',
            null,
            'Updated customer app dashboard ad (' . count($images) . ' image(s))'
        );
        return self::getDashboardAd($pdo);
    }

    private static function validateImageUrl(string $imageUrl): void {
        if ($imageUrl === '') return;
        $isLocalUpload = str_starts_with($imageUrl, ADMIN_BASE_PATH . '/uploads/');
        if (!$isLocalUpload && !filter_var($imageUrl, FILTER_VALIDATE_URL)) {
            throw new InvalidArgumentException('Image URL must be a valid URL: ' . $imageUrl);
        }
    }

    private static function resolveImageInput(array $data, ?array $file, string $prefix): string {
        $imageUrl = trim((string)($data['image_url'] ?? ''));
        if ($file !== null && (int)($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_NO_FILE) {
            return self::saveUploadedBannerImage($file, $prefix);
        }
        self::validateImageUrl($imageUrl);
        return $imageUrl;
    }

    private static function saveUploadedBannerImage(array $file, string $prefix): string {
        $err = (int)($file['error'] ?? UPLOAD_ERR_NO_FILE);
        if ($err !== UPLOAD_ERR_OK) {
            throw new InvalidArgumentException('Image upload failed (error code ' . $err . ').');
        }

        $maxBytes = 5 * 1024 * 1024;
        $size = (int)($file['size'] ?? 0);
        if ($size <= 0 || $size > $maxBytes) {
            throw new InvalidArgumentException('Uploaded image must be under 5 MB.');
        }

        $tmpName = (string)($file['tmp_name'] ?? '');
        if ($tmpName === '' || !is_uploaded_file($tmpName)) {
            throw new InvalidArgumentException('Invalid uploaded file.');
        }

        $origName = (string)($file['name'] ?? 'banner.jpg');
        $ext = strtolower(pathinfo($origName, PATHINFO_EXTENSION) ?: 'jpg');
        if ($ext === 'jpeg') {
            $ext = 'jpg';
        }
        if (!in_array($ext, ['jpg', 'png', 'webp'], true)) {
            throw new InvalidArgumentException('Unsupported image format. Please upload JPG, PNG, or WEBP.');
        }

        if (@getimagesize($tmpName) === false) {
            throw new InvalidArgumentException('Uploaded file is not a valid image.');
        }

        $uploadDir = dirname(__DIR__, 2) . DIRECTORY_SEPARATOR . 'uploads' . DIRECTORY_SEPARATOR . 'banners';
        if (!is_dir($uploadDir) && !mkdir($uploadDir, 0775, true)) {
            throw new RuntimeException('Failed to create banner upload directory.');
        }

        $fileName = $prefix . '_' . time() . '_' . bin2hex(random_bytes(4)) . '.' . $ext;
        $destPath = $uploadDir . DIRECTORY_SEPARATOR . $fileName;
        if (!move_uploaded_file($tmpName, $destPath)) {
            throw new RuntimeException('Failed to save uploaded banner image.');
        }

        return ADMIN_BASE_PATH . '/uploads/banners/' . $fileName;
    }
}
