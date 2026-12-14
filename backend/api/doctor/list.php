<?php
// =============================================================================
// DiaCare Backend - List Registered Doctors for Customer App
// =============================================================================

require_once __DIR__ . '/../../config/db.php';
require_once __DIR__ . '/../../utils/response.php';
require_once __DIR__ . '/../../utils/doctor_auth.php';

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    sendError('Method not allowed. Use GET.', 405);
}

$search = trim((string)($_GET['q'] ?? ''));
$specialization = trim((string)($_GET['specialization'] ?? ''));

try {
    $pdo = Database::getConnection();

    $sql = "SELECT * FROM doctors WHERE is_profile_complete = 1";
    $params = [];

    if ($search !== '') {
        $sql .= " AND (name LIKE :q OR hospital_name LIKE :q OR specialization LIKE :q)";
        $params[':q'] = '%' . $search . '%';
    }

    if ($specialization !== '' && strtolower($specialization) !== 'all') {
        $sql .= " AND specialization = :specialization";
        $params[':specialization'] = $specialization;
    }

    $sql .= " ORDER BY updated_at DESC, id DESC";

    $stmt = $pdo->prepare($sql);
    $stmt->execute($params);
    $rows = $stmt->fetchAll();

    $doctors = array_map('formatDoctorRecord', $rows);

    sendSuccess('Doctors retrieved successfully.', [
        'count'   => count($doctors),
        'doctors' => $doctors,
    ]);
} catch (Exception $e) {
    sendError('Failed to load doctors: ' . $e->getMessage(), 500);
}
