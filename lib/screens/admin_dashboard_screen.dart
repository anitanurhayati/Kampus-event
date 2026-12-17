import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/event_model.dart';
import '../providers/app_state.dart';
import '../widgets/event_poster.dart';
import '../widgets/status_badge.dart';
import 'event_detail_screen.dart';

/// Layar 16: Dashboard Admin dengan kartu KPI modern dan manajemen acara terbaru.
class AdminDashboardScreen extends StatelessWidget {
  final ValueChanged<int>? onSelectTab;

  const AdminDashboardScreen({super.key, this.onSelectTab});

  Future<void> _confirmDeleteEvent(
    BuildContext context,
    EventModel event,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Acara Bermasalah?'),
        content: Text(
          'Acara "${event.nama}" akan dihapus oleh Admin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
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
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final users = state.allUsers;
    final totalUsers = users.length;
    final totalOrganizers = users.where((u) => u.isOrganizer).length;
    final totalEvents = state.allEvents.length;
    final pendingCount = state.pendingVerificationEvents.length;
    final recentEvents = state.allEvents.take(5).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Admin'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_outlined, color: AppColors.danger),
            onPressed: () => context.read<AppState>().logout(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: state.refreshAll,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.5,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _StatCard(
                  icon: Icons.people_outline,
                  iconColor: AppColors.primary,
                  iconBg: AppColors.primaryLight,
                  value: '$totalUsers',
                  label: 'Pengguna',
                  onTap: () => onSelectTab?.call(2),
                ),
                _StatCard(
                  icon: Icons.groups_outlined,
                  iconColor: const Color(0xFF7C3AED),
                  iconBg: const Color(0xFFF3E8FF),
                  value: '$totalOrganizers',
                  label: 'Organizer',
                  onTap: () => onSelectTab?.call(2),
                ),
                _StatCard(
                  icon: Icons.event_outlined,
                  iconColor: AppColors.success,
                  iconBg: AppColors.successLight,
                  value: '$totalEvents',
                  label: 'Acara',
                  onTap: () => onSelectTab?.call(1),
                ),
                _StatCard(
                  icon: Icons.pending_actions_outlined,
                  iconColor: const Color(0xFFB45309),
                  iconBg: AppColors.accentLight,
                  value: '$pendingCount',
                  label: 'Menunggu verifikasi',
                  onTap: () => onSelectTab?.call(1),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Acara terbaru',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            ...recentEvents.map((event) {
              final shortStatus = event.status == EventStatus.menunggu
                  ? 'Menunggu'
                  : event.status;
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
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                EventDetailScreen(eventId: event.eventId),
                          ),
                        );
                      },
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
                              width: 72,
                              height: 76,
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
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    event.organizerName,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      StatusBadge.forStatus(shortStatus),
                                      StatusBadge(
                                        label: AppFormatters.formatPriceLabel(
                                          event.harga,
                                        ),
                                        tone: event.isFree
                                            ? BadgeTone.success
                                            : BadgeTone.warning,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Hapus acara bermasalah',
                              icon: const Icon(
                                Icons.delete_outline,
                                color: AppColors.danger,
                              ),
                              onPressed: () =>
                                  _confirmDeleteEvent(context, event),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String value;
  final String label;
  final VoidCallback? onTap;

  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.value,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppColors.cardShadow,
      ),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: iconColor),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
