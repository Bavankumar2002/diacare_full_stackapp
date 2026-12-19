<?php
// =============================================================================
// DiaCare Doctor Backend - Get Patient Consultation Requests
// =============================================================================

require_once __DIR__ . '/../../config/db.php';
require_once __DIR__ . '/../../utils/response.php';
require_once __DIR__ . '/../../utils/doctor_auth.php';

$auth = requireDoctorAuth();
$doctorId = (int)$auth['doctor_id'];

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    sendError('Method not allowed. Use GET.', 405);
}

try {
    $pdo = Database::getConnection();
    ensureConsultationScheduleSchema($pdo);

    $stmt = $pdo->prepare("
        SELECT
            cr.id,
            cr.user_id,
            cr.doctor_id,
            cr.requested_slot,
            cr.symptoms,
            cr.urgency,
            cr.status,
            cr.doctor_notes,
            cr.scheduled_date,
            cr.scheduled_start_time,
            cr.scheduled_end_time,
            cr.created_at,
            cr.updated_at,
            COALESCE(NULLIF(p.full_name, ''), u.name) AS patient_name,
            u.phone AS patient_phone,
            COALESCE(p.age, 0) AS patient_age,
            COALESCE(NULLIF(p.gender, ''), 'Not specified') AS patient_gender
        FROM consultation_requests cr
        INNER JOIN users u ON u.id = cr.user_id
        LEFT JOIN profiles p ON p.user_id = u.id
        WHERE cr.doctor_id = :doctor_id
        ORDER BY
            FIELD(cr.status, 'Pending', 'Accepted', 'Declined'),
            FIELD(cr.urgency, 'High', 'Normal'),
            cr.created_at DESC,
            cr.id DESC
    ");
    $stmt->execute([':doctor_id' => $doctorId]);
    $rows = $stmt->fetchAll();

    $requests = array_map(function ($row) {
        return [
            'id'             => (int)$row['id'],
            'user_id'        => (int)$row['user_id'],
            'patient_name'   => $row['patient_name'] ?? 'Patient',
            'patient_phone'  => $row['patient_phone'] ?? '',
            'age'            => (int)($row['patient_age'] ?? 0),
            'gender'         => $row['patient_gender'] ?? 'Not specified',
            'symptoms'       => $row['symptoms'] ?? '',
            'requested_slot' => $row['requested_slot'] ?? '',
            'urgency'        => $row['urgency'] ?? 'Normal',
            'status'               => $row['status'] ?? 'Pending',
            'doctor_notes'         => $row['doctor_notes'] ?? '',
            'scheduled_date'       => $row['scheduled_date'] ?? '',
            'scheduled_start_time' => $row['scheduled_start_time'] ?? '',
            'scheduled_end_time'   => $row['scheduled_end_time'] ?? '',
            'scheduled_label'      => formatScheduleLabel(
                $row['scheduled_date'] ?? null,
                $row['scheduled_start_time'] ?? null,
                $row['scheduled_end_time'] ?? null
            ),
            'created_at'           => $row['created_at'],
            'updated_at'           => $row['updated_at'],
        ];
    }, $rows);

    sendSuccess('Patient requests retrieved.', [
        'count'    => count($requests),
        'requests' => $requests,
    ]);
} catch (Exception $e) {
    sendError('Failed to load patient requests: ' . $e->getMessage(), 500);
}
