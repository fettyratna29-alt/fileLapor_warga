<?php

namespace Database\Seeders;

use App\Models\User;
use App\Models\Category;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class DatabaseSeeder extends Seeder
{
    /**
     * Seed the application's database.
     */
    public function run(): void
    {
        // 1. Seed Categories
        $categories = [
            'Infrastruktur (Jalan, Jembatan, Penerangan)',
            'Kebersihan & Lingkungan (Sampah, Banjir)',
            'Keamanan & Ketertiban (Pencurian, Tawuran)',
            'Kesehatan & Fasilitas Medis',
            'Pelayanan Publik (Administrasi, Pungli)',
            'Lain-lain',
        ];

        foreach ($categories as $cat) {
            Category::firstOrCreate(['nama_kategori' => $cat]);
        }

        // 2. Seed Admin User
        User::firstOrCreate(
            ['email' => 'admin@laporwarga.go.id'],
            [
                'nik' => '0000000000000000',
                'nama' => 'Administrator LaporWarga',
                'password' => Hash::make('AdminLapor123!'),
                'no_telepon' => '081234567890',
                'role' => 'admin',
            ]
        );

        // 3. Seed Citizen (Warga) User
        User::firstOrCreate(
            ['email' => 'warga@gmail.com'],
            [
                'nik' => '3201010101010001',
                'nama' => 'Fetty Amalia',
                'password' => Hash::make('WargaLapor123!'),
                'no_telepon' => '089876543210',
                'role' => 'warga',
            ]
        );
    }
}
