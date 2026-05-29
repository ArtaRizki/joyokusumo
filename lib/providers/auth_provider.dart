import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/config/api_config.dart';
import '../data/models/user_model.dart';
import '../data/providers/database_helper.dart';
import '../data/services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  UserModel? _currentUser;
  bool _isLoading = false;
  String? _error;
  bool _isDarkMode = false;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  bool get isDarkMode => _isDarkMode;

  final DatabaseHelper _db = DatabaseHelper();
  final ApiService _api = ApiService();

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkMode = prefs.getBool('dark_mode') ?? false;

    if (ApiConfig.useApi) {
      // Online mode: check if we have a stored token and validate it
      final token = prefs.getString('api_token');
      if (token != null && token.isNotEmpty) {
        try {
          final response = await _api.getUser();
          final userData = response['data'] as Map<String, dynamic>;
          _currentUser = UserModel.fromMap(userData);
        } catch (_) {
          // Token expired or invalid
          await prefs.remove('api_token');
        }
      }
    } else {
      // Offline mode: check SharedPreferences for stored user_id
      final userId = prefs.getInt('user_id');
      if (userId != null) {
        final db = await _db.database;
        final result = await db.query('users', where: 'id = ?', whereArgs: [userId]);
        if (result.isNotEmpty) {
          _currentUser = UserModel.fromMap(result.first);
        }
      }
    }
    notifyListeners();
  }

  Future<bool> login(String nrp, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if (ApiConfig.useApi) {
        // ── Online mode ──
        final response = await _api.login(nrp, password);
        final userData = response['data']['user'] as Map<String, dynamic>;
        _currentUser = UserModel.fromMap(userData);
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        // ── Offline mode ──
        final db = await _db.database;
        final result = await db.query('users', where: 'nrp = ?', whereArgs: [nrp]);

        if (result.isEmpty) {
          _error = 'NRP atau password salah.';
          _isLoading = false;
          notifyListeners();
          return false;
        }

        final user = UserModel.fromMap(result.first);
        if (!DatabaseHelper.verifyPassword(password, user.password ?? '')) {
          _error = 'NRP atau password salah.';
          _isLoading = false;
          notifyListeners();
          return false;
        }

        _currentUser = user;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('user_id', user.id);
        _isLoading = false;
        notifyListeners();
        return true;
      }
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Terjadi kesalahan: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String nrp,
    required String pangkat,
    required String kompi,
    required String jabatan,
    required String phone,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if (ApiConfig.useApi) {
        // ── Online mode ──
        await _api.register({
          'name': name,
          'nrp': nrp,
          'pangkat': pangkat,
          'kompi': kompi,
          'jabatan': jabatan,
          'phone': phone,
          'email': email,
          'password': password,
        });
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        // ── Offline mode ──
        final db = await _db.database;

        // Check unique NRP
        final existing = await db.query('users', where: 'nrp = ?', whereArgs: [nrp]);
        if (existing.isNotEmpty) {
          _error = 'NRP sudah terdaftar.';
          _isLoading = false;
          notifyListeners();
          return false;
        }

        // Check unique email
        final existingEmail = await db.query('users', where: 'email = ?', whereArgs: [email]);
        if (existingEmail.isNotEmpty) {
          _error = 'Email sudah terdaftar.';
          _isLoading = false;
          notifyListeners();
          return false;
        }

        await db.insert('users', {
          'name': name,
          'nrp': nrp,
          'pangkat': pangkat,
          'kompi': kompi,
          'jabatan': jabatan,
          'phone': phone,
          'email': email,
          'password': DatabaseHelper.hashPassword(password),
          'role': 'prajurit',
          'created_at': DateTime.now().toIso8601String(),
        });

        _isLoading = false;
        notifyListeners();
        return true;
      }
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Terjadi kesalahan: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    if (ApiConfig.useApi) {
      await _api.logout();
    }
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
    await prefs.remove('api_token');
    notifyListeners();
  }

  Future<void> updateProfile({
    required String name,
    String? phone,
    String? email,
  }) async {
    if (_currentUser == null) return;

    try {
      if (ApiConfig.useApi) {
        // ── Online mode ──
        final response = await _api.updateProfile(name: name, phone: phone, email: email);
        final userData = response['data'] as Map<String, dynamic>;
        _currentUser = UserModel.fromMap(userData);
      } else {
        // ── Offline mode ──
        final db = await _db.database;
        await db.update(
          'users',
          {'name': name, 'phone': phone, 'email': email},
          where: 'id = ?',
          whereArgs: [_currentUser!.id],
        );
        _currentUser = _currentUser!.copyWith(name: name, phone: phone, email: email);
      }
      notifyListeners();
    } catch (e) {
      _error = 'Gagal memperbarui profil: $e';
      notifyListeners();
    }
  }

  Future<bool> updatePassword(String oldPassword, String newPassword) async {
    if (_currentUser == null) return false;

    try {
      if (ApiConfig.useApi) {
        // ── Online mode ──
        await _api.updatePassword(
          oldPassword: oldPassword,
          newPassword: newPassword,
          newPasswordConfirmation: newPassword,
        );
        _error = null;
        notifyListeners();
        return true;
      } else {
        // ── Offline mode ──
        if (!DatabaseHelper.verifyPassword(oldPassword, _currentUser!.password ?? '')) {
          _error = 'Password lama tidak sesuai.';
          notifyListeners();
          return false;
        }

        final db = await _db.database;
        await db.update(
          'users',
          {'password': DatabaseHelper.hashPassword(newPassword)},
          where: 'id = ?',
          whereArgs: [_currentUser!.id],
        );

        // Refresh user
        final result = await db.query('users', where: 'id = ?', whereArgs: [_currentUser!.id]);
        if (result.isNotEmpty) {
          _currentUser = UserModel.fromMap(result.first);
        }

        _error = null;
        notifyListeners();
        return true;
      }
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Terjadi kesalahan: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> toggleDarkMode() async {
    _isDarkMode = !_isDarkMode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', _isDarkMode);
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
