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
    ensureConsultationScheduleSchema($pdo);

    $stmt = $pdo->prepare("
        SELECT
            cr.id,
            cr.user_id,
            cr.requested_slot,
            cr.symptoms,
            cr.visit_status,
            cr.scheduled_date,
            cr.scheduled_start_time,
            cr.scheduled_end_time,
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
        $scheduledDate = trim((string)($row['scheduled_date'] ?? ''));
        $scheduledStart = trim((string)($row['scheduled_start_time'] ?? ''));
        $scheduledEnd = trim((string)($row['scheduled_end_time'] ?? ''));

        $targetDate = $scheduledDate !== '' ? $scheduledDate : substr((string)($row['created_at'] ?? ''), 0, 10);
        if ($targetDate === $today) {
            $dateLabel = 'Today';
        } elseif ($targetDate === $yesterday) {
            $dateLabel = 'Yesterday';
        } elseif ($targetDate !== '') {
            $dateLabel = date('d M Y', strtotime($targetDate));
        } else {
            $dateLabel = 'Scheduled';
        }

        $timeSlot = $row['requested_slot'] ?? '';
        if ($scheduledStart !== '') {
            $startFmt = date('h:i A', strtotime('2000-01-01 ' . $scheduledStart));
            if ($scheduledEnd !== '') {
                $endFmt = date('h:i A', strtotime('2000-01-01 ' . $scheduledEnd));
                $timeSlot = "{$startFmt} - {$endFmt}";
            } else {
                $timeSlot = $startFmt;
            }
        }

        return [
            'id'                   => (int)$row['id'],
            'patient_name'         => $row['patient_name'] ?? 'Patient',
            'patient_phone'        => $row['patient_phone'] ?? '',
            'age'                  => (int)($row['patient_age'] ?? 0),
            'time_slot'            => $timeSlot,
            'date_label'           => $dateLabel,
            'scheduled_date'       => $scheduledDate,
            'scheduled_start_time' => $scheduledStart,
            'scheduled_end_time'   => $scheduledEnd,
            'scheduled_label'      => formatScheduleLabel($scheduledDate, $scheduledStart, $scheduledEnd),
            'visit_type'           => 'In-Person',
            'chief_complaint'      => $row['symptoms'] ?? '',
            'status'               => $row['visit_status'] ?? 'Scheduled',
            'created_at'           => $row['created_at'],
        ];
    }, $rows);

    sendSuccess('Appointments retrieved.', [
        'count'        => count($appointments),
        'appointments' => $appointments,
    ]);
} catch (Exception $e) {
    sendError('Failed to load appointments: ' . $e->getMessage(), 500);
}
