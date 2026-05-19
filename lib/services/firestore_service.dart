import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutrisense_ai/models/user_profile.dart';
import 'package:nutrisense_ai/models/meal_entry.dart';
import 'package:nutrisense_ai/models/activity_entry.dart';
import 'package:nutrisense_ai/models/reminder_entry.dart';
import 'package:nutrisense_ai/models/medical_record.dart';
import 'package:nutrisense_ai/models/hydration_entry.dart';
import 'package:nutrisense_ai/services/auth_provider.dart';

class FirestoreService {
  final String userId;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  FirestoreService(this.userId);

  DocumentReference get _userDoc => _db.collection('users').doc(userId);

  // ─── PROFILE ──────────────────────────────────────────

  Future<void> saveProfile(UserProfile profile) async {
    await _userDoc.set({
      'profile': profile.toJson(),
    }, SetOptions(merge: true));
  }

  Stream<UserProfile?> streamProfile() {
    return _userDoc.snapshots().map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) return null;
      final data = snapshot.data() as Map<String, dynamic>;
      if (!data.containsKey('profile')) return null;
      return UserProfile.fromJson(data['profile']);
    });
  }

  // ─── MEALS ────────────────────────────────────────────

  CollectionReference get _mealsCol => _userDoc.collection('meals');

  Future<void> saveMeal(MealEntry meal) async {
    await _mealsCol.doc(meal.id).set(meal.toJson());
  }

  Future<void> deleteMeal(String id) async {
    await _mealsCol.doc(id).delete();
  }

  Stream<List<MealEntry>> streamMeals() {
    return _mealsCol.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => MealEntry.fromJson(doc.data() as Map<String, dynamic>)).toList();
    });
  }

  Stream<List<MealEntry>> streamMealsByDate(DateTime date) {
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    return _mealsCol
        .where('timestamp', isGreaterThanOrEqualTo: start.toIso8601String())
        .where('timestamp', isLessThan: end.toIso8601String())
        .snapshots()
        .map((snapshot) {
      final meals = snapshot.docs
          .map((doc) => MealEntry.fromJson(doc.data() as Map<String, dynamic>))
          .toList();
      // Ensure chronological sorting for AI context
      meals.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      return meals;
    });
  }

  // ─── ACTIVITIES ───────────────────────────────────────

  CollectionReference get _activitiesCol => _userDoc.collection('activities');

  Future<void> saveActivity(ActivityEntry activity) async {
    await _activitiesCol.doc(activity.id).set(activity.toJson());
  }

  Future<void> deleteActivity(String id) async {
    await _activitiesCol.doc(id).delete();
  }

  Stream<List<ActivityEntry>> streamActivities() {
    return _activitiesCol.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => ActivityEntry.fromJson(doc.data() as Map<String, dynamic>)).toList();
    });
  }

  Stream<List<ActivityEntry>> streamActivitiesByDate(DateTime date) {
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    return _activitiesCol
        .where('timestamp', isGreaterThanOrEqualTo: start.toIso8601String())
        .where('timestamp', isLessThan: end.toIso8601String())
        .snapshots()
        .map((snapshot) {
      final activities = snapshot.docs
          .map((doc) => ActivityEntry.fromJson(doc.data() as Map<String, dynamic>))
          .toList();
      activities.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      return activities;
    });
  }

  // ─── REMINDERS ────────────────────────────────────────

  CollectionReference get _remindersCol => _userDoc.collection('reminders');

  Future<void> saveReminder(ReminderEntry reminder) async {
    await _remindersCol.doc(reminder.id).set(reminder.toJson());
  }

  Future<void> toggleReminder(String id, bool currentState) async {
    await _remindersCol.doc(id).update({'is_active': !currentState});
  }

  Future<void> deleteReminder(String id) async {
    await _remindersCol.doc(id).delete();
  }

  Stream<List<ReminderEntry>> streamReminders() {
    return _remindersCol.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => ReminderEntry.fromJson(doc.data() as Map<String, dynamic>)).toList();
    });
  }

  // ─── MEDICAL RECORDS ──────────────────────────────────

  CollectionReference get _recordsCol => _userDoc.collection('medical_records');

  Future<void> saveMedicalRecord(MedicalRecord record) async {
    await _recordsCol.doc(record.id).set(record.toJson());
  }

  Future<void> deleteMedicalRecord(String id) async {
    await _recordsCol.doc(id).delete();
  }

  Stream<List<MedicalRecord>> streamMedicalRecords() {
    return _recordsCol.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => MedicalRecord.fromJson(doc.data() as Map<String, dynamic>)).toList();
    });
  }

  // ─── HYDRATION ────────────────────────────────────────

  CollectionReference get _hydrationCol => _userDoc.collection('hydration');

  Future<void> saveHydration(HydrationEntry entry) async {
    await _hydrationCol.doc(entry.id).set(entry.toJson());
  }

  Future<void> deleteHydration(String id) async {
    await _hydrationCol.doc(id).delete();
  }

  Stream<List<HydrationEntry>> streamHydration() {
    return _hydrationCol.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => HydrationEntry.fromJson(doc.data() as Map<String, dynamic>)).toList();
    });
  }
}

final firestoreServiceProvider = Provider<FirestoreService?>((ref) {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) return null;
  return FirestoreService(user.uid);
});

// New provider to track Firebase initialization status
final firebaseInitializerProvider = FutureProvider<void>((ref) async {
  await Firebase.initializeApp();
});
