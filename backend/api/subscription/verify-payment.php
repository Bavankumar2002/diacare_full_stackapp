<?php
// =============================================================================
// DiaCare Backend - Verify Razorpay Payment Signature & Activate Premium
// =============================================================================

require_once __DIR__ . '/../../config/db.php';
require_once __DIR__ . '/../../config/razorpay.php';
require_once __DIR__ . '/../../utils/response.php';
require_once __DIR__ . '/../../utils/jwt.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    sendError('Method not allowed. Use POST.', 405);
}

$auth = requireAuth();
$userId = (int)$auth['user_id'];

if (!isRazorpayConfigured()) {
    sendError('Razorpay is not configured on the server.', 503);
}

$data = getRequestBody();
$orderId   = trim((string)($data['razorpay_order_id'] ?? ''));
$paymentId = trim((string)($data['razorpay_payment_id'] ?? ''));
$signature = trim((string)($data['razorpay_signature'] ?? ''));

if ($orderId === '' || $paymentId === '' || $signature === '') {
    sendError('Missing Razorpay payment verification parameters.');
}

try {
    $pdo = Database::getConnection();
    ensureSubscriptionSchema($pdo);

    $stmt = $pdo->prepare("
        SELECT id, user_id, plan, status
        FROM payments
        WHERE razorpay_order_id = :order_id AND user_id = :user_id
        LIMIT 1
    ");
    $stmt->execute([
        ':order_id' => $orderId,
        ':user_id'  => $userId,
    ]);
    $paymentRow = $stmt->fetch();

    if (!$paymentRow) {
        sendError('Payment order not found for this user.', 404);
    }

    $expectedSignature = hash_hmac('sha256', $orderId . '|' . $paymentId, RAZORPAY_KEY_SECRET);
    if (!hash_equals($expectedSignature, $signature)) {
        $failStmt = $pdo->prepare("
            UPDATE payments
            SET razorpay_payment_id = :payment_id,
                razorpay_signature = :signature,
                status = 'failed'
            WHERE id = :id
        ");
        $failStmt->execute([
            ':payment_id' => $paymentId,
            ':signature'  => $signature,
            ':id'         => $paymentRow['id'],
        ]);
        sendError('Invalid payment signature. Verification failed.', 400);
    }

    $pdo->beginTransaction();

    $updatePayStmt = $pdo->prepare("
        UPDATE payments
        SET razorpay_payment_id = :payment_id,
            razorpay_signature = :signature,
            status = 'paid'
        WHERE id = :id
    ");
    $updatePayStmt->execute([
        ':payment_id' => $paymentId,
        ':signature'  => $signature,
        ':id'         => $paymentRow['id'],
    ]);

    $premiumUntil = date('Y-m-d H:i:s', strtotime('+30 days'));
    $updateUserStmt = $pdo->prepare("
        UPDATE users
        SET is_premium = 1,
            subscription_plan = 'premium',
            premium_until = :premium_until
        WHERE id = :user_id
    ");
    $updateUserStmt->execute([
        ':premium_until' => $premiumUntil,
        ':user_id'       => $userId,
    ]);

    $pdo->commit();

    sendSuccess('Payment verified. DiaCare Plus Premium is now active!', [
        'is_premium'          => true,
        'subscription_plan'   => 'premium',
        'premium_until'       => $premiumUntil,
        'razorpay_payment_id' => $paymentId,
    ]);
} catch (Throwable $e) {
    if (isset($pdo) && $pdo->inTransaction()) {
        $pdo->rollBack();
    }
    sendError('Payment verification failed: ' . $e->getMessage(), 500);
}
