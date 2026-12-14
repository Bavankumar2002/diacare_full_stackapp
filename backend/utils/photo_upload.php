<?php
// =============================================================================
// DiaCare Backend - Shared Profile Photo Upload Utility
// =============================================================================

/**
 * Save an uploaded profile photo (multipart 'photo' OR JSON 'photo_base64').
 * Returns relative path e.g. "uploads/doctors/doctor_2_1700000000.jpg".
 */
function saveUploadedProfilePhoto(string $subDir, string $filePrefix, ?string $oldRelativePath = null): string {
    $allowedExts = ['jpg', 'jpeg', 'png', 'webp'];
    $maxBytes = 5 * 1024 * 1024; // 5 MB

    $uploadRoot = realpath(__DIR__ . '/..') . DIRECTORY_SEPARATOR . 'uploads' . DIRECTORY_SEPARATOR . $subDir;
    if (!is_dir($uploadRoot) && !mkdir($uploadRoot, 0775, true)) {
        sendError('Failed to create upload directory.', 500);
    }

    $binaryData = null;
    $ext = 'jpg';

    if (!empty($_FILES['photo']) && ($_FILES['photo']['error'] ?? UPLOAD_ERR_NO_FILE) === UPLOAD_ERR_OK) {
        $tmpName = $_FILES['photo']['tmp_name'];
        $origName = $_FILES['photo']['name'] ?? 'photo.jpg';
        $ext = strtolower(pathinfo($origName, PATHINFO_EXTENSION) ?: 'jpg');
        if (!in_array($ext, $allowedExts, true)) {
            sendError('Unsupported image format. Please use JPG, PNG, or WEBP.');
        }
        $size = (int)($_FILES['photo']['size'] ?? 0);
        if ($size <= 0 || $size > $maxBytes) {
            sendError('Image size must be under 5 MB.');
        }
        $binaryData = file_get_contents($tmpName);
    } else {
        $data = getRequestBody();
        $base64 = trim((string)($data['photo_base64'] ?? ''));
        $origName = trim((string)($data['filename'] ?? 'photo.jpg'));
        if ($base64 === '') {
            sendError('No photo provided.');
        }
        if (preg_match('/^data:image\/(png|jpe?g|webp);base64,/i', $base64, $matches)) {
            $ext = strtolower($matches[1]);
            $base64 = substr($base64, strlen($matches[0]));
        } else {
            $ext = strtolower(pathinfo($origName, PATHINFO_EXTENSION) ?: 'jpg');
        }
        if ($ext === 'jpeg') {
            $ext = 'jpg';
        }
        if (!in_array($ext, $allowedExts, true)) {
            sendError('Unsupported image format. Please use JPG, PNG, or WEBP.');
        }
        $binaryData = base64_decode($base64, true);
        if ($binaryData === false || strlen($binaryData) === 0) {
            sendError('Invalid image data.');
        }
        if (strlen($binaryData) > $maxBytes) {
            sendError('Image size must be under 5 MB.');
        }
    }

    $fileName = $filePrefix . '_' . time() . '.' . $ext;
    $destPath = $uploadRoot . DIRECTORY_SEPARATOR . $fileName;
    if (file_put_contents($destPath, $binaryData) === false) {
        sendError('Failed to save uploaded photo.', 500);
    }

    // Delete previous local photo if present
    if ($oldRelativePath !== null && $oldRelativePath !== '') {
        $oldClean = ltrim(str_replace(['..', '\\'], ['', '/'], $oldRelativePath), '/');
        if (strpos($oldClean, 'uploads/') === 0) {
            $oldFull = realpath(__DIR__ . '/..') . DIRECTORY_SEPARATOR . str_replace('/', DIRECTORY_SEPARATOR, $oldClean);
            if (is_file($oldFull)) {
                @unlink($oldFull);
            }
        }
    }

    return "uploads/{$subDir}/{$fileName}";
}
