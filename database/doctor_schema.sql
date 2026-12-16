-- =============================================================================
-- DiaCare Doctor Consultation App - Database Schema (diacare_db)
-- =============================================================================

CREATE TABLE IF NOT EXISTS doctor_otps (
    id INT AUTO_INCREMENT PRIMARY KEY,
    country_code VARCHAR(10) NOT NULL DEFAULT '+91',
    phone VARCHAR(15) NOT NULL,
    otp_hash VARCHAR(255) NOT NULL,
    expires_at DATETIME NOT NULL,
    attempts INT NOT NULL DEFAULT 0,
    verified_at DATETIME NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_doctor_otps_phone (phone, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS doctors (
    id INT AUTO_INCREMENT PRIMARY KEY,
    country_code VARCHAR(10) NOT NULL DEFAULT '+91',
    phone VARCHAR(15) NOT NULL UNIQUE,
    name VARCHAR(150) NULL,
    hospital_name VARCHAR(200) NULL,
    specialization VARCHAR(100) NULL,
    morning_from VARCHAR(20) NULL,
    morning_to VARCHAR(20) NULL,
    evening_from VARCHAR(20) NULL,
    evening_to VARCHAR(20) NULL,
    available_days VARCHAR(255) NULL,
    alt_phone VARCHAR(20) NULL,
    no_alt_phone TINYINT(1) NOT NULL DEFAULT 0,
    profile_photo VARCHAR(255) NULL,
    is_profile_complete TINYINT(1) NOT NULL DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS consultation_requests (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    doctor_id INT NOT NULL,
    requested_slot VARCHAR(120) NOT NULL,
    symptoms TEXT NOT NULL,
    urgency ENUM('Normal', 'High') NOT NULL DEFAULT 'Normal',
    status ENUM('Pending', 'Accepted', 'Declined') NOT NULL DEFAULT 'Pending',
    visit_status ENUM('Scheduled', 'Completed', 'Cancelled') NOT NULL DEFAULT 'Scheduled',
    doctor_notes TEXT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_consult_user FOREIGN KEY (user_id)
        REFERENCES users (id) ON DELETE CASCADE,
    CONSTRAINT fk_consult_doctor FOREIGN KEY (doctor_id)
        REFERENCES doctors (id) ON DELETE CASCADE,
    INDEX idx_consult_doctor_status (doctor_id, status, created_at),
    INDEX idx_consult_user (user_id, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
