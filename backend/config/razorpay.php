<?php
// =============================================================================
// DiaCare Backend - Razorpay Payment Gateway Configuration & Schema Helper
// =============================================================================
// Set your Razorpay Test/Live credentials via environment variables or replace
// the fallback strings below with your keys from https://dashboard.razorpay.com/
// =============================================================================

define('RAZORPAY_KEY_ID', getenv('RAZORPAY_KEY_ID') ?: 'rzp_test_YOUR_KEY_ID');
define('RAZORPAY_KEY_SECRET', getenv('RAZORPAY_KEY_SECRET') ?: 'YOUR_KEY_SECRET');
define('RAZORPAY_PREMIUM_AMOUNT_PAISE', 15000); // ₹150.00 (50% Festive Offer)
define('RAZORPAY_CURRENCY', 'INR');

function isRazorpayConfigured(): bool {
    return !empty(RAZORPAY_KEY_ID)
        && !empty(RAZORPAY_KEY_SECRET)
        && RAZORPAY_KEY_ID !== 'rzp_test_YOUR_KEY_ID'
        && RAZORPAY_KEY_SECRET !== 'YOUR_KEY_SECRET';
}

/**
 * Ensure users subscription columns and payments table exist.
 */
function ensureSubscriptionSchema(PDO $pdo): void {
    static $done = false;
    if ($done) {
        return;
    }

    $columns = [
        'is_premium'        => "ALTER TABLE `users` ADD COLUMN `is_premium` TINYINT(1) NOT NULL DEFAULT 0 AFTER `phone`",
        'subscription_plan' => "ALTER TABLE `users` ADD COLUMN `subscription_plan` VARCHAR(50) NOT NULL DEFAULT 'free' AFTER `is_premium`",
        'premium_until'     => "ALTER TABLE `users` ADD COLUMN `premium_until` DATETIME NULL DEFAULT NULL AFTER `subscription_plan`",
    ];

    $existingCols = $pdo->query("SHOW COLUMNS FROM `users`")->fetchAll(PDO::FETCH_COLUMN);

    foreach ($columns as $col => $alterSql) {
        if (!in_array($col, $existingCols, true)) {
            $pdo->exec($alterSql);
        }
    }

    $pdo->exec("
        CREATE TABLE IF NOT EXISTS `payments` (
            `id` INT AUTO_INCREMENT PRIMARY KEY,
            `user_id` INT NOT NULL,
            `razorpay_order_id` VARCHAR(100) NOT NULL UNIQUE,
            `razorpay_payment_id` VARCHAR(100) NULL DEFAULT NULL,
            `razorpay_signature` VARCHAR(255) NULL DEFAULT NULL,
            `amount_paise` INT NOT NULL,
            `currency` VARCHAR(10) NOT NULL DEFAULT 'INR',
            `plan` VARCHAR(50) NOT NULL DEFAULT 'premium',
            `status` ENUM('created', 'paid', 'failed') NOT NULL DEFAULT 'created',
            `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            `updated_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            INDEX `idx_payments_user` (`user_id`),
            CONSTRAINT `fk_payments_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ");

    $done = true;
}

/**
 * Fetch and normalize a user's current subscription status.
 */
function getUserSubscriptionState(PDO $pdo, int $userId): array {
    ensureSubscriptionSchema($pdo);

    $stmt = $pdo->prepare("
        SELECT is_premium, subscription_plan, premium_until
        FROM users
        WHERE id = :id
        LIMIT 1
    ");
    $stmt->execute([':id' => $userId]);
    $row = $stmt->fetch();

    if (!$row) {
        return [
            'is_premium'        => false,
            'subscription_plan' => 'free',
            'premium_until'     => null,
        ];
    }

    $isPremium = ((int)($row['is_premium'] ?? 0)) === 1;
    $plan = (string)($row['subscription_plan'] ?? 'free');
    $premiumUntil = $row['premium_until'] ?? null;

    if ($isPremium && !empty($premiumUntil) && strtotime($premiumUntil) < time()) {
        $expireStmt = $pdo->prepare("
            UPDATE users
            SET is_premium = 0, subscription_plan = 'free'
            WHERE id = :id
        ");
        $expireStmt->execute([':id' => $userId]);
        $isPremium = false;
        $plan = 'free';
    }

    return [
        'is_premium'        => $isPremium,
        'subscription_plan' => $isPremium ? 'premium' : ($plan ?: 'free'),
        'premium_until'     => $premiumUntil,
    ];
}
