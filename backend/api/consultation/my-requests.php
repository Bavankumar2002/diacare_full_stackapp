<?php
// =============================================================================
// DiaCare Backend - Get Customer's Consultation Requests
// =============================================================================

require_once __DIR__ . '/../../config/db.php';
require_once __DIR__ . '/../../utils/response.php';
require_once __DIR__ . '/../../utils/jwt.php';
require_once __DIR__ . '/../../utils/doctor_auth.php';

$auth = requireAuth();
$userId = (int)$auth['user_id'];

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    sendError('Method not allowed. Use GET.', 405);
}

try {
    $pdo = Database::getConnection();
    ensureConsultationScheduleSchema($pdo);

    $stmt = $pdo->prepare("
        SELECT
            cr.*,
            d.name AS doctor_name,
            d.hospital_name AS doctor_hospital,
            d.specialization AS doctor_specialization,
            d.phone AS doctor_phone,
            d.country_code AS doctor_country_code
        FROM consultation_requests cr
        INNER JOIN doctors d ON d.id = cr.doctor_id
        WHERE cr.user_id = :user_id
        ORDER BY cr.created_at DESC, cr.id DESC
    ");
    $stmt->execute([':user_id' => $userId]);
    $rows = $stmt->fetchAll();

    $requests = array_map(function ($row) {
        return [
            'id'                    => (int)$row['id'],
            'user_id'               => (int)$row['user_id'],
            'doctor_id'             => (int)$row['doctor_id'],
            'doctor_name'           => $row['doctor_name'] ?? '',
            'doctor_hospital'       => $row['doctor_hospital'] ?? '',
            'doctor_specialization' => $row['doctor_specialization'] ?? '',
            'doctor_phone'          => trim(($row['doctor_country_code'] ?? '+91') . ' ' . ($row['doctor_phone'] ?? '')),
            'requested_slot'        => $row['requested_slot'],
            'symptoms'              => $row['symptoms'],
            'urgency'               => $row['urgency'],
            'status'                => $row['status'],
            'doctor_notes'          => $row['doctor_notes'] ?? '',
            'scheduled_date'        => $row['scheduled_date'] ?? '',
            'scheduled_start_time'  => $row['scheduled_start_time'] ?? '',
            'scheduled_end_time'    => $row['scheduled_end_time'] ?? '',
            'scheduled_label'       => formatScheduleLabel(
                $row['scheduled_date'] ?? null,
                $row['scheduled_start_time'] ?? null,
                $row['scheduled_end_time'] ?? null
            ),
            'created_at'            => $row['created_at'],
            'updated_at'            => $row['updated_at'],
        ];
    }, $rows);

    sendSuccess('Consultation requests retrieved.', [
        'count'    => count($requests),
        'requests' => $requests,
    ]);
} catch (Exception $e) {
    sendError('Failed to load consultation requests: ' . $e->getMessage(), 500);
}
