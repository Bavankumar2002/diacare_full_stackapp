<?php
// =============================================================================
// DiaCare Admin - DoctorModel (Doctor Approval, Profile, Timings & History)
// =============================================================================

class DoctorModel {
    public static function listDoctors(
        PDO $pdo,
        string $search = '',
        string $approval = 'all',
        string $active = 'all',
        int $page = 1,
        int $perPage = 15
    ): array {
        $where = [];
        $params = [];

        if ($search !== '') {
            $where[] = "(d.name LIKE :q1 OR d.phone LIKE :q2 OR d.hospital_name LIKE :q3 OR d.specialization LIKE :q4)";
            $like = '%' . $search . '%';
            $params[':q1'] = $like;
            $params[':q2'] = $like;
            $params[':q3'] = $like;
            $params[':q4'] = $like;
        }

        if (in_array($approval, ['pending', 'approved', 'rejected'], true)) {
            $where[] = "COALESCE(ads.approval_status, CASE WHEN d.is_profile_complete = 1 THEN 'approved' ELSE 'pending' END) = :approval";
            $params[':approval'] = $approval;
        }

        if ($active === 'active') {
            $where[] = "COALESCE(ads.is_active, 1) = 1";
        } elseif ($active === 'inactive') {
            $where[] = "COALESCE(ads.is_active, 1) = 0";
        }

        $whereSql = $where ? ('WHERE ' . implode(' AND ', $where)) : '';

        $countSql = "SELECT COUNT(*)
                     FROM doctors d
                     LEFT JOIN admin_doctor_status ads ON ads.doctor_id = d.id
                     $whereSql";
        $cStmt = $pdo->prepare($countSql);
        $cStmt->execute($params);
        $total = (int)$cStmt->fetchColumn();

        $offset = max(0, ($page - 1) * $perPage);
        $sql = "SELECT d.*,
                       COALESCE(ads.is_active, 1) AS is_active,
                       COALESCE(ads.approval_status, CASE WHEN d.is_profile_complete = 1 THEN 'approved' ELSE 'pending' END) AS approval_status,
                       ads.rejection_reason,
                       ads.admin_notes,
                       ads.reviewed_at,
                       (SELECT COUNT(*) FROM appointments ap WHERE ap.doctor_id = d.id) AS appointment_count
                FROM doctors d
                LEFT JOIN admin_doctor_status ads ON ads.doctor_id = d.id
                $whereSql
                ORDER BY d.created_at DESC, d.id DESC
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

    public static function getDoctorDetail(PDO $pdo, int $doctorId): ?array {
        $stmt = $pdo->prepare(
            "SELECT d.*,
                    COALESCE(ads.is_active, 1) AS is_active,
                    COALESCE(ads.approval_status, CASE WHEN d.is_profile_complete = 1 THEN 'approved' ELSE 'pending' END) AS approval_status,
                    ads.rejection_reason,
                    ads.admin_notes,
                    ads.reviewed_at
             FROM doctors d
             LEFT JOIN admin_doctor_status ads ON ads.doctor_id = d.id
             WHERE d.id = ?"
        );
        $stmt->execute([$doctorId]);
        $doctor = $stmt->fetch();
        if (!$doctor) return null;

        $appts = $pdo->prepare(
            "SELECT a.*, u.name AS customer_name, u.phone AS customer_phone, u.email AS customer_email
             FROM appointments a
             INNER JOIN users u ON u.id = a.user_id
             WHERE a.doctor_id = ?
             ORDER BY a.appointment_date DESC, a.id DESC"
        );
        $appts->execute([$doctorId]);

        return [
            'doctor'        => $doctor,
            'consultations' => $appts->fetchAll(),
        ];
    }

    public static function setApprovalStatus(
        PDO $pdo,
        int $doctorId,
        string $status,
        ?string $reason,
        int $adminId
    ): void {
        if (!in_array($status, ['pending', 'approved', 'rejected'], true)) {
            throw new InvalidArgumentException('Invalid approval status.');
        }

        $pdo->prepare(
            "INSERT INTO admin_doctor_status (doctor_id, approval_status, is_active, rejection_reason, reviewed_by, reviewed_at)
             VALUES (?, ?, 1, ?, ?, NOW())
             ON DUPLICATE KEY UPDATE
               approval_status = VALUES(approval_status),
               rejection_reason = VALUES(rejection_reason),
               reviewed_by = VALUES(reviewed_by),
               reviewed_at = NOW()"
        )->execute([$doctorId, $status, $reason ? admin_sanitize($reason) : null, $adminId]);

        AdminModel::logAction($pdo, $adminId, "doctor_$status", 'doctor', $doctorId, $reason ?? "Doctor marked $status");
    }

    public static function setActiveStatus(PDO $pdo, int $doctorId, bool $isActive, int $adminId): void {
        $doc = self::getDoctorDetail($pdo, $doctorId);
        if (!$doc) {
            throw new InvalidArgumentException('Doctor not found.');
        }
        $currentApproval = $doc['doctor']['approval_status'] ?? 'pending';

        $pdo->prepare(
            "INSERT INTO admin_doctor_status (doctor_id, approval_status, is_active, reviewed_by)
             VALUES (?, ?, ?, ?)
             ON DUPLICATE KEY UPDATE is_active = VALUES(is_active), reviewed_by = VALUES(reviewed_by)"
        )->execute([$doctorId, $currentApproval, $isActive ? 1 : 0, $adminId]);

        AdminModel::logAction(
            $pdo,
            $adminId,
            $isActive ? 'activate_doctor' : 'deactivate_doctor',
            'doctor',
            $doctorId,
            $isActive ? 'Doctor activated' : 'Doctor deactivated'
        );
    }

    public static function updateDoctor(PDO $pdo, int $doctorId, array $data, int $adminId): array {
        $existing = self::getDoctorDetail($pdo, $doctorId);
        if (!$existing) {
            throw new InvalidArgumentException('Doctor not found.');
        }
        $doc = $existing['doctor'];

        $name           = admin_sanitize((string)($data['name'] ?? $doc['name'] ?? ''));
        $hospitalName   = admin_sanitize((string)($data['hospital_name'] ?? $doc['hospital_name'] ?? ''));
        $city           = admin_sanitize((string)($data['city'] ?? $doc['city'] ?? ''));
        $pincode        = admin_sanitize((string)($data['pincode'] ?? $doc['pincode'] ?? ''));
        $specialization = admin_sanitize((string)($data['specialization'] ?? $doc['specialization'] ?? ''));
        $morningFrom    = admin_sanitize((string)($data['morning_from'] ?? $doc['morning_from'] ?? ''));
        $morningTo      = admin_sanitize((string)($data['morning_to'] ?? $doc['morning_to'] ?? ''));
        $eveningFrom    = admin_sanitize((string)($data['evening_from'] ?? $doc['evening_from'] ?? ''));
        $eveningTo      = admin_sanitize((string)($data['evening_to'] ?? $doc['evening_to'] ?? ''));
        $availableDays  = admin_sanitize((string)($data['available_days'] ?? $doc['available_days'] ?? ''));
        $altPhone       = admin_sanitize((string)($data['alt_phone'] ?? $doc['alt_phone'] ?? ''));
        $noAltPhone     = !empty($data['no_alt_phone']) ? 1 : 0;

        $hasCity = (bool)$pdo->query("SHOW COLUMNS FROM doctors LIKE 'city'")->fetch();
        if (!$hasCity) {
            $pdo->exec("ALTER TABLE doctors ADD COLUMN city VARCHAR(100) NULL AFTER hospital_name, ADD COLUMN pincode VARCHAR(15) NULL AFTER city");
        }

        $isComplete = ($name !== '' && $hospitalName !== '' && $specialization !== '') ? 1 : (int)$doc['is_profile_complete'];

        $pdo->prepare(
            "UPDATE doctors
             SET name = ?, hospital_name = ?, city = ?, pincode = ?, specialization = ?,
                 morning_from = ?, morning_to = ?, evening_from = ?, evening_to = ?,
                 available_days = ?, alt_phone = ?, no_alt_phone = ?, is_profile_complete = ?
             WHERE id = ?"
        )->execute([
            $name, $hospitalName, $city, $pincode, $specialization,
            $morningFrom, $morningTo, $eveningFrom, $eveningTo,
            $availableDays, $noAltPhone ? '' : $altPhone, $noAltPhone, $isComplete, $doctorId,
        ]);

        if (isset($data['admin_notes'])) {
            $notes = admin_sanitize((string)$data['admin_notes']);
            $approval = $doc['approval_status'] ?? 'pending';
            $pdo->prepare(
                "INSERT INTO admin_doctor_status (doctor_id, approval_status, admin_notes, reviewed_by)
                 VALUES (?, ?, ?, ?)
                 ON DUPLICATE KEY UPDATE admin_notes = VALUES(admin_notes), reviewed_by = VALUES(reviewed_by)"
            )->execute([$doctorId, $approval, $notes, $adminId]);
        }

        AdminModel::logAction($pdo, $adminId, 'update_doctor', 'doctor', $doctorId, "Updated doctor $name");
        return self::getDoctorDetail($pdo, $doctorId) ?? [];
    }
}
