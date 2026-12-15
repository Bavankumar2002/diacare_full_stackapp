<?php
// =============================================================================
// DiaCare Admin - DashboardModel (Real KPIs, Charts & Recent Activity)
// =============================================================================

class DashboardModel {
    public static function getSummary(PDO $pdo): array {
        // 1. Customer & Doctor KPIs
        $totalCustomers = (int)$pdo->query("SELECT COUNT(*) FROM users")->fetchColumn();
        $totalDoctors   = (int)$pdo->query("SELECT COUNT(*) FROM doctors")->fetchColumn();

        $activeDoctors = (int)$pdo->query(
            "SELECT COUNT(*) FROM doctors d
             LEFT JOIN admin_doctor_status ads ON ads.doctor_id = d.id
             WHERE COALESCE(ads.is_active, 1) = 1
               AND COALESCE(ads.approval_status, CASE WHEN d.is_profile_complete = 1 THEN 'approved' ELSE 'pending' END) = 'approved'"
        )->fetchColumn();

        $pendingApprovals = (int)$pdo->query(
            "SELECT COUNT(*) FROM doctors d
             LEFT JOIN admin_doctor_status ads ON ads.doctor_id = d.id
             WHERE COALESCE(ads.approval_status, CASE WHEN d.is_profile_complete = 1 THEN 'approved' ELSE 'pending' END) = 'pending'"
        )->fetchColumn();

        // 2. Appointment & Revenue KPIs
        $apptStats = $pdo->query(
            "SELECT
                COUNT(*) AS total,
                SUM(CASE WHEN status = 'pending' THEN 1 ELSE 0 END) AS pending_count,
                SUM(CASE WHEN status = 'confirmed' THEN 1 ELSE 0 END) AS confirmed_count,
                SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END) AS completed_count,
                SUM(CASE WHEN status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled_count,
                COALESCE(SUM(CASE WHEN payment_status = 'paid' THEN consultation_fee ELSE 0 END), 0) AS total_revenue
             FROM appointments"
        )->fetch();

        // 3. Clinical tracking activity counts (from existing tables)
        $totalSugarLogs = (int)$pdo->query("SELECT COUNT(*) FROM sugar_readings")->fetchColumn();
        $totalMeals     = (int)$pdo->query("SELECT COUNT(*) FROM meals")->fetchColumn();

        // 4. Recent Customers (last 5)
        $recentCustomers = $pdo->query(
            "SELECT u.id, u.name, u.email, u.phone, u.created_at,
                    p.diabetes_type, p.profile_photo,
                    COALESCE(acs.is_active, 1) AS is_active
             FROM users u
             LEFT JOIN profiles p ON p.user_id = u.id
             LEFT JOIN admin_customer_status acs ON acs.user_id = u.id
             ORDER BY u.created_at DESC, u.id DESC
             LIMIT 5"
        )->fetchAll();

        // 5. Recent Doctors (last 5)
        $recentDoctors = $pdo->query(
            "SELECT d.id, d.name, d.country_code, d.phone, d.hospital_name, d.specialization,
                    d.is_profile_complete, d.profile_photo, d.created_at,
                    COALESCE(ads.is_active, 1) AS is_active,
                    COALESCE(ads.approval_status, CASE WHEN d.is_profile_complete = 1 THEN 'approved' ELSE 'pending' END) AS approval_status
             FROM doctors d
             LEFT JOIN admin_doctor_status ads ON ads.doctor_id = d.id
             ORDER BY d.created_at DESC, d.id DESC
             LIMIT 5"
        )->fetchAll();

        // 6. Recent Appointments (last 5)
        $recentAppointments = $pdo->query(
            "SELECT a.id, a.appointment_date, a.appointment_time, a.slot_type, a.status,
                    a.consultation_fee, a.payment_status, a.created_at,
                    u.name AS customer_name, u.phone AS customer_phone,
                    d.name AS doctor_name, d.specialization AS doctor_specialization
             FROM appointments a
             INNER JOIN users u ON u.id = a.user_id
             INNER JOIN doctors d ON d.id = a.doctor_id
             ORDER BY a.created_at DESC, a.id DESC
             LIMIT 5"
        )->fetchAll();

        // 7. Chart: Sugar reading status distribution
        $sugarDist = $pdo->query(
            "SELECT reading_status, COUNT(*) AS cnt
             FROM sugar_readings
             GROUP BY reading_status"
        )->fetchAll();

        // 8. Chart: Doctor specializations breakdown
        $specDist = $pdo->query(
            "SELECT COALESCE(NULLIF(specialization, ''), 'Unspecified') AS label, COUNT(*) AS cnt
             FROM doctors
             GROUP BY label
             ORDER BY cnt DESC"
        )->fetchAll();

        // 9. Chart: Customer registrations by month (last 6 months)
        $regTrend = $pdo->query(
            "SELECT DATE_FORMAT(created_at, '%Y-%m') AS ym,
                    DATE_FORMAT(created_at, '%b %Y') AS label,
                    COUNT(*) AS cnt
             FROM users
             WHERE created_at >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH)
             GROUP BY ym, label
             ORDER BY ym ASC"
        )->fetchAll();

        return [
            'kpis' => [
                'total_customers'        => $totalCustomers,
                'total_doctors'          => $totalDoctors,
                'active_doctors'         => $activeDoctors,
                'pending_approvals'      => $pendingApprovals,
                'total_appointments'     => (int)($apptStats['total'] ?? 0),
                'pending_appointments'   => (int)($apptStats['pending_count'] ?? 0),
                'confirmed_appointments' => (int)($apptStats['confirmed_count'] ?? 0),
                'completed_consultations'=> (int)($apptStats['completed_count'] ?? 0),
                'cancelled_appointments' => (int)($apptStats['cancelled_count'] ?? 0),
                'total_revenue'          => (float)($apptStats['total_revenue'] ?? 0),
                'total_sugar_logs'       => $totalSugarLogs,
                'total_meal_logs'        => $totalMeals,
            ],
            'recent_customers'    => $recentCustomers,
            'recent_doctors'      => $recentDoctors,
            'recent_appointments' => $recentAppointments,
            'charts' => [
                'sugar_distribution' => $sugarDist,
                'specializations'    => $specDist,
                'registration_trend' => $regTrend,
                'appointment_status' => [
                    ['label' => 'Pending',   'cnt' => (int)($apptStats['pending_count'] ?? 0)],
                    ['label' => 'Confirmed', 'cnt' => (int)($apptStats['confirmed_count'] ?? 0)],
                    ['label' => 'Completed', 'cnt' => (int)($apptStats['completed_count'] ?? 0)],
                    ['label' => 'Cancelled', 'cnt' => (int)($apptStats['cancelled_count'] ?? 0)],
                ],
            ],
        ];
    }
}
