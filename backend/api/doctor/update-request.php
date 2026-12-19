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

$requestId          = isset($data['request_id']) ? (int)$data['request_id'] : 0;
$status             = trim((string)($data['status'] ?? ''));
$doctorNotes        = isset($data['doctor_notes']) ? trim((string)$data['doctor_notes']) : null;
$scheduledDate      = trim((string)($data['scheduled_date'] ?? ''));
$scheduledStartTime = trim((string)($data['scheduled_start_time'] ?? ''));
$scheduledEndTime   = trim((string)($data['scheduled_end_time'] ?? ''));

if ($requestId <= 0) {
    sendError('Valid request_id is required.');
}

$allowedStatuses = ['Pending', 'Accepted', 'Declined'];
if (!in_array($status, $allowedStatuses, true)) {
    sendError('Invalid status. Allowed values: Pending, Accepted, Declined.');
}

if ($status === 'Accepted' && ($scheduledDate !== '' || $scheduledStartTime !== '' || $scheduledEndTime !== '')) {
    if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $scheduledDate)) {
        sendError('Please provide a valid scheduled_date (YYYY-MM-DD).');
    }
    if (!preg_match('/^\d{2}:\d{2}(:\d{2})?$/', $scheduledStartTime) || !preg_match('/^\d{2}:\d{2}(:\d{2})?$/', $scheduledEndTime)) {
        sendError('Please provide valid scheduled_start_time and scheduled_end_time (HH:MM).');
    }
    if (strlen($scheduledStartTime) === 5) {
        $scheduledStartTime .= ':00';
    }
    if (strlen($scheduledEndTime) === 5) {
        $scheduledEndTime .= ':00';
    }
    if (strtotime($scheduledDate . ' ' . $scheduledEndTime) <= strtotime($scheduledDate . ' ' . $scheduledStartTime)) {
        sendError('Schedule end time must be after start time.');
    }
}

try {
    $pdo = Database::getConnection();
    ensureConsultationScheduleSchema($pdo);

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

    $setParts = ['status = :status'];
    $params = [
        ':status'    => $status,
        ':id'        => $requestId,
        ':doctor_id' => $doctorId,
    ];

    if ($doctorNotes !== null) {
        $setParts[] = 'doctor_notes = :doctor_notes';
        $params[':doctor_notes'] = $doctorNotes;
    }

    if ($status === 'Accepted' && $scheduledDate !== '' && $scheduledStartTime !== '' && $scheduledEndTime !== '') {
        $setParts[] = 'scheduled_date = :scheduled_date';
        $setParts[] = 'scheduled_start_time = :scheduled_start_time';
        $setParts[] = 'scheduled_end_time = :scheduled_end_time';
        $params[':scheduled_date'] = $scheduledDate;
        $params[':scheduled_start_time'] = $scheduledStartTime;
        $params[':scheduled_end_time'] = $scheduledEndTime;
    }

    $updateStmt = $pdo->prepare(
        'UPDATE consultation_requests SET ' . implode(', ', $setParts) . ' WHERE id = :id AND doctor_id = :doctor_id'
    );
    $updateStmt->execute($params);

    sendSuccess('Patient request status updated.', [
        'request_id'           => $requestId,
        'status'               => $status,
        'scheduled_date'       => $scheduledDate !== '' ? $scheduledDate : null,
        'scheduled_start_time' => $scheduledStartTime !== '' ? $scheduledStartTime : null,
        'scheduled_end_time'   => $scheduledEndTime !== '' ? $scheduledEndTime : null,
        'scheduled_label'      => formatScheduleLabel($scheduledDate, $scheduledStartTime, $scheduledEndTime),
    ]);
} catch (Exception $e) {
    sendError('Failed to update patient request: ' . $e->getMessage(), 500);
}
