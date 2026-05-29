class UserModel {
  final int id;
  final String name;
  final String nrp;
  final String pangkat;
  final String kompi;
  final String jabatan;
  final String? phone;
  final String? email;
  final String role;
  final String? password;
  final DateTime? createdAt;

  UserModel({
    required this.id,
    required this.name,
    required this.nrp,
    required this.pangkat,
    required this.kompi,
    required this.jabatan,
    this.phone,
    this.email,
    required this.role,
    this.password,
    this.createdAt,
  });

  bool get isAdmin => role == 'admin';

  String get golongan {
    final p = pangkat.toLowerCase();
    if (['letnan', 'kapten', 'mayor', 'letkol', 'kolonel'].any(p.contains)) {
      return 'Perwira';
    }
    if (['sersan', 'kopral', 'kopda', 'koptu', 'kopka', 'serda', 'sertu', 'serka', 'serma', 'pelda', 'peltu', 'wamil'].any(p.contains)) {
      return 'Bintara';
    }
    if (['prada', 'pratu', 'praka', 'prajurit', 'tamtama'].any(p.contains)) {
      return 'Tamtama';
    }
    return '-';
  }

  String get initials {
    final parts = name.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'nrp': nrp,
        'pangkat': pangkat,
        'kompi': kompi,
        'jabatan': jabatan,
        'phone': phone,
        'email': email,
        'role': role,
        'password': password,
        'created_at': createdAt?.toIso8601String(),
      };

  factory UserModel.fromMap(Map<String, dynamic> map) => UserModel(
        id: map['id'] as int,
        name: map['name'] as String,
        nrp: map['nrp'] as String,
        pangkat: map['pangkat'] as String,
        kompi: map['kompi'] as String,
        jabatan: map['jabatan'] as String,
        phone: map['phone'] as String?,
        email: map['email'] as String?,
        role: map['role'] as String,
        password: map['password'] as String?,
        createdAt: map['created_at'] != null
            ? DateTime.tryParse(map['created_at'] as String)
            : null,
      );

  UserModel copyWith({
    int? id,
    String? name,
    String? nrp,
    String? pangkat,
    String? kompi,
    String? jabatan,
    String? phone,
    String? email,
    String? role,
    String? password,
  }) =>
      UserModel(
        id: id ?? this.id,
        name: name ?? this.name,
        nrp: nrp ?? this.nrp,
        pangkat: pangkat ?? this.pangkat,
        kompi: kompi ?? this.kompi,
        jabatan: jabatan ?? this.jabatan,
        phone: phone ?? this.phone,
        email: email ?? this.email,
        role: role ?? this.role,
        password: password ?? this.password,
        createdAt: createdAt,
      );
}
