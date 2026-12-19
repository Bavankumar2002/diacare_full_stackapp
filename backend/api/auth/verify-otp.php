<?php
// =============================================================================
// DiaCare Backend - Verify Mobile OTP & Auto Login/Register
// =============================================================================

require_once __DIR__ . '/../../config/db.php';
require_once __DIR__ . '/../../config/razorpay.php';
require_once __DIR__ . '/../../utils/response.php';
require_once __DIR__ . '/../../utils/jwt.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    sendError('Method not allowed. Use POST.', 405);
}

$data = getRequestBody();
$rawPhone = trim($data['phone'] ?? '');
$otp      = trim((string)($data['otp'] ?? ''));

$phone = preg_replace('/[^\d]/', '', $rawPhone);
if (strlen($phone) > 10 && substr($phone, 0, 2) === '91') {
    $phone = substr($phone, 2);
}

if (strlen($phone) !== 10) {
    sendError('Please enter a valid 10-digit mobile number.');
}

if (!preg_match('/^\d{6}$/', $otp)) {
    sendError('Please enter a valid 6-digit OTP.');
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

    // Fetch latest unverified OTP for this phone
    $stmtOtp = $pdo->prepare("
        SELECT id, otp_hash, expires_at, attempts
        FROM customer_otps
        WHERE phone = :phone AND verified_at IS NULL
        ORDER BY id DESC
        LIMIT 1
    ");
    $stmtOtp->execute([':phone' => $phone]);
    $otpRecord = $stmtOtp->fetch();

    if (!$otpRecord) {
        sendError('No active OTP found. Please request a new OTP.', 401);
    }

    if ((int)$otpRecord['attempts'] >= 5) {
        sendError('Too many failed attempts. Please request a new OTP.', 429);
    }

    if (strtotime($otpRecord['expires_at']) < time()) {
        sendError('OTP has expired. Please request a new OTP.', 401);
    }

    if (!password_verify($otp, $otpRecord['otp_hash'])) {
        $incStmt = $pdo->prepare("UPDATE customer_otps SET attempts = attempts + 1 WHERE id = :id");
        $incStmt->execute([':id' => $otpRecord['id']]);
        sendError('Invalid OTP. Please check and try again.', 401);
    }

    // Mark OTP as verified
    $markStmt = $pdo->prepare("UPDATE customer_otps SET verified_at = NOW() WHERE id = :id");
    $markStmt->execute([':id' => $otpRecord['id']]);

    // Check if user with this phone exists
    $stmt = $pdo->prepare("SELECT id, name, email, phone FROM users WHERE phone = :phone LIMIT 1");
    $stmt->execute([':phone' => $phone]);
    $user = $stmt->fetch();

    if (!$user) {
        // Create new patient account automatically
        $email = $phone . '@diacare.app';
        $defaultName = 'Patient ' . substr($phone, -4);
        $passwordHash = password_hash('otp_' . $phone, PASSWORD_BCRYPT);

        $insertStmt = $pdo->prepare("
            INSERT INTO users (name, email, phone, password_hash)
            VALUES (:name, :email, :phone, :password_hash)
        ");
        $insertStmt->execute([
            ':name'          => $defaultName,
            ':email'         => $email,
            ':phone'         => $phone,
            ':password_hash' => $passwordHash
        ]);

        $userId = (int)$pdo->lastInsertId();
        $user = [
            'id'    => $userId,
            'name'  => $defaultName,
            'email' => $email,
            'phone' => $phone
        ];
    }

    // Check if profile details already exist for this user
    $profStmt = $pdo->prepare("SELECT * FROM profiles WHERE user_id = :user_id LIMIT 1");
    $profStmt->execute([':user_id' => $user['id']]);
    $profile = $profStmt->fetch();

    $hasProfile = ($profile !== false && !empty($profile['full_name']));

    // Generate JWT Auth Token
    $tokenPayload = [
        'user_id' => (int)$user['id'],
        'email'   => $user['email'],
        'name'    => $user['name']
    ];
    $token = JWT::encode($tokenPayload);
    $subscription = getUserSubscriptionState($pdo, (int)$user['id']);

    sendSuccess('OTP verified successfully. Welcome to DiaCare!', [
        'token'             => $token,
        'is_premium'        => $subscription['is_premium'],
        'subscription_plan' => $subscription['subscription_plan'],
        'premium_until'     => $subscription['premium_until'],
        'user'              => [
            'id'                => (int)$user['id'],
            'name'              => $user['name'],
            'email'             => $user['email'],
            'phone'             => $user['phone'],
            'is_premium'        => $subscription['is_premium'],
            'subscription_plan' => $subscription['subscription_plan'],
            'premium_until'     => $subscription['premium_until'],
        ],
        'has_profile'       => $hasProfile,
        'profile'           => $hasProfile ? $profile : null
    ]);

} catch (Exception $e) {
    sendError('OTP verification failed: ' . $e->getMessage(), 500);
}
