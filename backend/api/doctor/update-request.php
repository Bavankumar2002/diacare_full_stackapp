<?php
// =============================================================================
// DiaCare Doctor Backend - Update Patient Consultation Request Status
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

$requestId   = isset($data['request_id']) ? (int)$data['request_id'] : 0;
$status      = trim((string)($data['status'] ?? ''));
$doctorNotes = isset($data['doctor_notes']) ? trim((string)$data['doctor_notes']) : null;

if ($requestId <= 0) {
    sendError('Valid request_id is required.');
}

$allowedStatuses = ['Pending', 'Accepted', 'Declined'];
if (!in_array($status, $allowedStatuses, true)) {
    sendError('Invalid status. Allowed values: Pending, Accepted, Declined.');
}

try {
    $pdo = Database::getConnection();

    $checkStmt = $pdo->prepare("
        SELECT id, doctor_id
        FROM consultation_requests
        WHERE id = :id AND doctor_id = :doctor_id
        LIMIT 1
    ");
    $checkStmt->execute([
        ':id'        => $requestId,
        ':doctor_id' => $doctorId,
    ]);
    $existing = $checkStmt->fetch();

    if (!$existing) {
        sendError('Consultation request not found for this doctor.', 404);
    }

    if ($doctorNotes !== null) {
        $updateStmt = $pdo->prepare("
            UPDATE consultation_requests
            SET status = :status, doctor_notes = :doctor_notes
            WHERE id = :id AND doctor_id = :doctor_id
        ");
        $updateStmt->execute([
            ':status'       => $status,
            ':doctor_notes' => $doctorNotes,
            ':id'           => $requestId,
            ':doctor_id'    => $doctorId,
        ]);
    } else {
        $updateStmt = $pdo->prepare("
            UPDATE consultation_requests
            SET status = :status
            WHERE id = :id AND doctor_id = :doctor_id
        ");
        $updateStmt->execute([
            ':status'    => $status,
            ':id'        => $requestId,
            ':doctor_id' => $doctorId,
        ]);
    }

    sendSuccess('Patient request status updated.', [
        'request_id' => $requestId,
        'status'     => $status,
    ]);
} catch (Exception $e) {
    sendError('Failed to update patient request: ' . $e->getMessage(), 500);
}
