<?php
// =============================================================================
// DiaCare Doctor Backend - Update Appointment Status
// =============================================================================

require_once __DIR__ . '/../../config/db.php';
require_once __DIR__ . '/../../utils/response.php';
require_once __DIR__ . '/../../utils/doctor_auth.php';

$auth = requireDoctorAuth();
$doctorId = (int)$auth['doctor_id'];

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    sendError('Method not allowed. Use POST.', 405);
}

$data = getRequestBody();

$appointmentId = isset($data['appointment_id']) ? (int)$data['appointment_id'] : 0;
$status        = trim((string)($data['status'] ?? ''));

if ($appointmentId <= 0) {
    sendError('Valid appointment_id is required.');
}

$allowedStatuses = ['Scheduled', 'Completed', 'Cancelled'];
if (!in_array($status, $allowedStatuses, true)) {
    sendError('Invalid status. Allowed values: Scheduled, Completed, Cancelled.');
}

try {
    $pdo = Database::getConnection();

    $checkStmt = $pdo->prepare("
        SELECT id
        FROM consultation_requests
        WHERE id = :id AND doctor_id = :doctor_id AND status = 'Accepted'
        LIMIT 1
    ");
    $checkStmt->execute([
        ':id'        => $appointmentId,
        ':doctor_id' => $doctorId,
    ]);

    if (!$checkStmt->fetch()) {
        sendError('Appointment not found for this doctor.', 404);
    }

    $updateStmt = $pdo->prepare("
        UPDATE consultation_requests
        SET visit_status = :visit_status
        WHERE id = :id AND doctor_id = :doctor_id
    ");
    $updateStmt->execute([
        ':visit_status' => $status,
        ':id'           => $appointmentId,
        ':doctor_id'    => $doctorId,
    ]);

    sendSuccess('Appointment status updated.', [
        'appointment_id' => $appointmentId,
        'status'         => $status,
    ]);
} catch (Exception $e) {
    sendError('Failed to update appointment: ' . $e->getMessage(), 500);
}
