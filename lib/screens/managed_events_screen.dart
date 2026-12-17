import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/event_model.dart';
import '../providers/app_state.dart';
import '../widgets/empty_state.dart';
import '../widgets/event_poster.dart';
import '../widgets/status_badge.dart';
import 'event_form_screen.dart';
import 'organizer_activation_screen.dart';
import 'participants_screen.dart';

/// Layar 14: Acara Kelolaan Organizer dengan ringkasan performa acara.
class ManagedEventsScreen extends StatelessWidget {
  const ManagedEventsScreen({super.key});

  Future<void> _openCreateEvent(BuildContext context) async {
    final state = context.read<AppState>();
    if (!state.isOrganizer) {
      final activated = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => const OrganizerActivationScreen(returnOnSuccess: true),
        ),
      );
      if (activated != true || !context.mounted) return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const EventFormScreen()),
    );
  }

  Future<void> _showEventActions(BuildContext context, EventModel event) async {
    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              ListTile(
                leading: const Icon(
                  Icons.people_outline,
                  color: AppColors.primary,
                ),
                title: const Text('Lihat Daftar Peserta'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ParticipantsScreen(event: event),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.edit_outlined,
                  color: AppColors.primary,
                ),
                title: Text(
                  event.status == EventStatus.ditolak
                      ? 'Edit & Ajukan Ulang'
                      : 'Edit Acara',
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => EventFormScreen(existingEvent: event),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: AppColors.danger,
                ),
                title: const Text(
                  'Hapus Acara',
                  style: TextStyle(color: AppColors.danger),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (dCtx) => AlertDialog(
                      title: const Text('Hapus Acara?'),
                      content: Text(
                        'Acara "${event.nama}" akan dihapus permanen.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dCtx, false),
                          child: const Text('Batal'),
                        ),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(dCtx, true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.danger,
                            minimumSize: const Size(80, 40),
                          ),
                          child: const Text('Hapus'),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true && context.mounted) {
                    await context.read<AppState>().deleteEvent(event.eventId);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final events = state.managedEvents;
    final org = state.currentOrganizer;
    final now = DateTime.now();

    final totalParticipants = events.fold<int>(0, (s, e) => s + e.terdaftar);

    return Scaffold(
      appBar: AppBar(title: const Text('Acara Kelolaan')),
      body: RefreshIndicator(
        onRefresh: state.refreshAll,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
                boxShadow: AppColors.cardShadow,
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.groups_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          org?.namaOrganisasi ?? 'Organizer Kampus',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${events.length} acara · $totalParticipants total peserta',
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
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () => _openCreateEvent(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Buat Acara Baru'),
            ),
            const SizedBox(height: 16),
            if (events.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: EmptyStateWidget(
                  icon: Icons.event_available_outlined,
                  title: 'Belum ada acara kelolaan',
                  subtitle:
                      'Tekan tombol "+ Buat Acara Baru" untuk mengajukan acara kampus.',
                ),
              )
            else ...[
              ...events.map((event) {
                final effStatus = event.effectiveStatus(now);
                final shortStatus = effStatus == EventStatus.menunggu
                    ? 'Menunggu'
                    : effStatus;
                final rightText = effStatus == EventStatus.menunggu
                    ? 'Verifikasi Admin'
                    : '${event.terdaftar}/${event.kuota} peserta';
                final ratio = event.kuota > 0
                    ? (event.terdaftar / event.kuota).clamp(0.0, 1.0)
                    : 0.0;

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
                        onTap: () => _showEventActions(context, event),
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
                                      AppFormatters.formatDateShort(
                                        event.tanggalMulai,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        StatusBadge.forStatus(shortStatus),
                                        Text(
                                          rightText,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (effStatus != EventStatus.menunggu) ...[
                                      const SizedBox(height: 6),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: LinearProgressIndicator(
                                          value: ratio,
                                          minHeight: 4,
                                          backgroundColor:
                                              AppColors.neutralLight,
                                          valueColor:
                                              const AlwaysStoppedAnimation<
                                                  Color>(AppColors.primary),
                                        ),
                                      ),
                                    ],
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
              const SizedBox(height: 8),
              const Text(
                'Tap acara untuk edit, hapus, atau lihat peserta.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
