<?php
require_once 'config.php';

// Ensure user is logged in
$user = requireAuth();

$action = $_GET['action'] ?? 'list';

switch ($action) {
    case 'list':
        try {
            $stmt = $pdo->query("SELECT * FROM categories ORDER BY nama_kategori ASC");
            $categories = $stmt->fetchAll();
            jsonResponse(200, "Daftar kategori berhasil diambil.", $categories);
        } catch (PDOException $e) {
            jsonResponse(500, "Kesalahan database: " . $e->getMessage());
        }
        break;

    case 'create':
        // Admin only
        requireRole('admin');

        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            jsonResponse(405, "Metode request tidak diizinkan.");
        }

        $input = json_decode(file_get_contents('php://input'), true);
        $nama_kategori = trim($input['nama_kategori'] ?? '');

        if (empty($nama_kategori)) {
            jsonResponse(400, "Nama kategori wajib diisi.");
        }

        try {
            // Check duplicates
            $stmt = $pdo->prepare("SELECT id FROM categories WHERE nama_kategori = ?");
            $stmt->execute([$nama_kategori]);
            if ($stmt->fetch()) {
                jsonResponse(400, "Nama kategori sudah ada.");
            }

            $stmt = $pdo->prepare("INSERT INTO categories (nama_kategori) VALUES (?)");
            $stmt->execute([$nama_kategori]);

            jsonResponse(201, "Kategori baru berhasil ditambahkan.");
        } catch (PDOException $e) {
            jsonResponse(500, "Gagal membuat kategori: " . $e->getMessage());
        }
        break;

    case 'update':
        // Admin only
        requireRole('admin');

        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            jsonResponse(405, "Metode request tidak diizinkan.");
        }

        $input = json_decode(file_get_contents('php://input'), true);
        $id = intval($input['id'] ?? 0);
        $nama_kategori = trim($input['nama_kategori'] ?? '');

        if ($id <= 0 || empty($nama_kategori)) {
            jsonResponse(400, "ID dan Nama kategori wajib diisi.");
        }

        try {
            // Check duplicates excluding self
            $stmt = $pdo->prepare("SELECT id FROM categories WHERE nama_kategori = ? AND id != ?");
            $stmt->execute([$nama_kategori, $id]);
            if ($stmt->fetch()) {
                jsonResponse(400, "Nama kategori sudah digunakan.");
            }

            $stmt = $pdo->prepare("UPDATE categories SET nama_kategori = ? WHERE id = ?");
            $stmt->execute([$nama_kategori, $id]);

            jsonResponse(200, "Kategori berhasil diperbarui.");
        } catch (PDOException $e) {
            jsonResponse(500, "Gagal memperbarui kategori: " . $e->getMessage());
        }
        break;

    case 'delete':
        // Admin only
        requireRole('admin');

        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            jsonResponse(405, "Metode request tidak diizinkan.");
        }

        $input = json_decode(file_get_contents('php://input'), true);
        $id = intval($input['id'] ?? 0);

        if ($id <= 0) {
            jsonResponse(400, "ID kategori tidak valid.");
        }

        try {
            // Check if categories is used (PDO with RESTRICT constraint will throw error)
            $stmt = $pdo->prepare("DELETE FROM categories WHERE id = ?");
            $stmt->execute([$id]);

            jsonResponse(200, "Kategori berhasil dihapus.");
        } catch (PDOException $e) {
            // Check for foreign key constraint violation (SQLSTATE 23000)
            if ($e->getCode() == '23000') {
                jsonResponse(400, "Kategori tidak dapat dihapus karena masih digunakan oleh beberapa laporan warga.");
            }
            jsonResponse(500, "Gagal menghapus kategori: " . $e->getMessage());
        }
        break;

    default:
        jsonResponse(404, "Aksi tidak ditemukan.");
        break;
}
