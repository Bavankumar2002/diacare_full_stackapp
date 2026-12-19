<?php
// =============================================================================
// DiaCare Backend - Create Razorpay Order for DiaCare Plus Premium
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
    sendError(
        'Razorpay is not configured on the server yet. Please set RAZORPAY_KEY_ID and RAZORPAY_KEY_SECRET in backend/config/razorpay.php.',
        503
    );
}

$data = getRequestBody();
$plan = trim((string)($data['plan'] ?? 'premium'));
if ($plan !== 'premium') {
    sendError('Invalid subscription plan.');
}

try {
    $pdo = Database::getConnection();
    ensureSubscriptionSchema($pdo);

    $userStmt = $pdo->prepare("SELECT id, name, email, phone FROM users WHERE id = :id LIMIT 1");
    $userStmt->execute([':id' => $userId]);
    $user = $userStmt->fetch();

    if (!$user) {
        sendError('User not found.', 404);
    }

    $amountPaise = RAZORPAY_PREMIUM_AMOUNT_PAISE;
    $currency = RAZORPAY_CURRENCY;
    $receipt = 'diacare_' . $userId . '_' . time();

    $orderPayload = json_encode([
        'amount'          => $amountPaise,
        'currency'        => $currency,
        'receipt'         => $receipt,
        'payment_capture' => 1,
        'notes'           => [
            'user_id' => (string)$userId,
            'plan'    => $plan,
        ],
    ]);

    $ch = curl_init('https://api.razorpay.com/v1/orders');
    curl_setopt_array($ch, [
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_POST           => true,
        CURLOPT_POSTFIELDS     => $orderPayload,
        CURLOPT_USERPWD        => RAZORPAY_KEY_ID . ':' . RAZORPAY_KEY_SECRET,
        CURLOPT_HTTPHEADER     => ['Content-Type: application/json'],
        CURLOPT_TIMEOUT        => 20,
    ]);

    $responseBody = curl_exec($ch);
    $curlError = curl_error($ch);
    $httpCode = (int)curl_getinfo($ch, CURLINFO_HTTP_CODE);
    curl_close($ch);

    if ($responseBody === false || !empty($curlError)) {
        sendError('Failed to connect to Razorpay: ' . $curlError, 502);
    }

    $orderData = json_decode($responseBody, true);
    if ($httpCode < 200 || $httpCode >= 300 || empty($orderData['id'])) {
        $rpMessage = $orderData['error']['description'] ?? $orderData['error']['reason'] ?? 'Razorpay order creation failed.';
        sendError($rpMessage, 502);
    }

    $orderId = (string)$orderData['id'];

    $insertStmt = $pdo->prepare("
        INSERT INTO payments (user_id, razorpay_order_id, amount_paise, currency, plan, status)
        VALUES (:user_id, :order_id, :amount_paise, :currency, :plan, 'created')
    ");
    $insertStmt->execute([
        ':user_id'      => $userId,
        ':order_id'     => $orderId,
        ':amount_paise' => $amountPaise,
        ':currency'     => $currency,
        ':plan'         => $plan,
    ]);

    sendSuccess('Razorpay order created successfully.', [
        'order_id'    => $orderId,
        'amount'      => $amountPaise,
        'currency'    => $currency,
        'key_id'      => RAZORPAY_KEY_ID,
        'name'        => 'DiaCare Plus',
        'description' => 'Monthly Premium Subscription (50% Festive Offer)',
        'prefill'     => [
            'name'    => (string)($user['name'] ?? ''),
            'email'   => (string)($user['email'] ?? ''),
            'contact' => (string)($user['phone'] ?? ''),
        ],
    ]);
} catch (Throwable $e) {
    sendError('Order creation error: ' . $e->getMessage(), 500);
}
