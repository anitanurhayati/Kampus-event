import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/utils/formatters.dart';
import '../models/event_model.dart';
import '../models/organizer_model.dart';
import '../models/registration_model.dart';
import '../models/user_model.dart';
import 'backend_service.dart';

/// Implementasi backend lokal (Demo Mode) dengan persistensi SharedPreferences.
/// Berjalan langsung tanpa koneksi Firebase agar semua alur dapat diuji dan didemokan.
class LocalBackendService implements BackendService {
  static const String _storageKey = 'kampus_event_local_db_v1';

  final SharedPreferences? _prefsOverride;
  SharedPreferences? _prefs;

  List<UserModel> _users = [];
  Map<String, String> _passwords = {};
  List<OrganizerModel> _organizers = [];
  List<EventModel> _events = [];
  List<RegistrationModel> _registrations = [];
  String? _currentUserId;

  LocalBackendService({SharedPreferences? prefs}) : _prefsOverride = prefs;

  @override
  bool get isFirebaseMode => false;

  @override
  Future<void> initialize() async {
    _prefs = _prefsOverride ?? await SharedPreferences.getInstance();
    final raw = _prefs?.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _users = (decoded['users'] as List<dynamic>? ?? [])
            .map((e) => UserModel.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList();
        _passwords = Map<String, String>.from(
          decoded['passwords'] as Map? ?? {},
        );
        _organizers = (decoded['organizers'] as List<dynamic>? ?? [])
            .map((e) => OrganizerModel.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList();
        _events = (decoded['events'] as List<dynamic>? ?? [])
            .map((e) => EventModel.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList();
        _registrations = (decoded['registrations'] as List<dynamic>? ?? [])
            .map(
              (e) => RegistrationModel.fromMap(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .toList();
        _currentUserId = decoded['current_user_id'] as String?;
        if (_users.isNotEmpty && _events.isNotEmpty) {
          await syncAutomaticStatuses();
          return;
        }
      } catch (_) {
        // Fallback ke seed data jika data lokal rusak
      }
    }
    _seedInitialData();
    await _persist();
  }

  void _seedInitialData() {
    final now = DateTime.now();

    _users = [
      UserModel(
        userId: 'user-budi',
        nama: 'Budi Santoso',
        email: 'budi@gmail.com',
        role: UserRole.user,
        isOrganizer: false,
        statusAktif: true,
        createdAt: now.subtract(const Duration(days: 30)),
      ),
      UserModel(
        userId: 'user-siti',
        nama: 'Siti Aminah',
        email: 'hmif@unjani.ac.id',
        role: UserRole.user,
        isOrganizer: true,
        statusAktif: true,
        createdAt: now.subtract(const Duration(days: 45)),
      ),
      UserModel(
        userId: 'user-rafi',
        nama: 'Rafi Pratama',
        email: 'rafi@gmail.com',
        role: UserRole.user,
        isOrganizer: false,
        statusAktif: false,
        createdAt: now.subtract(const Duration(days: 20)),
      ),
      UserModel(
        userId: 'user-dewi',
        nama: 'Dewi Lestari',
        email: 'dewi@gmail.com',
        role: UserRole.user,
        isOrganizer: true,
        statusAktif: true,
        createdAt: now.subtract(const Duration(days: 25)),
      ),
      UserModel(
        userId: 'user-admin',
        nama: 'Admin Kampus',
        email: 'admin@kampusevent.id',
        role: UserRole.admin,
        isOrganizer: false,
        statusAktif: true,
        createdAt: now.subtract(const Duration(days: 60)),
      ),
    ];

    _passwords = {
      'user-budi': '123456',
      'user-siti': '123456',
      'user-rafi': '123456',
      'user-dewi': '123456',
      'user-admin': 'admin123',
    };

    _organizers = [
      const OrganizerModel(
        organizerId: 'org-hmif',
        userId: 'user-siti',
        namaOrganisasi: 'HMIF Kampus',
        kontak: '0812-3456-7890',
        deskripsi: 'Himpunan Mahasiswa Informatika Universitas Jenderal Achmad Yani.',
      ),
      const OrganizerModel(
        organizerId: 'org-hmdkv',
        userId: 'user-dewi',
        namaOrganisasi: 'HMDKV Kampus',
        kontak: '0813-9876-5432',
        deskripsi: 'Himpunan Mahasiswa Desain Komunikasi Visual & Kreatif.',
      ),
    ];

    _events = [
      EventModel(
        eventId: 'evt-seminar-ai',
        organizerId: 'org-hmif',
        organizerName: 'HMIF Kampus',
        nama: 'Seminar Nasional AI 2026',
        kategori: 'Seminar',
        posterGradientIndex: 0,
        deskripsi:
            'Membahas tren kecerdasan buatan terbaru dan penerapan AI di dunia industri dan riset kampus bersama praktisi teknologi.',
        tanggalMulai: now.add(const Duration(days: 3)),
        jamMulai: '09.00',
        tanggalSelesai: now.add(const Duration(days: 3)),
        jamSelesai: '12.00',
        lokasi: 'Aula Utama Kampus',
        batasDaftar: now.add(const Duration(days: 2)),
        kuota: 60,
        terdaftar: 18,
        harga: 0,
        status: EventStatus.disetujui,
      ),
      EventModel(
        eventId: 'evt-workshop-flutter',
        organizerId: 'org-hmif',
        organizerName: 'HMIF Kampus',
        nama: 'Workshop Flutter Pemula',
        kategori: 'Workshop',
        posterGradientIndex: 1,
        deskripsi:
            'Belajar membuat aplikasi mobile pertama dengan Flutter. Bawa laptop dan install Android Studio.',
        tanggalMulai: now.add(const Duration(days: 5)),
        jamMulai: '13.00',
        tanggalSelesai: now.add(const Duration(days: 5)),
        jamSelesai: '16.00',
        lokasi: 'Lab Komputer 2, Gedung B',
        batasDaftar: now.add(const Duration(days: 4)),
        kuota: 40,
        terdaftar: 22,
        harga: 25000,
        status: EventStatus.disetujui,
      ),
      EventModel(
        eventId: 'evt-lomba-poster',
        organizerId: 'org-hmdkv',
        organizerName: 'HMDKV Kampus',
        nama: 'Lomba Desain Poster',
        kategori: 'Lomba',
        posterGradientIndex: 2,
        deskripsi:
            'Kompetisi desain poster kreatif bertema Inovasi Digital Mahasiswa Indonesia. Terbuka untuk seluruh prodi.',
        tanggalMulai: now.add(const Duration(days: 11)),
        jamMulai: '08.00',
        tanggalSelesai: now.add(const Duration(days: 11)),
        jamSelesai: '15.00',
        lokasi: 'Gedung Creative Center',
        batasDaftar: now.add(const Duration(days: 9)),
        kuota: 50,
        terdaftar: 20,
        harga: 15000,
        status: EventStatus.disetujui,
      ),
      EventModel(
        eventId: 'evt-baksos-kampus',
        organizerId: 'org-hmif',
        organizerName: 'HMIF Kampus',
        nama: 'Bakti Sosial Kampus',
        kategori: 'Baksos',
        posterGradientIndex: 3,
        deskripsi:
            'Kegiatan pengabdian masyarakat dan donor darah mahasiswa bersama PMI Kota Cimahi.',
        tanggalMulai: now.add(const Duration(days: 18)),
        jamMulai: '07.00',
        tanggalSelesai: now.add(const Duration(days: 18)),
        jamSelesai: '12.00',
        lokasi: 'Lapangan Utama Kampus',
        batasDaftar: now.add(const Duration(days: 16)),
        kuota: 80,
        terdaftar: 20,
        harga: 0,
        status: EventStatus.disetujui,
      ),
      EventModel(
        eventId: 'evt-talkshow-wirausaha',
        organizerId: 'org-hmdkv',
        organizerName: 'HMDKV Kampus',
        nama: 'Talkshow Wirausaha Muda',
        kategori: 'Talkshow',
        posterGradientIndex: 0,
        deskripsi:
            'Berbagi pengalaman membangun startup digital sejak bangku kuliah.',
        tanggalMulai: now.add(const Duration(days: 24)),
        jamMulai: '10.00',
        tanggalSelesai: now.add(const Duration(days: 24)),
        jamSelesai: '13.00',
        lokasi: 'Auditorium Fakultas Sains & Informatika',
        batasDaftar: now.add(const Duration(days: 22)),
        kuota: 100,
        terdaftar: 0,
        harga: 0,
        status: EventStatus.menunggu,
      ),
      EventModel(
        eventId: 'evt-bootcamp-cloud',
        organizerId: 'org-hmif',
        organizerName: 'HMIF Kampus',
        nama: 'Bootcamp Firebase & Cloud',
        kategori: 'Workshop',
        posterGradientIndex: 2,
        deskripsi:
            'Pelatihan intensif integrasi Cloud Firestore, Auth, dan Storage pada aplikasi mobile.',
        tanggalMulai: now.add(const Duration(days: 28)),
        jamMulai: '09.00',
        tanggalSelesai: now.add(const Duration(days: 28)),
        jamSelesai: '16.00',
        lokasi: 'Lab Rekayasa Perangkat Lunak',
        batasDaftar: now.add(const Duration(days: 25)),
        kuota: 35,
        terdaftar: 0,
        harga: 20000,
        status: EventStatus.menunggu,
      ),
      // Acara sudah selesai (Riwayat)
      EventModel(
        eventId: 'evt-hist-cyber',
        organizerId: 'org-hmif',
        organizerName: 'HMIF Kampus',
        nama: 'Webinar Keamanan Siber Kampus',
        kategori: 'Seminar',
        posterGradientIndex: 0,
        deskripsi: 'Edukasi dasar keamanan data dan privasi digital bagi mahasiswa.',
        tanggalMulai: now.subtract(const Duration(days: 6)),
        jamMulai: '10.00',
        tanggalSelesai: now.subtract(const Duration(days: 6)),
        jamSelesai: '12.00',
        lokasi: 'Zoom & Ruang Rapat FSI',
        batasDaftar: now.subtract(const Duration(days: 7)),
        kuota: 100,
        terdaftar: 92,
        harga: 0,
        status: EventStatus.selesai,
      ),
      EventModel(
        eventId: 'evt-hist-karier',
        organizerId: 'org-hmif',
        organizerName: 'HMIF Kampus',
        nama: 'Seminar Karier IT',
        kategori: 'Seminar',
        posterGradientIndex: 0,
        deskripsi: 'Persiapan karier dan portofolio untuk mahasiswa Sistem Informasi & Informatika.',
        tanggalMulai: now.subtract(const Duration(days: 65)),
        jamMulai: '09.00',
        tanggalSelesai: now.subtract(const Duration(days: 65)),
        jamSelesai: '12.00',
        lokasi: 'Aula Utama',
        batasDaftar: now.subtract(const Duration(days: 67)),
        kuota: 80,
        terdaftar: 80,
        harga: 0,
        status: EventStatus.selesai,
      ),
      EventModel(
        eventId: 'evt-hist-coding',
        organizerId: 'org-hmif',
        organizerName: 'HMIF Kampus',
        nama: 'Lomba Coding Antar Kelas',
        kategori: 'Lomba',
        posterGradientIndex: 1,
        deskripsi: 'Kompetisi pemrograman kompetitif tingkat prodi.',
        tanggalMulai: now.subtract(const Duration(days: 83)),
        jamMulai: '08.00',
        tanggalSelesai: now.subtract(const Duration(days: 83)),
        jamSelesai: '15.00',
        lokasi: 'Lab Komputer 1',
        batasDaftar: now.subtract(const Duration(days: 85)),
        kuota: 45,
        terdaftar: 45,
        harga: 10000,
        status: EventStatus.selesai,
      ),
      EventModel(
        eventId: 'evt-hist-uiux',
        organizerId: 'org-hmdkv',
        organizerName: 'HMDKV Kampus',
        nama: 'Pelatihan UI/UX Dasar',
        kategori: 'Workshop',
        posterGradientIndex: 2,
        deskripsi: 'Pengenalan wireframing dan prototyping menggunakan Figma.',
        tanggalMulai: now.subtract(const Duration(days: 105)),
        jamMulai: '13.00',
        tanggalSelesai: now.subtract(const Duration(days: 105)),
        jamSelesai: '16.00',
        lokasi: 'Lab Multimedia',
        batasDaftar: now.subtract(const Duration(days: 107)),
        kuota: 40,
        terdaftar: 40,
        harga: 20000,
        status: EventStatus.selesai,
      ),
      EventModel(
        eventId: 'evt-hist-ormaba',
        organizerId: 'org-hmif',
        organizerName: 'HMIF Kampus',
        nama: 'Orientasi Mahasiswa Baru',
        kategori: 'Orientasi',
        posterGradientIndex: 3,
        deskripsi: 'Pengenalan kehidupan kampus dan organisasi kemahasiswaan.',
        tanggalMulai: now.subtract(const Duration(days: 119)),
        jamMulai: '07.00',
        tanggalSelesai: now.subtract(const Duration(days: 119)),
        jamSelesai: '16.00',
        lokasi: 'Lapangan & Gedung C',
        batasDaftar: now.subtract(const Duration(days: 121)),
        kuota: 250,
        terdaftar: 250,
        harga: 0,
        status: EventStatus.selesai,
      ),
    ];

    _registrations = [
      RegistrationModel(
        registrationId: 'reg-1',
        userId: 'user-budi',
        eventId: 'evt-workshop-flutter',
        userName: 'Budi Santoso',
        userEmail: 'budi@gmail.com',
        status: RegistrationStatus.berhasil,
        totalBayar: 25000,
        kodeTiket: 'KE-2212-0045',
        waktuDaftar: now.subtract(const Duration(days: 1)),
      ),
      RegistrationModel(
        registrationId: 'reg-2',
        userId: 'user-siti',
        eventId: 'evt-workshop-flutter',
        userName: 'Siti Aminah',
        userEmail: 'hmif@unjani.ac.id',
        status: RegistrationStatus.berhasil,
        totalBayar: 25000,
        kodeTiket: 'KE-2212-0046',
        waktuDaftar: now.subtract(const Duration(days: 1)),
      ),
      RegistrationModel(
        registrationId: 'reg-3',
        userId: 'user-dewi',
        eventId: 'evt-workshop-flutter',
        userName: 'Dewi Lestari',
        userEmail: 'dewi@gmail.com',
        status: RegistrationStatus.berhasil,
        totalBayar: 25000,
        kodeTiket: 'KE-2212-0047',
        waktuDaftar: now.subtract(const Duration(hours: 12)),
      ),
      RegistrationModel(
        registrationId: 'reg-4',
        userId: 'user-budi',
        eventId: 'evt-hist-cyber',
        userName: 'Budi Santoso',
        userEmail: 'budi@gmail.com',
        status: RegistrationStatus.berhasil,
        totalBayar: 0,
        kodeTiket: 'KE-1112-0019',
        waktuDaftar: now.subtract(const Duration(days: 8)),
      ),
      // Lengkapi peserta terdaftar untuk Workshop Flutter agar jumlah 22/40 & pemasukan Rp550.000 akurat
      for (int i = 4; i <= 22; i++)
        RegistrationModel(
          registrationId: 'reg-wf-$i',
          userId: 'seed-user-$i',
          eventId: 'evt-workshop-flutter',
          userName: 'Mahasiswa Peserta $i',
          userEmail: 'mahasiswa$i@unjani.ac.id',
          status: RegistrationStatus.berhasil,
          totalBayar: 25000,
          kodeTiket: 'KE-2212-${(44 + i).toString().padLeft(4, '0')}',
          waktuDaftar: now.subtract(Duration(hours: i)),
        ),
    ];
    _currentUserId = null;
  }

  Future<void> _persist() async {
    if (_prefs == null) return;
    final payload = jsonEncode({
      'users': _users.map((e) => e.toMap()).toList(),
      'passwords': _passwords,
      'organizers': _organizers.map((e) => e.toMap()).toList(),
      'events': _events.map((e) => e.toMap()).toList(),
      'registrations': _registrations.map((e) => e.toMap()).toList(),
      'current_user_id': _currentUserId,
    });
    await _prefs!.setString(_storageKey, payload);
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    if (_currentUserId == null) return null;
    try {
      final user = _users.firstWhere((u) => u.userId == _currentUserId);
      if (!user.statusAktif) {
        _currentUserId = null;
        await _persist();
        return null;
      }
      return user;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final normalized = email.trim().toLowerCase();
    final idx = _users.indexWhere((u) => u.email.toLowerCase() == normalized);
    if (idx == -1) {
      throw const BackendException('Email atau password salah.');
    }
    final user = _users[idx];
    if (_passwords[user.userId] != password) {
      throw const BackendException('Email atau password salah.');
    }
    if (!user.statusAktif) {
      throw const BackendException(
        'Akun Anda sedang dinonaktifkan oleh Admin.',
      );
    }
    _currentUserId = user.userId;
    await _persist();
    return user;
  }

  @override
  Future<UserModel> register({
    required String nama,
    required String email,
    required String password,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (nama.trim().isEmpty || normalized.isEmpty || password.length < 6) {
      throw const BackendException(
        'Nama wajib diisi dan password minimal 6 karakter.',
      );
    }
    final exists = _users.any((u) => u.email.toLowerCase() == normalized);
    if (exists) {
      throw const BackendException('Email sudah terdaftar. Silakan login.');
    }
    final newUser = UserModel(
      userId: 'user-${DateTime.now().microsecondsSinceEpoch}',
      nama: nama.trim(),
      email: normalized,
      role: UserRole.user,
      isOrganizer: false,
      statusAktif: true,
      createdAt: DateTime.now(),
    );
    _users.add(newUser);
    _passwords[newUser.userId] = password;
    _currentUserId = newUser.userId;
    await _persist();
    return newUser;
  }

  @override
  Future<void> logout() async {
    _currentUserId = null;
    await _persist();
  }

  @override
  Future<UserModel> updateProfile({
    required String userId,
    required String nama,
  }) async {
    final idx = _users.indexWhere((u) => u.userId == userId);
    if (idx == -1) {
      throw const BackendException('Pengguna tidak ditemukan.');
    }
    final updated = _users[idx].copyWith(nama: nama.trim());
    _users[idx] = updated;
    await _persist();
    return updated;
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (_currentUserId == null) {
      throw const BackendException('Kamu belum login.');
    }
    if (_passwords[_currentUserId] != currentPassword) {
      throw const BackendException('Password lama tidak sesuai.');
    }
    if (newPassword.length < 6) {
      throw const BackendException('Password baru minimal 6 karakter.');
    }
    _passwords[_currentUserId!] = newPassword;
    await _persist();
  }

  @override
  Future<OrganizerModel?> getOrganizerByUserId(String userId) async {
    try {
      return _organizers.firstWhere((o) => o.userId == userId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<OrganizerModel> activateOrganizer({
    required String userId,
    required String namaOrganisasi,
    required String kontak,
    required String deskripsi,
  }) async {
    final userIdx = _users.indexWhere((u) => u.userId == userId);
    if (userIdx == -1) {
      throw const BackendException('Pengguna tidak ditemukan.');
    }

    final existingIdx = _organizers.indexWhere((o) => o.userId == userId);
    final OrganizerModel organizer;
    if (existingIdx != -1) {
      organizer = _organizers[existingIdx].copyWith(
        namaOrganisasi: namaOrganisasi.trim(),
        kontak: kontak.trim(),
        deskripsi: deskripsi.trim(),
      );
      _organizers[existingIdx] = organizer;
    } else {
      organizer = OrganizerModel(
        organizerId: 'org-${DateTime.now().microsecondsSinceEpoch}',
        userId: userId,
        namaOrganisasi: namaOrganisasi.trim(),
        kontak: kontak.trim(),
        deskripsi: deskripsi.trim(),
      );
      _organizers.add(organizer);
    }

    _users[userIdx] = _users[userIdx].copyWith(isOrganizer: true);
    await _persist();
    return organizer;
  }

  @override
  Future<List<EventModel>> fetchEvents() async {
    await syncAutomaticStatuses();
    return List<EventModel>.from(_events);
  }

  @override
  Future<EventModel> createEvent({
    required EventModel event,
    List<int>? posterBytes,
    String? posterFileName,
  }) async {
    final created = event.copyWith(
      eventId: event.eventId.isEmpty
          ? 'evt-${DateTime.now().microsecondsSinceEpoch}'
          : event.eventId,
      status: EventStatus.menunggu,
      posterUrl: posterBytes != null
          ? 'data:image/png;base64,${base64Encode(posterBytes)}'
          : event.posterUrl,
    );
    _events.insert(0, created);
    await _persist();
    return created;
  }

  @override
  Future<EventModel> updateEvent({
    required EventModel event,
    List<int>? posterBytes,
    String? posterFileName,
  }) async {
    final idx = _events.indexWhere((e) => e.eventId == event.eventId);
    if (idx == -1) {
      throw const BackendException('Acara tidak ditemukan.');
    }
    final nextStatus =
        event.status == EventStatus.ditolak ? EventStatus.menunggu : event.status;
    final updated = event.copyWith(
      status: nextStatus,
      posterUrl: posterBytes != null
          ? 'data:image/png;base64,${base64Encode(posterBytes)}'
          : event.posterUrl,
    );
    _events[idx] = updated;
    await _persist();
    return updated;
  }

  @override
  Future<void> deleteEvent(String eventId) async {
    _events.removeWhere((e) => e.eventId == eventId);
    _registrations.removeWhere((r) => r.eventId == eventId);
    await _persist();
  }

  @override
  Future<void> verifyEvent({
    required String eventId,
    required bool approved,
  }) async {
    final idx = _events.indexWhere((e) => e.eventId == eventId);
    if (idx == -1) {
      throw const BackendException('Acara tidak ditemukan.');
    }
    _events[idx] = _events[idx].copyWith(
      status: approved ? EventStatus.disetujui : EventStatus.ditolak,
    );
    await _persist();
  }

  @override
  Future<List<RegistrationModel>> fetchRegistrations({
    String? userId,
    String? eventId,
  }) async {
    await syncAutomaticStatuses();
    return _registrations.where((r) {
      if (userId != null && r.userId != userId) return false;
      if (eventId != null && r.eventId != eventId) return false;
      return true;
    }).toList()
      ..sort((a, b) => b.waktuDaftar.compareTo(a.waktuDaftar));
  }

  @override
  Future<RegistrationModel> checkoutEvent({
    required UserModel user,
    required EventModel event,
    DateTime? nowOverride,
  }) async {
    final now = nowOverride ?? DateTime.now();
    await syncAutomaticStatuses(nowOverride: now);

    final evtIdx = _events.indexWhere((e) => e.eventId == event.eventId);
    if (evtIdx == -1) {
      throw const BackendException('Acara tidak ditemukan.');
    }
    final freshEvent = _events[evtIdx];

    if (freshEvent.status != EventStatus.disetujui) {
      throw const BackendException('Acara belum tersedia untuk pendaftaran.');
    }
    if (freshEvent.isPast(now)) {
      throw const BackendException('Acara sudah selesai.');
    }
    if (freshEvent.isDeadlinePassed(now)) {
      throw const BackendException('Batas waktu pendaftaran telah berakhir.');
    }
    if (freshEvent.isQuotaFull()) {
      throw const BackendException('Maaf, kuota acara sudah penuh.');
    }

    final existingActive = _registrations.where(
      (r) =>
          r.userId == user.userId &&
          r.eventId == freshEvent.eventId &&
          !r.isCancelled,
    );
    if (existingActive.isNotEmpty) {
      final first = existingActive.first;
      if (first.isPending) {
        return first;
      }
      throw const BackendException('Kamu sudah terdaftar di acara ini.');
    }

    final regId = 'reg-${now.microsecondsSinceEpoch}-${Random().nextInt(999)}';
    if (freshEvent.isFree) {
      final ticket = AppFormatters.generateTicketCode(freshEvent.tanggalMulai);
      final reg = RegistrationModel(
        registrationId: regId,
        userId: user.userId,
        eventId: freshEvent.eventId,
        userName: user.nama,
        userEmail: user.email,
        status: RegistrationStatus.berhasil,
        totalBayar: 0,
        kodeTiket: ticket,
        waktuDaftar: now,
      );
      _registrations.insert(0, reg);
      _events[evtIdx] = freshEvent.copyWith(terdaftar: freshEvent.terdaftar + 1);
      await _persist();
      return reg;
    } else {
      final reg = RegistrationModel(
        registrationId: regId,
        userId: user.userId,
        eventId: freshEvent.eventId,
        userName: user.nama,
        userEmail: user.email,
        status: RegistrationStatus.menungguPembayaran,
        totalBayar: freshEvent.harga,
        kodeTiket: '',
        waktuDaftar: now,
        batasBayar: now.add(RegistrationModel.paymentTimeout),
      );
      _registrations.insert(0, reg);
      await _persist();
      return reg;
    }
  }

  @override
  Future<RegistrationModel> confirmPayment({
    required String registrationId,
    DateTime? nowOverride,
  }) async {
    final now = nowOverride ?? DateTime.now();
    final regIdx = _registrations.indexWhere(
      (r) => r.registrationId == registrationId,
    );
    if (regIdx == -1) {
      throw const BackendException('Data pendaftaran tidak ditemukan.');
    }
    final reg = _registrations[regIdx];
    if (reg.isPaidSuccess) return reg;
    if (reg.isCancelled) {
      throw const BackendException('Pendaftaran ini sudah dibatalkan.');
    }
    if (reg.isPaymentExpired(now)) {
      _registrations[regIdx] =
          reg.copyWith(status: RegistrationStatus.dibatalkan);
      await _persist();
      throw const BackendException(
        'Batas waktu pembayaran 15 menit telah habis. Pendaftaran dibatalkan dan kuota tidak terpakai.',
      );
    }

    final evtIdx = _events.indexWhere((e) => e.eventId == reg.eventId);
    if (evtIdx == -1) {
      throw const BackendException('Acara tidak ditemukan.');
    }
    final event = _events[evtIdx];
    if (event.isQuotaFull()) {
      _registrations[regIdx] =
          reg.copyWith(status: RegistrationStatus.dibatalkan);
      await _persist();
      throw const BackendException(
        'Maaf, kuota acara sudah penuh sebelum pembayaran diselesaikan.',
      );
    }

    final ticket = AppFormatters.generateTicketCode(event.tanggalMulai);
    final updatedReg = reg.copyWith(
      status: RegistrationStatus.berhasil,
      kodeTiket: ticket,
    );
    _registrations[regIdx] = updatedReg;
    _events[evtIdx] = event.copyWith(terdaftar: event.terdaftar + 1);
    await _persist();
    return updatedReg;
  }

  @override
  Future<void> cancelRegistration(String registrationId) async {
    final idx = _registrations.indexWhere(
      (r) => r.registrationId == registrationId,
    );
    if (idx != -1 && _registrations[idx].isPending) {
      _registrations[idx] = _registrations[idx].copyWith(
        status: RegistrationStatus.dibatalkan,
      );
      await _persist();
    }
  }

  @override
  Future<void> syncAutomaticStatuses({DateTime? nowOverride}) async {
    final now = nowOverride ?? DateTime.now();
    bool changed = false;

    for (int i = 0; i < _registrations.length; i++) {
      if (_registrations[i].isPaymentExpired(now)) {
        _registrations[i] = _registrations[i].copyWith(
          status: RegistrationStatus.dibatalkan,
        );
        changed = true;
      }
    }

    for (int i = 0; i < _events.length; i++) {
      if (_events[i].status == EventStatus.disetujui &&
          now.isAfter(_events[i].endDateTime)) {
        _events[i] = _events[i].copyWith(status: EventStatus.selesai);
        changed = true;
      }
    }

    if (changed) {
      await _persist();
    }
  }

  @override
  Future<List<UserModel>> fetchAllUsers() async {
    return List<UserModel>.from(_users);
  }

  @override
  Future<UserModel> toggleUserActive({
    required String userId,
    required bool statusAktif,
  }) async {
    final idx = _users.indexWhere((u) => u.userId == userId);
    if (idx == -1) {
      throw const BackendException('Pengguna tidak ditemukan.');
    }
    final updated = _users[idx].copyWith(statusAktif: statusAktif);
    _users[idx] = updated;
    await _persist();
    return updated;
  }
}
