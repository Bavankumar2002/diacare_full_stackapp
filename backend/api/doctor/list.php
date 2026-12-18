<?php
// =============================================================================
// DiaCare Backend - List Registered Doctors for Customer App (Near Me Support)
// =============================================================================

require_once __DIR__ . '/../../config/db.php';
require_once __DIR__ . '/../../utils/response.php';
require_once __DIR__ . '/../../utils/doctor_auth.php';

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    sendError('Method not allowed. Use GET.', 405);
}

$search         = trim((string)($_GET['q'] ?? ''));
$specialization = trim((string)($_GET['specialization'] ?? ''));
$city           = trim((string)($_GET['city'] ?? ''));
$nearMe         = isset($_GET['near_me']) && in_array(strtolower((string)$_GET['near_me']), ['1', 'true', 'yes'], true);

try {
    $pdo = Database::getConnection();

    // Ensure location columns exist on doctors table
    $hasCity = (bool)$pdo->query("SHOW COLUMNS FROM doctors LIKE 'city'")->fetch();
    if (!$hasCity) {
        $pdo->exec("ALTER TABLE doctors ADD COLUMN city VARCHAR(100) NULL AFTER hospital_name, ADD COLUMN pincode VARCHAR(15) NULL AFTER city");
    }

    // Distinct available cities for the location picker
    $citiesStmt = $pdo->query(
        "SELECT DISTINCT TRIM(city) AS city
         FROM doctors
         WHERE is_profile_complete = 1 AND city IS NOT NULL AND TRIM(city) != ''
         ORDER BY city ASC"
    );
    $cities = $citiesStmt->fetchAll(PDO::FETCH_COLUMN);

    // When Near Me mode is active and no location is provided, return empty list instead of all doctors
    if ($nearMe && $city === '') {
        sendSuccess('Please set your location to view doctors near you.', [
            'count'   => 0,
            'doctors' => [],
            'cities'  => $cities,
        ]);
    }

    $sql = "SELECT * FROM doctors WHERE is_profile_complete = 1";
    $params = [];

    if ($city !== '') {
        $locLike = '%' . strtolower($city) . '%';
        $sql .= " AND (LOWER(COALESCE(city, '')) LIKE :loc1 OR LOWER(COALESCE(pincode, '')) LIKE :loc2 OR LOWER(COALESCE(hospital_name, '')) LIKE :loc3)";
        $params[':loc1'] = $locLike;
        $params[':loc2'] = $locLike;
        $params[':loc3'] = $locLike;
    }

    if ($search !== '') {
        $sql .= " AND (name LIKE :q1 OR hospital_name LIKE :q2 OR specialization LIKE :q3 OR city LIKE :q4)";
        $qLike = '%' . $search . '%';
        $params[':q1'] = $qLike;
        $params[':q2'] = $qLike;
        $params[':q3'] = $qLike;
        $params[':q4'] = $qLike;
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
        'cities'  => $cities,
    ]);
} catch (Exception $e) {
    sendError('Failed to load doctors: ' . $e->getMessage(), 500);
}
