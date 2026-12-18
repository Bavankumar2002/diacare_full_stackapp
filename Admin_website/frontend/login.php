<?php
require_once __DIR__ . '/../backend/middleware/auth_middleware.php';

if (admin_current_user()) {
    header('Location: dashboard.php');
    exit;
}

AdminDatabase::getConnection();
$csrfToken = admin_csrf_token();
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Sign In — <?= admin_escape(ADMIN_APP_NAME) ?></title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
    <link rel="stylesheet" href="assets/css/admin.css?v=<?= @filemtime(__DIR__ . '/assets/css/admin.css') ?: time() ?>">
</head>
<body class="login-body">
    <div class="login-orb one"></div>
    <div class="login-orb two"></div>

    <div class="login-wrapper">
        <div class="login-brand-panel">
            <div class="brand-badge">
                <span class="brand-dot"></span>
                <span>DIACARE CLINICAL SUITE</span>
            </div>
            <h1>DiaCare<span>.</span> Admin</h1>
            <p>Centralized clinical operations for Patient Diabetes Tracking, Doctor Verification, and Consultation Management.</p>
            <ul class="brand-features">
                <li>Real-time Customer &amp; Glucose Telemetry</li>
                <li>Doctor Onboarding, Timings &amp; Approvals</li>
                <li>Appointment Scheduling &amp; Audit Trails</li>
            </ul>
        </div>

        <div class="login-card">
            <div class="login-card-header">
                <div class="login-logo-pill">DC</div>
                <h2>Administrator Sign In</h2>
                <p>Enter your admin credentials to access the control panel.</p>
            </div>

            <div id="loginError" class="alert alert-error hidden"></div>

            <form id="adminLoginForm" autocomplete="on">
                <input type="hidden" name="csrf_token" value="<?= admin_escape($csrfToken) ?>">

                <div class="form-group">
                    <label for="identifier">Username or Email</label>
                    <input type="text" id="identifier" name="identifier" placeholder="admin or admin@diacare.com" required autofocus>
                </div>

                <div class="form-group">
                    <label for="password">Password</label>
                    <div class="pw-wrap">
                        <input type="password" id="password" name="password" placeholder="Enter your password" required>
                        <button type="button" class="pw-toggle" id="togglePwBtn">Show</button>
                    </div>
                </div>

                <button type="submit" id="loginBtn" class="btn btn-primary btn-block">
                    <span class="btn-text">Sign In to Admin Panel</span>
                    <span class="spinner hidden"></span>
                </button>
            </form>

            <div class="login-footer">
                <span>Protected by PHP Session &amp; CSRF Verification</span>
            </div>
        </div>
    </div>

    <script>
        const BASE_PATH = <?= json_encode(ADMIN_BASE_PATH) ?>;
        const pwInput = document.getElementById('password');
        const togglePwBtn = document.getElementById('togglePwBtn');
        togglePwBtn.addEventListener('click', () => {
            const isHidden = pwInput.type === 'password';
            pwInput.type = isHidden ? 'text' : 'password';
            togglePwBtn.textContent = isHidden ? 'Hide' : 'Show';
        });

        document.getElementById('adminLoginForm').addEventListener('submit', async (e) => {
            e.preventDefault();
            const btn = document.getElementById('loginBtn');
            const errBox = document.getElementById('loginError');
            errBox.classList.add('hidden');
            btn.disabled = true;
            btn.querySelector('.spinner').classList.remove('hidden');

            try {
                const formData = new FormData(e.target);
                const payload = Object.fromEntries(formData.entries());
                const res = await fetch(`${BASE_PATH}/backend/auth/login.php`, {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json', 'Accept': 'application/json' },
                    body: JSON.stringify(payload)
                });
                const rawText = await res.text();
                let json = null;
                try {
                    json = JSON.parse(rawText);
                } catch (_) {
                    throw new Error(`Server returned invalid response (HTTP ${res.status}). Check backend URL/PHP logs.`);
                }
                if (!res.ok || json.status !== 'success') {
                    throw new Error(json.message || 'Authentication failed.');
                }
                window.location.href = `${BASE_PATH}/frontend/dashboard.php`;
            } catch (err) {
                errBox.textContent = err.message;
                errBox.classList.remove('hidden');
            } finally {
                btn.disabled = false;
                btn.querySelector('.spinner').classList.add('hidden');
            }
        });
    </script>
</body>
</html>
