<?php
// =============================================================================
// DiaCare Admin Website - Standardized JSON Response & Input Helpers
// =============================================================================

class ResponseHelper {
    public static function json(string $status, string $message, mixed $data = null, int $code = 200): never {
        http_response_code($code);
        header('Content-Type: application/json; charset=UTF-8');
        echo json_encode([
            'status'  => $status,
            'message' => $message,
            'data'    => $data,
        ], JSON_UNESCAPED_UNICODE);
        exit;
    }

    public static function success(string $message, mixed $data = null, int $code = 200): never {
        self::json('success', $message, $data, $code);
    }

    public static function error(string $message, int $code = 400, mixed $data = null): never {
        self::json('error', $message, $data, $code);
    }

    public static function getJsonBody(): array {
        $raw = file_get_contents('php://input');
        if ($raw === false || trim($raw) === '') {
            return $_POST;
        }
        $decoded = json_decode($raw, true);
        return is_array($decoded) ? $decoded : $_POST;
    }
}
