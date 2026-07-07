import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../models/report.dart';

// Shared state for filtering from dashboard
String adminSelectedStatusFilter = 'all';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  List<ReportModel> _allReports = [];
  List<ReportModel> _filteredReports = [];
  List<Map<String, dynamic>> _categories = [];
  
  bool _isLoading = false;
  String _selectedCategoryFilter = 'all';
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _applyFiltersAndSearch();
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
    });

    final reports = await ApiService().fetchReports();
    final cats = await ApiService().fetchCategories();

    setState(() {
      _allReports = reports;
      _categories = cats;
      _isLoading = false;
    });

    _applyFiltersAndSearch();
  }

  void _applyFiltersAndSearch() {
    final query = _searchController.text.toLowerCase().trim();

    setState(() {
      _filteredReports = _allReports.where((rep) {
        // 1. Status Filter
        final matchesStatus = adminSelectedStatusFilter == 'all' || rep.status == adminSelectedStatusFilter;

        // 2. Category Filter
        final matchesCategory = _selectedCategoryFilter == 'all' || rep.categoryId.toString() == _selectedCategoryFilter;

        // 3. Search Query (Matches title, reporter name, or reporter NIK)
        final matchesQuery = query.isEmpty ||
            rep.judul.toLowerCase().contains(query) ||
            (rep.namaPelapor?.toLowerCase().contains(query) ?? false) ||
            (rep.nikPelapor?.contains(query) ?? false);

        return matchesStatus && matchesCategory && matchesQuery;
      }).toList();
    });
  }

  void _changeStatusFilter(String val) {
    setState(() {
      adminSelectedStatusFilter = val;
    });
    _applyFiltersAndSearch();
  }

  Widget _buildStatusFilterPills() {
    final List<Map<String, String>> statusOptions = [
      {'val': 'all', 'lbl': 'Semua'},
      {'val': 'pending', 'lbl': 'Pending'},
      {'val': 'proses', 'lbl': 'Proses'},
      {'val': 'selesai', 'lbl': 'Selesai'},
      {'val': 'ditolak', 'lbl': 'Ditolak'},
    ];

    return SizedBox(
      height: 38,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: statusOptions.length,
        itemBuilder: (context, index) {
          final opt = statusOptions[index];
          final isSelected = adminSelectedStatusFilter == opt['val'];

          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: FilterChip(
              label: Text(
                opt['lbl']!,
                style: TextStyle(
                  color: isSelected ? Colors.white : const Color(0xFF64748B),
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              selected: isSelected,
              onSelected: (_) => _changeStatusFilter(opt['val']!),
              backgroundColor: Colors.white,
              selectedColor: const Color(0xFF5F3DC4),
              checkmarkColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: isSelected ? const Color(0xFF5F3DC4) : const Color(0xFFE2E8F0),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildReportItem(ReportModel rep) {
    Color statusColor;
    if (rep.status == 'proses') {
      statusColor = const Color(0xFFD97706);
    } else if (rep.status == 'selesai') {
      statusColor = const Color(0xFF16A34A);
    } else if (rep.status == 'ditolak') {
      statusColor = const Color(0xFFDC2626);
    } else {
      statusColor = const Color(0xFF0284C7);
    }

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      color: Colors.white,
      child: InkWell(
        onTap: () async {
          await Navigator.pushNamed(context, '/admin_detail', arguments: rep.id);
          _loadInitialData(); // Refresh on return
        },
        borderRadius: BorderRadius.circular(16),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 5,
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF5F3DC4).withOpacity(0.08),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              rep.namaKategori ?? 'Kategori',
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF5F3DC4)),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              rep.status.toUpperCase(),
                              style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: statusColor, letterSpacing: 0.5),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        rep.judul,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Pelapor: ${rep.namaPelapor} (${rep.nikPelapor})',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        rep.isiLaporan,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.4),
                      ),
                      const SizedBox(height: 12),
                      const Divider(color: Color(0xFFE2E8F0), height: 1),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '📅 Kejadian: ${rep.tanggalKejadian}',
                            style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8), fontWeight: FontWeight.w500),
                          ),
                          Text(
                            '#LW-${rep.id}',
                            style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8), fontWeight: FontWeight.bold),
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Filter Panel Header
        Container(
          color: Colors.white,
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              // Search field
              TextField(
                controller: _searchController,
                onChanged: (_) => _applyFiltersAndSearch(),
                decoration: InputDecoration(
                  hintText: 'Cari judul, nama pelapor, atau NIK...',
                  prefixIcon: const Icon(Icons.search, color: Color(0xFF94A3B8)),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _applyFiltersAndSearch();
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFF5F3DC4)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              
              // Status selector pills
              _buildStatusFilterPills(),
              const SizedBox(height: 8),

              // Category dropdown filter
              Row(
                children: [
                  const Text('Filter Kategori: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedCategoryFilter,
                          style: const TextStyle(fontSize: 12, color: Color(0xFF1E293B), fontWeight: FontWeight.bold),
                          isExpanded: true,
                          items: [
                            const DropdownMenuItem(value: 'all', child: Text('Semua Kategori')),
                            ..._categories.map((cat) {
                              return DropdownMenuItem(
                                value: cat['id'].toString(),
                                child: Text(cat['nama_kategori'].toString()),
                              );
                            }),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _selectedCategoryFilter = val;
                              });
                              _applyFiltersAndSearch();
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              )
            ],
          ),
        ),

        // Reports List view
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadInitialData,
            color: const Color(0xFF5F3DC4),
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF5F3DC4)))
                : _filteredReports.isEmpty
                    ? ListView(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 20),
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('📁', style: TextStyle(fontSize: 48)),
                                SizedBox(height: 12),
                                Text(
                                  'Tidak ada pengaduan cocok.',
                                  style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Harap periksa kata kunci atau kategori filter Anda.',
                                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16.0),
                        itemCount: _filteredReports.length,
                        itemBuilder: (context, index) {
                          return _buildReportItem(_filteredReports[index]);
                        },
                      ),
          ),
        ),
      ],
    );
  }
}
