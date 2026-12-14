<?php
// =============================================================================
// DiaCare Backend - Upload Patient Profile Photo
// =============================================================================

require_once __DIR__ . '/../../config/db.php';
require_once __DIR__ . '/../../utils/response.php';
require_once __DIR__ . '/../../utils/jwt.php';
require_once __DIR__ . '/../../utils/photo_upload.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    sendError('Method not allowed. Use POST.', 405);
}

$auth = requireAuth();
$userId = (int)$auth['user_id'];

try {
    $pdo = Database::getConnection();

    $stmt = $pdo->prepare("SELECT id, profile_photo FROM profiles WHERE user_id = :user_id LIMIT 1");
    $stmt->execute([':user_id' => $userId]);
    $profile = $stmt->fetch();

    if (!$profile) {
        sendError('Please complete your profile before uploading a photo.', 404);
    }

    $relativePath = saveUploadedProfilePhoto('profiles', 'user_' . $userId, $profile['profile_photo'] ?? null);

    $upd = $pdo->prepare("UPDATE profiles SET profile_photo = :photo WHERE user_id = :user_id");
    $upd->execute([
        ':photo'   => $relativePath,
        ':user_id' => $userId,
    ]);

    sendSuccess('Profile photo updated successfully.', [
        'profile_photo' => $relativePath,
    ]);
} catch (Exception $e) {
    sendError('Failed to upload profile photo: ' . $e->getMessage(), 500);
}
