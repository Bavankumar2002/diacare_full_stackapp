<?php
// =============================================================================
// DiaCare Backend - Submit Doctor Consultation Request (Customer App)
// =============================================================================

require_once __DIR__ . '/../../config/db.php';
require_once __DIR__ . '/../../utils/response.php';
require_once __DIR__ . '/../../utils/jwt.php';

$auth = requireAuth();
$userId = (int)$auth['user_id'];

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    sendError('Method not allowed. Use POST.', 405);
}

$data = getRequestBody();

$doctorId      = isset($data['doctor_id']) ? (int)$data['doctor_id'] : 0;
$requestedSlot = trim((string)($data['requested_slot'] ?? ''));
$symptoms      = trim((string)($data['symptoms'] ?? ''));
$urgencyRaw    = trim((string)($data['urgency'] ?? 'Normal'));

if ($doctorId <= 0) {
    sendError('Valid doctor_id is required.');
}

if ($requestedSlot === '') {
    sendError('Please select a consultation slot.');
}

if ($symptoms === '') {
    sendError('Please describe your symptoms or reason for consultation.');
}

$urgency = (strtolower($urgencyRaw) === 'high' || strtolower($urgencyRaw) === 'urgent')
    ? 'High'
    : 'Normal';

try {
    $pdo = Database::getConnection();

    // Verify target doctor exists and has a completed profile
    $docStmt = $pdo->prepare("SELECT id, name FROM doctors WHERE id = :id LIMIT 1");
    $docStmt->execute([':id' => $doctorId]);
    $doctor = $docStmt->fetch();

    if (!$doctor) {
        sendError('Selected doctor was not found.', 404);
    }

    $stmt = $pdo->prepare("
        INSERT INTO consultation_requests (user_id, doctor_id, requested_slot, symptoms, urgency, status)
        VALUES (:user_id, :doctor_id, :requested_slot, :symptoms, :urgency, 'Pending')
    ");
    $stmt->execute([
        ':user_id'        => $userId,
        ':doctor_id'      => $doctorId,
        ':requested_slot' => $requestedSlot,
        ':symptoms'       => $symptoms,
        ':urgency'        => $urgency,
    ]);

    $requestId = (int)$pdo->lastInsertId();

    $fetchStmt = $pdo->prepare("
        SELECT
            cr.*,
            d.name AS doctor_name,
            d.hospital_name AS doctor_hospital,
            d.specialization AS doctor_specialization
        FROM consultation_requests cr
        INNER JOIN doctors d ON d.id = cr.doctor_id
        WHERE cr.id = :id
        LIMIT 1
    ");
    $fetchStmt->execute([':id' => $requestId]);
    $created = $fetchStmt->fetch();

    sendSuccess('Consultation request sent to ' . ($doctor['name'] ?? 'doctor') . '.', [
        'request' => [
            'id'                    => (int)$created['id'],
            'user_id'               => (int)$created['user_id'],
            'doctor_id'             => (int)$created['doctor_id'],
            'doctor_name'           => $created['doctor_name'] ?? '',
            'doctor_hospital'       => $created['doctor_hospital'] ?? '',
            'doctor_specialization' => $created['doctor_specialization'] ?? '',
            'requested_slot'        => $created['requested_slot'],
            'symptoms'              => $created['symptoms'],
            'urgency'               => $created['urgency'],
            'status'                => $created['status'],
            'created_at'            => $created['created_at'],
        ],
    ], 201);
} catch (Exception $e) {
    sendError('Failed to submit consultation request: ' . $e->getMessage(), 500);
}
