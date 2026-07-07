import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';
import '../models/user.dart';
import '../models/report.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  String? _sessionToken;
  UserModel? _cachedUser;

  // Initialize and load saved sessions/tokens from local disk
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _sessionToken = prefs.getString('session_token');

    final userJson = prefs.getString('cached_user');
    if (userJson != null) {
      try {
        _cachedUser = UserModel.fromJson(jsonDecode(userJson));
      } catch (_) {
        // Corrupted cache, clear
        await clearSession();
      }
    }
  }

  UserModel? get currentUser => _cachedUser;

  // Helper to save session token
  void _saveToken(String token) async {
    _sessionToken = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('session_token', token);
  }

  // Helper to build headers containing the session bearer token
  Map<String, String> _getHeaders() {
    Map<String, String> headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_sessionToken != null) {
      headers['Authorization'] = 'Bearer $_sessionToken';
    }
    return headers;
  }

  // Clear session data locally
  Future<void> clearSession() async {
    _sessionToken = null;
    _cachedUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('session_token');
    await prefs.remove('cached_user');
  }

  // ==========================================================================
  // AUTH API
  // ==========================================================================

  Future<Map<String, dynamic>> login(String identity, String password) async {
    try {
      final url = Uri.parse('${AppConfig.baseUrl}/auth/login');
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'identity': identity, 'password': password}),
      );

      final result = jsonDecode(response.body);
      if (response.statusCode == 200 && result['status'] == 'success') {
        final token = result['data']['token'];
        _saveToken(token);

        // Cache user model
        _cachedUser = UserModel.fromJson(result['data']);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('cached_user', jsonEncode(_cachedUser!.toJson()));

        return {'success': true, 'message': result['message']};
      }
      return {'success': false, 'message': result['message'] ?? 'Login gagal'};
    } catch (e, stackTrace) {
      print("LOGIN ERROR: $e");
      print(stackTrace);

      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> register(
    String nik,
    String nama,
    String email,
    String noTelepon,
    String password,
  ) async {
    try {
      final url = Uri.parse('${AppConfig.baseUrl}/auth/register');

      print("========== REGISTER ==========");
      print("URL : $url");

      final response = await http
          .post(
            url,
            headers: {
              "Accept": "application/json",
              "Content-Type": "application/json",
            },
            body: jsonEncode({
              "nik": nik,
              "nama": nama,
              "email": email,
              "no_telepon": noTelepon,
              "password": password,
            }),
          )
          .timeout(const Duration(seconds: 10));

      print("STATUS : ${response.statusCode}");
      print("BODY : ${response.body}");

      final result = jsonDecode(response.body);

      if (response.statusCode == 201) {
        return {"success": true, "message": result["message"]};
      }

      return {
        "success": false,
        "message": result["message"] ?? "Pendaftaran gagal",
      };
    } on SocketException {
      return {"success": false, "message": "Tidak dapat terhubung ke server."};
    } on TimeoutException {
      return {"success": false, "message": "Koneksi ke server timeout."};
    } catch (e) {
      print(e);

      return {"success": false, "message": e.toString()};
    }
  }

  Future<void> logout() async {
    try {
      final url = Uri.parse('${AppConfig.baseUrl}/auth/logout');
      await http.post(url, headers: _getHeaders()).timeout(const Duration(seconds: 2));
    } catch (_) {}
    await clearSession();
  }

  // ==========================================================================
  // PROFILE API
  // ==========================================================================

  Future<Map<String, dynamic>> updateProfile(
    String nama,
    String email,
    String noTelepon,
  ) async {
    try {
      final url = Uri.parse('${AppConfig.baseUrl}/profile/update');
      final headers = _getHeaders();
      print('[API] updateProfile Request URL: $url');
      print('[API] updateProfile Headers: $headers');
      print('[API] updateProfile Token used: $_sessionToken');

      final response = await http.post(
        url,
        headers: headers,
        body: jsonEncode({
          'nama': nama,
          'email': email,
          'no_telepon': noTelepon,
        }),
      );

      print('[API] updateProfile Response Status: ${response.statusCode}');
      print('[API] updateProfile Response Body: ${response.body}');

      final result = jsonDecode(response.body);
      if (response.statusCode == 200 && result['status'] == 'success') {
        // Update cache
        if (_cachedUser != null) {
          _cachedUser = UserModel(
            id: _cachedUser!.id,
            nik: _cachedUser!.nik,
            nama: nama,
            email: email,
            noTelepon: noTelepon,
            role: _cachedUser!.role,
          );
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(
            'cached_user',
            jsonEncode(_cachedUser!.toJson()),
          );
        }
        return {'success': true, 'message': result['message']};
      }
      return {
        'success': false,
        'message': result['message'] ?? 'Update profil gagal',
      };
    } catch (e) {
      print('[API] updateProfile Exception: $e');
      return {'success': false, 'message': 'Gagal menghubungi server: $e'};
    }
  }

  Future<Map<String, dynamic>> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    try {
      final url = Uri.parse('${AppConfig.baseUrl}/profile/change-password');
      final response = await http.post(
        url,
        headers: _getHeaders(),
        body: jsonEncode({
          'current_password': currentPassword,
          'new_password': newPassword,
        }),
      );

      final result = jsonDecode(response.body);
      if (response.statusCode == 200 && result['status'] == 'success') {
        return {'success': true, 'message': result['message']};
      }
      return {
        'success': false,
        'message': result['message'] ?? 'Ubah password gagal',
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal menghubungi server.'};
    }
  }

  // ==========================================================================
  // CATEGORIES API
  // ==========================================================================

  Future<List<Map<String, dynamic>>> fetchCategories() async {
    try {
      final url = Uri.parse('${AppConfig.baseUrl}/categories');
      final response = await http.get(url, headers: _getHeaders());

      final result = jsonDecode(response.body);
      if (response.statusCode == 200 && result['status'] == 'success') {
        return List<Map<String, dynamic>>.from(result['data']);
      }
    } catch (_) {}
    return [];
  }

  Future<Map<String, dynamic>> createCategory(String name) async {
    try {
      final url = Uri.parse('${AppConfig.baseUrl}/categories');
      final response = await http.post(
        url,
        headers: _getHeaders(),
        body: jsonEncode({'nama_kategori': name}),
      );
      final result = jsonDecode(response.body);
      return {
        'success': response.statusCode == 201,
        'message': result['message'],
      };
    } catch (_) {
      return {'success': false, 'message': 'Gagal terhubung.'};
    }
  }

  Future<Map<String, dynamic>> updateCategory(int id, String name) async {
    try {
      final url = Uri.parse('${AppConfig.baseUrl}/categories/$id');
      final response = await http.put(
        url,
        headers: _getHeaders(),
        body: jsonEncode({'nama_kategori': name}),
      );
      final result = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200,
        'message': result['message'],
      };
    } catch (_) {
      return {'success': false, 'message': 'Gagal terhubung.'};
    }
  }

  Future<Map<String, dynamic>> deleteCategory(int id) async {
    try {
      final url = Uri.parse('${AppConfig.baseUrl}/categories/$id');
      final response = await http.delete(url, headers: _getHeaders());
      final result = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200,
        'message': result['message'],
      };
    } catch (_) {
      return {'success': false, 'message': 'Gagal terhubung.'};
    }
  }

  // ==========================================================================
  // REPORTS API
  // ==========================================================================

  Future<List<ReportModel>> fetchReports() async {
    try {
      final url = Uri.parse('${AppConfig.baseUrl}/reports');
      final response = await http.get(url, headers: _getHeaders());

      final result = jsonDecode(response.body);
      if (response.statusCode == 200 && result['status'] == 'success') {
        final List list = result['data'];
        return list.map((json) => ReportModel.fromJson(json)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<ReportModel?> fetchReportDetail(int id) async {
    try {
      final url = Uri.parse('${AppConfig.baseUrl}/reports/$id');
      final response = await http.get(url, headers: _getHeaders());

      final result = jsonDecode(response.body);
      if (response.statusCode == 200 && result['status'] == 'success') {
        return ReportModel.fromJson(result['data']);
      }
    } catch (_) {}
    return null;
  }

  // Creating a new report with optional attachment using multi-part upload
  Future<Map<String, dynamic>> createReport({
    required String judul,
    required int categoryId,
    required String tanggalKejadian,
    required String isiLaporan,
    File? imageFile,
  }) async {
    try {
      final url = Uri.parse('${AppConfig.baseUrl}/reports');

      // Multipart Request
      final request = http.MultipartRequest('POST', url);

      // Inject headers (Bearer session token)
      final headers = _getHeaders();
      headers.forEach((key, val) => request.headers[key] = val);

      // Inject fields
      request.fields['judul'] = judul;
      request.fields['category_id'] = categoryId.toString();
      request.fields['tanggal_kejadian'] = tanggalKejadian;
      request.fields['isi_laporan'] = isiLaporan;

      // Attach file
      if (imageFile != null) {
        request.files.add(
          await http.MultipartFile.fromPath('foto', imageFile.path),
        );
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      final result = jsonDecode(response.body);

      if (response.statusCode == 201 && result['status'] == 'success') {
        return {'success': true, 'message': result['message']};
      }
      return {
        'success': false,
        'message': result['message'] ?? 'Gagal membuat laporan',
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal menghubungi server: $e'};
    }
  }

  // Admin updates the report status and provides optional feedback notes
  Future<Map<String, dynamic>> updateReportStatus(
    int reportId,
    String status,
    String feedback,
  ) async {
    try {
      final url = Uri.parse('${AppConfig.baseUrl}/reports/update-status');
      final response = await http
          .post(
            url,
            headers: _getHeaders(),
            body: jsonEncode({
              'id': reportId,
              'status': status,
              'catatan_admin': feedback.trim().isEmpty ? null : feedback.trim(),
            }),
          )
          .timeout(const Duration(seconds: 15));

      print('[API] updateReportStatus → ${response.statusCode}: ${response.body}');

      final result = jsonDecode(response.body);
      if (response.statusCode == 200 && result['status'] == 'success') {
        return {'success': true, 'message': result['message']};
      }
      return {
        'success': false,
        'message': result['message'] ?? 'Gagal memperbarui status.',
      };
    } on TimeoutException {
      return {'success': false, 'message': 'Koneksi timeout. Periksa jaringan dan coba lagi.'};
    } on SocketException catch (e) {
      return {'success': false, 'message': 'Tidak dapat terhubung ke server: ${e.message}'};
    } catch (e) {
      print('[API] updateReportStatus ERROR: $e');
      return {'success': false, 'message': 'Terjadi kesalahan: $e'};
    }
  }

  // Admin dashboard statistical summary loader
  Future<Map<String, dynamic>?> fetchAdminStats() async {
    try {
      final url = Uri.parse('${AppConfig.baseUrl}/reports/admin-stats');
      final response = await http.get(url, headers: _getHeaders());

      final result = jsonDecode(response.body);
      if (response.statusCode == 200 && result['status'] == 'success') {
        return Map<String, dynamic>.from(result['data']);
      }
    } catch (_) {}
    return null;
  }

  // Delete a report
  Future<Map<String, dynamic>> deleteReport(int id) async {
    try {
      final url = Uri.parse('${AppConfig.baseUrl}/reports/$id');
      final response = await http.delete(url, headers: _getHeaders());
      final result = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200,
        'message': result['message'] ?? 'Laporan berhasil dihapus.',
      };
    } catch (e) {
      return {'success': false, 'message': 'Gagal menghubungi server: $e'};
    }
  }
}
