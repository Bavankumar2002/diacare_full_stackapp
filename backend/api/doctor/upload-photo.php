<?php
// =============================================================================
// DiaCare Doctor Backend - Upload Doctor Profile Photo
// =============================================================================

require_once __DIR__ . '/../../config/db.php';
require_once __DIR__ . '/../../utils/response.php';
require_once __DIR__ . '/../../utils/doctor_auth.php';
require_once __DIR__ . '/../../utils/photo_upload.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    sendError('Method not allowed. Use POST.', 405);
}

$auth = requireDoctorAuth();
$doctorId = (int)$auth['doctor_id'];

try {
    $pdo = Database::getConnection();

    $stmt = $pdo->prepare("SELECT id, profile_photo FROM doctors WHERE id = :id LIMIT 1");
    $stmt->execute([':id' => $doctorId]);
    $doctor = $stmt->fetch();

    if (!$doctor) {
        sendError('Doctor account not found.', 404);
    }

    $relativePath = saveUploadedProfilePhoto('doctors', 'doctor_' . $doctorId, $doctor['profile_photo'] ?? null);

    $upd = $pdo->prepare("UPDATE doctors SET profile_photo = :photo WHERE id = :id");
    $upd->execute([
        ':photo' => $relativePath,
        ':id'    => $doctorId,
    ]);

    $fetchStmt = $pdo->prepare("SELECT * FROM doctors WHERE id = :id LIMIT 1");
    $fetchStmt->execute([':id' => $doctorId]);
    $updatedDoctor = $fetchStmt->fetch();

    sendSuccess('Doctor profile photo updated successfully.', [
        'profile_photo' => $relativePath,
        'doctor'        => formatDoctorRecord($updatedDoctor),
    ]);
} catch (Exception $e) {
    sendError('Failed to upload doctor profile photo: ' . $e->getMessage(), 500);
}
