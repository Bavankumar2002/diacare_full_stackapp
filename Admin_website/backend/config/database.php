<?php
// =============================================================================
// DiaCare Admin Website - Database Configuration (PDO)
// Connects to existing `diacare_db` and ensures admin tables exist
// =============================================================================

date_default_timezone_set('Asia/Kolkata');

class AdminDatabase {
    private static ?AdminDatabase $instance = null;
    private PDO $pdo;

    private string $host = '127.0.0.1';
    private string $dbName = 'diacare_db';
    private string $username = 'root';
    private string $password = '';
    private array $preferredPorts = [3305, 3306];

    private function __construct() {
        if (getenv('DB_HOST')) $this->host = getenv('DB_HOST');
        if (getenv('DB_NAME')) $this->dbName = getenv('DB_NAME');
        if (getenv('DB_USER')) $this->username = getenv('DB_USER');
        if (getenv('DB_PASS') !== false) $this->password = getenv('DB_PASS');

        $explicitPort = getenv('DB_PORT');
        $portsToTry = $explicitPort ? [(int)$explicitPort] : $this->preferredPorts;

        $lastException = null;
        foreach ($portsToTry as $port) {
            try {
                $dsn = "mysql:host={$this->host};port={$port};dbname={$this->dbName};charset=utf8mb4";
                $options = [
                    PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
                    PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
                    PDO::ATTR_EMULATE_PREPARES   => false,
                    PDO::MYSQL_ATTR_INIT_COMMAND => "SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci",
                ];
                $this->pdo = new PDO($dsn, $this->username, $this->password, $options);
                break;
            } catch (PDOException $e) {
                $lastException = $e;
            }
        }

        if (!isset($this->pdo)) {
            throw new RuntimeException(
                'Database connection failed: ' . ($lastException ? $lastException->getMessage() : 'Unknown error')
            );
        }

        $this->ensureAdminSchema();
    }

    public static function getConnection(): PDO {
        if (self::$instance === null) {
            self::$instance = new self();
        }
        return self::$instance->pdo;
    }

    /**
     * Non-destructive bootstrap: ensures admin tables & default super-admin exist.
     */
    private function ensureAdminSchema(): void {
        $exists = $this->pdo->query("SHOW TABLES LIKE 'admins'")->fetchColumn();
        if (!$exists) {
            $sqlPath = __DIR__ . '/../admin_migration.sql';
            if (is_file($sqlPath)) {
                $sql = file_get_contents($sqlPath);
                $sql = preg_replace('/^\s*--.*$/m', '', $sql);
                $sql = preg_replace('/^\s*USE\s+`?[^;`]+`?\s*;\s*/mi', '', $sql);
                foreach (array_filter(array_map('trim', explode(';', $sql))) as $stmt) {
                    if ($stmt !== '') {
                        $this->pdo->exec($stmt);
                    }
                }
            }
        }

        // Seed default admin account if admins table is empty
        $adminCount = (int)$this->pdo->query("SELECT COUNT(*) FROM admins")->fetchColumn();
        if ($adminCount === 0) {
            $hash = password_hash('Admin@123', PASSWORD_BCRYPT);
            $stmt = $this->pdo->prepare(
                "INSERT INTO admins (username, email, full_name, password_hash, role, is_active)
                 VALUES (?, ?, ?, ?, 'super_admin', 1)"
            );
            $stmt->execute(['admin', 'admin@diacare.com', 'DiaCare Administrator', $hash]);
        }
    }
}
