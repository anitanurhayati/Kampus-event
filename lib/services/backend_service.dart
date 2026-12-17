import '../models/event_model.dart';
import '../models/organizer_model.dart';
import '../models/registration_model.dart';
import '../models/user_model.dart';

class BackendException implements Exception {
  final String message;
  const BackendException(this.message);

  @override
  String toString() => message;
}

abstract class BackendService {
  bool get isFirebaseMode;

  Future<void> initialize();

  Future<UserModel?> getCurrentUser();

  Future<UserModel> login({
    required String email,
    required String password,
  });

  Future<UserModel> register({
    required String nama,
    required String email,
    required String password,
  });

  Future<void> logout();

  Future<UserModel> updateProfile({
    required String userId,
    required String nama,
  });

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<OrganizerModel?> getOrganizerByUserId(String userId);

  Future<OrganizerModel> activateOrganizer({
    required String userId,
    required String namaOrganisasi,
    required String kontak,
    required String deskripsi,
  });

  Future<List<EventModel>> fetchEvents();

  Future<EventModel> createEvent({
    required EventModel event,
    List<int>? posterBytes,
    String? posterFileName,
  });

  Future<EventModel> updateEvent({
    required EventModel event,
    List<int>? posterBytes,
    String? posterFileName,
  });

  Future<void> deleteEvent(String eventId);

  Future<void> verifyEvent({
    required String eventId,
    required bool approved,
  });

  Future<List<RegistrationModel>> fetchRegistrations({
    String? userId,
    String? eventId,
  });

  Future<RegistrationModel> checkoutEvent({
    required UserModel user,
    required EventModel event,
    DateTime? nowOverride,
  });

  Future<RegistrationModel> confirmPayment({
    required String registrationId,
    DateTime? nowOverride,
  });

  Future<void> cancelRegistration(String registrationId);

  Future<void> syncAutomaticStatuses({DateTime? nowOverride});

  Future<List<UserModel>> fetchAllUsers();

  Future<UserModel> toggleUserActive({
    required String userId,
    required bool statusAktif,
  });
}
