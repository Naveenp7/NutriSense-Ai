import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutrisense_ai/models/hydration_entry.dart';
import 'package:nutrisense_ai/services/firestore_service.dart';

final hydrationProvider = StreamProvider<List<HydrationEntry>>((ref) {
  final service = ref.watch(firestoreServiceProvider);
  if (service == null) return Stream.value([]);
  return service.streamHydration();
});

final hydrationControllerProvider = Provider((ref) {
  final service = ref.watch(firestoreServiceProvider);
  return HydrationController(service);
});

class HydrationController {
  final FirestoreService? _service;
  HydrationController(this._service);

  Future<void> addWater(int amountMl) async {
    final entry = HydrationEntry(amountMl: amountMl);
    await _service?.saveHydration(entry);
  }

  Future<void> removeEntry(String id) async {
    await _service?.deleteHydration(id);
  }
}

final dailyHydrationProvider = Provider<int>((ref) {
  final all = ref.watch(hydrationProvider).value ?? [];
  final now = DateTime.now();
  int total = 0;
  for (final entry in all) {
    if (entry.timestamp.year == now.year &&
        entry.timestamp.month == now.month &&
        entry.timestamp.day == now.day) {
      total += entry.amountMl;
    }
  }
  return total;
});
