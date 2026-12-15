<?php
// =============================================================================
// DiaCare Admin - AppointmentModel (Appointment CRUD, Filtering & Monitoring)
// =============================================================================

class AppointmentModel {
    public static function listAppointments(
        PDO $pdo,
        string $search = '',
        string $status = 'all',
        string $date = '',
        int $page = 1,
        int $perPage = 15
    ): array {
        $where = [];
        $params = [];

        if ($search !== '') {
            $where[] = "(u.name LIKE :q1 OR u.phone LIKE :q2 OR d.name LIKE :q3 OR d.hospital_name LIKE :q4)";
            $like = '%' . $search . '%';
            $params[':q1'] = $like;
            $params[':q2'] = $like;
            $params[':q3'] = $like;
            $params[':q4'] = $like;
        }

        if (in_array($status, ['pending', 'confirmed', 'completed', 'cancelled'], true)) {
            $where[] = "a.status = :status";
            $params[':status'] = $status;
        }

        if ($date !== '' && preg_match('/^\d{4}-\d{2}-\d{2}$/', $date)) {
            $where[] = "a.appointment_date = :appt_date";
            $params[':appt_date'] = $date;
        }

        $whereSql = $where ? ('WHERE ' . implode(' AND ', $where)) : '';

        $countSql = "SELECT COUNT(*)
                     FROM appointments a
                     INNER JOIN users u ON u.id = a.user_id
                     INNER JOIN doctors d ON d.id = a.doctor_id
                     $whereSql";
        $cStmt = $pdo->prepare($countSql);
        $cStmt->execute($params);
        $total = (int)$cStmt->fetchColumn();

        $offset = max(0, ($page - 1) * $perPage);
        $sql = "SELECT a.*,
                       u.name AS customer_name, u.phone AS customer_phone, u.email AS customer_email,
                       d.name AS doctor_name, d.specialization AS doctor_specialization, d.hospital_name
                FROM appointments a
                INNER JOIN users u ON u.id = a.user_id
                INNER JOIN doctors d ON d.id = a.doctor_id
                $whereSql
                ORDER BY a.appointment_date DESC, a.id DESC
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

    public static function createAppointment(PDO $pdo, array $data, int $adminId): int {
        $userId   = (int)($data['user_id'] ?? 0);
        $doctorId = (int)($data['doctor_id'] ?? 0);
        $date     = admin_sanitize((string)($data['appointment_date'] ?? ''));
        $time     = admin_sanitize((string)($data['appointment_time'] ?? ''));
        $slot     = in_array($data['slot_type'] ?? '', ['morning', 'evening'], true) ? $data['slot_type'] : 'morning';
        $status   = in_array($data['status'] ?? '', ['pending', 'confirmed', 'completed', 'cancelled'], true)
            ? $data['status'] : 'pending';
        $fee      = max(0, (float)($data['consultation_fee'] ?? 0));
        $payStat  = in_array($data['payment_status'] ?? '', ['unpaid', 'paid', 'refunded'], true)
            ? $data['payment_status'] : 'unpaid';
        $reason   = admin_sanitize((string)($data['reason'] ?? ''));
        $notes    = admin_sanitize((string)($data['notes'] ?? ''));

        if ($userId <= 0 || $doctorId <= 0 || !preg_match('/^\d{4}-\d{2}-\d{2}$/', $date) || $time === '') {
            throw new InvalidArgumentException('Customer, doctor, valid date (YYYY-MM-DD), and time are required.');
        }

        $stmt = $pdo->prepare(
            "INSERT INTO appointments
             (user_id, doctor_id, appointment_date, appointment_time, slot_type, status, consultation_fee, payment_status, reason, notes)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)"
        );
        $stmt->execute([$userId, $doctorId, $date, $time, $slot, $status, $fee, $payStat, $reason, $notes]);
        $newId = (int)$pdo->lastInsertId();

        AdminModel::logAction($pdo, $adminId, 'create_appointment', 'appointment', $newId, "Created appointment #$newId");
        return $newId;
    }

    public static function updateStatus(
        PDO $pdo,
        int $id,
        string $status,
        ?string $paymentStatus,
        int $adminId
    ): void {
        if (!in_array($status, ['pending', 'confirmed', 'completed', 'cancelled'], true)) {
            throw new InvalidArgumentException('Invalid appointment status.');
        }

        if ($paymentStatus !== null && in_array($paymentStatus, ['unpaid', 'paid', 'refunded'], true)) {
            $pdo->prepare("UPDATE appointments SET status = ?, payment_status = ? WHERE id = ?")
                ->execute([$status, $paymentStatus, $id]);
        } else {
            $pdo->prepare("UPDATE appointments SET status = ? WHERE id = ?")
                ->execute([$status, $id]);
        }

        AdminModel::logAction($pdo, $adminId, "appointment_$status", 'appointment', $id, "Updated appointment #$id to $status");
    }

    public static function deleteAppointment(PDO $pdo, int $id, int $adminId): void {
        $pdo->prepare("DELETE FROM appointments WHERE id = ?")->execute([$id]);
        AdminModel::logAction($pdo, $adminId, 'delete_appointment', 'appointment', $id, "Deleted appointment #$id");
    }
}
