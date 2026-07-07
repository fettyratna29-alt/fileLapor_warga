import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../models/report.dart';
import '../../config.dart';

class DetailLaporanScreen extends StatefulWidget {
  const DetailLaporanScreen({super.key});

  @override
  State<DetailLaporanScreen> createState() => _DetailLaporanScreenState();
}

class _DetailLaporanScreenState extends State<DetailLaporanScreen> {
  ReportModel? _report;
  bool _isLoading = true;
  bool _isDeleting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reportId = ModalRoute.of(context)!.settings.arguments as int;
    _loadReportDetail(reportId);
  }

  Future<void> _loadReportDetail(int reportId) async {
    final detail = await ApiService().fetchReportDetail(reportId);
    setState(() {
      _report = detail;
      _isLoading = false;
    });
  }

  Future<void> _handleDeleteReport() async {
    final reportId = _report?.id;
    if (reportId == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Pengaduan'),
        content: const Text('Apakah Anda yakin ingin menghapus/membatalkan pengaduan ini? Tindakan ini tidak dapat dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() {
      _isDeleting = true;
    });

    final result = await ApiService().deleteReport(reportId);

    if (mounted) {
      setState(() {
        _isDeleting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message']),
          backgroundColor: result['success'] ? Colors.green : Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );

      if (result['success']) {
        Navigator.pop(context, true);
      }
    }
  }

  Widget _buildTimelineStep(String stepTitle, String stepDesc, bool isActive, bool isSuccess, bool isDanger) {
    Color stepColor = const Color(0xFF94A3B8);
    IconData stepIcon = Icons.circle;
    double iconSize = 14;

    if (isActive) {
      stepColor = const Color(0xFF5F3DC4);
      stepIcon = Icons.radio_button_checked;
    }
    if (isSuccess) {
      stepColor = const Color(0xFF16A34A);
      stepIcon = Icons.check_circle;
      iconSize = 20;
    }
    if (isDanger) {
      stepColor = const Color(0xFFDC2626);
      stepIcon = Icons.cancel;
      iconSize = 20;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Icon(stepIcon, size: iconSize, color: stepColor),
            Container(
              width: 2,
              height: 40,
              color: const Color(0xFFCBD5E1),
            ),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                stepTitle,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: isActive || isSuccess || isDanger ? const Color(0xFF1E293B) : const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                stepDesc,
                style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), height: 1.3),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineLastStep(String stepTitle, String stepDesc, bool isSuccess, bool isDanger) {
    Color stepColor = const Color(0xFF94A3B8);
    IconData stepIcon = Icons.circle_outlined;
    double iconSize = 14;

    if (isSuccess) {
      stepColor = const Color(0xFF16A34A);
      stepIcon = Icons.check_circle;
      iconSize = 20;
    } else if (isDanger) {
      stepColor = const Color(0xFFDC2626);
      stepIcon = Icons.cancel;
      iconSize = 20;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(stepIcon, size: iconSize, color: stepColor),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                stepTitle,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: isSuccess || isDanger ? const Color(0xFF1E293B) : const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                stepDesc,
                style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), height: 1.3),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Detail Pengaduan'),
        backgroundColor: Colors.white,
        elevation: 0.5,
        foregroundColor: const Color(0xFF1E293B),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF5F3DC4)))
          : _report == null
              ? const Center(child: Text('Laporan tidak ditemukan.'))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header Card
                      Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        color: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF5F3DC4).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      _report!.namaKategori ?? 'Kategori',
                                      style: const TextStyle(
                                        color: Color(0xFF5F3DC4),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '#LW-${_report!.id}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF94A3B8),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _report!.judul,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1E293B),
                                  height: 1.3,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Kejadian: ${_report!.tanggalKejadian}',
                                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Content Description Card
                      Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        color: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Isi Laporan / Deskripsi',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _report!.isiLaporan,
                                style: const TextStyle(fontSize: 13, color: Color(0xFF334155), height: 1.5),
                              ),
                              
                              if (_report!.foto != null && _report!.foto!.isNotEmpty) ...[
                                const SizedBox(height: 18),
                                const Text(
                                  'Foto Pendukung',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1E293B),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.network(
                                    '${AppConfig.baseUrl}/uploads/${_report!.foto}',
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                    height: 220,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Container(
                                        height: 120,
                                        color: const Color(0xFFF1F5F9),
                                        child: const Center(
                                          child: Text(
                                            'Gagal memuat foto lampiran.',
                                            style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ]
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Timeline Tracker Card
                      Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        color: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Status Laporan',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Padding(
                                padding: const EdgeInsets.only(left: 8.0),
                                child: Column(
                                  children: [
                                    _buildTimelineStep(
                                      'Pending',
                                      'Laporan diterima dan menunggu verifikasi admin.',
                                      _report!.status == 'pending',
                                      _report!.status != 'pending',
                                      false,
                                    ),
                                    _buildTimelineStep(
                                      'Proses Tindak Lanjut',
                                      'Laporan sedang diproses dan ditindaklanjuti.',
                                      _report!.status == 'proses',
                                      _report!.status == 'selesai',
                                      false,
                                    ),
                                    _buildTimelineLastStep(
                                      _report!.status == 'ditolak' ? 'Ditolak' : 'Selesai',
                                      _report!.status == 'ditolak'
                                          ? 'Pengaduan ditolak oleh Administrator.'
                                          : 'Pengaduan telah selesai ditindaklanjuti.',
                                      _report!.status == 'selesai',
                                      _report!.status == 'ditolak',
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Admin Response Card
                      if (_report!.catatanAdmin != null && _report!.catatanAdmin!.isNotEmpty)
                        Card(
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: const Color(0xFF5F3DC4).withOpacity(0.15)),
                          ),
                          color: const Color(0xFFF1F0FE),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: const [
                                    Text('💬', style: TextStyle(fontSize: 16)),
                                    SizedBox(width: 8),
                                    Text(
                                      'Tanggapan Admin',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF512DA8),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _report!.catatanAdmin!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF1E293B),
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (_report!.status == 'pending') ...[
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: _isDeleting ? null : _handleDeleteReport,
                          icon: _isDeleting
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(color: Colors.red, strokeWidth: 2),
                                )
                              : const Icon(Icons.delete_outline, color: Colors.red),
                          label: const Text(
                            'Batalkan / Hapus Pengaduan',
                            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.red),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
    );
  }
}
