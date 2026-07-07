import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class AdminCategoriesScreen extends StatefulWidget {
  const AdminCategoriesScreen({super.key});

  @override
  State<AdminCategoriesScreen> createState() => _AdminCategoriesScreenState();
}

class _AdminCategoriesScreenState extends State<AdminCategoriesScreen> {
  final _formKey = GlobalKey<FormState>();
  final _categoryNameController = TextEditingController();

  List<Map<String, dynamic>> _categories = [];
  bool _isLoading = false;
  bool _isSaving = false;

  int? _editingCategoryId;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() {
      _isLoading = true;
    });

    final cats = await ApiService().fetchCategories();

    setState(() {
      _categories = cats;
      _isLoading = false;
    });
  }

  Future<void> _handleSubmitCategory() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    final name = _categoryNameController.text.trim();
    Map<String, dynamic> result;

    if (_editingCategoryId != null) {
      // Edit mode
      result = await ApiService().updateCategory(_editingCategoryId!, name);
    } else {
      // Create mode
      result = await ApiService().createCategory(name);
    }

    setState(() {
      _isSaving = false;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message']),
          backgroundColor: result['success'] ? Colors.green : Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      if (result['success']) {
        _categoryNameController.clear();
        setState(() {
          _editingCategoryId = null;
        });
        _loadCategories();
      }
    }
  }

  Future<void> _handleDeleteCategory(int id, String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Kategori'),
        content: Text('Apakah Anda yakin ingin menghapus kategori "$name"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        _isLoading = true;
      });

      final result = await ApiService().deleteCategory(id);

      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(result['success'] ? 'Berhasil' : 'Peringatan Keamanan'),
            content: Text(result['message']),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
        _loadCategories();
      }
    }
  }

  void _startEditing(int id, String currentName) {
    setState(() {
      _editingCategoryId = id;
      _categoryNameController.text = currentName;
    });
  }

  void _cancelEditing() {
    setState(() {
      _editingCategoryId = null;
      _categoryNameController.clear();
    });
  }

  @override
  void dispose() {
    _categoryNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Top Entry / Modification Box
        Container(
          color: Colors.white,
          padding: const EdgeInsets.all(16.0),
          child: Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            color: const Color(0xFFF8F9FA),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _editingCategoryId != null ? 'Edit Kategori' : 'Tambah Kategori Baru',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E293B)),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _categoryNameController,
                            decoration: InputDecoration(
                              hintText: 'Nama Kategori',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              filled: true,
                              fillColor: Colors.white,
                              errorStyle: const TextStyle(fontSize: 10),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) return 'Nama kategori wajib diisi';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: _isSaving ? null : _handleSubmitCategory,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF5F3DC4),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  height: 16,
                                  width: 16,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : Text(_editingCategoryId != null ? 'Simpan' : 'Tambah', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        ),
                      ],
                    ),
                    if (_editingCategoryId != null) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _cancelEditing,
                        child: const Text('Batal Edit', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12)),
                      )
                    ]
                  ],
                ),
              ),
            ),
          ),
        ),

        // List Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          width: double.infinity,
          color: const Color(0xFFF1F5F9),
          child: const Text(
            'DAFTAR KATEGORI TERDAFTAR',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF64748B), letterSpacing: 0.5),
          ),
        ),

        // Category list representation
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadCategories,
            color: const Color(0xFF5F3DC4),
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF5F3DC4)))
                : _categories.isEmpty
                    ? ListView(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 20),
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('🏷️', style: TextStyle(fontSize: 48)),
                                SizedBox(height: 12),
                                Text(
                                  'Belum ada kategori terdaftar.',
                                  style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        itemCount: _categories.length,
                        itemBuilder: (context, index) {
                          final cat = _categories[index];
                          final id = cat['id'] is int ? cat['id'] : int.parse(cat['id'].toString());
                          final name = cat['nama_kategori'].toString();

                          return Card(
                            elevation: 0,
                            margin: const EdgeInsets.only(bottom: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: const BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                            child: ListTile(
                              title: Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1E293B))),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                                    onPressed: () => _startEditing(id, name),
                                    tooltip: 'Edit Kategori',
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                                    onPressed: () => _handleDeleteCategory(id, name),
                                    tooltip: 'Hapus Kategori',
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ),
      ],
    );
  }
}
