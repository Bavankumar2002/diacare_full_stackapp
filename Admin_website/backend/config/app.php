<?php
// =============================================================================
// DiaCare Admin Website - Application & Security Configuration
// =============================================================================

define('ADMIN_APP_NAME', 'DiaCare Admin');
define('ADMIN_APP_VERSION', '1.0.0');

// Auto-detect ADMIN_BASE_PATH and MAIN_BACKEND_URL for both local XAMPP and live hosting
if (!defined('ADMIN_BASE_PATH')) {
    $detectedBase = '/diacare_full_stack/Admin_website';
    $adminFsDir = realpath(dirname(__DIR__, 2));
    $docRootFs  = isset($_SERVER['DOCUMENT_ROOT']) ? realpath($_SERVER['DOCUMENT_ROOT']) : false;

    if ($adminFsDir !== false && $docRootFs !== false) {
        $adminNorm = str_replace('\\', '/', $adminFsDir);
        $docNorm   = rtrim(str_replace('\\', '/', $docRootFs), '/');
        if (stripos($adminNorm, $docNorm) === 0) {
            $rel = substr($adminNorm, strlen($docNorm));
            $detectedBase = rtrim($rel, '/');
        }
    } elseif (!empty($_SERVER['SCRIPT_NAME'])) {
        $script = str_replace('\\', '/', $_SERVER['SCRIPT_NAME']);
        if (preg_match('#^(.*?)/Admin_website(?:/|$)#i', $script, $m)) {
            $detectedBase = rtrim($m[1], '/') . '/Admin_website';
        }
    }

    define('ADMIN_BASE_PATH', $detectedBase);
}

if (!defined('MAIN_BACKEND_URL')) {
    $parentBase = dirname(ADMIN_BASE_PATH === '' ? '/' : ADMIN_BASE_PATH);
    $parentBase = ($parentBase === '/' || $parentBase === '\\' || $parentBase === '.') ? '' : rtrim(str_replace('\\', '/', $parentBase), '/');
    define('MAIN_BACKEND_URL', $parentBase . '/backend');
}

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
