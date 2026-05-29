import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/config/api_config.dart';

/// Centralized HTTP client for communicating with the Laravel backend.
///
/// All methods return decoded JSON maps. On auth failure (401) the stored
/// token is cleared so the UI can redirect to login.
class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  // ───────── helpers ─────────

  Future<Map<String, String>> _headers({bool withToken = true}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (withToken) {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('api_token');
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Uri _uri(String path) => Uri.parse('${ApiConfig.baseUrl}$path');

  Future<Map<String, dynamic>> _handleResponse(http.Response response) async {
    final body = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode == 401) {
      // Token expired or invalid — clear it
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('api_token');
      throw ApiException('Sesi login telah berakhir. Silakan login kembali.', 401);
    }

    if (response.statusCode >= 400) {
      final message = body['message'] as String? ?? 'Terjadi kesalahan server.';
      throw ApiException(message, response.statusCode);
    }

    return body;
  }

  // ───────── generic HTTP verbs ─────────

  Future<Map<String, dynamic>> get(String path) async {
    try {
      final response = await http
          .get(_uri(path), headers: await _headers())
          .timeout(Duration(seconds: ApiConfig.timeoutSeconds));
      return _handleResponse(response);
    } on SocketException {
      throw ApiException('Tidak dapat terhubung ke server. Periksa koneksi Anda.', 0);
    }
  }

  Future<Map<String, dynamic>> post(String path, {Map<String, dynamic>? data, bool withToken = true}) async {
    try {
      final response = await http
          .post(_uri(path), headers: await _headers(withToken: withToken), body: jsonEncode(data ?? {}))
          .timeout(Duration(seconds: ApiConfig.timeoutSeconds));
      return _handleResponse(response);
    } on SocketException {
      throw ApiException('Tidak dapat terhubung ke server. Periksa koneksi Anda.', 0);
    }
  }

  Future<Map<String, dynamic>> delete(String path) async {
    try {
      final response = await http
          .delete(_uri(path), headers: await _headers())
          .timeout(Duration(seconds: ApiConfig.timeoutSeconds));
      return _handleResponse(response);
    } on SocketException {
      throw ApiException('Tidak dapat terhubung ke server. Periksa koneksi Anda.', 0);
    }
  }

  // ═══════════════════════════════════════════════════════════
  //  AUTH
  // ═══════════════════════════════════════════════════════════

  /// Login → returns `{token, user}`.
  Future<Map<String, dynamic>> login(String nrp, String password) async {
    final body = await post('/login', data: {'nrp': nrp, 'password': password}, withToken: false);
    final token = body['data']?['token'] as String?;
    if (token != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('api_token', token);
    }
    return body;
  }

  /// Register a new user.
  Future<Map<String, dynamic>> register(Map<String, dynamic> data) async {
    return post('/register', data: data, withToken: false);
  }

  /// Get the currently authenticated user.
  Future<Map<String, dynamic>> getUser() async => get('/user');

  /// Logout (revoke current token).
  Future<void> logout() async {
    try {
      await post('/logout');
    } catch (_) {
      // Ignore errors on logout — we clear the token either way.
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('api_token');
  }

  // ═══════════════════════════════════════════════════════════
  //  ABSENSI
  // ═══════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> submitAbsensi({
    required double latitude,
    required double longitude,
    String? fotoBase64,
  }) async {
    return post('/absensi', data: {
      'latitude': latitude,
      'longitude': longitude,
      'foto_base64': ?fotoBase64,
    });
  }

  Future<Map<String, dynamic>> checkAbsensiToday() async => get('/absensi/check-today');

  // ═══════════════════════════════════════════════════════════
  //  PERIZINAN
  // ═══════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> submitPerizinan({
    required String jenisIzin,
    required String keterangan,
  }) async {
    return post('/perizinan', data: {
      'jenis_izin': jenisIzin,
      'keterangan': keterangan,
    });
  }

  Future<Map<String, dynamic>> checkPerizinanToday() async => get('/perizinan/check-today');

  // ═══════════════════════════════════════════════════════════
  //  RIWAYAT
  // ═══════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> getRiwayat() async => get('/riwayat');

  // ═══════════════════════════════════════════════════════════
  //  STATISTIK
  // ═══════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> getStatistik() async => get('/statistik');

  // ═══════════════════════════════════════════════════════════
  //  DASHBOARD
  // ═══════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> getDashboard() async => get('/dashboard');

  // ═══════════════════════════════════════════════════════════
  //  LAPORAN (admin)
  // ═══════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> getLaporan({
    String? statusFilter,
    String? kompiFilter,
    String? golonganFilter,
  }) async {
    final params = <String, String>{};
    if (statusFilter != null && statusFilter.isNotEmpty) params['status'] = statusFilter;
    if (kompiFilter != null && kompiFilter.isNotEmpty) params['kompi'] = kompiFilter;
    if (golonganFilter != null && golonganFilter.isNotEmpty) params['golongan'] = golonganFilter;

    final query = params.isNotEmpty ? '?${Uri(queryParameters: params).query}' : '';
    return get('/laporan$query');
  }

  Future<Map<String, dynamic>> deleteRecord(String type, int id) async {
    return delete('/laporan/$type/$id');
  }

  Future<Map<String, dynamic>> deleteAllRecords() async {
    return delete('/laporan/all');
  }

  // ═══════════════════════════════════════════════════════════
  //  MONITORING (admin)
  // ═══════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> getMonitoring() async => get('/monitoring');

  // ═══════════════════════════════════════════════════════════
  //  PENGATURAN
  // ═══════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> updateProfile({
    required String name,
    String? phone,
    String? email,
  }) async {
    return post('/pengaturan/profil', data: {
      'name': name,
      'phone': phone,
      'email': email,
    });
  }

  Future<Map<String, dynamic>> updatePassword({
    required String oldPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    return post('/pengaturan/password', data: {
      'old_password': oldPassword,
      'new_password': newPassword,
      'new_password_confirmation': newPasswordConfirmation,
    });
  }

  // ═══════════════════════════════════════════════════════════
  //  SETTINGS (geofence, jam kerja, dll.)
  // ═══════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> getSettings() async => get('/settings');
}

/// Custom exception for API errors.
class ApiException implements Exception {
  final String message;
  final int statusCode;
  ApiException(this.message, this.statusCode);

  @override
  String toString() => 'ApiException($statusCode): $message';
}
