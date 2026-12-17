class EventStatus {
  static const String menunggu = 'Menunggu persetujuan';
  static const String disetujui = 'Disetujui';
  static const String ditolak = 'Ditolak';
  static const String selesai = 'Selesai';
}

class EventCategories {
  static const List<String> all = [
    'Seminar',
    'Workshop',
    'Lomba',
    'Baksos',
    'Talkshow',
    'Orientasi',
  ];
}

class EventModel {
  final String eventId;
  final String organizerId;
  final String organizerName;
  final String nama;
  final String kategori;
  final String posterUrl;
  final int posterGradientIndex;
  final String deskripsi;
  final DateTime tanggalMulai;
  final String jamMulai;
  final DateTime tanggalSelesai;
  final String jamSelesai;
  final String lokasi;
  final DateTime batasDaftar;
  final int kuota;
  final int terdaftar;
  final int harga; // 0 = Gratis
  final String status;

  const EventModel({
    required this.eventId,
    required this.organizerId,
    required this.organizerName,
    required this.nama,
    required this.kategori,
    this.posterUrl = '',
    this.posterGradientIndex = 0,
    required this.deskripsi,
    required this.tanggalMulai,
    required this.jamMulai,
    required this.tanggalSelesai,
    required this.jamSelesai,
    required this.lokasi,
    required this.batasDaftar,
    required this.kuota,
    this.terdaftar = 0,
    required this.harga,
    required this.status,
  });

  bool get isFree => harga <= 0;

  int get sisaKuota {
    final sisa = kuota - terdaftar;
    return sisa < 0 ? 0 : sisa;
  }

  DateTime get endDateTime {
    final parts = jamSelesai.split(RegExp(r'[:.]'));
    final hour = parts.isNotEmpty ? (int.tryParse(parts[0]) ?? 23) : 23;
    final minute = parts.length > 1 ? (int.tryParse(parts[1]) ?? 59) : 59;
    return DateTime(
      tanggalSelesai.year,
      tanggalSelesai.month,
      tanggalSelesai.day,
      hour,
      minute,
    );
  }

  bool isPast(DateTime now) {
    return status == EventStatus.selesai ||
        (status == EventStatus.disetujui && now.isAfter(endDateTime));
  }

  bool isQuotaFull() => sisaKuota <= 0;

  bool isDeadlinePassed(DateTime now) => now.isAfter(batasDaftar);

  bool isRegistrationOpen(DateTime now) {
    if (status != EventStatus.disetujui) return false;
    if (isPast(now)) return false;
    if (isQuotaFull()) return false;
    if (isDeadlinePassed(now)) return false;
    return true;
  }

  String effectiveStatus(DateTime now) {
    if (status == EventStatus.disetujui && now.isAfter(endDateTime)) {
      return EventStatus.selesai;
    }
    return status;
  }

  EventModel copyWith({
    String? eventId,
    String? organizerId,
    String? organizerName,
    String? nama,
    String? kategori,
    String? posterUrl,
    int? posterGradientIndex,
    String? deskripsi,
    DateTime? tanggalMulai,
    String? jamMulai,
    DateTime? tanggalSelesai,
    String? jamSelesai,
    String? lokasi,
    DateTime? batasDaftar,
    int? kuota,
    int? terdaftar,
    int? harga,
    String? status,
  }) {
    return EventModel(
      eventId: eventId ?? this.eventId,
      organizerId: organizerId ?? this.organizerId,
      organizerName: organizerName ?? this.organizerName,
      nama: nama ?? this.nama,
      kategori: kategori ?? this.kategori,
      posterUrl: posterUrl ?? this.posterUrl,
      posterGradientIndex: posterGradientIndex ?? this.posterGradientIndex,
      deskripsi: deskripsi ?? this.deskripsi,
      tanggalMulai: tanggalMulai ?? this.tanggalMulai,
      jamMulai: jamMulai ?? this.jamMulai,
      tanggalSelesai: tanggalSelesai ?? this.tanggalSelesai,
      jamSelesai: jamSelesai ?? this.jamSelesai,
      lokasi: lokasi ?? this.lokasi,
      batasDaftar: batasDaftar ?? this.batasDaftar,
      kuota: kuota ?? this.kuota,
      terdaftar: terdaftar ?? this.terdaftar,
      harga: harga ?? this.harga,
      status: status ?? this.status,
    );
  }

  static DateTime _parseDate(dynamic val) {
    if (val is DateTime) return val;
    if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
    if (val != null && val.runtimeType.toString() == 'Timestamp') {
      return (val as dynamic).toDate() as DateTime;
    }
    return DateTime.now();
  }

  Map<String, dynamic> toMap() {
    return {
      'event_id': eventId,
      'organizer_id': organizerId,
      'organizer_name': organizerName,
      'nama': nama,
      'kategori': kategori,
      'poster_url': posterUrl,
      'poster_gradient_index': posterGradientIndex,
      'deskripsi': deskripsi,
      'tanggal_mulai': tanggalMulai.toIso8601String(),
      'jam_mulai': jamMulai,
      'tanggal_selesai': tanggalSelesai.toIso8601String(),
      'jam_selesai': jamSelesai,
      'lokasi': lokasi,
      'batas_daftar': batasDaftar.toIso8601String(),
      'kuota': kuota,
      'terdaftar': terdaftar,
      'harga': harga,
      'status': status,
    };
  }

  factory EventModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return EventModel(
      eventId: id ?? (map['event_id'] as String? ?? ''),
      organizerId: map['organizer_id'] as String? ?? '',
      organizerName: map['organizer_name'] as String? ?? 'Organizer Kampus',
      nama: map['nama'] as String? ?? '',
      kategori: map['kategori'] as String? ?? 'Seminar',
      posterUrl: map['poster_url'] as String? ?? '',
      posterGradientIndex: (map['poster_gradient_index'] as num?)?.toInt() ?? 0,
      deskripsi: map['deskripsi'] as String? ?? '',
      tanggalMulai: _parseDate(map['tanggal_mulai']),
      jamMulai: map['jam_mulai'] as String? ?? '09.00',
      tanggalSelesai: _parseDate(map['tanggal_selesai']),
      jamSelesai: map['jam_selesai'] as String? ?? '12.00',
      lokasi: map['lokasi'] as String? ?? '',
      batasDaftar: _parseDate(map['batas_daftar']),
      kuota: (map['kuota'] as num?)?.toInt() ?? 0,
      terdaftar: (map['terdaftar'] as num?)?.toInt() ?? 0,
      harga: (map['harga'] as num?)?.toInt() ?? 0,
      status: map['status'] as String? ?? EventStatus.menunggu,
    );
  }
}
