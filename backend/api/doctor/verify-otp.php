<?php
// =============================================================================
// DiaCare Doctor Backend - Verify Mobile OTP & Issue Doctor JWT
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
$otp   = trim((string)($data['otp'] ?? ''));

if (strlen($phone) !== 10 || !preg_match('/^[6-9]\d{9}$/', $phone)) {
    sendError('Please enter a valid 10-digit mobile number.');
}

if (!preg_match('/^\d{6}$/', $otp)) {
    sendError('Please enter a valid 6-digit OTP.');
}

try {
    $pdo = Database::getConnection();

    // Fetch latest unverified OTP for this phone
    $stmt = $pdo->prepare("
        SELECT id, otp_hash, expires_at, attempts
        FROM doctor_otps
        WHERE phone = :phone AND verified_at IS NULL
        ORDER BY id DESC
        LIMIT 1
    ");
    $stmt->execute([':phone' => $phone]);
    $otpRecord = $stmt->fetch();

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
        $incStmt = $pdo->prepare("UPDATE doctor_otps SET attempts = attempts + 1 WHERE id = :id");
        $incStmt->execute([':id' => $otpRecord['id']]);
        sendError('Invalid OTP. Please check and try again.', 401);
    }

    // Mark OTP as verified
    $markStmt = $pdo->prepare("UPDATE doctor_otps SET verified_at = NOW() WHERE id = :id");
    $markStmt->execute([':id' => $otpRecord['id']]);

    // Find or create doctor record
    $docStmt = $pdo->prepare("SELECT * FROM doctors WHERE phone = :phone LIMIT 1");
    $docStmt->execute([':phone' => $phone]);
    $doctor = $docStmt->fetch();

    if (!$doctor) {
        $insDoc = $pdo->prepare("
            INSERT INTO doctors (country_code, phone, is_profile_complete)
            VALUES (:country_code, :phone, 0)
        ");
        $insDoc->execute([
            ':country_code' => $countryCode,
            ':phone'        => $phone,
        ]);
        $doctorId = (int)$pdo->lastInsertId();

        $docStmt->execute([':phone' => $phone]);
        $doctor = $docStmt->fetch();
    }

    $formattedDoctor = formatDoctorRecord($doctor, $pdo);

    $token = JWT::encode([
        'doctor_id' => (int)$doctor['id'],
        'phone'     => $doctor['phone'],
        'role'      => 'doctor',
    ]);

    sendSuccess('OTP verified successfully.', [
        'token'               => $token,
        'doctor'              => $formattedDoctor,
        'is_profile_complete' => $formattedDoctor['is_profile_complete'],
    ]);
} catch (Exception $e) {
    sendError('OTP verification failed: ' . $e->getMessage(), 500);
}
