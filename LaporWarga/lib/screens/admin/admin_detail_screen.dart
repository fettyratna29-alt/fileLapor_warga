import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../models/report.dart';
import '../../config.dart';

class AdminDetailScreen extends StatefulWidget {
  const AdminDetailScreen({super.key});

  @override
  State<AdminDetailScreen> createState() => _AdminDetailScreenState();
}

class _AdminDetailScreenState extends State<AdminDetailScreen> {
  ReportModel? _report;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isDeleting = false;
  bool _initialized = false;

  final _formKey = GlobalKey<FormState>();
  final _feedbackController = TextEditingController();
  String _selectedStatus = 'pending';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final reportId = ModalRoute.of(context)!.settings.arguments as int;
      _loadReportDetail(reportId);
    }
  }

  Future<void> _loadReportDetail(int reportId) async {
    final detail = await ApiService().fetchReportDetail(reportId);
    if (detail != null) {
      setState(() {
        _report = detail;
        _selectedStatus = detail.status;
        _feedbackController.text = detail.catatanAdmin ?? '';
        _isLoading = false;
      });
    } else {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _handleUpdateStatus() async {
    // Null-safe form validation
    if (_formKey.currentState == null) return;
    if (!_formKey.currentState!.validate()) return;
    if (_report == null) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final status = _selectedStatus;
      final feedback = _feedbackController.text.trim();

      print('[Admin] Updating report ${_report!.id} → status: $status');

      final result = await ApiService().updateReportStatus(_report!.id, status, feedback);

      print('[Admin] Update result: $result');

      if (result['success'] == true) {
        // Await reload BEFORE re-enabling the button
        // This prevents race condition where reload overwrites the dropdown
        await _loadReportDetail(_report!.id);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Status laporan berhasil diperbarui!'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              duration: Duration(seconds: 3),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Gagal memperbarui status.'),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
    } catch (e) {
      print('[Admin] _handleUpdateStatus ERROR: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Terjadi kesalahan: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      // ALWAYS reset _isSaving
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _handleDeleteReport() async {
    if (_report == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Pengaduan (Admin)'),
        content: const Text('Apakah Anda yakin ingin menghapus pengaduan ini secara permanen dari sistem? Tindakan ini tidak dapat dibatalkan.'),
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

    final result = await ApiService().deleteReport(_report!.id);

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
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Detail Pengaduan (Admin)'),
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

                      // Reporter Identity Card (Visible to admin only)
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
                                'Identitas Pelapor (Warga)',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                              ),
                              const Divider(height: 16, color: Color(0xFFE2E8F0)),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    radius: 20,
                                    backgroundColor: Colors.grey.shade200,
                                    child: const Icon(Icons.person, color: Color(0xFF64748B)),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _report!.namaPelapor ?? 'Nama Pelapor',
                                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'NIK: ${_report!.nikPelapor}',
                                          style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Nomor Telepon: ${_report!.telpPelapor}',
                                          style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                        ),
                                      ],
                                    ),
                                  )
                                ],
                              )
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
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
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
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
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
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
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

                      // Admin Action Panel Card
                      Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: Colors.red.shade200),
                        ),
                        color: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'Tindakan Administrator',
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFFDC2626)),
                                ),
                                const Divider(height: 16, color: Color(0xFFE2E8F0)),
                                
                                // Status Select Dropdown
                                const Text(
                                  'Ubah Status Pengaduan',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8F9FA),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: const Color(0xFFE2E8F0)),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _selectedStatus,
                                      isExpanded: true,
                                      items: const [
                                        DropdownMenuItem(value: 'pending', child: Text('Pending (Menunggu Verifikasi)')),
                                        DropdownMenuItem(value: 'proses', child: Text('Proses (Tindak Lanjut)')),
                                        DropdownMenuItem(value: 'selesai', child: Text('Selesai (Ditindaklanjuti)')),
                                        DropdownMenuItem(value: 'ditolak', child: Text('Ditolak')),
                                      ],
                                      onChanged: (val) {
                                        if (val != null) {
                                          setState(() {
                                            _selectedStatus = val;
                                          });
                                        }
                                      },
                                    ),
                                  ),
                                ),
                                
                                const SizedBox(height: 14),

                                // Feedback Text Field
                                const Text(
                                  'Catatan Tanggapan / Alasan',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _feedbackController,
                                  maxLines: 3,
                                  decoration: InputDecoration(
                                    hintText: 'Tuliskan catatan tindak lanjut dari instansi atau alasan mengapa pengaduan ditolak...',
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                    contentPadding: const EdgeInsets.all(12),
                                    filled: true,
                                    fillColor: const Color(0xFFF8F9FA),
                                  ),
                                  validator: (value) {
                                    // Catatan bersifat opsional
                                    return null;
                                  },
                                ),

                                const SizedBox(height: 18),

                                ElevatedButton(
                                  onPressed: _isSaving ? null : _handleUpdateStatus,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF5F3DC4),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                  child: _isSaving
                                      ? const SizedBox(
                                          height: 18,
                                          width: 18,
                                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                        )
                                      : const Text('Simpan Tindakan', style: TextStyle(fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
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
                          'Hapus Laporan Secara Permanen',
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
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
    );
  }
}
