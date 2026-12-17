import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/event_model.dart';
import '../models/registration_model.dart';
import '../providers/app_state.dart';
import '../widgets/empty_state.dart';
import '../widgets/status_badge.dart';

/// Layar 15: Daftar Peserta & Total Pemasukan Organizer.
class ParticipantsScreen extends StatefulWidget {
  final EventModel event;

  const ParticipantsScreen({super.key, required this.event});

  @override
  State<ParticipantsScreen> createState() => _ParticipantsScreenState();
}

class _ParticipantsScreenState extends State<ParticipantsScreen> {
  late Future<List<RegistrationModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = context
        .read<AppState>()
        .fetchParticipantsForEvent(widget.event.eventId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 70,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Daftar Peserta'),
            const SizedBox(height: 2),
            Text(
              widget.event.nama,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      body: FutureBuilder<List<RegistrationModel>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final allRegs = snapshot.data ?? [];
          final successful = allRegs.where((r) => r.isPaidSuccess).toList();
          final totalPemasukan = successful.fold<int>(
            0,
            (sum, r) => sum + r.totalBayar,
          );
          final registeredCount =
              allRegs.isNotEmpty ? successful.length : widget.event.terdaftar;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _SummaryKpiCard(
                      icon: Icons.people_outline,
                      iconColor: AppColors.primary,
                      iconBg: AppColors.primaryLight,
                      value: '$registeredCount/${widget.event.kuota}',
                      label: 'Peserta',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SummaryKpiCard(
                      icon: Icons.account_balance_wallet_outlined,
                      iconColor: AppColors.success,
                      iconBg: AppColors.successLight,
                      value: AppFormatters.formatRupiah(totalPemasukan),
                      label: 'Total pemasukan',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Text(
                'Peserta Terdaftar',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              if (allRegs.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 32),
                  child: EmptyStateWidget(
                    icon: Icons.people_outline,
                    title: 'Belum ada peserta terdaftar',
                    subtitle:
                        'Peserta yang mendaftar acara ini akan otomatis tercatat di sini.',
                  ),
                )
              else
                ...allRegs.map((reg) {
                  final initial = reg.userName.isNotEmpty
                      ? reg.userName[0].toUpperCase()
                      : 'P';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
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
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primaryLight,
                          child: Text(
                            initial,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        title: Text(
                          reg.userName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          reg.kodeTiket.isNotEmpty
                              ? '${reg.userEmail} · ${reg.kodeTiket}'
                              : reg.userEmail,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        trailing: StatusBadge.forStatus(reg.status),
                        ),
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryKpiCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String value;
  final String label;

  const _SummaryKpiCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
