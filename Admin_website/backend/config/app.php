<?php
// =============================================================================
// DiaCare Admin Website - Application & Security Configuration
// =============================================================================

define('ADMIN_APP_NAME', 'DiaCare Admin');
define('ADMIN_APP_VERSION', '1.0.0');
define('ADMIN_BASE_PATH', '/diacare_full_stack/Admin_website');
define('MAIN_BACKEND_URL', '/diacare_full_stack/backend');

function admin_sanitize(string $value): string {
    return trim(strip_tags($value));
}

function admin_escape(?string $value): string {
    return htmlspecialchars((string)$value, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
}

function admin_photo_url(?string $relativePath): ?string {
    if ($relativePath === null || trim($relativePath) === '') {
        return null;
    }
    $clean = ltrim(str_replace(['..', '\\'], ['', '/'], $relativePath), '/');
    if (str_starts_with($clean, 'http://') || str_starts_with($clean, 'https://')) {
        return $clean;
    }
    return MAIN_BACKEND_URL . '/' . $clean;
}
