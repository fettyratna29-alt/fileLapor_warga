<?php
// Secure configuration for session cookie parameters
ini_set('session.cookie_httponly', 1);
ini_set('session.use_only_cookies', 1);
ini_set('session.cookie_samesite', 'Lax');

// Start secure session if not already started
if (session_status() == PHP_SESSION_NONE) {
    session_start();
}

// Database Credentials
define('DB_HOST', '127.0.0.1');
define('DB_PORT', '3307');
define('DB_USER', 'root');
define('DB_PASS', '');
define('DB_NAME', 'lapor_warga');

// Set timezone
date_default_timezone_set('Asia/Jakarta');

// Database Connection via PDO
try {
    $dsn = "mysql:host=" . DB_HOST . ";port=" . DB_PORT . ";dbname=" . DB_NAME . ";charset=utf8mb4";
    $pdo = new PDO($dsn, DB_USER, DB_PASS, [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES => false, // Ensure true prepared statements are used for security!
    ]);
} catch (PDOException $e) {
    jsonResponse(500, "Koneksi database gagal: " . $e->getMessage());
}

/**
 * Standard API response formatter in JSON
 */
function jsonResponse($statusCode, $message, $data = null) {
    http_response_code($statusCode);
    header('Content-Type: application/json');
    $response = [
        'status' => $statusCode >= 200 && $statusCode < 300 ? 'success' : 'error',
        'message' => $message
    ];
    if ($data !== null) {
        $response['data'] = $data;
    }
    echo json_encode($response);
    exit;
}

/**
 * Middleware: Verify if user is logged in
 */
function requireAuth() {
    if (!isset($_SESSION['user_id'])) {
        jsonResponse(419, "Sesi Anda telah berakhir, silakan login kembali.");
    }
    return [
        'id' => $_SESSION['user_id'],
        'nik' => $_SESSION['nik'],
        'nama' => $_SESSION['nama'],
        'email' => $_SESSION['email'],
        'role' => $_SESSION['role']
    ];
}

/**
 * Middleware: Verify if user has a specific role
 */
function requireRole($role) {
    $user = requireAuth();
    if ($user['role'] !== $role) {
        jsonResponse(403, "Akses ditolak: Anda tidak memiliki izin untuk halaman ini.");
    }
    return $user;
}

/**
 * Sanitizer for XSS prevention (for output printing in legacy contexts)
 */
function escapeHTML($str) {
    return htmlspecialchars($str, ENT_QUOTES, 'UTF-8');
}
