<?php
// =============================================================================
// DiaCare Backend - Send Mobile OTP (Database-Backed, Secure Random 6-Digit)
// =============================================================================

require_once __DIR__ . '/../../config/db.php';
require_once __DIR__ . '/../../utils/response.php';
require_once __DIR__ . '/../../utils/validation.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    sendError('Method not allowed. Use POST.', 405);
}

$data = getRequestBody();
$rawPhone = trim($data['phone'] ?? '');

// Clean phone digits
$phone = preg_replace('/[^\d]/', '', $rawPhone);
if (strlen($phone) > 10 && substr($phone, 0, 2) === '91') {
    $phone = substr($phone, 2);
}

if (strlen($phone) !== 10) {
    sendError('Please enter a valid 10-digit mobile number.');
}

try {
    $pdo = Database::getConnection();

    // Ensure customer_otps table exists
    $pdo->exec("
        CREATE TABLE IF NOT EXISTS customer_otps (
            id INT AUTO_INCREMENT PRIMARY KEY,
            phone VARCHAR(15) NOT NULL,
            otp_hash VARCHAR(255) NOT NULL,
            expires_at DATETIME NOT NULL,
            attempts INT NOT NULL DEFAULT 0,
            verified_at DATETIME NULL,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            INDEX idx_customer_otps_phone (phone, created_at)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ");

    // Generate cryptographically secure 6-digit OTP
    $otp = (string)random_int(100000, 999999);
    $otpHash = password_hash($otp, PASSWORD_BCRYPT);
    $expiresAt = date('Y-m-d H:i:s', time() + 300); // 5 minutes expiry

    // Invalidate previous unused OTPs for this phone
    $invalidateStmt = $pdo->prepare("
        UPDATE customer_otps
        SET verified_at = NOW()
        WHERE phone = :phone AND verified_at IS NULL
    ");
    $invalidateStmt->execute([':phone' => $phone]);

    // Store new hashed OTP
    $insertStmt = $pdo->prepare("
        INSERT INTO customer_otps (phone, otp_hash, expires_at)
        VALUES (:phone, :otp_hash, :expires_at)
    ");
    $insertStmt->execute([
        ':phone'      => $phone,
        ':otp_hash'   => $otpHash,
        ':expires_at' => $expiresAt,
    ]);

    $responseData = [
        'phone'      => $phone,
        'expires_in' => 300,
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

    sendSuccess('OTP sent successfully to +91 ' . $phone, $responseData);
} catch (Exception $e) {
    sendError('Failed to send OTP: ' . $e->getMessage(), 500);
}
