import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../providers/app_state.dart';
import 'admin_dashboard_screen.dart';
import 'admin_users_screen.dart';
import 'admin_verification_screen.dart';
import 'auth_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'managed_events_screen.dart';
import 'my_events_screen.dart';
import 'profile_screen.dart';

/// Navigasi utama dengan Material 3 NavigationBar modern yang adaptif per peran (Tabel 3.8).
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  String _lastRoleKey = '';

  String _roleKeyFor(AppState state) {
    if (!state.isLoggedIn) return 'guest';
    if (state.isAdmin) return 'admin';
    if (state.isOrganizer) return 'organizer';
    return 'user';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final roleKey = _roleKeyFor(state);

    if (_lastRoleKey != roleKey) {
      _lastRoleKey = roleKey;
      _selectedIndex = 0;
    }

    final List<Widget> pages;
    final List<NavigationDestination> destinations;

    switch (roleKey) {
      case 'admin':
        pages = [
          AdminDashboardScreen(
            onSelectTab: (idx) => setState(() => _selectedIndex = idx),
          ),
          const AdminVerificationScreen(),
          const AdminUsersScreen(),
        ];
        destinations = const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.verified_outlined),
            selectedIcon: Icon(Icons.verified_rounded),
            label: 'Verifikasi',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people_rounded),
            label: 'Pengguna',
          ),
        ];
        break;
      case 'organizer':
        pages = const [
          HomeScreen(),
          MyEventsScreen(),
          ManagedEventsScreen(),
          ProfileScreen(),
        ];
        destinations = const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.confirmation_number_outlined),
            selectedIcon: Icon(Icons.confirmation_number_rounded),
            label: 'Acara Saya',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Kelolaan',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ];
        break;
      case 'user':
        pages = const [
          HomeScreen(),
          HistoryScreen(),
          MyEventsScreen(),
          ProfileScreen(),
        ];
        destinations = const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'Riwayat',
          ),
          NavigationDestination(
            icon: Icon(Icons.confirmation_number_outlined),
            selectedIcon: Icon(Icons.confirmation_number_rounded),
            label: 'Acara Saya',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ];
        break;
      default: // guest / Tamu
        pages = [
          const HomeScreen(),
          const HistoryScreen(),
          AuthScreen(
            onGuestTap: () => setState(() => _selectedIndex = 0),
          ),
        ];
        destinations = const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'Riwayat',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Masuk',
          ),
        ];
    }

    final safeIndex = _selectedIndex >= pages.length ? 0 : _selectedIndex;

    return Scaffold(
      body: IndexedStack(
        index: safeIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: safeIndex,
          onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
          destinations: destinations,
        ),
      ),
    );
  }
}
