class PerizinanModel {
  final int id;
  final int userId;
  final String jenisIzin; // 'Sakit' | 'Izin' | 'Cuti' | 'Dinas Luar'
  final String keterangan;
  final String jam;
  final DateTime tanggal;
  final String? userName;
  final DateTime? createdAt;

  PerizinanModel({
    required this.id,
    required this.userId,
    required this.jenisIzin,
    required this.keterangan,
    required this.jam,
    required this.tanggal,
    this.userName,
    this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'jenis_izin': jenisIzin,
        'keterangan': keterangan,
        'jam': jam,
        'tanggal': tanggal.toIso8601String().split('T')[0],
        'created_at': createdAt?.toIso8601String(),
      };

  factory PerizinanModel.fromMap(Map<String, dynamic> map) => PerizinanModel(
        id: map['id'] as int,
        userId: map['user_id'] as int,
        jenisIzin: map['jenis_izin'] as String,
        keterangan: map['keterangan'] as String,
        jam: map['jam'] as String,
        tanggal: DateTime.parse(
            map['tanggal'] is String ? map['tanggal'] as String : (map['tanggal'] as DateTime).toIso8601String()),
        userName: map['user_name'] as String?,
        createdAt: map['created_at'] != null
            ? DateTime.tryParse(map['created_at'] as String)
            : null,
      );
}
