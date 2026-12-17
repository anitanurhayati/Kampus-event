import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/event_model.dart';
import '../models/registration_model.dart';
import '../providers/app_state.dart';
import '../widgets/empty_state.dart';
import '../widgets/event_poster.dart';
import '../widgets/status_badge.dart';
import 'payment_qris_screen.dart';
import 'ticket_screen.dart';

/// Layar 10: Acara Saya dengan tampilan tiket yang rapi dan informatif.
class MyEventsScreen extends StatelessWidget {
  const MyEventsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final now = DateTime.now();

    final regs = state.userRegistrations;
    final activeRegs = <RegistrationModel>[];
    final pendingRegs = <RegistrationModel>[];
    final finishedRegs = <RegistrationModel>[];

    for (final reg in regs) {
      final event = state.findEventById(reg.eventId);
      if (event == null) continue;
      if (reg.isPending && !reg.isPaymentExpired(now)) {
        pendingRegs.add(reg);
      } else if (reg.isPaidSuccess) {
        if (event.isPast(now)) {
          finishedRegs.add(reg);
        } else {
          activeRegs.add(reg);
        }
      } else if (reg.isCancelled) {
        finishedRegs.add(reg);
      }
    }

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Acara Saya'),
          bottom: TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            indicatorWeight: 3,
            labelStyle:
                const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            tabs: [
              Tab(text: 'Tiket Aktif (${activeRegs.length})'),
              Tab(text: 'Menunggu Bayar (${pendingRegs.length})'),
              Tab(text: 'Selesai (${finishedRegs.length})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _RegistrationList(
              registrations: activeRegs,
              emptyIcon: Icons.confirmation_number_outlined,
              emptyTitle: 'Belum ada tiket aktif',
              emptySubtitle:
                  'Daftar ke acara kampus di Beranda agar tiketmu muncul di sini.',
              footerHint: 'Tap acara untuk membuka e-ticket QR.',
              onTapItem: (reg, event) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => TicketScreen(
                      registration: reg,
                      event: event,
                    ),
                  ),
                );
              },
            ),
            _RegistrationList(
              registrations: pendingRegs,
              emptyIcon: Icons.qr_code_2_outlined,
              emptyTitle: 'Tidak ada tagihan tertunda',
              emptySubtitle:
                  'Pendaftaran acara berbayar yang belum dibayar akan tampil di sini.',
              footerHint: 'Tap acara untuk melanjutkan pembayaran QRIS.',
              onTapItem: (reg, event) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PaymentQrisScreen(
                      registrationId: reg.registrationId,
                      event: event,
                    ),
                  ),
                );
              },
            ),
            _RegistrationList(
              registrations: finishedRegs,
              emptyIcon: Icons.history_outlined,
              emptyTitle: 'Belum ada acara selesai',
              emptySubtitle:
                  'Tiket acara yang telah berakhir atau dibatalkan akan tampil di sini.',
              footerHint: '',
              onTapItem: (reg, event) {
                if (reg.isPaidSuccess) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TicketScreen(
                        registration: reg,
                        event: event,
                      ),
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _RegistrationList extends StatelessWidget {
  final List<RegistrationModel> registrations;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptySubtitle;
  final String footerHint;
  final void Function(RegistrationModel reg, EventModel event) onTapItem;

  const _RegistrationList({
    required this.registrations,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.footerHint,
    required this.onTapItem,
  });

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    if (registrations.isEmpty) {
      return EmptyStateWidget(
        icon: emptyIcon,
        title: emptyTitle,
        subtitle: emptySubtitle,
      );
    }

    return RefreshIndicator(
      onRefresh: state.refreshAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          ...registrations.map((reg) {
            final event = state.findEventById(reg.eventId)!;
            final priceText = reg.totalBayar == 0
                ? 'Gratis'
                : AppFormatters.formatRupiah(reg.totalBayar);

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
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
                    onTap: () => onTapItem(reg, event),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          EventPoster(
                            posterUrl: event.posterUrl,
                            label: event.kategori,
                            category: event.kategori,
                            gradientIndex: event.posterGradientIndex,
                            width: 76,
                            height: 82,
                            borderRadius: 12,
                            fontSize: 10,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  event.nama,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${AppFormatters.formatDateShort(event.tanggalMulai)} · ${event.lokasi}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                if (reg.kodeTiket.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Kode: ${reg.kodeTiket}',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    StatusBadge.forStatus(reg.status),
                                    Text(
                                      priceText,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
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
              ),
            );
          }),
          if (footerHint.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              footerHint,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
