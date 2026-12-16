<?php
// =============================================================================
// DiaCare Doctor Backend - Get Doctor Appointments (Accepted Requests)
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

    $stmt = $pdo->prepare("
        SELECT
            cr.id,
            cr.user_id,
            cr.requested_slot,
            cr.symptoms,
            cr.visit_status,
            cr.created_at,
            cr.updated_at,
            COALESCE(NULLIF(p.full_name, ''), u.name) AS patient_name,
            u.phone AS patient_phone,
            COALESCE(p.age, 0) AS patient_age
        FROM consultation_requests cr
        INNER JOIN users u ON u.id = cr.user_id
        LEFT JOIN profiles p ON p.user_id = u.id
        WHERE cr.doctor_id = :doctor_id
          AND cr.status = 'Accepted'
        ORDER BY
            FIELD(cr.visit_status, 'Scheduled', 'Completed', 'Cancelled'),
            cr.updated_at DESC,
            cr.id DESC
    ");
    $stmt->execute([':doctor_id' => $doctorId]);
    $rows = $stmt->fetchAll();

    $today = date('Y-m-d');
    $yesterday = date('Y-m-d', strtotime('-1 day'));

    $appointments = array_map(function ($row) use ($today, $yesterday) {
        $createdDate = substr((string)($row['created_at'] ?? ''), 0, 10);
        if ($createdDate === $today) {
            $dateLabel = 'Today';
        } elseif ($createdDate === $yesterday) {
            $dateLabel = 'Yesterday';
        } elseif ($createdDate !== '') {
            $dateLabel = date('d M Y', strtotime($createdDate));
        } else {
            $dateLabel = 'Scheduled';
        }

        return [
            'id'              => (int)$row['id'],
            'patient_name'    => $row['patient_name'] ?? 'Patient',
            'patient_phone'   => $row['patient_phone'] ?? '',
            'age'             => (int)($row['patient_age'] ?? 0),
            'time_slot'       => $row['requested_slot'] ?? '',
            'date_label'      => $dateLabel,
            'visit_type'      => 'In-Person',
            'chief_complaint' => $row['symptoms'] ?? '',
            'status'          => $row['visit_status'] ?? 'Scheduled',
            'created_at'      => $row['created_at'],
        ];
    }, $rows);

    sendSuccess('Appointments retrieved.', [
        'count'        => count($appointments),
        'appointments' => $appointments,
    ]);
} catch (Exception $e) {
    sendError('Failed to load appointments: ' . $e->getMessage(), 500);
}
