<?php
require_once 'config.php';

$action = $_GET['action'] ?? '';

switch ($action) {
    case 'check':
        if (isset($_SESSION['user_id'])) {
            jsonResponse(200, "Sesi aktif.", [
                'user_id' => $_SESSION['user_id'],
                'nik' => $_SESSION['nik'],
                'nama' => $_SESSION['nama'],
                'email' => $_SESSION['email'],
                'no_telepon' => $_SESSION['no_telepon'],
                'role' => $_SESSION['role']
            ]);
        } else {
            jsonResponse(401, "Sesi tidak aktif.");
        }
        break;

    case 'login':
        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            jsonResponse(405, "Metode request tidak diizinkan.");
        }

        // Get POST JSON data
        $input = json_decode(file_get_contents('php://input'), true);
        $identity = trim($input['identity'] ?? ''); // NIK or Email
        $password = $input['password'] ?? '';

        if (empty($identity) || empty($password)) {
            jsonResponse(400, "Email/NIK dan Password harus diisi.");
        }

        // Query user with prepared statement
        try {
            $stmt = $pdo->prepare("SELECT * FROM users WHERE email = ? OR nik = ? LIMIT 1");
            $stmt->execute([$identity, $identity]);
            $user = $stmt->fetch();

            if ($user && password_verify($password, $user['password'])) {
                // Prevent Session Fixation: Regenerate session ID
                session_regenerate_id(true);

                $_SESSION['user_id'] = $user['id'];
                $_SESSION['nik'] = $user['nik'];
                $_SESSION['nama'] = $user['nama'];
                $_SESSION['email'] = $user['email'];
                $_SESSION['no_telepon'] = $user['no_telepon'];
                $_SESSION['role'] = $user['role'];

                jsonResponse(200, "Login berhasil!", [
                    'user_id' => $user['id'],
                    'nik' => $user['nik'],
                    'nama' => $user['nama'],
                    'email' => $user['email'],
                    'no_telepon' => $user['no_telepon'],
                    'role' => $user['role']
                ]);
            } else {
                jsonResponse(401, "Email/NIK atau Password salah.");
            }
        } catch (PDOException $e) {
            jsonResponse(500, "Kesalahan database: " . $e->getMessage());
        }
        break;

    case 'register':
        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            jsonResponse(405, "Metode request tidak diizinkan.");
        }

        $input = json_decode(file_get_contents('php://input'), true);
        
        $nik = trim($input['nik'] ?? '');
        $nama = trim($input['nama'] ?? '');
        $email = trim($input['email'] ?? '');
        $password = $input['password'] ?? '';
        $no_telepon = trim($input['no_telepon'] ?? '');

        // Validation
        if (empty($nik) || empty($nama) || empty($email) || empty($password) || empty($no_telepon)) {
            jsonResponse(400, "Semua formulir pendaftaran wajib diisi.");
        }

        if (!preg_match('/^[0-9]{16}$/', $nik)) {
            jsonResponse(400, "NIK harus terdiri dari 16 digit angka.");
        }

        if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
            jsonResponse(400, "Format email tidak valid.");
        }

        if (strlen($password) < 6) {
            jsonResponse(400, "Password minimal 6 karakter.");
        }

        if (!preg_match('/^[0-9+ -]{8,15}$/', $no_telepon)) {
            jsonResponse(400, "Format nomor telepon tidak valid.");
        }

        try {
            // Check if NIK exists
            $stmt = $pdo->prepare("SELECT id FROM users WHERE nik = ?");
            $stmt->execute([$nik]);
            if ($stmt->fetch()) {
                jsonResponse(400, "NIK sudah terdaftar di sistem.");
            }

            // Check if Email exists
            $stmt = $pdo->prepare("SELECT id FROM users WHERE email = ?");
            $stmt->execute([$email]);
            if ($stmt->fetch()) {
                jsonResponse(400, "Email sudah terdaftar di sistem.");
            }

            // Hash Password
            $hashedPassword = password_hash($password, PASSWORD_BCRYPT);

            // Insert User
            $stmt = $pdo->prepare("INSERT INTO users (nik, nama, email, password, no_telepon, role) VALUES (?, ?, ?, ?, ?, 'warga')");
            $stmt->execute([$nik, $nama, $email, $hashedPassword, $no_telepon]);

            jsonResponse(201, "Pendaftaran berhasil! Silakan login.");
        } catch (PDOException $e) {
            jsonResponse(500, "Pendaftaran gagal akibat gangguan database: " . $e->getMessage());
        }
        break;

    case 'logout':
        // Destroy Session
        $_SESSION = [];
        if (ini_get("session.use_cookies")) {
            $params = session_get_cookie_params();
            setcookie(session_name(), '', time() - 42000,
                $params["path"], $params["domain"],
                $params["secure"], $params["httponly"]
            );
        }
        session_destroy();
        jsonResponse(200, "Logout berhasil.");
        break;

    default:
        jsonResponse(404, "Aksi tidak ditemukan.");
        break;
}
