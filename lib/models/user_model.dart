class UserRole {
  static const String user = 'user';
  static const String admin = 'admin';
}

class UserModel {
  final String userId;
  final String nama;
  final String email;
  final String role; // 'user' | 'admin'
  final bool isOrganizer;
  final bool statusAktif;
  final DateTime createdAt;

  const UserModel({
    required this.userId,
    required this.nama,
    required this.email,
    required this.role,
    required this.isOrganizer,
    required this.statusAktif,
    required this.createdAt,
  });

  bool get isAdmin => role == UserRole.admin;

  String get displayRoleLabel {
    if (isAdmin) return 'Admin';
    if (isOrganizer) return 'Organizer';
    return 'Pengguna';
  }

  UserModel copyWith({
    String? userId,
    String? nama,
    String? email,
    String? role,
    bool? isOrganizer,
    bool? statusAktif,
    DateTime? createdAt,
  }) {
    return UserModel(
      userId: userId ?? this.userId,
      nama: nama ?? this.nama,
      email: email ?? this.email,
      role: role ?? this.role,
      isOrganizer: isOrganizer ?? this.isOrganizer,
      statusAktif: statusAktif ?? this.statusAktif,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'nama': nama,
      'email': email,
      'role': role,
      'is_organizer': isOrganizer,
      'status_aktif': statusAktif,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final createdRaw = map['created_at'];
    DateTime parsedCreated;
    if (createdRaw is DateTime) {
      parsedCreated = createdRaw;
    } else if (createdRaw is String) {
      parsedCreated = DateTime.tryParse(createdRaw) ?? DateTime.now();
    } else if (createdRaw != null && createdRaw.runtimeType.toString() == 'Timestamp') {
      parsedCreated = (createdRaw as dynamic).toDate() as DateTime;
    } else {
      parsedCreated = DateTime.now();
    }

    return UserModel(
      userId: id ?? (map['user_id'] as String? ?? ''),
      nama: map['nama'] as String? ?? '',
      email: map['email'] as String? ?? '',
      role: map['role'] as String? ?? UserRole.user,
      isOrganizer: map['is_organizer'] as bool? ?? false,
      statusAktif: map['status_aktif'] as bool? ?? true,
      createdAt: parsedCreated,
    );
  }
}
