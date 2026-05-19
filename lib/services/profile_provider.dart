import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutrisense_ai/models/user_profile.dart';
import 'package:nutrisense_ai/services/firestore_service.dart';

/// Reactive profile stream synced directly from Firestore
final userProfileProvider = StreamProvider<UserProfile?>((ref) {
  final service = ref.watch(firestoreServiceProvider);
  if (service == null) return Stream.value(null);
  
  // Ensure profile stays in memory during boot transitions
  ref.keepAlive();
  
  return service.streamProfile();
});

/// Controller for saving profile data
final profileControllerProvider = Provider((ref) {
  final service = ref.watch(firestoreServiceProvider);
  return ProfileController(service);
});

class ProfileController {
  final FirestoreService? _service;
  ProfileController(this._service);

  Future<void> saveProfile(UserProfile profile) async {
    if (_service != null) {
      await _service.saveProfile(profile);
    }
  }
}
