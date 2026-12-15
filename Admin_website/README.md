# DiaCare Admin Website

Centralized web administration panel for **DiaCare** (Customer App + Doctor App), built with HTML, CSS, JavaScript, PHP 8+, and MySQL/MariaDB (`diacare_db`).

## URL & Default Credentials
- **Admin Login URL**: `http://localhost/diacare_full_stack/Admin_website/frontend/login.php`
- **Default Username / Email**: `admin` or `admin@diacare.com`
- **Default Password**: `Admin@123` *(change immediately in **Admin Profile** after first sign-in)*

## Non-Destructive Database Migration
`backend/admin_migration.sql` is automatically applied on first connection if `admins` does not exist. It **never** modifies or drops existing tables (`users`, `profiles`, `doctors`, `sugar_readings`, `meals`, `notifications`, etc.) and adds:
1. `admins` — Separate administrator accounts (`password_hash` / `password_verify`).
2. `admin_customer_status` — Non-destructive active/inactive status & admin notes linked to `users.id`.
3. `admin_doctor_status` — Non-destructive doctor approval (`pending`/`approved`/`rejected`) & active status linked to `doctors.id`.
4. `appointments` — Consultation bookings linking `users.id` and `doctors.id` with status & payment tracking.
5. `admin_audit_logs` — Audit trail of administrative actions.

## Security Features
- Separate PHP session (`DIACARE_ADMIN_SESS`) with `HttpOnly` + `SameSite=Lax` cookies and `session_regenerate_id(true)`.
- `password_hash(..., PASSWORD_BCRYPT)` and `password_verify()`.
- CSRF token verification (`X-CSRF-Token` / form token) on all state-changing API requests.
- Prepared PDO statements across all models and endpoints.
- Role-based checks (`super_admin`, `admin`, `moderator`) for destructive actions.
