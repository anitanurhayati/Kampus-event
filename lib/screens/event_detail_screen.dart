import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/event_model.dart';
import '../providers/app_state.dart';
import '../widgets/event_poster.dart';
import '../widgets/status_badge.dart';
import 'auth_screen.dart';
import 'checkout_screen.dart';
import 'payment_qris_screen.dart';
import 'ticket_screen.dart';

/// Layar 4: Detail Acara dengan hero poster, kartu penyelenggara, dan grid informasi.
class EventDetailScreen extends StatelessWidget {
  final String eventId;

  const EventDetailScreen({super.key, required this.eventId});

  Future<void> _handleRegisterTap(
    BuildContext context,
    EventModel event,
  ) async {
    final state = context.read<AppState>();
    if (!state.isLoggedIn) {
      final loggedIn = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => const AuthScreen(returnOnSuccess: true),
        ),
      );
      if (loggedIn != true || !context.mounted) return;
    }

    final freshState = context.read<AppState>();
    if (freshState.isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Akun Admin tidak digunakan untuk mendaftar acara.'),
        ),
      );
      return;
    }

    final existingReg = freshState.activeRegistrationForEvent(event.eventId);
    if (existingReg != null) {
      if (existingReg.isPaidSuccess) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => TicketScreen(
              registration: existingReg,
              event: event,
            ),
          ),
        );
      } else if (existingReg.isPending) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PaymentQrisScreen(
              registrationId: existingReg.registrationId,
              event: event,
            ),
          ),
        );
      }
      return;
    }

    if (!event.isRegistrationOpen(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maaf, pendaftaran acara sudah ditutup.')),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CheckoutScreen(event: event)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final event = state.findEventById(eventId);
    if (event == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Acara')),
        body: const Center(child: Text('Acara tidak ditemukan.')),
      );
    }

    final now = DateTime.now();
    final existingReg = state.activeRegistrationForEvent(event.eventId);
    final priceLabel = AppFormatters.formatPriceLabel(event.harga);
    final isPast = event.isPast(now);
    final isQuotaFull = event.isQuotaFull();
    final isDeadlinePassed = event.isDeadlinePassed(now);
    final canOpenCheckout = event.isRegistrationOpen(now);
    final ratio = event.kuota > 0
        ? (event.terdaftar / event.kuota).clamp(0.0, 1.0)
        : 0.0;

    String buttonText = 'Daftar';
    bool buttonEnabled = true;

    if (state.isAdmin) {
      buttonText = 'Mode Admin';
      buttonEnabled = false;
    } else if (existingReg != null) {
      if (existingReg.isPaidSuccess) {
        buttonText = 'Lihat Tiket Saya';
      } else if (existingReg.isPending) {
        buttonText = 'Lanjutkan Pembayaran QRIS';
      }
    } else if (event.status != EventStatus.disetujui && !isPast) {
      buttonText = 'Status: ${event.status}';
      buttonEnabled = false;
    } else if (isPast) {
      buttonText = 'Acara Sudah Selesai';
      buttonEnabled = false;
    } else if (isQuotaFull) {
      buttonText = 'Pendaftaran Ditutup (Kuota Penuh)';
      buttonEnabled = false;
    } else if (isDeadlinePassed) {
      buttonText = 'Pendaftaran Ditutup (Batas Waktu Lewat)';
      buttonEnabled = false;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Acara')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: [
          Stack(
            children: [
              EventPoster(
                posterUrl: event.posterUrl,
                label: event.nama,
                category: event.kategori,
                gradientIndex: event.posterGradientIndex,
                eventDate: event.tanggalMulai,
                width: double.infinity,
                height: 210,
                borderRadius: 18,
                fontSize: 18,
              ),
              Positioned(
                top: 12,
                right: 12,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StatusBadge(
                      label: event.kategori,
                      tone: BadgeTone.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                    ),
                    const SizedBox(width: 6),
                    StatusBadge(
                      label: priceLabel,
                      tone: event.isFree
                          ? BadgeTone.success
                          : BadgeTone.warning,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            event.nama,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 12),
          // Kartu Organizer
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
              boxShadow: AppColors.cardShadow,
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.primaryLight,
                  child: Text(
                    event.organizerName.isNotEmpty
                        ? event.organizerName[0].toUpperCase()
                        : 'O',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              event.organizerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Icon(
                            Icons.verified_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                      const Text(
                        'Penyelenggara Terverifikasi',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Kartu Informasi Jadwal, Lokasi, dan Kuota
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
              boxShadow: AppColors.cardShadow,
            ),
            child: Column(
              children: [
                _DetailTile(
                  icon: Icons.calendar_today_outlined,
                  title: 'Tanggal & Waktu',
                  value: AppFormatters.formatDateRange(
                    event.tanggalMulai,
                    event.jamMulai,
                    event.tanggalSelesai,
                    event.jamSelesai,
                  ),
                ),
                const Divider(height: 20, color: AppColors.border),
                _DetailTile(
                  icon: Icons.location_on_outlined,
                  title: 'Lokasi Acara',
                  value: event.lokasi,
                ),
                const Divider(height: 20, color: AppColors.border),
                _DetailTile(
                  icon: Icons.access_time_outlined,
                  title: 'Batas Pendaftaran',
                  value: AppFormatters.formatDateShort(event.batasDaftar),
                ),
                const Divider(height: 20, color: AppColors.border),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Ketersediaan Kuota',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          '${event.terdaftar}/${event.kuota} terisi · Sisa ${event.sisaKuota}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 7,
                        backgroundColor: AppColors.neutralLight,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          event.sisaKuota <= 0
                              ? AppColors.danger
                              : AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Tentang Acara',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              event.deskripsi,
              style: const TextStyle(
                fontSize: 14,
                height: 1.6,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: const Border(top: BorderSide(color: AppColors.border)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: state.isAdmin && event.status == EventStatus.menunggu
              ? Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          await context.read<AppState>().verifyEvent(
                                eventId: event.eventId,
                                approved: false,
                              );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Acara ditolak.')),
                          );
                          Navigator.of(context).pop();
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          side: const BorderSide(
                            color: AppColors.danger,
                            width: 1.3,
                          ),
                        ),
                        child: const Text('Tolak'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          await context.read<AppState>().verifyEvent(
                                eventId: event.eventId,
                                approved: true,
                              );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Acara disetujui & tampil di Beranda.'),
                            ),
                          );
                          Navigator.of(context).pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.success,
                        ),
                        child: const Text('Setujui'),
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Biaya Tiket',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          priceLabel,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: event.isFree
                                ? AppColors.success
                                : AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: (buttonEnabled &&
                                (canOpenCheckout || existingReg != null))
                            ? () => _handleRegisterTap(context, event)
                            : null,
                        child: Text(buttonText),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _DetailTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _DetailTile({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
