import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/event_model.dart';
import '../providers/app_state.dart';
import '../widgets/empty_state.dart';
import '../widgets/event_poster.dart';
import '../widgets/status_badge.dart';
import 'event_detail_screen.dart';

/// Layar 17: Verifikasi Acara Admin.
class AdminVerificationScreen extends StatelessWidget {
  const AdminVerificationScreen({super.key});

  Future<void> _verify(
    BuildContext context,
    EventModel event,
    bool approved,
  ) async {
    await context
        .read<AppState>()
        .verifyEvent(eventId: event.eventId, approved: approved);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          approved
              ? 'Acara "${event.nama}" disetujui dan tampil di Beranda.'
              : 'Acara "${event.nama}" ditolak.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final pending = state.pendingVerificationEvents;
    final allEvents = state.allEvents;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Verifikasi Acara'),
          bottom: TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            indicatorWeight: 3,
            labelStyle:
                const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            tabs: [
              Tab(text: 'Menunggu (${pending.length})'),
              Tab(text: 'Semua Acara (${allEvents.length})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            pending.isEmpty
                ? const EmptyStateWidget(
                    icon: Icons.verified_outlined,
                    title: 'Semua acara sudah diverifikasi',
                    subtitle:
                        'Belum ada pengajuan acara baru yang menunggu persetujuan.',
                  )
                : RefreshIndicator(
                    onRefresh: state.refreshAll,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                      itemCount: pending.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, idx) {
                        final event = pending[idx];
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                            boxShadow: AppColors.cardShadow,
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  EventPoster(
                                    posterUrl: event.posterUrl,
                                    label: event.kategori,
                                    category: event.kategori,
                                    gradientIndex: event.posterGradientIndex,
                                    width: 70,
                                    height: 74,
                                    borderRadius: 12,
                                    fontSize: 10,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          event.nama,
                                          style: const TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Organizer: ${event.organizerName}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${AppFormatters.formatDateShort(event.tanggalMulai)} · ${AppFormatters.formatPriceLabel(event.harga)}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => EventDetailScreen(
                                              eventId: event.eventId,
                                            ),
                                          ),
                                        );
                                      },
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(0, 40),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                      ),
                                      child: const Text('Detail'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () =>
                                          _verify(context, event, true),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.success,
                                        minimumSize: const Size(0, 40),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                      ),
                                      child: const Text('Setujui'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () =>
                                          _verify(context, event, false),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.danger,
                                        minimumSize: const Size(0, 40),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                      ),
                                      child: const Text('Tolak'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
            ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              itemCount: allEvents.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, idx) {
                final event = allEvents[idx];
                return Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: AppColors.cardShadow,
                  ),
                  child: Material(
                    color: AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      title: Text(
                        event.nama,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${event.organizerName} · ${AppFormatters.formatDateShort(event.tanggalMulai)}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          StatusBadge.forStatus(event.status),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AppColors.danger,
                            ),
                            onPressed: () => context
                                .read<AppState>()
                                .deleteEvent(event.eventId),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
