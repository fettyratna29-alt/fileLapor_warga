<?php
require_once 'config.php';

// Enforce authentication
$user = requireAuth();
$userId = $user['id'];
$userRole = $user['role'];

$action = $_GET['action'] ?? 'list';

switch ($action) {
    case 'list':
        try {
            // Admin sees all reports, Citizen only sees their own
            if ($userRole === 'admin') {
                $sql = "SELECT r.*, u.nama as nama_pelapor, u.nik as nik_pelapor, c.nama_kategori 
                        FROM reports r 
                        JOIN users u ON r.user_id = u.id 
                        JOIN categories c ON r.category_id = c.id 
                        ORDER BY r.created_at DESC";
                $stmt = $pdo->query($sql);
            } else {
                $sql = "SELECT r.*, u.nama as nama_pelapor, u.nik as nik_pelapor, c.nama_kategori 
                        FROM reports r 
                        JOIN users u ON r.user_id = u.id 
                        JOIN categories c ON r.category_id = c.id 
                        WHERE r.user_id = ? 
                        ORDER BY r.created_at DESC";
                $stmt = $pdo->prepare($sql);
                $stmt->execute([$userId]);
            }
            $reports = $stmt->fetchAll();
            jsonResponse(200, "Daftar laporan berhasil diambil.", $reports);
        } catch (PDOException $e) {
            jsonResponse(500, "Kesalahan database: " . $e->getMessage());
        }
        break;

    case 'detail':
        $id = intval($_GET['id'] ?? 0);
        if ($id <= 0) {
            jsonResponse(400, "ID laporan tidak valid.");
        }

        try {
            // Fetch report details
            $stmt = $pdo->prepare("SELECT r.*, u.nama as nama_pelapor, u.nik as nik_pelapor, u.no_telepon as telp_pelapor, c.nama_kategori 
                                   FROM reports r 
                                   JOIN users u ON r.user_id = u.id 
                                   JOIN categories c ON r.category_id = c.id 
                                   WHERE r.id = ?");
            $stmt->execute([$id]);
            $report = $stmt->fetch();

            if (!$report) {
                jsonResponse(404, "Laporan tidak ditemukan.");
            }

            // IDOR Protection: Warga can only view their own reports
            if ($userRole !== 'admin' && $report['user_id'] != $userId) {
                jsonResponse(403, "Akses ditolak: Anda tidak berhak melihat laporan ini.");
            }

            jsonResponse(200, "Detail laporan berhasil diambil.", $report);
        } catch (PDOException $e) {
            jsonResponse(500, "Kesalahan database: " . $e->getMessage());
        }
        break;

    case 'create':
        // Citizens (warga) only
        if ($userRole !== 'warga') {
            jsonResponse(403, "Hanya warga yang dapat membuat laporan.");
        }

        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            jsonResponse(405, "Metode request tidak diizinkan.");
        }

        $judul = trim($_POST['judul'] ?? '');
        $isi_laporan = trim($_POST['isi_laporan'] ?? '');
        $category_id = intval($_POST['category_id'] ?? 0);
        $tanggal_kejadian = trim($_POST['tanggal_kejadian'] ?? '');

        // Validation
        if (empty($judul) || empty($isi_laporan) || $category_id <= 0 || empty($tanggal_kejadian)) {
            jsonResponse(400, "Semua data laporan wajib diisi.");
        }

        // Validate Category Exists
        try {
            $catStmt = $pdo->prepare("SELECT id FROM categories WHERE id = ?");
            $catStmt->execute([$category_id]);
            if (!$catStmt->fetch()) {
                jsonResponse(400, "Kategori laporan tidak valid.");
            }
        } catch (PDOException $e) {
            jsonResponse(500, "Kesalahan database: " . $e->getMessage());
        }

        // Validate Date Format (YYYY-MM-DD)
        if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $tanggal_kejadian)) {
            jsonResponse(400, "Format tanggal kejadian tidak valid (harus YYYY-MM-DD).");
        }

        // Handle Image Upload
        $foto_filename = null;
        if (isset($_FILES['foto']) && $_FILES['foto']['error'] !== UPLOAD_ERR_NO_FILE) {
            $file = $_FILES['foto'];

            if ($file['error'] !== UPLOAD_ERR_OK) {
                jsonResponse(400, "Terjadi kesalahan saat mengunggah foto.");
            }

            // Limit file size (2MB)
            if ($file['size'] > 2 * 1024 * 1024) {
                jsonResponse(400, "Ukuran file terlalu besar. Maksimum adalah 2MB.");
            }

            // Secure validation: Check extensions
            $ext = strtolower(pathinfo($file['name'], PATHINFO_EXTENSION));
            $allowedExtensions = ['jpg', 'jpeg', 'png', 'webp'];
            if (!in_array($ext, $allowedExtensions)) {
                jsonResponse(400, "Format file tidak didukung. Gunakan JPG, JPEG, PNG, atau WEBP.");
            }

            // Secure validation: Check MIME type of the file
            $tmpPath = $file['tmp_name'];
            $finfo = finfo_open(FILEINFO_MIME_TYPE);
            $mimeType = finfo_file($finfo, $tmpPath);
            finfo_close($finfo);

            $allowedMimes = ['image/jpeg', 'image/png', 'image/webp'];
            if (!in_array($mimeType, $allowedMimes)) {
                jsonResponse(400, "Tipe file tidak valid. File harus berupa gambar asli.");
            }

            // Generate unique random name to prevent directory traversal and file overwrites
            $foto_filename = bin2hex(random_bytes(16)) . '.' . $ext;
            $uploadDir = __DIR__ . '/uploads/';

            if (!is_dir($uploadDir)) {
                mkdir($uploadDir, 0755, true);
            }

            $destination = $uploadDir . $foto_filename;
            if (!move_uploaded_file($tmpPath, $destination)) {
                jsonResponse(500, "Gagal memindahkan file ke direktori unggahan.");
            }
        }

        try {
            $stmt = $pdo->prepare("INSERT INTO reports (user_id, category_id, judul, isi_laporan, foto, status, tanggal_kejadian) 
                                   VALUES (?, ?, ?, ?, ?, 'pending', ?)");
            $stmt->execute([$userId, $category_id, $judul, $isi_laporan, $foto_filename, $tanggal_kejadian]);

            jsonResponse(201, "Laporan pengaduan berhasil dikirim.");
        } catch (PDOException $e) {
            // Delete uploaded file if DB insert fails to save disk space
            if ($foto_filename && file_exists($uploadDir . $foto_filename)) {
                unlink($uploadDir . $foto_filename);
            }
            jsonResponse(500, "Gagal mengirim laporan: " . $e->getMessage());
        }
        break;

    case 'update_status':
        // Admin only
        requireRole('admin');

        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            jsonResponse(405, "Metode request tidak diizinkan.");
        }

        $input = json_decode(file_get_contents('php://input'), true);
        $reportId = intval($input['id'] ?? 0);
        $status = trim($input['status'] ?? '');
        $catatan_admin = trim($input['catatan_admin'] ?? '');

        if ($reportId <= 0 || empty($status)) {
            jsonResponse(400, "ID dan Status wajib diisi.");
        }

        $allowedStatus = ['pending', 'proses', 'selesai', 'ditolak'];
        if (!in_array($status, $allowedStatus)) {
            jsonResponse(400, "Status tidak valid.");
        }

        try {
            // Verify report exists
            $stmt = $pdo->prepare("SELECT id FROM reports WHERE id = ?");
            $stmt->execute([$reportId]);
            if (!$stmt->fetch()) {
                jsonResponse(404, "Laporan tidak ditemukan.");
            }

            // Update status and catatann admin
            $stmt = $pdo->prepare("UPDATE reports SET status = ?, catatan_admin = ? WHERE id = ?");
            $stmt->execute([$status, $catatan_admin, $reportId]);

            jsonResponse(200, "Status laporan berhasil diperbarui.");
        } catch (PDOException $e) {
            jsonResponse(500, "Gagal memperbarui status: " . $e->getMessage());
        }
        break;

    case 'admin_stats':
        // Admin only
        requireRole('admin');

        try {
            // Total Citizens
            $citizenCount = $pdo->query("SELECT COUNT(*) FROM users WHERE role = 'warga'")->fetchColumn();

            // Total Reports
            $totalReports = $pdo->query("SELECT COUNT(*) FROM reports")->fetchColumn();

            // Counts by status
            $pendingCount = $pdo->query("SELECT COUNT(*) FROM reports WHERE status = 'pending'")->fetchColumn();
            $prosesCount = $pdo->query("SELECT COUNT(*) FROM reports WHERE status = 'proses'")->fetchColumn();
            $selesaiCount = $pdo->query("SELECT COUNT(*) FROM reports WHERE status = 'selesai'")->fetchColumn();
            $ditolakCount = $pdo->query("SELECT COUNT(*) FROM reports WHERE status = 'ditolak'")->fetchColumn();

            jsonResponse(200, "Statistik admin berhasil diambil.", [
                'total_warga' => intval($citizenCount),
                'total_laporan' => intval($totalReports),
                'pending' => intval($pendingCount),
                'proses' => intval($prosesCount),
                'selesai' => intval($selesaiCount),
                'ditolak' => intval($ditolakCount),
            ]);
        } catch (PDOException $e) {
            jsonResponse(500, "Kesalahan database: " . $e->getMessage());
        }
        break;

    default:
        jsonResponse(404, "Aksi tidak ditemukan.");
        break;
}
