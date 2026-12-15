<?php
// =============================================================================
// DiaCare Admin - CustomerModel (Customer Management & Clinical History)
// =============================================================================

class CustomerModel {
    public static function listCustomers(
        PDO $pdo,
        string $search = '',
        string $status = 'all',
        int $page = 1,
        int $perPage = 15
    ): array {
        $where = [];
        $params = [];

        if ($search !== '') {
            $where[] = "(u.name LIKE :q1 OR u.phone LIKE :q2 OR u.email LIKE :q3 OR p.full_name LIKE :q4)";
            $like = '%' . $search . '%';
            $params[':q1'] = $like;
            $params[':q2'] = $like;
            $params[':q3'] = $like;
            $params[':q4'] = $like;
        }

        if ($status === 'active') {
            $where[] = "COALESCE(acs.is_active, 1) = 1";
        } elseif ($status === 'inactive') {
            $where[] = "COALESCE(acs.is_active, 1) = 0";
        }

        $whereSql = $where ? ('WHERE ' . implode(' AND ', $where)) : '';

        $countSql = "SELECT COUNT(*)
                     FROM users u
                     LEFT JOIN profiles p ON p.user_id = u.id
                     LEFT JOIN admin_customer_status acs ON acs.user_id = u.id
                     $whereSql";
        $cStmt = $pdo->prepare($countSql);
        $cStmt->execute($params);
        $total = (int)$cStmt->fetchColumn();

        $offset = max(0, ($page - 1) * $perPage);
        $sql = "SELECT u.id, u.name, u.email, u.phone, u.created_at, u.updated_at,
                       p.full_name, p.age, p.gender, p.diabetes_type, p.bmi, p.daily_calorie_goal,
                       p.doctor_name, p.doctor_hospital, p.profile_photo, p.is_completed,
                       COALESCE(acs.is_active, 1) AS is_active,
                       acs.admin_notes,
                       (SELECT COUNT(*) FROM sugar_readings sr WHERE sr.user_id = u.id) AS sugar_count,
                       (SELECT COUNT(*) FROM appointments ap WHERE ap.user_id = u.id) AS appointment_count
                FROM users u
                LEFT JOIN profiles p ON p.user_id = u.id
                LEFT JOIN admin_customer_status acs ON acs.user_id = u.id
                $whereSql
                ORDER BY u.created_at DESC, u.id DESC
                LIMIT :limit OFFSET :offset";

        $stmt = $pdo->prepare($sql);
        foreach ($params as $k => $v) {
            $stmt->bindValue($k, $v);
        }
        $stmt->bindValue(':limit', $perPage, PDO::PARAM_INT);
        $stmt->bindValue(':offset', $offset, PDO::PARAM_INT);
        $stmt->execute();

        return [
            'items'       => $stmt->fetchAll(),
            'total'       => $total,
            'page'        => $page,
            'per_page'    => $perPage,
            'total_pages' => max(1, (int)ceil($total / $perPage)),
        ];
    }

    public static function getCustomerDetail(PDO $pdo, int $userId): ?array {
        $stmt = $pdo->prepare(
            "SELECT u.id, u.name, u.email, u.phone, u.created_at, u.updated_at,
                    p.full_name, p.age, p.dob, p.gender, p.height_cm, p.weight_kg, p.bmi,
                    p.diabetes_type, p.year_diagnosed, p.current_medicines, p.allergies,
                    p.emergency_contact_name, p.emergency_contact_phone,
                    p.doctor_name, p.doctor_hospital, p.daily_calorie_goal, p.profile_photo,
                    COALESCE(acs.is_active, 1) AS is_active, acs.admin_notes
             FROM users u
             LEFT JOIN profiles p ON p.user_id = u.id
             LEFT JOIN admin_customer_status acs ON acs.user_id = u.id
             WHERE u.id = ?"
        );
        $stmt->execute([$userId]);
        $customer = $stmt->fetch();
        if (!$customer) return null;

        $sugars = $pdo->prepare(
            "SELECT id, reading_value, reading_type, reading_status, measured_at, notes
             FROM sugar_readings WHERE user_id = ? ORDER BY measured_at DESC LIMIT 10"
        );
        $sugars->execute([$userId]);

        $meals = $pdo->prepare(
            "SELECT id, meal_type, food_name, calories, carbs_g, meal_date, meal_time
             FROM meals WHERE user_id = ? ORDER BY meal_date DESC, meal_time DESC LIMIT 10"
        );
        $meals->execute([$userId]);

        $appointments = $pdo->prepare(
            "SELECT a.*, d.name AS doctor_name, d.specialization AS doctor_specialization, d.hospital_name
             FROM appointments a
             INNER JOIN doctors d ON d.id = a.doctor_id
             WHERE a.user_id = ?
             ORDER BY a.appointment_date DESC, a.id DESC"
        );
        $appointments->execute([$userId]);

        return [
            'customer'     => $customer,
            'sugar_logs'   => $sugars->fetchAll(),
            'meal_logs'    => $meals->fetchAll(),
            'appointments' => $appointments->fetchAll(),
        ];
    }

    public static function updateCustomer(PDO $pdo, int $userId, array $data, int $adminId): array {
        $existing = self::getCustomerDetail($pdo, $userId);
        if (!$existing) {
            throw new InvalidArgumentException('Customer not found.');
        }

        $name  = admin_sanitize((string)($data['name'] ?? $existing['customer']['name']));
        $email = admin_sanitize((string)($data['email'] ?? $existing['customer']['email']));
        $phone = admin_sanitize((string)($data['phone'] ?? $existing['customer']['phone']));

        if ($name === '' || $email === '' || $phone === '') {
            throw new InvalidArgumentException('Name, email, and phone are required.');
        }

        $dup = $pdo->prepare("SELECT id FROM users WHERE (email = ? OR phone = ?) AND id != ? LIMIT 1");
        $dup->execute([$email, $phone, $userId]);
        if ($dup->fetch()) {
            throw new InvalidArgumentException('Email or phone already belongs to another customer.');
        }

        $pdo->prepare("UPDATE users SET name = ?, email = ?, phone = ? WHERE id = ?")
            ->execute([$name, $email, $phone, $userId]);

        if (!empty($existing['customer']['full_name']) || isset($data['diabetes_type']) || isset($data['daily_calorie_goal'])) {
            $profExists = (int)$pdo->query("SELECT COUNT(*) FROM profiles WHERE user_id = " . (int)$userId)->fetchColumn();
            if ($profExists > 0) {
                $fullName = admin_sanitize((string)($data['full_name'] ?? $name));
                $age      = isset($data['age']) ? max(1, min(120, (int)$data['age'])) : (int)($existing['customer']['age'] ?? 30);
                $gender   = in_array($data['gender'] ?? '', ['Male', 'Female', 'Other'], true)
                    ? $data['gender'] : ($existing['customer']['gender'] ?? 'Male');
                $diabType = in_array($data['diabetes_type'] ?? '', ['Type 1', 'Type 2', 'Gestational', 'Pre-diabetes'], true)
                    ? $data['diabetes_type'] : ($existing['customer']['diabetes_type'] ?? 'Type 2');
                $calGoal  = isset($data['daily_calorie_goal'])
                    ? max(800, min(6000, (int)$data['daily_calorie_goal']))
                    : (int)($existing['customer']['daily_calorie_goal'] ?? 1800);

                $pdo->prepare(
                    "UPDATE profiles SET full_name = ?, age = ?, gender = ?, diabetes_type = ?, daily_calorie_goal = ?
                     WHERE user_id = ?"
                )->execute([$fullName, $age, $gender, $diabType, $calGoal, $userId]);
            }
        }

        if (isset($data['admin_notes'])) {
            $notes = admin_sanitize((string)$data['admin_notes']);
            $pdo->prepare(
                "INSERT INTO admin_customer_status (user_id, is_active, admin_notes, updated_by)
                 VALUES (?, 1, ?, ?)
                 ON DUPLICATE KEY UPDATE admin_notes = VALUES(admin_notes), updated_by = VALUES(updated_by)"
            )->execute([$userId, $notes, $adminId]);
        }

        AdminModel::logAction($pdo, $adminId, 'update_customer', 'customer', $userId, "Updated customer $name");
        return self::getCustomerDetail($pdo, $userId) ?? [];
    }

    public static function setCustomerStatus(PDO $pdo, int $userId, bool $isActive, int $adminId): void {
        $pdo->prepare(
            "INSERT INTO admin_customer_status (user_id, is_active, updated_by)
             VALUES (?, ?, ?)
             ON DUPLICATE KEY UPDATE is_active = VALUES(is_active), updated_by = VALUES(updated_by)"
        )->execute([$userId, $isActive ? 1 : 0, $adminId]);

        AdminModel::logAction(
            $pdo,
            $adminId,
            $isActive ? 'activate_customer' : 'deactivate_customer',
            'customer',
            $userId,
            $isActive ? 'Customer account activated' : 'Customer account deactivated'
        );
    }

    public static function deleteCustomer(PDO $pdo, int $userId, int $adminId): void {
        $stmt = $pdo->prepare("SELECT name, phone FROM users WHERE id = ?");
        $stmt->execute([$userId]);
        $user = $stmt->fetch();
        if (!$user) {
            throw new InvalidArgumentException('Customer not found.');
        }

        $pdo->prepare("DELETE FROM users WHERE id = ?")->execute([$userId]);
        AdminModel::logAction(
            $pdo,
            $adminId,
            'delete_customer',
            'customer',
            $userId,
            "Deleted customer {$user['name']} ({$user['phone']})"
        );
    }
}
