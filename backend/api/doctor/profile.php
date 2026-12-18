<?php
// =============================================================================
// DiaCare Doctor Backend - Get / Update Doctor Profile
// =============================================================================

require_once __DIR__ . '/../../config/db.php';
require_once __DIR__ . '/../../utils/response.php';
require_once __DIR__ . '/../../utils/doctor_auth.php';

$auth = requireDoctorAuth();
$doctorId = (int)$auth['doctor_id'];

$allowedSpecializations = [
    'General Physician',
    'Cardiologist',
    'Dermatologist',
    'Neurologist',
    'Orthopedic',
    'Pediatrician',
    'Gynecologist',
    'Dentist',
    'Psychiatrist',
    'Ophthalmologist',
    'ENT Specialist',
    'Other',
];

$allowedDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

try {
    $pdo = Database::getConnection();

    if ($_SERVER['REQUEST_METHOD'] === 'GET') {
        $stmt = $pdo->prepare("SELECT * FROM doctors WHERE id = :id LIMIT 1");
        $stmt->execute([':id' => $doctorId]);
        $doctor = $stmt->fetch();

        if (!$doctor) {
            sendError('Doctor profile not found.', 404);
        }

        sendSuccess('Doctor profile retrieved.', [
            'doctor' => formatDoctorRecord($doctor, $pdo),
        ]);
    }

    if ($_SERVER['REQUEST_METHOD'] === 'POST') {
        $data = getRequestBody();

        $name           = trim((string)($data['name'] ?? ''));
        $hospitalName   = trim((string)($data['hospital_name'] ?? ''));
        $specialization = trim((string)($data['specialization'] ?? ''));
        $morningFrom    = trim((string)($data['morning_from'] ?? ''));
        $morningTo      = trim((string)($data['morning_to'] ?? ''));
        $eveningFrom    = trim((string)($data['evening_from'] ?? ''));
        $eveningTo      = trim((string)($data['evening_to'] ?? ''));
        $noAltPhone     = !empty($data['no_alt_phone']);
        $rawAltPhone    = trim((string)($data['alt_phone'] ?? ''));
        $rawDays        = $data['available_days'] ?? [];

        if ($name === '' || strlen($name) < 2) {
            sendError('Doctor Name is required (minimum 2 characters).');
        }
        if ($hospitalName === '' || strlen($hospitalName) < 2) {
            sendError('Working Hospital Name is required.');
        }
        if ($specialization === '' || strlen($specialization) < 2 || strlen($specialization) > 100) {
            sendError('Please provide a valid specialization (2–100 characters).');
        }

        // Validate available days
        if (is_string($rawDays)) {
            $rawDays = array_filter(array_map('trim', explode(',', $rawDays)));
        }
        if (!is_array($rawDays) || count($rawDays) === 0) {
            sendError('Please select at least one available consultation day.');
        }
        $cleanDays = [];
        foreach ($rawDays as $d) {
            $day = trim((string)$d);
            if (in_array($day, $allowedDays, true) && !in_array($day, $cleanDays, true)) {
                $cleanDays[] = $day;
            }
        }
        if (count($cleanDays) === 0) {
            sendError('Please select valid consultation days.');
        }

        // Validate 12-hour AM/PM time format
        $timeRegex = '/^(0?[1-9]|1[0-2]):[0-5]\d\s?(AM|PM)$/i';
        $hasMorning = ($morningFrom !== '' || $morningTo !== '');
        $hasEvening = ($eveningFrom !== '' || $eveningTo !== '');

        if (!$hasMorning && !$hasEvening) {
            sendError('Please provide at least Morning or Evening/Night consultation timing.');
        }
        if ($hasMorning && (!preg_match($timeRegex, $morningFrom) || !preg_match($timeRegex, $morningTo))) {
            sendError('Morning consultation timing must be in 12-hour AM/PM format (e.g. 09:00 AM).');
        }
        if ($hasEvening && (!preg_match($timeRegex, $eveningFrom) || !preg_match($timeRegex, $eveningTo))) {
            sendError('Evening/Night consultation timing must be in 12-hour AM/PM format (e.g. 06:00 PM).');
        }

        // Validate alternative mobile number
        $altPhone = '';
        if (!$noAltPhone && $rawAltPhone !== '') {
            $altDigits = normalizeDoctorPhone($rawAltPhone);
            if (strlen($altDigits) !== 10 || !preg_match('/^[6-9]\d{9}$/', $altDigits)) {
                sendError('Alternative mobile number must be a valid 10-digit number.');
            }
            $altPhone = $altDigits;
        }

        $updStmt = $pdo->prepare("
            UPDATE doctors SET
                name = :name,
                hospital_name = :hospital_name,
                specialization = :specialization,
                morning_from = :morning_from,
                morning_to = :morning_to,
                evening_from = :evening_from,
                evening_to = :evening_to,
                available_days = :available_days,
                alt_phone = :alt_phone,
                no_alt_phone = :no_alt_phone,
                is_profile_complete = 1
            WHERE id = :id
        ");
        $updStmt->execute([
            ':name'           => $name,
            ':hospital_name'  => $hospitalName,
            ':specialization' => $specialization,
            ':morning_from'   => $morningFrom !== '' ? strtoupper($morningFrom) : null,
            ':morning_to'     => $morningTo !== '' ? strtoupper($morningTo) : null,
            ':evening_from'   => $eveningFrom !== '' ? strtoupper($eveningFrom) : null,
            ':evening_to'     => $eveningTo !== '' ? strtoupper($eveningTo) : null,
            ':available_days' => implode(',', $cleanDays),
            ':alt_phone'      => $altPhone !== '' ? $altPhone : null,
            ':no_alt_phone'   => $noAltPhone ? 1 : 0,
            ':id'             => $doctorId,
        ]);

        // Ensure newly completed doctor profiles start as pending approval if not yet reviewed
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

        sendSuccess('Doctor profile saved successfully.', [
            'doctor' => formatDoctorRecord($updatedDoctor, $pdo),
        ]);
    }

    sendError('Method not allowed. Use GET or POST.', 405);
} catch (Exception $e) {
    sendError('Doctor profile error: ' . $e->getMessage(), 500);
}
