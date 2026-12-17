import 'dart:math';

class AppFormatters {
  static const List<String> _monthsShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _daysShort = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  static String monthShort(int month) => _monthsShort[(month - 1).clamp(0, 11)];

  static String formatDayDateTime(DateTime date, String jamMulai) {
    final dayName = _daysShort[(date.weekday - 1).clamp(0, 6)];
    return '$dayName, ${date.day} ${monthShort(date.month)} · $jamMulai WIB';
  }

  static String formatRupiah(int amount) {
    if (amount <= 0) return 'Rp0';
    final raw = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < raw.length; i++) {
      final reverseIdx = raw.length - i;
      buffer.write(raw[i]);
      if (reverseIdx > 1 && reverseIdx % 3 == 1) {
        buffer.write('.');
      }
    }
    return 'Rp$buffer';
  }

  static String formatPriceLabel(int harga) {
    if (harga <= 0) return 'Gratis';
    return formatRupiah(harga);
  }

  static String formatDateShort(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = _monthsShort[date.month - 1];
    return '$day $month ${date.year}';
  }

  static String formatDateRange(
    DateTime startDate,
    String startTime,
    DateTime endDate,
    String endTime,
  ) {
    final sameDay = startDate.year == endDate.year &&
        startDate.month == endDate.month &&
        startDate.day == endDate.day;
    if (sameDay) {
      return '${formatDateShort(startDate)} · $startTime - $endTime';
    }
    return '${formatDateShort(startDate)} ($startTime) - ${formatDateShort(endDate)} ($endTime)';
  }

  static String formatCountdown(Duration remaining) {
    if (remaining.isNegative) return '00:00';
    final mins = remaining.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = remaining.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  /// Menghasilkan kode tiket unik berformat KE-DDMM-XXXX sesuai mockup Gambar 3.16.
  static String generateTicketCode(DateTime eventDate, {int? seed}) {
    final dd = eventDate.day.toString().padLeft(2, '0');
    final mm = eventDate.month.toString().padLeft(2, '0');
    final rnd = seed != null
        ? (seed % 10000).toString().padLeft(4, '0')
        : (1000 + Random().nextInt(9000)).toString();
    return 'KE-$dd$mm-$rnd';
  }
}
