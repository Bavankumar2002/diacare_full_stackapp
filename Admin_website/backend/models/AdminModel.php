<?php
// =============================================================================
// DiaCare Admin - AdminModel (Profile, Password & Audit Logging)
// =============================================================================

class AdminModel {
    public static function logAction(
        PDO $pdo,
        ?int $adminId,
        string $action,
        string $targetType,
        ?int $targetId = null,
        ?string $details = null
    ): void {
        try {
            $ip = $_SERVER['REMOTE_ADDR'] ?? null;
            $stmt = $pdo->prepare(
                "INSERT INTO admin_audit_logs (admin_id, action, target_type, target_id, details, ip_address)
                 VALUES (?, ?, ?, ?, ?, ?)"
            );
            $stmt->execute([$adminId, $action, $targetType, $targetId, $details, $ip]);
        } catch (Throwable) {
            // Do not break primary action if audit logging fails
        }
    }

    public static function getById(PDO $pdo, int $id): ?array {
        $stmt = $pdo->prepare(
            "SELECT id, username, email, full_name, role, is_active, last_login_at, created_at, updated_at
             FROM admins WHERE id = ?"
        );
        $stmt->execute([$id]);
        $row = $stmt->fetch();
        return $row ?: null;
    }

    public static function updateProfile(PDO $pdo, int $id, string $fullName, string $email, string $username): array {
        $stmt = $pdo->prepare(
            "SELECT id FROM admins WHERE (email = ? OR username = ?) AND id != ? LIMIT 1"
        );
        $stmt->execute([$email, $username, $id]);
        if ($stmt->fetch()) {
            throw new InvalidArgumentException('Email or username is already in use by another admin.');
        }

        $upd = $pdo->prepare(
            "UPDATE admins SET full_name = ?, email = ?, username = ? WHERE id = ?"
        );
        $upd->execute([$fullName, $email, $username, $id]);
        self::logAction($pdo, $id, 'update_admin_profile', 'admin', $id, "Updated profile ($username)");
        return self::getById($pdo, $id) ?? [];
    }

    public static function changePassword(PDO $pdo, int $id, string $currentPassword, string $newPassword): void {
        $stmt = $pdo->prepare("SELECT password_hash FROM admins WHERE id = ?");
        $stmt->execute([$id]);
        $row = $stmt->fetch();
        if (!$row || !password_verify($currentPassword, $row['password_hash'])) {
            throw new InvalidArgumentException('Current password is incorrect.');
        }

        $newHash = password_hash($newPassword, PASSWORD_BCRYPT);
        $pdo->prepare("UPDATE admins SET password_hash = ? WHERE id = ?")->execute([$newHash, $id]);
        self::logAction($pdo, $id, 'change_admin_password', 'admin', $id, 'Changed admin password');
    }

    public static function getRecentAuditLogs(PDO $pdo, int $limit = 15): array {
        $stmt = $pdo->prepare(
            "SELECT l.*, a.username AS admin_username
             FROM admin_audit_logs l
             LEFT JOIN admins a ON a.id = l.admin_id
             ORDER BY l.created_at DESC, l.id DESC
             LIMIT ?"
        );
        $stmt->bindValue(1, $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }
}
