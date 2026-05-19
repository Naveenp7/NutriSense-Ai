import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutrisense_ai/models/activity_entry.dart';
import 'package:nutrisense_ai/services/firestore_service.dart';

final activitiesProvider = StreamProvider<List<ActivityEntry>>((ref) {
  final service = ref.watch(firestoreServiceProvider);
  if (service == null) return Stream.value([]);
  return service.streamActivities();
});

final activityControllerProvider = Provider((ref) {
  final service = ref.watch(firestoreServiceProvider);
  return ActivityController(service);
});

class ActivityController {
  final FirestoreService? _service;
  ActivityController(this._service);

  Future<void> addActivity(ActivityEntry activity) async {
    await _service?.saveActivity(activity);
  }

  Future<void> removeActivity(String id) async {
    await _service?.deleteActivity(id);
  }
}

final todayActivitiesProvider = StreamProvider<List<ActivityEntry>>((ref) {
  final service = ref.watch(firestoreServiceProvider);
  if (service == null) return Stream.value([]);
  return service.streamActivitiesByDate(DateTime.now());
});

final todayActivitiesListProvider = Provider<List<ActivityEntry>>((ref) {
  return ref.watch(todayActivitiesProvider).value ?? [];
});

final totalCaloriesBurnedTodayProvider = Provider<int>((ref) {
  final activities = ref.watch(todayActivitiesListProvider);
  return activities.fold(0, (sum, a) => sum + a.caloriesBurned);
});

final totalDurationTodayProvider = Provider<int>((ref) {
  final activities = ref.watch(todayActivitiesListProvider);
  return activities.fold(0, (sum, a) => sum + a.durationMinutes);
});

/// Last 7 days calories burned data for chart
final last7DaysActivityCaloriesProvider = Provider<List<int>>((ref) {
  final allActivities = ref.watch(activitiesProvider).value ?? [];
  if (allActivities.isEmpty) return List.filled(7, 0);

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final List<int> last7 = List.filled(7, 0);

  final Map<int, int> dailySums = {};
  
  for (final a in allActivities) {
    final aDate = DateTime(a.timestamp.year, a.timestamp.month, a.timestamp.day);
    final difference = today.difference(aDate).inDays;
    
    if (difference >= 0 && difference < 7) {
      dailySums[difference] = (dailySums[difference] ?? 0) + a.caloriesBurned;
    }
  }

  for (int i = 0; i < 7; i++) {
    last7[6 - i] = dailySums[i] ?? 0;
  }
  
  return last7;
});

