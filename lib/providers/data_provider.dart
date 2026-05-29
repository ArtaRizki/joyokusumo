import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../core/config/api_config.dart';
import '../data/models/absensi_model.dart';
import '../data/models/perizinan_model.dart';
import '../data/providers/database_helper.dart';
import '../data/services/api_service.dart';

class DataProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();
  final ApiService _api = ApiService();

  final List<AbsensiModel> _absensis = [];
  final List<PerizinanModel> _perizinans = [];
  bool _isLoading = false;
  String? _error;

  List<AbsensiModel> get absensis => _absensis;
  List<PerizinanModel> get perizinans => _perizinans;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // ===== ABSENSI =====

  Future<bool> sudahAbsenHariIni(int userId) async {
    if (ApiConfig.useApi) {
      try {
        final response = await _api.checkAbsensiToday();
        return response['sudah_absen'] as bool? ?? false;
      } catch (_) {
        return false;
      }
    } else {
      final db = await _db.database;
      final today = DateTime.now().toIso8601String().split('T')[0];
      final result = await db.query(
        'absensis',
        where: 'user_id = ? AND tanggal = ?',
        whereArgs: [userId, today],
      );
      return result.isNotEmpty;
    }
  }

  Future<bool> createAbsensi({
    required int userId,
    required double? latitude,
    required double? longitude,
    required String? fotoPath,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if (ApiConfig.useApi) {
        // ── Online mode ──
        if (latitude == null || longitude == null) {
          _error = 'Gagal mendeteksi koordinat GPS Anda. Mohon aktifkan GPS.';
          _isLoading = false;
          notifyListeners();
          return false;
        }

        final response = await _api.submitAbsensi(
          latitude: latitude,
          longitude: longitude,
          fotoBase64: fotoPath, // In API mode, caller should pass base64 string
        );

        _isLoading = false;
        _error = null;
        notifyListeners();
        return response['success'] as bool? ?? true;
      } else {
        // ── Offline mode ──
        // Get geofence config and check distance
        final geofenceLatStr = await _db.getSetting('geofence_lat') ?? '-7.7956';
        final geofenceLngStr = await _db.getSetting('geofence_lng') ?? '110.3695';
        final geofenceRadiusStr = await _db.getSetting('geofence_radius') ?? '200';

        final geofenceLat = double.parse(geofenceLatStr);
        final geofenceLng = double.parse(geofenceLngStr);
        final geofenceRadius = double.parse(geofenceRadiusStr);

        if (latitude != null && longitude != null) {
          final distance = Geolocator.distanceBetween(
            latitude,
            longitude,
            geofenceLat,
            geofenceLng,
          );

          if (distance > geofenceRadius) {
            _error = 'Anda berada di luar radius instansi (${distance.toStringAsFixed(0)} meter dari radius ${geofenceRadius.toStringAsFixed(0)} meter).';
            _isLoading = false;
            notifyListeners();
            return false;
          }
        } else {
          _error = 'Gagal mendeteksi koordinat GPS Anda. Mohon aktifkan GPS.';
          _isLoading = false;
          notifyListeners();
          return false;
        }

        final now = DateTime.now();
        final hour = now.hour;
        final minute = now.minute;

        // Ambil jam masuk dari settings
        final jamMasukStr = await _db.getSetting('jam_masuk') ?? '08:00';
        final parts = jamMasukStr.split(':');
        final jamMasukHour = int.parse(parts[0]);
        final jamMasukMinute = int.parse(parts[1]);

        final status = (hour > jamMasukHour || (hour == jamMasukHour && minute > jamMasukMinute))
            ? 'Terlambat'
            : 'Hadir';

        final jam = '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
        final tanggal = now.toIso8601String().split('T')[0];

        final db = await _db.database;

        // Check sudah absen
        final existing = await db.query(
          'absensis',
          where: 'user_id = ? AND tanggal = ?',
          whereArgs: [userId, tanggal],
        );
        if (existing.isNotEmpty) {
          _error = 'Anda sudah melakukan absensi hari ini.';
          _isLoading = false;
          notifyListeners();
          return false;
        }

        await db.insert('absensis', {
          'user_id': userId,
          'status': status,
          'jam': jam,
          'latitude': latitude,
          'longitude': longitude,
          'foto': fotoPath,
          'tanggal': tanggal,
          'created_at': now.toIso8601String(),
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

  Future<String> getLastAbsensiStatus(int userId) async {
    if (ApiConfig.useApi) {
      try {
        final response = await _api.checkAbsensiToday();
        final data = response['data'] as Map<String, dynamic>?;
        return data?['status'] as String? ?? '';
      } catch (_) {
        return '';
      }
    } else {
      final db = await _db.database;
      final today = DateTime.now().toIso8601String().split('T')[0];
      final result = await db.query(
        'absensis',
        where: 'user_id = ? AND tanggal = ?',
        whereArgs: [userId, today],
      );
      if (result.isEmpty) return '';
      return result.first['status'] as String;
    }
  }

  // ===== PERIZINAN =====

  Future<bool> createPerizinan({
    required int userId,
    required String jenisIzin,
    required String keterangan,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if (ApiConfig.useApi) {
        // ── Online mode ──
        await _api.submitPerizinan(jenisIzin: jenisIzin, keterangan: keterangan);
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        // ── Offline mode ──
        final now = DateTime.now();
        final jam = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
        final tanggal = now.toIso8601String().split('T')[0];

        final db = await _db.database;
        await db.insert('perizinans', {
          'user_id': userId,
          'jenis_izin': jenisIzin,
          'keterangan': keterangan,
          'jam': jam,
          'tanggal': tanggal,
          'created_at': now.toIso8601String(),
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

  // ===== RIWAYAT (per user) =====

  Future<List<Map<String, dynamic>>> getRiwayat(int userId) async {
    if (ApiConfig.useApi) {
      try {
        final response = await _api.getRiwayat();
        final data = response['data'] as List<dynamic>? ?? [];
        return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } catch (e) {
        _error = 'Gagal memuat riwayat: $e';
        notifyListeners();
        return [];
      }
    } else {
      final db = await _db.database;

      final absensis = await db.query(
        'absensis',
        where: 'user_id = ?',
        whereArgs: [userId],
        orderBy: 'tanggal DESC, jam DESC',
      );

      final perizinans = await db.query(
        'perizinans',
        where: 'user_id = ?',
        whereArgs: [userId],
        orderBy: 'tanggal DESC, jam DESC',
      );

      final List<Map<String, dynamic>> riwayat = [];

      for (final a in absensis) {
        riwayat.add({
          'tanggal': a['tanggal'],
          'jam': a['jam'],
          'status': a['status'],
          'latitude': a['latitude'],
          'longitude': a['longitude'],
          'foto': a['foto'],
          'keterangan': '-',
          'tipe': 'Absensi',
        });
      }

      for (final p in perizinans) {
        riwayat.add({
          'tanggal': p['tanggal'],
          'jam': p['jam'],
          'status': 'Izin',
          'latitude': null,
          'longitude': null,
          'foto': null,
          'keterangan': p['keterangan'],
          'tipe': 'Perizinan (${p['jenis_izin']})',
        });
      }

      riwayat.sort((a, b) {
        final compare = (b['tanggal'] as String).compareTo(a['tanggal'] as String);
        if (compare != 0) return compare;
        return (b['jam'] as String).compareTo(a['jam'] as String);
      });

      return riwayat;
    }
  }

  // ===== STATISTIK (per user) =====

  Future<Map<String, int>> getUserStats(int userId) async {
    if (ApiConfig.useApi) {
      try {
        final response = await _api.getStatistik();
        final data = response['data'] as Map<String, dynamic>;
        return {
          'hadir': (data['hadir'] as num?)?.toInt() ?? 0,
          'terlambat': (data['terlambat'] as num?)?.toInt() ?? 0,
          'izin': (data['izin'] as num?)?.toInt() ?? 0,
          'total': (data['total'] as num?)?.toInt() ?? 0,
        };
      } catch (_) {
        return {'hadir': 0, 'terlambat': 0, 'izin': 0, 'total': 0};
      }
    } else {
      final db = await _db.database;
      final hadir = (await db.query('absensis',
              where: 'user_id = ? AND status = ?', whereArgs: [userId, 'Hadir']))
          .length;
      final terlambat = (await db.query('absensis',
              where: 'user_id = ? AND status = ?', whereArgs: [userId, 'Terlambat']))
          .length;
      final izin = (await db.query('perizinans',
              where: 'user_id = ?', whereArgs: [userId]))
          .length;
      return {
        'hadir': hadir,
        'terlambat': terlambat,
        'izin': izin,
        'total': hadir + terlambat + izin,
      };
    }
  }

  // ===== DASHBOARD (global) =====

  Future<Map<String, dynamic>> getDashboardData() async {
    if (ApiConfig.useApi) {
      try {
        final response = await _api.getDashboard();
        return response['data'] as Map<String, dynamic>;
      } catch (e) {
        _error = 'Gagal memuat dashboard: $e';
        notifyListeners();
        return {
          'hadir': 0,
          'terlambat': 0,
          'izin': 0,
          'total': 0,
          'recentActivity': <Map<String, dynamic>>[],
          'chartData': <Map<String, dynamic>>[],
        };
      }
    } else {
      final db = await _db.database;
      final hadir = (await db.query('absensis', where: 'status = ?', whereArgs: ['Hadir'])).length;
      final terlambat = (await db.query('absensis', where: 'status = ?', whereArgs: ['Terlambat'])).length;
      final izin = (await db.query('perizinans')).length;

      // Recent activity (10 terbaru)
      final recentAbsensi = await db.rawQuery('''
        SELECT a.*, u.name as user_name, u.pangkat as user_pangkat
        FROM absensis a JOIN users u ON a.user_id = u.id
        ORDER BY a.tanggal DESC, a.jam DESC LIMIT 10
      ''');
      final recentPerizinan = await db.rawQuery('''
        SELECT p.*, u.name as user_name, u.pangkat as user_pangkat
        FROM perizinans p JOIN users u ON p.user_id = u.id
        ORDER BY p.tanggal DESC, p.jam DESC LIMIT 10
      ''');

      final List<Map<String, dynamic>> recentActivity = [];
      for (final a in recentAbsensi) {
        recentActivity.add({
          'name': a['user_name'],
          'status': a['status'],
          'jam': a['jam'],
          'tanggal': a['tanggal'],
          'type': 'absensi',
        });
      }
      for (final p in recentPerizinan) {
        recentActivity.add({
          'name': p['user_name'],
          'status': 'Izin',
          'jam': p['jam'],
          'tanggal': p['tanggal'],
          'type': 'perizinan',
        });
      }
      recentActivity.sort((a, b) {
        final cmp = (b['tanggal'] as String).compareTo(a['tanggal'] as String);
        if (cmp != 0) return cmp;
        return (b['jam'] as String).compareTo(a['jam'] as String);
      });

      // Chart data (7 hari terakhir)
      final List<Map<String, dynamic>> chartData = [];
      for (int i = 6; i >= 0; i--) {
        final date = DateTime.now().subtract(Duration(days: i));
        final dateStr = date.toIso8601String().split('T')[0];
        final days = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];
        final count = (await db.query('absensis',
                where: 'tanggal = ?', whereArgs: [dateStr]))
            .length;
        chartData.add({
          'label': days[date.weekday % 7],
          'count': count,
          'date': dateStr,
        });
      }

      return {
        'hadir': hadir,
        'terlambat': terlambat,
        'izin': izin,
        'total': hadir + terlambat + izin,
        'recentActivity': recentActivity.take(10).toList(),
        'chartData': chartData,
      };
    }
  }

  // ===== LAPORAN (admin) =====

  Future<List<Map<String, dynamic>>> getLaporan({
    String? statusFilter,
    String? kompiFilter,
    String? golonganFilter,
  }) async {
    if (ApiConfig.useApi) {
      try {
        final response = await _api.getLaporan(
          statusFilter: statusFilter,
          kompiFilter: kompiFilter,
          golonganFilter: golonganFilter,
        );
        final data = response['data'] as List<dynamic>? ?? [];
        return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } catch (e) {
        _error = 'Gagal memuat laporan: $e';
        notifyListeners();
        return [];
      }
    } else {
      final db = await _db.database;

      final absensis = await db.rawQuery('''
        SELECT a.id, 'absensi' as model, a.user_id, u.name as nama, u.pangkat,
               u.nrp, u.kompi, a.status, a.jam, a.latitude, a.longitude,
               '-' as keterangan, a.tanggal, a.foto
        FROM absensis a JOIN users u ON a.user_id = u.id
        ORDER BY a.tanggal DESC, a.jam DESC
      ''');

      final perizinans = await db.rawQuery('''
        SELECT p.id, 'perizinan' as model, p.user_id, u.name as nama, u.pangkat,
               u.nrp, u.kompi, 'Izin' as status, p.jam, NULL as latitude, NULL as longitude,
               p.keterangan, p.tanggal, NULL as foto
        FROM perizinans p JOIN users u ON p.user_id = u.id
        ORDER BY p.tanggal DESC, p.jam DESC
      ''');

      List<Map<String, dynamic>> records = [...absensis, ...perizinans];
      records.sort((a, b) {
        final cmp = (b['tanggal'] as String).compareTo(a['tanggal'] as String);
        if (cmp != 0) return cmp;
        return (b['jam'] as String).compareTo(a['jam'] as String);
      });

      if (statusFilter != null && statusFilter.isNotEmpty) {
        records = records.where((r) => r['status'] == statusFilter).toList();
      }
      if (kompiFilter != null && kompiFilter.isNotEmpty) {
        records = records.where((r) => r['kompi'] == kompiFilter).toList();
      }

      return records;
    }
  }

  Future<void> deleteRecord(String model, int id) async {
    if (ApiConfig.useApi) {
      try {
        await _api.deleteRecord(model, id);
      } catch (e) {
        _error = 'Gagal menghapus data: $e';
      }
    } else {
      final db = await _db.database;
      if (model == 'absensi') {
        await db.delete('absensis', where: 'id = ?', whereArgs: [id]);
      } else {
        await db.delete('perizinans', where: 'id = ?', whereArgs: [id]);
      }
    }
    notifyListeners();
  }

  Future<void> deleteAllRecords() async {
    if (ApiConfig.useApi) {
      try {
        await _api.deleteAllRecords();
      } catch (e) {
        _error = 'Gagal menghapus data: $e';
      }
    } else {
      final db = await _db.database;
      await db.delete('absensis');
      await db.delete('perizinans');
    }
    notifyListeners();
  }

  // ===== MONITORING (admin) =====

  Future<List<Map<String, dynamic>>> getMonitoringData() async {
    if (ApiConfig.useApi) {
      try {
        final response = await _api.getMonitoring();
        final data = response['data'] as List<dynamic>? ?? [];
        return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } catch (e) {
        _error = 'Gagal memuat data monitoring: $e';
        notifyListeners();
        return [];
      }
    } else {
      final db = await _db.database;
      final today = DateTime.now().toIso8601String().split('T')[0];
      return await db.rawQuery('''
        SELECT a.*, u.name as user_name, u.pangkat as user_pangkat, u.nrp as user_nrp
        FROM absensis a JOIN users u ON a.user_id = u.id
        WHERE a.tanggal = ? AND a.latitude IS NOT NULL AND a.longitude IS NOT NULL
        ORDER BY a.jam DESC
      ''', [today]);
    }
  }

  // ===== CHART DATA =====

  Future<List<Map<String, dynamic>>> getChartData7Days() async {
    if (ApiConfig.useApi) {
      try {
        final response = await _api.getStatistik();
        final data = response['data'] as Map<String, dynamic>;
        final chartData = data['chartData'] as List<dynamic>? ?? [];
        return chartData.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } catch (_) {
        return [];
      }
    } else {
      final db = await _db.database;
      final List<Map<String, dynamic>> chartData = [];
      final days = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];

      for (int i = 6; i >= 0; i--) {
        final date = DateTime.now().subtract(Duration(days: i));
        final dateStr = date.toIso8601String().split('T')[0];
        final count = (await db.query('absensis',
                where: 'tanggal = ?', whereArgs: [dateStr]))
            .length;
        chartData.add({
          'label': days[date.weekday % 7],
          'count': count,
        });
      }
      return chartData;
    }
  }

  Future<bool> sudahIzinHariIni(int userId) async {
    if (ApiConfig.useApi) {
      try {
        final response = await _api.checkPerizinanToday();
        return response['sudah_izin'] as bool? ?? false;
      } catch (_) {
        return false;
      }
    } else {
      final db = await _db.database;
      final today = DateTime.now().toIso8601String().split('T')[0];
      final result = await db.query(
        'perizinans',
        where: 'user_id = ? AND tanggal = ?',
        whereArgs: [userId, today],
      );
      return result.isNotEmpty;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
