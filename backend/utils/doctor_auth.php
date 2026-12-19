<?php
// =============================================================================
// DiaCare Backend - Doctor Authentication Middleware
// =============================================================================

require_once __DIR__ . '/jwt.php';

/**
 * Enforce authentication on protected Doctor API endpoints.
 * Returns decoded JWT payload containing doctor_id, phone, role.
 */
function requireDoctorAuth(): array {
    $token = getBearerToken();
    if (!$token) {
        sendError('Authorization token is missing. Please log in.', 401);
    }

    $payload = JWT::decode($token);
    if (!$payload || !isset($payload['doctor_id']) || ($payload['role'] ?? '') !== 'doctor') {
        sendError('Invalid or expired doctor authorization token.', 401);
    }

    return $payload;
}

/**
 * Normalize a 10-digit Indian/local mobile number.
 */
function normalizeDoctorPhone(string $rawPhone): string {
    $digits = preg_replace('/[^\d]/', '', trim($rawPhone));
    if (strlen($digits) === 12 && substr($digits, 0, 2) === '91') {
        $digits = substr($digits, 2);
    } elseif (strlen($digits) === 11 && substr($digits, 0, 1) === '0') {
        $digits = substr($digits, 1);
    }
    return $digits;
}

/**
 * Format doctor row for JSON API response.
 */
function formatDoctorRecord(array $row, ?PDO $pdo = null): array {
    $daysRaw = trim((string)($row['available_days'] ?? ''));
    $daysList = $daysRaw !== '' ? array_values(array_filter(array_map('trim', explode(',', $daysRaw)))) : [];

    $approvalStatus = $row['approval_status'] ?? null;
    $rejectionReason = $row['rejection_reason'] ?? null;

    if ($approvalStatus === null && $pdo !== null && isset($row['id'])) {
        try {
            $st = $pdo->prepare("SELECT approval_status, rejection_reason FROM admin_doctor_status WHERE doctor_id = ? LIMIT 1");
            $st->execute([(int)$row['id']]);
            $ads = $st->fetch();
            if ($ads) {
                $approvalStatus = $ads['approval_status'] ?? 'pending';
                $rejectionReason = $ads['rejection_reason'] ?? null;
            }
        } catch (Throwable $e) {
            // admin_doctor_status table may not exist yet
        }
    }

    if ($approvalStatus === null) {
        $approvalStatus = 'pending';
    }

    return [
        'id'                  => (int)$row['id'],
        'country_code'        => $row['country_code'] ?? '+91',
        'phone'               => $row['phone'],
        'name'                => $row['name'] ?? '',
        'hospital_name'       => $row['hospital_name'] ?? '',
        'city'                => $row['city'] ?? '',
        'pincode'             => $row['pincode'] ?? '',
        'specialization'      => $row['specialization'] ?? '',
        'morning_from'        => $row['morning_from'] ?? '',
        'morning_to'          => $row['morning_to'] ?? '',
        'evening_from'        => $row['evening_from'] ?? '',
        'evening_to'          => $row['evening_to'] ?? '',
        'available_days'      => $daysList,
        'alt_phone'           => $row['alt_phone'] ?? '',
        'no_alt_phone'        => (bool)$row['no_alt_phone'],
        'profile_photo'       => $row['profile_photo'] ?? '',
        'id_proof_photo'      => $row['id_proof_photo'] ?? '',
        'approval_status'     => (string)$approvalStatus,
        'rejection_reason'    => $rejectionReason ? (string)$rejectionReason : '',
        'is_profile_complete' => (bool)$row['is_profile_complete'],
        'created_at'          => $row['created_at'] ?? null,
        'updated_at'          => $row['updated_at'] ?? null,
    ];
}

/**
 * Ensure consultation_requests has schedule date/time columns.
 */
function ensureConsultationScheduleSchema(PDO $pdo): void {
    static $done = false;
    if ($done) {
        return;
    }

    $existingCols = $pdo->query("SHOW COLUMNS FROM `consultation_requests`")->fetchAll(PDO::FETCH_COLUMN);
    $alters = [
        'scheduled_date'       => "ALTER TABLE `consultation_requests` ADD COLUMN `scheduled_date` DATE NULL DEFAULT NULL AFTER `doctor_notes`",
        'scheduled_start_time' => "ALTER TABLE `consultation_requests` ADD COLUMN `scheduled_start_time` TIME NULL DEFAULT NULL AFTER `scheduled_date`",
        'scheduled_end_time'   => "ALTER TABLE `consultation_requests` ADD COLUMN `scheduled_end_time` TIME NULL DEFAULT NULL AFTER `scheduled_start_time`",
    ];

    foreach ($alters as $col => $sql) {
        if (!in_array($col, $existingCols, true)) {
            $pdo->exec($sql);
        }
    }

    $done = true;
}

/**
 * Format scheduled date and time window for display.
 */
function formatScheduleLabel(?string $date, ?string $startTime, ?string $endTime): string {
    $d = trim((string)$date);
    $s = trim((string)$startTime);
    $e = trim((string)$endTime);
    if ($d === '' || $s === '') {
        return '';
    }

    $dateFormatted = date('d M Y', strtotime($d));
    $startFormatted = date('h:i A', strtotime($d . ' ' . $s));
    if ($e !== '') {
        $endFormatted = date('h:i A', strtotime($d . ' ' . $e));
        return "{$dateFormatted} • {$startFormatted} - {$endFormatted}";
    }
    return "{$dateFormatted} • {$startFormatted}";
}
