import 'package:flutter/foundation.dart';

import '../models/event_model.dart';
import '../models/organizer_model.dart';
import '../models/registration_model.dart';
import '../models/user_model.dart';
import '../services/backend_service.dart';

/// State utama aplikasi KampusEvent menggunakan ChangeNotifier (Provider).
class AppState extends ChangeNotifier {
  final BackendService _backend;

  AppState(this._backend);

  bool _isInitialized = false;
  bool _isLoading = false;
  UserModel? _currentUser;
  OrganizerModel? _currentOrganizer;
  List<EventModel> _events = [];
  List<RegistrationModel> _userRegistrations = [];
  List<UserModel> _allUsers = [];

  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;
  bool get isFirebaseMode => _backend.isFirebaseMode;
  UserModel? get currentUser => _currentUser;
  OrganizerModel? get currentOrganizer => _currentOrganizer;
  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  bool get isOrganizer => _currentUser?.isOrganizer ?? false;

  List<EventModel> get allEvents => _events;
  List<RegistrationModel> get userRegistrations => _userRegistrations;
  List<UserModel> get allUsers => _allUsers;

  List<EventModel> get upcomingEvents {
    final now = DateTime.now();
    return _events
        .where((e) => e.status == EventStatus.disetujui && !e.isPast(now))
        .toList()
      ..sort((a, b) => a.tanggalMulai.compareTo(b.tanggalMulai));
  }

  List<EventModel> get pastEvents {
    final now = DateTime.now();
    return _events.where((e) => e.isPast(now)).toList()
      ..sort((a, b) => b.tanggalMulai.compareTo(a.tanggalMulai));
  }

  List<EventModel> get pendingVerificationEvents =>
      _events.where((e) => e.status == EventStatus.menunggu).toList();

  List<EventModel> get managedEvents {
    if (_currentOrganizer == null) return [];
    return _events
        .where((e) => e.organizerId == _currentOrganizer!.organizerId)
        .toList()
      ..sort((a, b) => b.tanggalMulai.compareTo(a.tanggalMulai));
  }

  EventModel? findEventById(String eventId) {
    try {
      return _events.firstWhere((e) => e.eventId == eventId);
    } catch (_) {
      return null;
    }
  }

  RegistrationModel? activeRegistrationForEvent(String eventId) {
    if (_currentUser == null) return null;
    try {
      return _userRegistrations.firstWhere(
        (r) =>
            r.eventId == eventId &&
            r.userId == _currentUser!.userId &&
            !r.isCancelled,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();
    try {
      await _backend.initialize();
      await refreshAll();
      _isInitialized = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshAll() async {
    await _backend.syncAutomaticStatuses();
    _currentUser = await _backend.getCurrentUser();
    _events = await _backend.fetchEvents();

    if (_currentUser != null) {
      if (_currentUser!.isOrganizer) {
        _currentOrganizer =
            await _backend.getOrganizerByUserId(_currentUser!.userId);
      } else {
        _currentOrganizer = null;
      }

      if (_currentUser!.isAdmin) {
        _allUsers = await _backend.fetchAllUsers();
        _userRegistrations = [];
      } else {
        _allUsers = [];
        _userRegistrations = await _backend.fetchRegistrations(
          userId: _currentUser!.userId,
        );
      }
    } else {
      _currentOrganizer = null;
      _userRegistrations = [];
      _allUsers = [];
    }
    notifyListeners();
  }

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final user = await _backend.login(email: email, password: password);
    _currentUser = user;
    await refreshAll();
    return user;
  }

  Future<UserModel> register({
    required String nama,
    required String email,
    required String password,
  }) async {
    final user = await _backend.register(
      nama: nama,
      email: email,
      password: password,
    );
    _currentUser = user;
    await refreshAll();
    return user;
  }

  Future<void> logout() async {
    await _backend.logout();
    _currentUser = null;
    _currentOrganizer = null;
    _userRegistrations = [];
    _allUsers = [];
    notifyListeners();
  }

  Future<void> updateProfile(String nama) async {
    if (_currentUser == null) return;
    _currentUser = await _backend.updateProfile(
      userId: _currentUser!.userId,
      nama: nama,
    );
    notifyListeners();
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _backend.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }

  Future<OrganizerModel> activateOrganizer({
    required String namaOrganisasi,
    required String kontak,
    required String deskripsi,
  }) async {
    if (_currentUser == null) {
      throw const BackendException('Silakan login terlebih dahulu.');
    }
    final org = await _backend.activateOrganizer(
      userId: _currentUser!.userId,
      namaOrganisasi: namaOrganisasi,
      kontak: kontak,
      deskripsi: deskripsi,
    );
    await refreshAll();
    return org;
  }

  Future<EventModel> createEvent({
    required EventModel event,
    List<int>? posterBytes,
    String? posterFileName,
  }) async {
    final created = await _backend.createEvent(
      event: event,
      posterBytes: posterBytes,
      posterFileName: posterFileName,
    );
    await refreshAll();
    return created;
  }

  Future<EventModel> updateEvent({
    required EventModel event,
    List<int>? posterBytes,
    String? posterFileName,
  }) async {
    final updated = await _backend.updateEvent(
      event: event,
      posterBytes: posterBytes,
      posterFileName: posterFileName,
    );
    await refreshAll();
    return updated;
  }

  Future<void> deleteEvent(String eventId) async {
    await _backend.deleteEvent(eventId);
    await refreshAll();
  }

  Future<void> verifyEvent({
    required String eventId,
    required bool approved,
  }) async {
    await _backend.verifyEvent(eventId: eventId, approved: approved);
    await refreshAll();
  }

  Future<RegistrationModel> checkoutEvent(EventModel event) async {
    if (_currentUser == null) {
      throw const BackendException('Silakan login terlebih dahulu.');
    }
    final reg = await _backend.checkoutEvent(
      user: _currentUser!,
      event: event,
    );
    await refreshAll();
    return reg;
  }

  Future<RegistrationModel> confirmPayment(String registrationId) async {
    final reg = await _backend.confirmPayment(registrationId: registrationId);
    await refreshAll();
    return reg;
  }

  Future<void> cancelRegistration(String registrationId) async {
    await _backend.cancelRegistration(registrationId);
    await refreshAll();
  }

  Future<List<RegistrationModel>> fetchParticipantsForEvent(String eventId) {
    return _backend.fetchRegistrations(eventId: eventId);
  }

  Future<void> toggleUserActive({
    required String userId,
    required bool statusAktif,
  }) async {
    await _backend.toggleUserActive(userId: userId, statusAktif: statusAktif);
    await refreshAll();
  }
}
