import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutrisense_ai/models/reminder_entry.dart';
import 'package:nutrisense_ai/services/firestore_service.dart';
import 'package:nutrisense_ai/services/notification_service.dart';

final remindersProvider = StreamProvider<List<ReminderEntry>>((ref) {
  final service = ref.watch(firestoreServiceProvider);
  if (service == null) return Stream.value([]);
  return service.streamReminders();
});

final reminderControllerProvider = Provider((ref) {
  final service = ref.watch(firestoreServiceProvider);
  return ReminderController(service);
});

class ReminderController {
  final FirestoreService? _service;
  ReminderController(this._service);

  Future<void> seedDefaultReminders() async {
    if (_service == null) return;
    
    final defaults = [
      ReminderEntry(
        title: "Stay Hydrated 💧",
        subtitle: "Drink 250ml of water to maintain metabolic flow.",
        time: "10:00",
        iconName: "water",
        isActive: false,
      ),
      ReminderEntry(
        title: "Metabolic Lunch 🥗",
        subtitle: "Consistent meal times help stabilize glucose levels.",
        time: "13:30",
        iconName: "meal",
        isActive: false,
      ),
      ReminderEntry(
        title: "Post-Meal Movement 🚶‍♂️",
        subtitle: "A 10-minute walk helps with nutrient absorption.",
        time: "14:30",
        iconName: "exercise",
        isActive: false,
      ),
    ];

    for (final r in defaults) {
      await _service.saveReminder(r);
    }
  }

  Future<void> addReminder(ReminderEntry reminder) async {
    await _service?.saveReminder(reminder);
    await NotificationService.scheduleCustomReminder(reminder);
  }

  Future<void> removeReminder(String id) async {
    await _service?.deleteReminder(id);
    await NotificationService.cancelReminder(id);
  }

  Future<void> toggleReminder(ReminderEntry reminder) async {
    // 1. PERFORM OPTIMISTIC UPDATE / SYNC
    final newState = !reminder.isActive;
    
    // 2. TRIGGER ACTIONS IMMEDIATELY
    if (newState) {
      await NotificationService.scheduleCustomReminder(reminder.copyWith(isActive: true));
    } else {
      await NotificationService.cancelReminder(reminder.id);
    }

    // 3. SYNC TO DATABASE (UI Stream will refresh)
    await _service?.toggleReminder(reminder.id, reminder.isActive);
  }
}
