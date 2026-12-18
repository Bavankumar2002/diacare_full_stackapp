<?php
// =============================================================================
// DiaCare Doctor Backend - Upload Doctor ID Proof Document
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

    $hasCol = (bool)$pdo->query("SHOW COLUMNS FROM doctors LIKE 'id_proof_photo'")->fetch();
    if (!$hasCol) {
        $pdo->exec("ALTER TABLE doctors ADD COLUMN id_proof_photo VARCHAR(255) NULL AFTER profile_photo");
    }

    $stmt = $pdo->prepare("SELECT id, id_proof_photo FROM doctors WHERE id = :id LIMIT 1");
    $stmt->execute([':id' => $doctorId]);
    $doctor = $stmt->fetch();

    if (!$doctor) {
        sendError('Doctor account not found.', 404);
    }

    $relativePath = saveUploadedProfilePhoto('doctors', 'doctor_id_' . $doctorId, $doctor['id_proof_photo'] ?? null);

    $upd = $pdo->prepare("UPDATE doctors SET id_proof_photo = :proof WHERE id = :id");
    $upd->execute([
        ':proof' => $relativePath,
        ':id'    => $doctorId,
    ]);

    // Ensure pending approval status exists if not already approved
    try {
        $pdo->prepare(
            "INSERT INTO admin_doctor_status (doctor_id, approval_status, is_active)
             VALUES (?, 'pending', 1)
             ON DUPLICATE KEY UPDATE
               approval_status = IF(approval_status = 'approved', 'approved', 'pending')"
        )->execute([$doctorId]);
    } catch (Throwable $e) {
        // admin_doctor_status table may not exist yet
    }

    $fetchStmt = $pdo->prepare("SELECT * FROM doctors WHERE id = :id LIMIT 1");
    $fetchStmt->execute([':id' => $doctorId]);
    $updatedDoctor = $fetchStmt->fetch();

    sendSuccess('Doctor ID proof uploaded successfully.', [
        'id_proof_photo' => $relativePath,
        'doctor'         => formatDoctorRecord($updatedDoctor, $pdo),
    ]);
} catch (Exception $e) {
    sendError('Failed to upload doctor ID proof: ' . $e->getMessage(), 500);
}
