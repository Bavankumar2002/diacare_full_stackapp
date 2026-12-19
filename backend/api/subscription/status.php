<?php
// =============================================================================
// DiaCare Backend - Get User Subscription Status
// =============================================================================

require_once __DIR__ . '/../../config/db.php';
require_once __DIR__ . '/../../config/razorpay.php';
require_once __DIR__ . '/../../utils/response.php';
require_once __DIR__ . '/../../utils/jwt.php';

$auth = requireAuth();
$userId = (int)$auth['user_id'];

try {
    $pdo = Database::getConnection();
    $state = getUserSubscriptionState($pdo, $userId);

    sendSuccess('Subscription status retrieved.', $state);
} catch (Throwable $e) {
    sendError('Failed to fetch subscription status: ' . $e->getMessage(), 500);
}
