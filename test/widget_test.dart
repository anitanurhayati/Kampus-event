import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kampus_event/main.dart';
import 'package:kampus_event/models/event_model.dart';
import 'package:kampus_event/models/registration_model.dart';
import 'package:kampus_event/providers/app_state.dart';
import 'package:kampus_event/services/backend_service.dart';
import 'package:kampus_event/services/local_backend_service.dart';

void main() {
  late LocalBackendService backend;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    backend = LocalBackendService();
    await backend.initialize();
  });

  group('Lampiran 3 - Skenario Uji Bisnis & Backend', () {
    test('Skenario 3: Register dengan email dan password langsung bisa login', () async {
      final user = await backend.register(
        nama: 'Fauzi Abdullah',
        email: 'fauzi@unjani.ac.id',
        password: 'password123',
      );
      expect(user.nama, 'Fauzi Abdullah');
      expect(user.isOrganizer, isFalse);

      await backend.logout();
      final loggedIn = await backend.login(
        email: 'fauzi@unjani.ac.id',
        password: 'password123',
      );
      expect(loggedIn.userId, user.userId);
    });

    test('Skenario 4: Checkout acara gratis langsung Berhasil, tiket muncul, kuota berkurang', () async {
      final user = await backend.login(email: 'budi@gmail.com', password: '123456');
      final events = await backend.fetchEvents();
      final freeEvent = events.firstWhere((e) => e.eventId == 'evt-seminar-ai');
      final initialTerdaftar = freeEvent.terdaftar;

      final reg = await backend.checkoutEvent(user: user, event: freeEvent);
      expect(reg.status, RegistrationStatus.berhasil);
      expect(reg.totalBayar, 0);
      expect(reg.kodeTiket.startsWith('KE-'), isTrue);

      final updatedEvents = await backend.fetchEvents();
      final updatedFree = updatedEvents.firstWhere((e) => e.eventId == 'evt-seminar-ai');
      expect(updatedFree.terdaftar, initialTerdaftar + 1);
    });

    test('Skenario 5: Checkout acara berbayar lalu bayar QRIS -> Berhasil & tiket muncul', () async {
      final user = await backend.login(email: 'budi@gmail.com', password: '123456');
      final events = await backend.fetchEvents();
      final paidEvent = events.firstWhere((e) => e.eventId == 'evt-lomba-poster');
      final initialTerdaftar = paidEvent.terdaftar;

      final pendingReg = await backend.checkoutEvent(user: user, event: paidEvent);
      expect(pendingReg.status, RegistrationStatus.menungguPembayaran);
      expect(pendingReg.kodeTiket, isEmpty);

      // Sebelum dibayar, kuota belum terpakai
      var freshEvents = await backend.fetchEvents();
      expect(
        freshEvents.firstWhere((e) => e.eventId == 'evt-lomba-poster').terdaftar,
        initialTerdaftar,
      );

      // Simulasi bayar QRIS
      final paidReg = await backend.confirmPayment(registrationId: pendingReg.registrationId);
      expect(paidReg.status, RegistrationStatus.berhasil);
      expect(paidReg.kodeTiket.startsWith('KE-'), isTrue);

      freshEvents = await backend.fetchEvents();
      expect(
        freshEvents.firstWhere((e) => e.eventId == 'evt-lomba-poster').terdaftar,
        initialTerdaftar + 1,
      );
    });

    test('Skenario 6: Pembayaran lewat 15 menit -> Dibatalkan dan kuota tidak terpakai', () async {
      final user = await backend.login(email: 'budi@gmail.com', password: '123456');
      final events = await backend.fetchEvents();
      final paidEvent = events.firstWhere((e) => e.eventId == 'evt-lomba-poster');
      final initialTerdaftar = paidEvent.terdaftar;

      final t0 = DateTime.now();
      final pendingReg = await backend.checkoutEvent(
        user: user,
        event: paidEvent,
        nowOverride: t0,
      );

      // 16 menit kemudian
      final tExpired = t0.add(const Duration(minutes: 16));
      await expectLater(
        () => backend.confirmPayment(
          registrationId: pendingReg.registrationId,
          nowOverride: tExpired,
        ),
        throwsA(isA<BackendException>()),
      );

      final regs = await backend.fetchRegistrations(userId: user.userId);
      final cancelled = regs.firstWhere((r) => r.registrationId == pendingReg.registrationId);
      expect(cancelled.status, RegistrationStatus.dibatalkan);

      final freshEvent = (await backend.fetchEvents())
          .firstWhere((e) => e.eventId == 'evt-lomba-poster');
      expect(freshEvent.terdaftar, initialTerdaftar);
    });

    test('Skenario 7: Daftar saat kuota habis ditolak dengan pesan kuota penuh', () async {
      final org = await backend.login(email: 'hmif@unjani.ac.id', password: '123456');
      final orgProfile = await backend.getOrganizerByUserId(org.userId);
      final fullEvent = await backend.createEvent(
        event: EventModel(
          eventId: '',
          organizerId: orgProfile!.organizerId,
          organizerName: orgProfile.namaOrganisasi,
          nama: 'Seminar Kuota Terbatas',
          kategori: 'Seminar',
          deskripsi: 'Uji kuota penuh',
          tanggalMulai: DateTime.now().add(const Duration(days: 10)),
          jamMulai: '09.00',
          tanggalSelesai: DateTime.now().add(const Duration(days: 10)),
          jamSelesai: '12.00',
          lokasi: 'Ruang 101',
          batasDaftar: DateTime.now().add(const Duration(days: 9)),
          kuota: 1,
          terdaftar: 1,
          harga: 0,
          status: EventStatus.menunggu,
        ),
      );
      await backend.verifyEvent(eventId: fullEvent.eventId, approved: true);
      final approvedFull = (await backend.fetchEvents())
          .firstWhere((e) => e.eventId == fullEvent.eventId);

      final budi = await backend.login(email: 'budi@gmail.com', password: '123456');
      await expectLater(
        () => backend.checkoutEvent(user: budi, event: approvedFull),
        throwsA(
          predicate<BackendException>(
            (e) => e.message.toLowerCase().contains('kuota'),
          ),
        ),
      );
    });

    test('Skenario 8 & 9: Admin menyetujui acara tampil di Beranda, acara lewat tanggal pindah ke Riwayat', () async {
      final appState = AppState(backend);
      await appState.initialize();

      // Awalnya Talkshow Wirausaha Muda berstatus Menunggu persetujuan
      expect(
        appState.upcomingEvents.any((e) => e.eventId == 'evt-talkshow-wirausaha'),
        isFalse,
      );

      // Admin menyetujui
      await appState.login(email: 'admin@kampusevent.id', password: 'admin123');
      await appState.verifyEvent(eventId: 'evt-talkshow-wirausaha', approved: true);
      expect(
        appState.upcomingEvents.any((e) => e.eventId == 'evt-talkshow-wirausaha'),
        isTrue,
      );

      // Acara lewat tanggal selesai pindah ke Riwayat
      expect(
        appState.pastEvents.any((e) => e.eventId == 'evt-hist-karier'),
        isTrue,
      );
      expect(
        appState.upcomingEvents.any((e) => e.eventId == 'evt-hist-karier'),
        isFalse,
      );
    });

    test('Pengguna nonaktif tidak bisa login', () async {
      await expectLater(
        () => backend.login(email: 'rafi@gmail.com', password: '123456'),
        throwsA(isA<BackendException>()),
      );
    });

    test('Konsistensi data Organizer: jumlah peserta dan total pemasukan Workshop Flutter akurat', () async {
      final events = await backend.fetchEvents();
      final workshop = events.firstWhere((e) => e.eventId == 'evt-workshop-flutter');
      final regs = await backend.fetchRegistrations(eventId: workshop.eventId);
      final successful = regs.where((r) => r.isPaidSuccess).toList();
      final totalIncome = successful.fold<int>(0, (sum, r) => sum + r.totalBayar);

      expect(workshop.terdaftar, 22);
      expect(successful.length, 22);
      expect(totalIncome, 550000);
    });
  });

  group('Widget Tests - Skenario UI Tamu & Alur Utama', () {
    testWidgets('Skenario 1 & 2: Tamu melihat Splash -> Beranda -> Detail -> tekan Daftar diarahkan ke Login', (tester) async {
      final appState = AppState(backend);
      await appState.initialize();

      await tester.pumpWidget(KampusEventApp(appState: appState));
      expect(find.text('KampusEvent'), findsOneWidget);
      expect(find.text('Mulai'), findsOneWidget);

      await tester.tap(find.text('Mulai'));
      await tester.pumpAndSettle();

      // Beranda tampil tanpa login
      expect(find.text('Semua Acara Kampus'), findsOneWidget);
      expect(find.text('Seminar Nasional AI 2026'), findsAtLeastNWidgets(1));
      expect(find.text('Masuk'), findsOneWidget);

      // Buka Detail Acara
      await tester.tap(find.text('Seminar Nasional AI 2026').first);
      await tester.pumpAndSettle();
      expect(find.text('Detail Acara'), findsOneWidget);
      expect(find.text('Daftar'), findsOneWidget);

      // Tamu menekan Daftar -> diarahkan ke halaman Login/Register
      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();
      expect(find.text('Masuk ke akun'), findsAtLeastNWidgets(1));
      expect(find.text('Lanjut sebagai tamu'), findsOneWidget);
    });

    testWidgets('Alur Proposal 3.1: Tamu menekan Buat Acara diarahkan ke Login', (tester) async {
      final appState = AppState(backend);
      await appState.initialize();

      await tester.pumpWidget(
        KampusEventApp(appState: appState, skipSplash: true),
      );
      await tester.pumpAndSettle();

      final createBtn = find.text('Buat Acara');
      await tester.scrollUntilVisible(
        createBtn,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(createBtn);
      await tester.pumpAndSettle();
      await tester.tap(createBtn);
      await tester.pumpAndSettle();

      expect(find.text('Masuk ke akun'), findsAtLeastNWidgets(1));
    });

    testWidgets('Skenario 10: Aktivasi Organizer mengubah menu bawah menjadi mode Organizer', (tester) async {
      final appState = AppState(backend);
      await appState.initialize();
      await appState.login(email: 'budi@gmail.com', password: '123456');

      await tester.pumpWidget(
        KampusEventApp(appState: appState, skipSplash: true),
      );
      await tester.pumpAndSettle();

      // Tab Profil pengguna
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Jadi Organizer'), findsOneWidget);

      await tester.tap(find.text('Jadi Organizer'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'UKM Robotika');
      await tester.enterText(find.byType(TextFormField).at(1), '081299998888');
      await tester.enterText(
        find.byType(TextFormField).at(2),
        'Unit Kegiatan Mahasiswa Robotika',
      );
      await tester.tap(find.text('Aktifkan Organizer'));
      await tester.pumpAndSettle();

      // Sekarang tab Kelolaan tampil di navigasi bawah Organizer
      expect(find.text('Kelolaan'), findsOneWidget);
    });
  });
}
