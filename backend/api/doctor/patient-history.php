<?php
// =============================================================================
// DiaCare Doctor Backend - Get Patient Clinical History from Database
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

    // Fetch distinct patients who have accepted/completed consultations with this doctor
    $stmt = $pdo->prepare("
        SELECT
            u.id AS user_id,
            COALESCE(NULLIF(p.full_name, ''), u.name) AS patient_name,
            COALESCE(p.age, 0) AS age,
            COALESCE(NULLIF(p.diabetes_type, ''), '') AS diabetes_type,
            COALESCE(NULLIF(p.current_medicines, ''), '') AS current_medicines,
            latest_cr.last_visit_at,
            latest_cr.symptoms AS last_symptoms,
            sr.reading_value AS latest_sugar_value,
            sr.reading_type AS latest_sugar_type
        FROM (
            SELECT
                cr1.user_id,
                COALESCE(cr1.updated_at, cr1.created_at) AS last_visit_at,
                cr1.symptoms
            FROM consultation_requests cr1
            INNER JOIN (
                SELECT user_id, MAX(id) AS max_id
                FROM consultation_requests
                WHERE doctor_id = :doctor_id_sub
                  AND status = 'Accepted'
                GROUP BY user_id
            ) cr2 ON cr1.id = cr2.max_id
        ) latest_cr
        INNER JOIN users u ON u.id = latest_cr.user_id
        LEFT JOIN profiles p ON p.user_id = u.id
        LEFT JOIN sugar_readings sr ON sr.id = (
            SELECT s2.id
            FROM sugar_readings s2
            WHERE s2.user_id = u.id
            ORDER BY s2.measured_at DESC, s2.id DESC
            LIMIT 1
        )
        ORDER BY latest_cr.last_visit_at DESC
    ");
    $stmt->execute([':doctor_id_sub' => $doctorId]);
    $rows = $stmt->fetchAll();

    $history = array_map(function ($row) {
        $lastVisitRaw = (string)($row['last_visit_at'] ?? '');
        $lastVisit = $lastVisitRaw !== ''
            ? date('d M Y', strtotime($lastVisitRaw))
            : 'Recent';

        $diabetesType = trim((string)($row['diabetes_type'] ?? ''));
        $symptoms = trim((string)($row['last_symptoms'] ?? ''));
        if ($diabetesType !== '' && $symptoms !== '') {
            $diagnosis = $diabetesType . ' • ' . $symptoms;
        } elseif ($diabetesType !== '') {
            $diagnosis = $diabetesType;
        } elseif ($symptoms !== '') {
            $diagnosis = $symptoms;
        } else {
            $diagnosis = 'General Consultation';
        }

        $medicines = trim((string)($row['current_medicines'] ?? ''));
        if ($medicines === '') {
            $medicines = 'No active medications recorded';
        }

        if ($row['latest_sugar_value'] !== null) {
            $val = rtrim(rtrim(number_format((float)$row['latest_sugar_value'], 1, '.', ''), '0'), '.');
            $typeMap = [
                'fasting'     => 'Fasting',
                'before_meal' => 'Before meal',
                'after_meal'  => 'Post-meal',
                'bedtime'     => 'Bedtime',
                'random'      => 'Random',
            ];
            $rawType = strtolower((string)($row['latest_sugar_type'] ?? 'fasting'));
            $typeLabel = $typeMap[$rawType] ?? ucfirst($rawType);
            $sugarReading = "{$val} mg/dL ({$typeLabel})";
        } else {
            $sugarReading = 'No reading logged';
        }

        return [
            'id'                   => (string)$row['user_id'],
            'patient_name'         => $row['patient_name'] ?? 'Patient',
            'age'                  => (int)($row['age'] ?? 0),
            'last_visit'           => $lastVisit,
            'diagnosis'            => $diagnosis,
            'prescription_summary' => $medicines,
            'sugar_reading'        => $sugarReading,
        ];
    }, $rows);

    sendSuccess('Patient history retrieved.', [
        'count'   => count($history),
        'history' => $history,
    ]);
} catch (Exception $e) {
    sendError('Failed to load patient history: ' . $e->getMessage(), 500);
}
