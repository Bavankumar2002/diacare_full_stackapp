<?php
require_once __DIR__ . '/../backend/middleware/auth_middleware.php';

if (admin_current_user()) {
    header('Location: dashboard.php');
} else {
    header('Location: login.php');
}
exit;
