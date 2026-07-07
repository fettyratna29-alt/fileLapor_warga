-- Database: LaporWarga
CREATE DATABASE IF NOT EXISTS `lapor_warga` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE `lapor_warga`;

-- 1. Table: users
CREATE TABLE IF NOT EXISTS `users` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `nik` VARCHAR(16) UNIQUE NOT NULL,
    `nama` VARCHAR(100) NOT NULL,
    `email` VARCHAR(100) UNIQUE NOT NULL,
    `password` VARCHAR(255) NOT NULL,
    `no_telepon` VARCHAR(15) NOT NULL,
    `role` ENUM('warga', 'admin') DEFAULT 'warga',
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 2. Table: categories
CREATE TABLE IF NOT EXISTS `categories` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `nama_kategori` VARCHAR(50) UNIQUE NOT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 3. Table: reports
CREATE TABLE IF NOT EXISTS `reports` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `user_id` INT NOT NULL,
    `category_id` INT NOT NULL,
    `judul` VARCHAR(100) NOT NULL,
    `isi_laporan` TEXT NOT NULL,
    `foto` VARCHAR(255) DEFAULT NULL,
    `status` ENUM('pending', 'proses', 'selesai', 'ditolak') DEFAULT 'pending',
    `catatan_admin` TEXT DEFAULT NULL,
    `tanggal_kejadian` DATE NOT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
    FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Seed Default Categories
INSERT INTO `categories` (`nama_kategori`) VALUES 
('Infrastruktur (Jalan, Jembatan, Penerangan)'),
('Kebersihan & Lingkungan (Sampah, Banjir)'),
('Keamanan & Ketertiban (Pencurian, Tawuran)'),
('Kesehatan & Fasilitas Medis'),
('Pelayanan Publik (Administrasi, Pungli)'),
('Lain-lain')
ON DUPLICATE KEY UPDATE `nama_kategori` = VALUES(`nama_kategori`);

-- Seed Default Users
-- Admin: email = admin@laporwarga.go.id, password = AdminLapor123!, NIK = 0000000000000000
-- Citizen: email = warga@gmail.com, password = WargaLapor123!, NIK = 3201010101010001
INSERT INTO `users` (`nik`, `nama`, `email`, `password`, `no_telepon`, `role`) VALUES
('0000000000000000', 'Administrator LaporWarga', 'admin@laporwarga.go.id', '$2y$10$QVvhPYmXbtgndt48CDx8L.rrzIFCzQZGgTUHCwn/h1jQ4JWQqAkT.', '081234567890', 'admin'),
('3201010101010001', 'Fetty Amalia', 'warga@gmail.com', '$2y$10$TeWY1xa8Bf8lr/RLc8cKQ.BL.RoIgZr2Ur09v0V1aUQ5AtrTA6NJy', '089876543210', 'warga')
ON DUPLICATE KEY UPDATE `nama` = VALUES(`nama`);
