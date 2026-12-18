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
function formatDoctorRecord(array $row): array {
    $daysRaw = trim((string)($row['available_days'] ?? ''));
    $daysList = $daysRaw !== '' ? array_values(array_filter(array_map('trim', explode(',', $daysRaw)))) : [];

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
        'is_profile_complete' => (bool)$row['is_profile_complete'],
        'created_at'          => $row['created_at'] ?? null,
        'updated_at'          => $row['updated_at'] ?? null,
    ];
}
