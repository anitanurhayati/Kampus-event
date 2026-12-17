import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/event_model.dart';
import '../providers/app_state.dart';
import '../widgets/empty_state.dart';
import '../widgets/event_card.dart';
import '../widgets/event_poster.dart';
import '../widgets/status_badge.dart';
import 'auth_screen.dart';
import 'event_detail_screen.dart';
import 'event_form_screen.dart';
import 'history_screen.dart';
import 'organizer_activation_screen.dart';

/// Layar 2: Beranda bergaya Eventbrite (header kampus, pencarian, kategori berikon,
/// sorotan carousel, feed acara, serta CTA Buat Acara sesuai proposal 3.1).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'Semua';
  DateTime? _selectedDateFilter;

  static const List<({String label, IconData icon})> _filterItems = [
    (label: 'Semua', icon: Icons.apps_rounded),
    (label: 'Gratis', icon: Icons.local_offer_outlined),
    (label: 'Berbayar', icon: Icons.payments_outlined),
    (label: 'Seminar', icon: Icons.record_voice_over_outlined),
    (label: 'Workshop', icon: Icons.laptop_mac_outlined),
    (label: 'Lomba', icon: Icons.emoji_events_outlined),
    (label: 'Baksos', icon: Icons.volunteer_activism_outlined),
    (label: 'Talkshow', icon: Icons.mic_none_outlined),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<EventModel> _applyFilters(List<EventModel> events) {
    final query = _searchController.text.trim().toLowerCase();
    return events.where((e) {
      if (query.isNotEmpty) {
        final matchName = e.nama.toLowerCase().contains(query);
        final matchOrg = e.organizerName.toLowerCase().contains(query);
        final matchLoc = e.lokasi.toLowerCase().contains(query);
        if (!matchName && !matchOrg && !matchLoc) return false;
      }

      if (_selectedFilter == 'Gratis' && !e.isFree) return false;
      if (_selectedFilter == 'Berbayar' && e.isFree) return false;
      if (!const ['Semua', 'Gratis', 'Berbayar'].contains(_selectedFilter) &&
          e.kategori.toLowerCase() != _selectedFilter.toLowerCase()) {
        return false;
      }

      if (_selectedDateFilter != null) {
        final sameDate = e.tanggalMulai.year == _selectedDateFilter!.year &&
            e.tanggalMulai.month == _selectedDateFilter!.month &&
            e.tanggalMulai.day == _selectedDateFilter!.day;
        if (!sameDate) return false;
      }
      return true;
    }).toList();
  }

  Future<void> _pickDateFilter() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDateFilter ?? now,
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _selectedDateFilter = picked);
    }
  }

  /// Alur Buat Acara sesuai Proposal 3.1 & Lampiran 3 Skenario 10:
  /// Tamu -> Login/Register -> Cek Aktivasi Organizer -> Form Buat Acara.
  Future<void> _handleCreateEventFlow() async {
    final state = context.read<AppState>();
    if (!state.isLoggedIn) {
      final loggedIn = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => const AuthScreen(returnOnSuccess: true),
        ),
      );
      if (loggedIn != true || !mounted) return;
    }

    final freshState = context.read<AppState>();
    if (freshState.isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Akun Admin bertugas memverifikasi acara, bukan membuat acara.'),
        ),
      );
      return;
    }

    if (!freshState.isOrganizer) {
      final activated = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) =>
              const OrganizerActivationScreen(returnOnSuccess: true),
        ),
      );
      if (activated != true || !mounted) return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const EventFormScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final allUpcoming = state.upcomingEvents;
    final filtered = _applyFilters(allUpcoming);
    final showFeatured = _searchController.text.isEmpty &&
        _selectedFilter == 'Semua' &&
        _selectedDateFilter == null &&
        allUpcoming.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryDark],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.calendar_month_rounded,
                color: Colors.white,
                size: 21,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('KampusEvent'),
                  Text(
                    state.isLoggedIn
                        ? 'Halo, ${state.currentUser!.nama.split(' ').first} · UNJANI'
                        : 'Acara mendatang · UNJANI Cimahi',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (state.isOrganizer)
            IconButton(
              tooltip: 'Riwayat Acara',
              icon: const Icon(Icons.history_outlined),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const HistoryScreen()),
                );
              },
            ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: IconButton(
              tooltip: _selectedDateFilter == null
                  ? 'Filter Tanggal'
                  : 'Hapus Filter Tanggal',
              style: IconButton.styleFrom(
                backgroundColor: _selectedDateFilter == null
                    ? AppColors.neutralLight
                    : AppColors.primaryLight,
              ),
              icon: Icon(
                _selectedDateFilter == null
                    ? Icons.calendar_month_outlined
                    : Icons.event_busy_outlined,
                color: _selectedDateFilter == null
                    ? AppColors.textPrimary
                    : AppColors.primary,
                size: 20,
              ),
              onPressed: () {
                if (_selectedDateFilter != null) {
                  setState(() => _selectedDateFilter = null);
                } else {
                  _pickDateFilter();
                }
              },
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: state.refreshAll,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                boxShadow: AppColors.cardShadow,
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Cari seminar, workshop, lomba, atau lokasi...',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.primary,
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _filterItems.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final item = _filterItems[index];
                  final selected = _selectedFilter == item.label;
                  return ChoiceChip(
                    avatar: Icon(
                      item.icon,
                      size: 16,
                      color: selected ? Colors.white : AppColors.primary,
                    ),
                    label: Text(item.label),
                    selected: selected,
                    onSelected: (_) =>
                        setState(() => _selectedFilter = item.label),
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
            if (_selectedDateFilter != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Chip(
                    avatar: const Icon(
                      Icons.event_outlined,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    label: Text(
                      'Tanggal: ${AppFormatters.formatDateShort(_selectedDateFilter!)}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    backgroundColor: AppColors.primaryLight,
                    side: BorderSide.none,
                    onDeleted: () => setState(() => _selectedDateFilter = null),
                  ),
                ],
              ),
            ],
            if (showFeatured) ...[
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Sorotan Terdekat',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${allUpcoming.length} acara aktif',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 182,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: allUpcoming.take(3).length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, idx) {
                    final evt = allUpcoming[idx];
                    return _FeaturedEventBanner(
                      event: evt,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                EventDetailScreen(eventId: evt.eventId),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  state.isLoggedIn ? 'Acara mendatang' : 'Semua Acara Kampus',
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '${filtered.length} acara',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (filtered.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 32),
                child: EmptyStateWidget(
                  icon: Icons.event_note_outlined,
                  title: 'Belum ada acara sesuai filter',
                  subtitle:
                      'Coba ubah kata kunci pencarian atau pilih filter lain.',
                ),
              )
            else
              ...filtered.map(
                (event) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: EventCard(
                    event: event,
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
            if (!state.isAdmin) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primaryLight, Color(0xFFE0E7FF)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.campaign_outlined,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Adakan Acara Kampus?',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryDark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            state.isOrganizer
                                ? 'Ajukan acara baru dari organisasi kamu.'
                                : 'Daftar sebagai Organizer & kelola peserta otomatis.',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _handleCreateEventFlow,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      child: const Text('Buat Acara'),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FeaturedEventBanner extends StatelessWidget {
  final EventModel event;
  final VoidCallback onTap;

  const _FeaturedEventBanner({required this.event, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 276,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppColors.cardShadow,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            fit: StackFit.expand,
            children: [
              EventPoster(
                posterUrl: event.posterUrl,
                label: '',
                category: event.kategori,
                gradientIndex: event.posterGradientIndex,
                eventDate: event.tanggalMulai,
                borderRadius: 18,
              ),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.05),
                      Colors.black.withValues(alpha: 0.78),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        StatusBadge(
                          label: AppFormatters.formatPriceLabel(event.harga),
                          tone: event.isFree
                              ? BadgeTone.success
                              : BadgeTone.warning,
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      AppFormatters.formatDayDateTime(
                        event.tanggalMulai,
                        event.jamMulai,
                      ),
                      style: const TextStyle(
                        color: Color(0xFF93C5FD),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      event.nama,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: Color(0xFFE2E8F0),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${event.lokasi} · Sisa ${event.sisaKuota}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFE2E8F0),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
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
    );
  }
}
