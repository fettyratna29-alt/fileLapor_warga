<?php
require_once 'config.php';

// Enforce authentication
$user = requireAuth();
$userId = $user['id'];

$action = $_GET['action'] ?? 'get';

switch ($action) {
    case 'get':
        try {
            $stmt = $pdo->prepare("SELECT id, nik, nama, email, no_telepon, role, created_at FROM users WHERE id = ?");
            $stmt->execute([$userId]);
            $profile = $stmt->fetch();

            if (!$profile) {
                jsonResponse(404, "User tidak ditemukan.");
            }

            jsonResponse(200, "Profil berhasil diambil.", $profile);
        } catch (PDOException $e) {
            jsonResponse(500, "Kesalahan database: " . $e->getMessage());
        }
        break;

    case 'update':
        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            jsonResponse(405, "Metode request tidak diizinkan.");
        }

        $input = json_decode(file_get_contents('php://input'), true);
        $nama = trim($input['nama'] ?? '');
        $email = trim($input['email'] ?? '');
        $no_telepon = trim($input['no_telepon'] ?? '');

        if (empty($nama) || empty($email) || empty($no_telepon)) {
            jsonResponse(400, "Semua data profil wajib diisi.");
        }

        if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
            jsonResponse(400, "Format email tidak valid.");
        }

        if (!preg_match('/^[0-9+ -]{8,15}$/', $no_telepon)) {
            jsonResponse(400, "Format nomor telepon tidak valid.");
        }

        try {
            // Check if email already used by someone else
            $stmt = $pdo->prepare("SELECT id FROM users WHERE email = ? AND id != ?");
            $stmt->execute([$email, $userId]);
            if ($stmt->fetch()) {
                jsonResponse(400, "Email sudah terdaftar oleh pengguna lain.");
            }

            // Update user
            $stmt = $pdo->prepare("UPDATE users SET nama = ?, email = ?, no_telepon = ? WHERE id = ?");
            $stmt->execute([$nama, $email, $no_telepon, $userId]);

            // Update session values
            $_SESSION['nama'] = $nama;
            $_SESSION['email'] = $email;
            $_SESSION['no_telepon'] = $no_telepon;

            jsonResponse(200, "Profil berhasil diperbarui.", [
                'nama' => $nama,
                'email' => $email,
                'no_telepon' => $no_telepon
            ]);
        } catch (PDOException $e) {
            jsonResponse(500, "Gagal memperbarui profil: " . $e->getMessage());
        }
        break;

    case 'change_password':
        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            jsonResponse(405, "Metode request tidak diizinkan.");
        }

        $input = json_decode(file_get_contents('php://input'), true);
        $currentPassword = $input['current_password'] ?? '';
        $newPassword = $input['new_password'] ?? '';

        if (empty($currentPassword) || empty($newPassword)) {
            jsonResponse(400, "Password lama dan Password baru wajib diisi.");
        }

        if (strlen($newPassword) < 6) {
            jsonResponse(400, "Password baru minimal 6 karakter.");
        }

        try {
            // Fetch current password hash from DB
            $stmt = $pdo->prepare("SELECT password FROM users WHERE id = ?");
            $stmt->execute([$userId]);
            $dbUser = $stmt->fetch();

            if (!$dbUser) {
                jsonResponse(404, "User tidak ditemukan.");
            }

            // Verify current password
            if (!password_verify($currentPassword, $dbUser['password'])) {
                jsonResponse(400, "Password saat ini (lama) tidak cocok.");
            }

            // Update to new hashed password
            $newHashedPassword = password_hash($newPassword, PASSWORD_BCRYPT);
            $stmt = $pdo->prepare("UPDATE users SET password = ? WHERE id = ?");
            $stmt->execute([$newHashedPassword, $userId]);

            jsonResponse(200, "Password berhasil diubah.");
        } catch (PDOException $e) {
            jsonResponse(500, "Gagal mengubah password: " . $e->getMessage());
        }
        break;

    default:
        jsonResponse(404, "Aksi tidak ditemukan.");
        break;
}
