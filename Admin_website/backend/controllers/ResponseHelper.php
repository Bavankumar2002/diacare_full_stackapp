<?php
// =============================================================================
// DiaCare Admin Website - Standardized JSON Response & Input Helpers
// =============================================================================

if (ob_get_level() === 0) {
    ob_start();
}

class ResponseHelper {
    public static function json(string $status, string $message, mixed $data = null, int $code = 200): never {
        // Discard any accidental warnings/whitespace emitted before JSON output
        while (ob_get_level() > 0) {
            ob_end_clean();
        }
        if (!headers_sent()) {
            http_response_code($code);
            header('Content-Type: application/json; charset=UTF-8');
        }
        $payload = json_encode([
            'status'  => $status,
            'message' => $message,
            'data'    => $data,
        ], JSON_UNESCAPED_UNICODE | JSON_INVALID_UTF8_SUBSTITUTE);

        if ($payload === false) {
            $payload = json_encode([
                'status'  => 'error',
                'message' => 'JSON encoding failed.',
                'data'    => null,
            ]);
        }

        echo $payload;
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
