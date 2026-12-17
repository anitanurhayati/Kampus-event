import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/event_model.dart';
import 'event_poster.dart';
import 'status_badge.dart';

/// Kartu acara bergaya editorial Eventbrite: highlight tanggal di atas judul,
/// poster berstempel tanggal, lokasi, organizer, harga, dan progress kuota.
class EventCard extends StatelessWidget {
  final EventModel event;
  final VoidCallback onTap;
  final bool showHistoryStatus;

  const EventCard({
    super.key,
    required this.event,
    required this.onTap,
    this.showHistoryStatus = false,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isPast = showHistoryStatus || event.isPast(now);
    final priceLabel = AppFormatters.formatPriceLabel(event.harga);
    final dateText = isPast
        ? '${AppFormatters.formatDateShort(event.tanggalMulai)} · Selesai'
        : AppFormatters.formatDayDateTime(event.tanggalMulai, event.jamMulai);

    final ratio = event.kuota > 0
        ? (event.terdaftar / event.kuota).clamp(0.0, 1.0)
        : 0.0;

    final String rightLabel;
    final Color rightColor;
    if (isPast) {
      rightLabel = '${event.terdaftar} peserta';
      rightColor = AppColors.textSecondary;
    } else if (event.sisaKuota <= 0) {
      rightLabel = 'Kuota penuh';
      rightColor = AppColors.danger;
    } else {
      rightLabel = 'Sisa ${event.sisaKuota}';
      rightColor = event.sisaKuota <= 10
          ? const Color(0xFFB45309)
          : AppColors.textSecondary;
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EventPoster(
                  posterUrl: event.posterUrl,
                  label: event.kategori,
                  category: event.kategori,
                  gradientIndex: event.posterGradientIndex,
                  eventDate: event.tanggalMulai,
                  width: 92,
                  height: 106,
                  borderRadius: 12,
                  fontSize: 10,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Highlight tanggal ala Eventbrite
                      Text(
                        dateText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isPast
                              ? AppColors.textSecondary
                              : AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        event.nama,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          height: 1.22,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 13.5,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '${event.lokasi} · ${event.organizerName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          StatusBadge(
                            label: priceLabel,
                            tone: event.isFree
                                ? BadgeTone.success
                                : BadgeTone.warning,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 5,
                                backgroundColor: AppColors.neutralLight,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  isPast
                                      ? AppColors.textSecondary
                                      : (event.sisaKuota <= 0
                                          ? AppColors.danger
                                          : AppColors.primary),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            rightLabel,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: rightColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
