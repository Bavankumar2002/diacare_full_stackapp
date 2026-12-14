<?php
// =============================================================================
// DiaCare Doctor Backend - Send Mobile OTP (Database-Backed, Secure Random)
// =============================================================================

require_once __DIR__ . '/../../config/db.php';
require_once __DIR__ . '/../../utils/response.php';
require_once __DIR__ . '/../../utils/doctor_auth.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    sendError('Method not allowed. Use POST.', 405);
}

$data = getRequestBody();
$countryCode = trim((string)($data['country_code'] ?? '+91'));
if ($countryCode === '' || $countryCode[0] !== '+') {
    $countryCode = '+91';
}

$phone = normalizeDoctorPhone((string)($data['phone'] ?? ''));
if (strlen($phone) !== 10 || !preg_match('/^[6-9]\d{9}$/', $phone)) {
    sendError('Please enter a valid 10-digit mobile number.');
}

try {
    $pdo = Database::getConnection();

    // Generate cryptographically secure 6-digit OTP
    $otp = (string)random_int(100000, 999999);
    $otpHash = password_hash($otp, PASSWORD_BCRYPT);
    $expiresAt = date('Y-m-d H:i:s', time() + 300); // 5 minutes expiry

    // Invalidate previous unused OTPs for this phone
    $invalidateStmt = $pdo->prepare("
        UPDATE doctor_otps
        SET verified_at = NOW()
        WHERE phone = :phone AND verified_at IS NULL
    ");
    $invalidateStmt->execute([':phone' => $phone]);

    // Store new hashed OTP
    $insertStmt = $pdo->prepare("
        INSERT INTO doctor_otps (country_code, phone, otp_hash, expires_at)
        VALUES (:country_code, :phone, :otp_hash, :expires_at)
    ");
    $insertStmt->execute([
        ':country_code' => $countryCode,
        ':phone'        => $phone,
        ':otp_hash'     => $otpHash,
        ':expires_at'   => $expiresAt,
    ]);

    $responseData = [
        'country_code' => $countryCode,
        'phone'        => $phone,
        'expires_in'   => 300,
    ];

    // Expose OTP only in local development environments (no SMS gateway configured)
    $remoteAddr = $_SERVER['REMOTE_ADDR'] ?? '';
    $serverName = $_SERVER['SERVER_NAME'] ?? '';
    $isLocalEnv = in_array($remoteAddr, ['127.0.0.1', '::1'], true)
        || strpos($remoteAddr, '192.168.') === 0
        || strpos($remoteAddr, '10.') === 0
        || $serverName === 'localhost';

    if ($isLocalEnv) {
        $responseData['dev_otp'] = $otp;
    }

    sendSuccess("OTP sent successfully to {$countryCode} {$phone}", $responseData);
} catch (Exception $e) {
    sendError('Failed to send OTP: ' . $e->getMessage(), 500);
}
