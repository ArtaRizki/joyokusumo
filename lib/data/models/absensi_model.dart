class AbsensiModel {
  final int id;
  final int userId;
  final String status; // 'Hadir' | 'Terlambat'
  final String jam;
  final double? latitude;
  final double? longitude;
  final String? foto;
  final DateTime tanggal;
  final String? userName;
  final String? userPangkat;
  final String? userNrp;
  final String? userKompi;
  final DateTime? createdAt;

  AbsensiModel({
    required this.id,
    required this.userId,
    required this.status,
    required this.jam,
    this.latitude,
    this.longitude,
    this.foto,
    required this.tanggal,
    this.userName,
    this.userPangkat,
    this.userNrp,
    this.userKompi,
    this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'status': status,
        'jam': jam,
        'latitude': latitude,
        'longitude': longitude,
        'foto': foto,
        'tanggal': tanggal.toIso8601String().split('T')[0],
        'created_at': createdAt?.toIso8601String(),
      };

  factory AbsensiModel.fromMap(Map<String, dynamic> map) => AbsensiModel(
        id: map['id'] as int,
        userId: map['user_id'] as int,
        status: map['status'] as String,
        jam: map['jam'] as String,
        latitude: map['latitude'] != null
            ? (map['latitude'] as num).toDouble()
            : null,
        longitude: map['longitude'] != null
            ? (map['longitude'] as num).toDouble()
            : null,
        foto: map['foto'] as String?,
        tanggal: DateTime.parse(
            map['tanggal'] is String ? map['tanggal'] as String : (map['tanggal'] as DateTime).toIso8601String()),
        userName: map['user_name'] as String?,
        userPangkat: map['user_pangkat'] as String?,
        userNrp: map['user_nrp'] as String?,
        userKompi: map['user_kompi'] as String?,
        createdAt: map['created_at'] != null
            ? DateTime.tryParse(map['created_at'] as String)
            : null,
      );
}
