import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import '../../core/constants/app_constants.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'joyokusumo.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        nrp TEXT NOT NULL UNIQUE,
        pangkat TEXT NOT NULL,
        kompi TEXT NOT NULL,
        jabatan TEXT NOT NULL,
        phone TEXT,
        email TEXT,
        password TEXT NOT NULL,
        role TEXT NOT NULL DEFAULT 'prajurit',
        created_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE absensis (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        status TEXT NOT NULL,
        jam TEXT NOT NULL,
        latitude REAL,
        longitude REAL,
        foto TEXT,
        tanggal TEXT NOT NULL,
        created_at TEXT,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE perizinans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        jenis_izin TEXT NOT NULL,
        keterangan TEXT NOT NULL,
        jam TEXT NOT NULL,
        tanggal TEXT NOT NULL,
        created_at TEXT,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE tracking (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        timestamp TEXT NOT NULL,
        tipe TEXT NOT NULL DEFAULT 'kerja',
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    // Seed 3 admin accounts
    final now = DateTime.now().toIso8601String();
    final adminPass = _hashPassword('admin123');

    await db.insert('users', {
      'name': 'Administrator',
      'nrp': 'admin001',
      'pangkat': 'Kolonel',
      'kompi': 'Markas',
      'jabatan': 'Administrator Sistem',
      'phone': '08123456789',
      'email': 'admin@joyokusumo.id',
      'password': adminPass,
      'role': 'admin',
      'created_at': now,
    });

    await db.insert('users', {
      'name': 'Admin Dua',
      'nrp': 'admin002',
      'pangkat': 'Letkol',
      'kompi': 'Markas',
      'jabatan': 'Wakil Administrator',
      'phone': '08123456780',
      'email': 'admin2@joyokusumo.id',
      'password': adminPass,
      'role': 'admin',
      'created_at': now,
    });

    await db.insert('users', {
      'name': 'Admin Tiga',
      'nrp': 'admin003',
      'pangkat': 'Mayor',
      'kompi': 'Markas',
      'jabatan': 'Staf Administrator',
      'phone': '08123456781',
      'email': 'admin3@joyokusumo.id',
      'password': adminPass,
      'role': 'admin',
      'created_at': now,
    });

    // Seed 5 sample prajurits and generate realistic logs
    final prajuritPass = _hashPassword('prajurit123');

    final List<Map<String, dynamic>> prajurits = [
      {
        'name': 'Prada Budi Santoso',
        'nrp': 'PJR001',
        'pangkat': 'Prada',
        'kompi': 'Senapan A',
        'jabatan': 'Prajurit',
        'phone': '08198765432',
        'email': 'budi@joyokusumo.id',
        'password': prajuritPass,
        'role': 'prajurit',
        'created_at': now,
      },
      {
        'name': 'Sertu Slamet Riyadi',
        'nrp': 'PJR002',
        'pangkat': 'Sertu',
        'kompi': 'Senapan B',
        'jabatan': 'Komandan Regu',
        'phone': '08122334455',
        'email': 'slamet@joyokusumo.id',
        'password': prajuritPass,
        'role': 'prajurit',
        'created_at': now,
      },
      {
        'name': 'Kopda Agus Wijaya',
        'nrp': 'PJR003',
        'pangkat': 'Kopda',
        'kompi': 'Senapan C',
        'jabatan': 'Penembak',
        'phone': '08133445566',
        'email': 'agus@joyokusumo.id',
        'password': prajuritPass,
        'role': 'prajurit',
        'created_at': now,
      },
      {
        'name': 'Letda Ahmad Yani',
        'nrp': 'PJR004',
        'pangkat': 'Letda',
        'kompi': 'Markas',
        'jabatan': 'Komandan Peleton',
        'phone': '08144556677',
        'email': 'ahmad@joyokusumo.id',
        'password': prajuritPass,
        'role': 'prajurit',
        'created_at': now,
      },
      {
        'name': 'Serma Edy Rahmayadi',
        'nrp': 'PJR005',
        'pangkat': 'Serma',
        'kompi': 'Bantuan',
        'jabatan': 'Bintara Tinggi Kompi',
        'phone': '08155667788',
        'email': 'edy@joyokusumo.id',
        'password': prajuritPass,
        'role': 'prajurit',
        'created_at': now,
      },
    ];

    final List<int> userIds = [];
    for (final p in prajurits) {
      final id = await db.insert('users', p);
      userIds.add(id);
    }

    // Seed historical absensi, perizinan & tracking for the last 7 days
    for (int day = 0; day < 7; day++) {
      final date = DateTime.now().subtract(Duration(days: day));
      final dateStr = date.toIso8601String().split('T')[0];
      final dayOfWeek = date.weekday;
      
      // Hari Minggu libur (tidak ada absensi)
      if (dayOfWeek == DateTime.sunday) continue;

      for (int i = 0; i < userIds.length; i++) {
        final userId = userIds[i];
        final statusType = (i + day) % 8; 
        
        if (statusType == 5) {
          // Buat izin sakit/cuti/dinas luar
          final jenis = AppConstants.jenisIzinOptions[i % AppConstants.jenisIzinOptions.length];
          await db.insert('perizinans', {
            'user_id': userId,
            'jenis_izin': jenis,
            'keterangan': 'Mengajukan izin $jenis karena ada keperluan dinas luar/keluarga mendesak.',
            'jam': '07:30',
            'tanggal': dateStr,
            'created_at': date.toIso8601String(),
          });
        } else {
          // Buat absensi (Hadir / Terlambat)
          final isTerlambat = statusType == 3 || statusType == 6;
          final status = isTerlambat ? 'Terlambat' : 'Hadir';
          final jam = isTerlambat ? '08:15' : '07:45';
          
          // Koordinat di sekitar Yonif 403/WP Joyokusumo (-7.7956, 110.3695)
          final latOffset = (i * 0.00015) - 0.0003;
          final lngOffset = (day * 0.00015) - 0.00035;
          final lat = -7.7956 + latOffset;
          final lng = 110.3695 + lngOffset;

          await db.insert('absensis', {
            'user_id': userId,
            'status': status,
            'jam': jam,
            'latitude': lat,
            'longitude': lng,
            'foto': null,
            'tanggal': dateStr,
            'created_at': date.toIso8601String(),
          });

          // Seed pergerakan tracking selama jam kerja
          await db.insert('tracking', {
            'user_id': userId,
            'latitude': lat + 0.0001,
            'longitude': lng - 0.0001,
            'timestamp': '$dateStr 09:00:00',
            'tipe': 'kerja',
          });
          await db.insert('tracking', {
            'user_id': userId,
            'latitude': lat - 0.0002,
            'longitude': lng + 0.0002,
            'timestamp': '$dateStr 12:30:00',
            'tipe': 'istirahat',
          });
          await db.insert('tracking', {
            'user_id': userId,
            'latitude': lat + 0.00015,
            'longitude': lng + 0.0001,
            'timestamp': '$dateStr 15:00:00',
            'tipe': 'kerja',
          });
        }
      }
    }

    // Seed default settings
    await db.insert('settings', {'key': 'jam_masuk', 'value': '08:00'});
    await db.insert('settings', {'key': 'jam_pulang', 'value': '17:00'});
    await db.insert('settings', {'key': 'jam_istirahat_mulai', 'value': '12:00'});
    await db.insert('settings', {'key': 'jam_istirahat_selesai', 'value': '13:00'});
    await db.insert('settings', {'key': 'geofence_radius', 'value': '200'});
    await db.insert('settings', {'key': 'geofence_lat', 'value': '-7.7956'});
    await db.insert('settings', {'key': 'geofence_lng', 'value': '110.3695'});
    await db.insert('settings', {'key': 'nama_instansi', 'value': 'Yonif 403/WP Joyokusumo'});
  }

  static String _hashPassword(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }

  static String hashPassword(String password) => _hashPassword(password);

  static bool verifyPassword(String inputPassword, String storedHash) {
    return _hashPassword(inputPassword) == storedHash;
  }

  // ===== Settings =====
  Future<String?> getSetting(String key) async {
    final db = await database;
    final result = await db.query('settings', where: 'key = ?', whereArgs: [key]);
    if (result.isEmpty) return null;
    return result.first['value'] as String;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
