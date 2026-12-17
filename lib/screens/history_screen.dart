import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/event_model.dart';
import '../providers/app_state.dart';
import '../widgets/empty_state.dart';
import '../widgets/event_card.dart';
import 'event_detail_screen.dart';

/// Layar 3: Riwayat Acara dengan ringkasan arsip kegiatan kampus.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _selectedPeriod = 'Semua';
  static const List<String> _periods = ['Semua', 'Bulan ini', 'Tahun ini'];

  List<EventModel> _filterHistory(List<EventModel> events) {
    final now = DateTime.now();
    return events.where((e) {
      if (_selectedPeriod == 'Bulan ini') {
        return e.tanggalMulai.year == now.year &&
            e.tanggalMulai.month == now.month;
      }
      if (_selectedPeriod == 'Tahun ini') {
        return e.tanggalMulai.year == now.year;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final events = _filterHistory(state.pastEvents);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 70,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Riwayat Acara'),
            const SizedBox(height: 2),
            Text(
              'Arsip acara kampus yang sudah selesai',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: state.refreshAll,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.18),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.archive_outlined,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${events.length} Acara Terlaksana',
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        const Text(
                          'Acara yang telah lewat otomatis dipindahkan ke arsip.',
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
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _periods.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final period = _periods[index];
                  final selected = _selectedPeriod == period;
                  return ChoiceChip(
                    label: Text(period),
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedPeriod = period),
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.surface,
                    labelStyle: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : AppColors.textPrimary,
                    ),
                    side: BorderSide(
                      color: selected ? AppColors.primary : AppColors.border,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                    showCheckmark: false,
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            if (events.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: EmptyStateWidget(
                  icon: Icons.history_outlined,
                  title: 'Belum ada riwayat acara',
                  subtitle:
                      'Acara yang sudah melewati tanggal selesai akan otomatis muncul di sini.',
                ),
              )
            else
              ...events.map(
                (event) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: EventCard(
                    event: event,
                    showHistoryStatus: true,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              EventDetailScreen(eventId: event.eventId),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
