<?php
// =============================================================================
// DiaCare Admin Auth - Session & CSRF Info Endpoint (GET)
// =============================================================================

require_once __DIR__ . '/../middleware/auth_middleware.php';

$admin = admin_current_user();
if (!$admin) {
    ResponseHelper::error('Not authenticated.', 401);
}

ResponseHelper::success('Session active.', [
    'admin'      => $admin,
    'csrf_token' => admin_csrf_token(),
]);
