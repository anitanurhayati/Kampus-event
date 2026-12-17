class OrganizerModel {
  final String organizerId;
  final String userId;
  final String namaOrganisasi;
  final String kontak;
  final String deskripsi;

  const OrganizerModel({
    required this.organizerId,
    required this.userId,
    required this.namaOrganisasi,
    required this.kontak,
    required this.deskripsi,
  });

  OrganizerModel copyWith({
    String? organizerId,
    String? userId,
    String? namaOrganisasi,
    String? kontak,
    String? deskripsi,
  }) {
    return OrganizerModel(
      organizerId: organizerId ?? this.organizerId,
      userId: userId ?? this.userId,
      namaOrganisasi: namaOrganisasi ?? this.namaOrganisasi,
      kontak: kontak ?? this.kontak,
      deskripsi: deskripsi ?? this.deskripsi,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'organizer_id': organizerId,
      'user_id': userId,
      'nama_organisasi': namaOrganisasi,
      'kontak': kontak,
      'deskripsi': deskripsi,
    };
  }

  factory OrganizerModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return OrganizerModel(
      organizerId: id ?? (map['organizer_id'] as String? ?? ''),
      userId: map['user_id'] as String? ?? '',
      namaOrganisasi: map['nama_organisasi'] as String? ?? '',
      kontak: map['kontak'] as String? ?? '',
      deskripsi: map['deskripsi'] as String? ?? '',
    );
  }
}
