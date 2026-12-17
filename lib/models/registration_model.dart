class RegistrationStatus {
  static const String menungguPembayaran = 'Menunggu pembayaran';
  static const String berhasil = 'Berhasil';
  static const String dibatalkan = 'Dibatalkan';
}

class RegistrationModel {
  static const Duration paymentTimeout = Duration(minutes: 15);

  final String registrationId;
  final String userId;
  final String eventId;
  final String userName;
  final String userEmail;
  final String status;
  final int totalBayar;
  final String kodeTiket;
  final DateTime waktuDaftar;
  final DateTime? batasBayar;

  const RegistrationModel({
    required this.registrationId,
    required this.userId,
    required this.eventId,
    required this.userName,
    required this.userEmail,
    required this.status,
    required this.totalBayar,
    required this.kodeTiket,
    required this.waktuDaftar,
    this.batasBayar,
  });

  bool get isPaidSuccess => status == RegistrationStatus.berhasil;
  bool get isPending => status == RegistrationStatus.menungguPembayaran;
  bool get isCancelled => status == RegistrationStatus.dibatalkan;

  DateTime get effectiveDeadline =>
      batasBayar ?? waktuDaftar.add(paymentTimeout);

  bool isPaymentExpired(DateTime now) {
    return isPending && now.isAfter(effectiveDeadline);
  }

  Duration remainingPaymentTime(DateTime now) {
    final diff = effectiveDeadline.difference(now);
    return diff.isNegative ? Duration.zero : diff;
  }

  RegistrationModel copyWith({
    String? registrationId,
    String? userId,
    String? eventId,
    String? userName,
    String? userEmail,
    String? status,
    int? totalBayar,
    String? kodeTiket,
    DateTime? waktuDaftar,
    DateTime? batasBayar,
  }) {
    return RegistrationModel(
      registrationId: registrationId ?? this.registrationId,
      userId: userId ?? this.userId,
      eventId: eventId ?? this.eventId,
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      status: status ?? this.status,
      totalBayar: totalBayar ?? this.totalBayar,
      kodeTiket: kodeTiket ?? this.kodeTiket,
      waktuDaftar: waktuDaftar ?? this.waktuDaftar,
      batasBayar: batasBayar ?? this.batasBayar,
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
      'registration_id': registrationId,
      'user_id': userId,
      'event_id': eventId,
      'user_name': userName,
      'user_email': userEmail,
      'status': status,
      'total_bayar': totalBayar,
      'kode_tiket': kodeTiket,
      'waktu_daftar': waktuDaftar.toIso8601String(),
      'batas_bayar': batasBayar?.toIso8601String(),
    };
  }

  factory RegistrationModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final waktu = _parseDate(map['waktu_daftar']);
    return RegistrationModel(
      registrationId: id ?? (map['registration_id'] as String? ?? ''),
      userId: map['user_id'] as String? ?? '',
      eventId: map['event_id'] as String? ?? '',
      userName: map['user_name'] as String? ?? '',
      userEmail: map['user_email'] as String? ?? '',
      status: map['status'] as String? ?? RegistrationStatus.menungguPembayaran,
      totalBayar: (map['total_bayar'] as num?)?.toInt() ?? 0,
      kodeTiket: map['kode_tiket'] as String? ?? '',
      waktuDaftar: waktu,
      batasBayar: map['batas_bayar'] != null ? _parseDate(map['batas_bayar']) : null,
    );
  }
}
