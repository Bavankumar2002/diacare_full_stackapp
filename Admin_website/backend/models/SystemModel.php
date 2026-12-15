<?php
// =============================================================================
// DiaCare Admin - SystemModel (Hospitals, Specializations, Notifications, Analytics)
// =============================================================================

class SystemModel {
    public static function getHospitalsAndSpecializations(PDO $pdo): array {
        $hospitals = $pdo->query(
            "SELECT COALESCE(NULLIF(hospital_name, ''), 'Independent Clinic') AS hospital_name,
                    COUNT(*) AS doctor_count,
                    GROUP_CONCAT(DISTINCT NULLIF(specialization, '') SEPARATOR ', ') AS specializations
             FROM doctors
             GROUP BY hospital_name
             ORDER BY doctor_count DESC, hospital_name ASC"
        )->fetchAll();

        $specializations = $pdo->query(
            "SELECT COALESCE(NULLIF(specialization, ''), 'General') AS specialization,
                    COUNT(*) AS doctor_count
             FROM doctors
             GROUP BY specialization
             ORDER BY doctor_count DESC, specialization ASC"
        )->fetchAll();

        return [
            'hospitals'       => $hospitals,
            'specializations' => $specializations,
        ];
    }

    public static function listNotifications(PDO $pdo, int $limit = 50): array {
        $stmt = $pdo->prepare(
            "SELECT n.*, u.name AS customer_name, u.phone AS customer_phone
             FROM notifications n
             LEFT JOIN users u ON u.id = n.user_id
             ORDER BY n.created_at DESC, n.id DESC
             LIMIT ?"
        );
        $stmt->bindValue(1, $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }

    public static function sendNotification(
        PDO $pdo,
        ?int $userId,
        string $title,
        string $message,
        string $type,
        int $adminId
    ): int {
        if ($title === '' || $message === '') {
            throw new InvalidArgumentException('Notification title and message are required.');
        }

        $count = 0;
        if ($userId !== null && $userId > 0) {
            $pdo->prepare(
                "INSERT INTO notifications (user_id, title, message, type, is_read) VALUES (?, ?, ?, ?, 0)"
            )->execute([$userId, $title, $message, $type]);
            $count = 1;
        } else {
            // Broadcast to all registered customers
            $userIds = $pdo->query("SELECT id FROM users")->fetchAll(PDO::FETCH_COLUMN);
            $ins = $pdo->prepare(
                "INSERT INTO notifications (user_id, title, message, type, is_read) VALUES (?, ?, ?, ?, 0)"
            );
            foreach ($userIds as $uid) {
                $ins->execute([(int)$uid, $title, $message, $type]);
                $count++;
            }
        }

        AdminModel::logAction(
            $pdo,
            $adminId,
            'send_notification',
            'notification',
            $userId,
            "Sent '$title' to $count customer(s)"
        );
        return $count;
    }

    public static function deleteNotification(PDO $pdo, int $id, int $adminId): void {
        $pdo->prepare("DELETE FROM notifications WHERE id = ?")->execute([$id]);
        AdminModel::logAction($pdo, $adminId, 'delete_notification', 'notification', $id, "Deleted notification #$id");
    }

    public static function getAnalytics(PDO $pdo): array {
        $sugarSummary = $pdo->query(
            "SELECT reading_status, COUNT(*) AS cnt, ROUND(AVG(reading_value), 1) AS avg_val
             FROM sugar_readings
             GROUP BY reading_status"
        )->fetchAll();

        $diabetesTypes = $pdo->query(
            "SELECT diabetes_type, COUNT(*) AS cnt
             FROM profiles
             GROUP BY diabetes_type"
        )->fetchAll();

        $mealBreakdown = $pdo->query(
            "SELECT meal_type, COUNT(*) AS cnt, ROUND(AVG(calories), 0) AS avg_calories
             FROM meals
             GROUP BY meal_type"
        )->fetchAll();

        $topDoctors = $pdo->query(
            "SELECT d.id, d.name, d.specialization, d.hospital_name,
                    COUNT(a.id) AS total_appointments,
                    SUM(CASE WHEN a.status = 'completed' THEN 1 ELSE 0 END) AS completed_count
             FROM doctors d
             LEFT JOIN appointments a ON a.doctor_id = d.id
             GROUP BY d.id, d.name, d.specialization, d.hospital_name
             ORDER BY total_appointments DESC, d.id ASC
             LIMIT 10"
        )->fetchAll();

        return [
            'sugar_summary'  => $sugarSummary,
            'diabetes_types' => $diabetesTypes,
            'meal_breakdown' => $mealBreakdown,
            'top_doctors'    => $topDoctors,
            'food_items_count' => (int)$pdo->query("SELECT COUNT(*) FROM food_items")->fetchColumn(),
            'health_tips_count'=> (int)$pdo->query("SELECT COUNT(*) FROM health_tips")->fetchColumn(),
            'reminders_count'  => (int)$pdo->query("SELECT COUNT(*) FROM reminders")->fetchColumn(),
        ];
    }
}
