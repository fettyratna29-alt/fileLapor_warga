import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../profile_screen.dart';
import 'admin_reports_screen.dart';
import 'admin_categories_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _selectedIndex = 0;
  bool _isLoading = false;
  
  int _totalLaporan = 0;
  int _totalWarga = 0;
  int _pending = 0;
  int _proses = 0;
  int _selesai = 0;
  int _ditolak = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() {
      _isLoading = true;
    });

    final stats = await ApiService().fetchAdminStats();
    if (stats != null) {
      setState(() {
        _totalLaporan = stats['total_laporan'] ?? 0;
        _totalWarga = stats['total_warga'] ?? 0;
        _pending = stats['pending'] ?? 0;
        _proses = stats['proses'] ?? 0;
        _selesai = stats['selesai'] ?? 0;
        _ditolak = stats['ditolak'] ?? 0;
      });
    }

    setState(() {
      _isLoading = false;
    });
  }

  Widget _buildDashboardTab() {
    final user = ApiService().currentUser;

    return RefreshIndicator(
      onRefresh: _loadStats,
      color: const Color(0xFF5F3DC4),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Welcome Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Mode Administrator',
                      style: TextStyle(fontSize: 12, color: Color(0xFFDC2626), fontWeight: FontWeight.bold, letterSpacing: 0.5),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user?.nama ?? 'Admin',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF1E293B)),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: const Text(
                    'ADMIN',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFFDC2626)),
                  ),
                )
              ],
            ),
            const SizedBox(height: 24),

            // Top Stats Card (Total & Registered Citizens)
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              color: const Color(0xFF1E293B),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Laporan Masuk',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        const Icon(Icons.assignment_outlined, color: Colors.white70, size: 20),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _totalLaporan.toString(),
                        style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w900),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Divider(color: Colors.white24, thickness: 1),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Warga Terdaftar',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        Text(
                          '$_totalWarga Orang',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Status Breakdown Grid
            _isLoading
                ? const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator(color: Color(0xFF5F3DC4))))
                : Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _buildGridStatCard(
                              'Pending',
                              _pending.toString(),
                              const Color(0xFFE0F2FE),
                              const Color(0xFF0284C7),
                              'pending',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildGridStatCard(
                              'Proses',
                              _proses.toString(),
                              const Color(0xFFFEF3C7),
                              const Color(0xFFD97706),
                              'proses',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildGridStatCard(
                              'Selesai',
                              _selesai.toString(),
                              const Color(0xFFDCFCE7),
                              const Color(0xFF16A34A),
                              'selesai',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildGridStatCard(
                              'Ditolak',
                              _ditolak.toString(),
                              const Color(0xFFFEE2E2),
                              const Color(0xFFDC2626),
                              'ditolak',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

            const SizedBox(height: 28),
            const Text(
              'Pintasan Kelola',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF1E293B)),
            ),
            const SizedBox(height: 12),

            // Quick Shortcut buttons
            _buildShortcutButton(
              '📁 Kelola Laporan Masuk',
              'Periksa dan verifikasi keluhan dari warga',
              () {
                setState(() {
                  _selectedIndex = 1; // Go to reports tab
                });
              },
            ),
            const SizedBox(height: 12),
            _buildShortcutButton(
              '🏷️ Kelola Kategori Pengaduan',
              'Tambah, edit, atau hapus kategori laporan',
              () {
                setState(() {
                  _selectedIndex = 2; // Go to categories tab
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGridStatCard(String label, String value, Color bgColor, Color textColor, String statusFilter) {
    return InkWell(
      onTap: () {
        setState(() {
          _selectedIndex = 1; // Swap to reports tab
        });
        // We'll set the status filter dynamically inside the report screen
        adminSelectedStatusFilter = statusFilter;
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: textColor),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: textColor.withOpacity(0.85)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShortcutButton(String title, String subtitle, VoidCallback onPressed) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      color: Colors.white,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E293B))),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text(subtitle, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
        ),
        trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
        onTap: onPressed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> tabs = [
      _buildDashboardTab(),
      const AdminReportsScreen(),
      const AdminCategoriesScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text(
          _selectedIndex == 0
              ? 'Dashboard Admin'
              : _selectedIndex == 1
                  ? 'Kelola Laporan Warga'
                  : _selectedIndex == 2
                      ? 'Kelola Kategori'
                      : 'Profil Admin',
          style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF1E293B), fontSize: 18),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        automaticallyImplyLeading: false,
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: tabs,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        selectedItemColor: const Color(0xFF5F3DC4),
        unselectedItemColor: const Color(0xFF94A3B8),
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment_outlined),
            activeIcon: Icon(Icons.assignment),
            label: 'Laporan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.label_outline),
            activeIcon: Icon(Icons.label),
            label: 'Kategori',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            activeIcon: Icon(Icons.settings),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
