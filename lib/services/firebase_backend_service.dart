import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../core/utils/formatters.dart';
import '../models/event_model.dart';
import '../models/organizer_model.dart';
import '../models/registration_model.dart';
import '../models/user_model.dart';
import 'backend_service.dart';

/// Implementasi backend produksi menggunakan Firebase:
/// - Firebase Authentication (email & password)
/// - Cloud Firestore (koleksi users, organizers, events, registrations)
/// - Firebase Storage (poster acara)
class FirebaseBackendService implements BackendService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  FirebaseBackendService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance;

  CollectionReference<Map<String, dynamic>> get _usersCol =>
      _firestore.collection('users');
  CollectionReference<Map<String, dynamic>> get _organizersCol =>
      _firestore.collection('organizers');
  CollectionReference<Map<String, dynamic>> get _eventsCol =>
      _firestore.collection('events');
  CollectionReference<Map<String, dynamic>> get _registrationsCol =>
      _firestore.collection('registrations');

  @override
  bool get isFirebaseMode => true;

  @override
  Future<void> initialize() async {
    await syncAutomaticStatuses();
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    final fbUser = _auth.currentUser;
    if (fbUser == null) return null;
    final doc = await _usersCol.doc(fbUser.uid).get();
    if (!doc.exists || doc.data() == null) return null;
    final user = UserModel.fromMap(doc.data()!, id: doc.id);
    if (!user.statusAktif) {
      await _auth.signOut();
      return null;
    }
    return user;
  }

  @override
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = cred.user!.uid;
      final doc = await _usersCol.doc(uid).get();
      if (!doc.exists || doc.data() == null) {
        throw const BackendException('Data profil akun tidak ditemukan.');
      }
      final user = UserModel.fromMap(doc.data()!, id: doc.id);
      if (!user.statusAktif) {
        await _auth.signOut();
        throw const BackendException(
          'Akun Anda sedang dinonaktifkan oleh Admin.',
        );
      }
      return user;
    } on FirebaseAuthException catch (e) {
      throw BackendException(e.message ?? 'Gagal login.');
    }
  }

  @override
  Future<UserModel> register({
    required String nama,
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = cred.user!.uid;
      final newUser = UserModel(
        userId: uid,
        nama: nama.trim(),
        email: email.trim().toLowerCase(),
        role: UserRole.user,
        isOrganizer: false,
        statusAktif: true,
        createdAt: DateTime.now(),
      );
      await _usersCol.doc(uid).set(newUser.toMap());
      return newUser;
    } on FirebaseAuthException catch (e) {
      throw BackendException(e.message ?? 'Gagal mendaftar.');
    }
  }

  @override
  Future<void> logout() async {
    await _auth.signOut();
  }

  @override
  Future<UserModel> updateProfile({
    required String userId,
    required String nama,
  }) async {
    await _usersCol.doc(userId).update({'nama': nama.trim()});
    final doc = await _usersCol.doc(userId).get();
    return UserModel.fromMap(doc.data()!, id: doc.id);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw const BackendException('Pengguna belum login.');
    }
    try {
      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      throw BackendException(e.message ?? 'Gagal mengganti password.');
    }
  }

  @override
  Future<OrganizerModel?> getOrganizerByUserId(String userId) async {
    final snap =
        await _organizersCol.where('user_id', isEqualTo: userId).limit(1).get();
    if (snap.docs.isEmpty) return null;
    final doc = snap.docs.first;
    return OrganizerModel.fromMap(doc.data(), id: doc.id);
  }

  @override
  Future<OrganizerModel> activateOrganizer({
    required String userId,
    required String namaOrganisasi,
    required String kontak,
    required String deskripsi,
  }) async {
    final existing = await getOrganizerByUserId(userId);
    final docRef = existing != null
        ? _organizersCol.doc(existing.organizerId)
        : _organizersCol.doc();

    final organizer = OrganizerModel(
      organizerId: docRef.id,
      userId: userId,
      namaOrganisasi: namaOrganisasi.trim(),
      kontak: kontak.trim(),
      deskripsi: deskripsi.trim(),
    );

    final batch = _firestore.batch();
    batch.set(docRef, organizer.toMap());
    batch.update(_usersCol.doc(userId), {'is_organizer': true});
    await batch.commit();
    return organizer;
  }

  Future<String?> _uploadPoster(
    String eventId,
    List<int> bytes,
    String fileName,
  ) async {
    final ref = _storage.ref().child('posters/$eventId/$fileName');
    await ref.putData(Uint8List.fromList(bytes));
    return ref.getDownloadURL();
  }

  @override
  Future<List<EventModel>> fetchEvents() async {
    final snap = await _eventsCol.get();
    return snap.docs
        .map((d) => EventModel.fromMap(d.data(), id: d.id))
        .toList();
  }

  @override
  Future<EventModel> createEvent({
    required EventModel event,
    List<int>? posterBytes,
    String? posterFileName,
  }) async {
    final docRef = _eventsCol.doc();
    String posterUrl = event.posterUrl;
    if (posterBytes != null) {
      posterUrl = await _uploadPoster(
            docRef.id,
            posterBytes,
            posterFileName ?? 'poster.jpg',
          ) ??
          '';
    }
    final created = event.copyWith(
      eventId: docRef.id,
      posterUrl: posterUrl,
      status: EventStatus.menunggu,
    );
    await docRef.set(created.toMap());
    return created;
  }

  @override
  Future<EventModel> updateEvent({
    required EventModel event,
    List<int>? posterBytes,
    String? posterFileName,
  }) async {
    String posterUrl = event.posterUrl;
    if (posterBytes != null) {
      posterUrl = await _uploadPoster(
            event.eventId,
            posterBytes,
            posterFileName ?? 'poster.jpg',
          ) ??
          posterUrl;
    }
    final nextStatus =
        event.status == EventStatus.ditolak ? EventStatus.menunggu : event.status;
    final updated = event.copyWith(posterUrl: posterUrl, status: nextStatus);
    await _eventsCol.doc(event.eventId).update(updated.toMap());
    return updated;
  }

  @override
  Future<void> deleteEvent(String eventId) async {
    await _eventsCol.doc(eventId).delete();
  }

  @override
  Future<void> verifyEvent({
    required String eventId,
    required bool approved,
  }) async {
    await _eventsCol.doc(eventId).update({
      'status': approved ? EventStatus.disetujui : EventStatus.ditolak,
    });
  }

  @override
  Future<List<RegistrationModel>> fetchRegistrations({
    String? userId,
    String? eventId,
  }) async {
    Query<Map<String, dynamic>> query = _registrationsCol;
    if (userId != null) {
      query = query.where('user_id', isEqualTo: userId);
    }
    if (eventId != null) {
      query = query.where('event_id', isEqualTo: eventId);
    }
    final snap = await query.get();
    return snap.docs
        .map((d) => RegistrationModel.fromMap(d.data(), id: d.id))
        .toList()
      ..sort((a, b) => b.waktuDaftar.compareTo(a.waktuDaftar));
  }

  @override
  Future<RegistrationModel> checkoutEvent({
    required UserModel user,
    required EventModel event,
    DateTime? nowOverride,
  }) async {
    final now = nowOverride ?? DateTime.now();
    if (!user.statusAktif) {
      throw const BackendException('Akun Anda sedang dinonaktifkan.');
    }

    // Cegah pendaftaran ganda untuk acara yang sama jika belum dibatalkan
    final existingSnap = await _registrationsCol
        .where('user_id', isEqualTo: user.userId)
        .where('event_id', isEqualTo: event.eventId)
        .get();
    for (final doc in existingSnap.docs) {
      final reg = RegistrationModel.fromMap(doc.data(), id: doc.id);
      if (reg.isPending && !reg.isPaymentExpired(now)) {
        return reg;
      }
      if (reg.isPaidSuccess) {
        throw const BackendException('Kamu sudah terdaftar di acara ini.');
      }
    }

    final eventRef = _eventsCol.doc(event.eventId);
    final regRef = _registrationsCol.doc();

    return _firestore.runTransaction((tx) async {
      final evtSnap = await tx.get(eventRef);
      if (!evtSnap.exists || evtSnap.data() == null) {
        throw const BackendException('Acara tidak ditemukan.');
      }
      final freshEvent = EventModel.fromMap(evtSnap.data()!, id: evtSnap.id);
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

      if (freshEvent.isFree) {
        final ticket = AppFormatters.generateTicketCode(freshEvent.tanggalMulai);
        final reg = RegistrationModel(
          registrationId: regRef.id,
          userId: user.userId,
          eventId: freshEvent.eventId,
          userName: user.nama,
          userEmail: user.email,
          status: RegistrationStatus.berhasil,
          totalBayar: 0,
          kodeTiket: ticket,
          waktuDaftar: now,
        );
        tx.set(regRef, reg.toMap());
        tx.update(eventRef, {'terdaftar': freshEvent.terdaftar + 1});
        return reg;
      } else {
        final reg = RegistrationModel(
          registrationId: regRef.id,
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
        tx.set(regRef, reg.toMap());
        return reg;
      }
    });
  }

  @override
  Future<RegistrationModel> confirmPayment({
    required String registrationId,
    DateTime? nowOverride,
  }) async {
    final now = nowOverride ?? DateTime.now();
    final regRef = _registrationsCol.doc(registrationId);

    return _firestore.runTransaction((tx) async {
      final regSnap = await tx.get(regRef);
      if (!regSnap.exists || regSnap.data() == null) {
        throw const BackendException('Data pendaftaran tidak ditemukan.');
      }
      final reg = RegistrationModel.fromMap(regSnap.data()!, id: regSnap.id);
      if (reg.isPaidSuccess) return reg;
      if (reg.isPaymentExpired(now)) {
        tx.update(regRef, {'status': RegistrationStatus.dibatalkan});
        throw const BackendException(
          'Batas waktu pembayaran 15 menit telah habis.',
        );
      }

      final eventRef = _eventsCol.doc(reg.eventId);
      final evtSnap = await tx.get(eventRef);
      final event = EventModel.fromMap(evtSnap.data()!, id: evtSnap.id);
      if (event.isQuotaFull()) {
        tx.update(regRef, {'status': RegistrationStatus.dibatalkan});
        throw const BackendException('Maaf, kuota acara sudah penuh.');
      }

      final ticket = AppFormatters.generateTicketCode(event.tanggalMulai);
      final updated = reg.copyWith(
        status: RegistrationStatus.berhasil,
        kodeTiket: ticket,
      );
      tx.update(regRef, {
        'status': RegistrationStatus.berhasil,
        'kode_tiket': ticket,
      });
      tx.update(eventRef, {'terdaftar': event.terdaftar + 1});
      return updated;
    });
  }

  @override
  Future<void> cancelRegistration(String registrationId) async {
    await _registrationsCol
        .doc(registrationId)
        .update({'status': RegistrationStatus.dibatalkan});
  }

  @override
  Future<void> syncAutomaticStatuses({DateTime? nowOverride}) async {
    final now = nowOverride ?? DateTime.now();
    final pendingSnap = await _registrationsCol
        .where('status', isEqualTo: RegistrationStatus.menungguPembayaran)
        .get();
    for (final doc in pendingSnap.docs) {
      final reg = RegistrationModel.fromMap(doc.data(), id: doc.id);
      if (reg.isPaymentExpired(now)) {
        await doc.reference.update({'status': RegistrationStatus.dibatalkan});
      }
    }

    final approvedSnap = await _eventsCol
        .where('status', isEqualTo: EventStatus.disetujui)
        .get();
    for (final doc in approvedSnap.docs) {
      final evt = EventModel.fromMap(doc.data(), id: doc.id);
      if (now.isAfter(evt.endDateTime)) {
        await doc.reference.update({'status': EventStatus.selesai});
      }
    }
  }

  @override
  Future<List<UserModel>> fetchAllUsers() async {
    final snap = await _usersCol.get();
    return snap.docs.map((d) => UserModel.fromMap(d.data(), id: d.id)).toList();
  }

  @override
  Future<UserModel> toggleUserActive({
    required String userId,
    required bool statusAktif,
  }) async {
    await _usersCol.doc(userId).update({'status_aktif': statusAktif});
    final doc = await _usersCol.doc(userId).get();
    return UserModel.fromMap(doc.data()!, id: doc.id);
  }
}
