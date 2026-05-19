import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutrisense_ai/models/meal_entry.dart';
import 'package:nutrisense_ai/services/firestore_service.dart';


/// Controller for adding/removing meals
final mealControllerProvider = Provider((ref) {
  final service = ref.watch(firestoreServiceProvider);
  return MealController(service);
});

class MealController {
  final FirestoreService? _service;
  MealController(this._service);

  Future<void> addMeal(MealEntry meal) async {
    await _service?.saveMeal(meal);
  }

  Future<void> removeMeal(String id) async {
    await _service?.deleteMeal(id);
  }
}

/// Stream of all meals (use sparingly for history/trends)
final mealsProvider = StreamProvider<List<MealEntry>>((ref) {
  final service = ref.watch(firestoreServiceProvider);
  if (service == null) return Stream.value([]);
  return service.streamMeals();
});

/// Stream of today's meals only (Highly Optimized)
final todayMealsProvider = StreamProvider<List<MealEntry>>((ref) {
  final service = ref.watch(firestoreServiceProvider);
  if (service == null) return Stream.value([]);
  return service.streamMealsByDate(DateTime.now());
});

/// Today's meals as a List (for synchronous derived providers)
final todayMealsListProvider = Provider<List<MealEntry>>((ref) {
  return ref.watch(todayMealsProvider).value ?? [];
});

/// Total calories consumed today
final totalCaloriesTodayProvider = Provider<int>((ref) {
  final meals = ref.watch(todayMealsListProvider);
  return meals.fold(0, (sum, m) => sum + m.calories);
});

/// Total nutrients today (protein, carbs, fats, calories)
final totalNutrientsTodayProvider = Provider<Map<String, double>>((ref) {
  final meals = ref.watch(todayMealsListProvider);
  double protein = 0, carbs = 0, fats = 0, calories = 0;
  for (final m in meals) {
    protein += m.protein;
    carbs += m.carbs;
    fats += m.fats;
    calories += m.calories;
  }
  return {'protein': protein, 'carbs': carbs, 'fats': fats, 'calories': calories};
});

/// Last 7 days calorie data for chart
final last7DaysCaloriesProvider = Provider<List<int>>((ref) {
  final allMeals = ref.watch(mealsProvider).value ?? [];
  if (allMeals.isEmpty) return List.filled(7, 0);

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final List<int> last7 = List.filled(7, 0);

  // Use a map for O(n) lookup instead of O(n*7) nested filtering
  final Map<int, int> dailySums = {};
  
  for (final m in allMeals) {
    final mDate = DateTime(m.timestamp.year, m.timestamp.month, m.timestamp.day);
    final difference = today.difference(mDate).inDays;
    
    if (difference >= 0 && difference < 7) {
      dailySums[difference] = (dailySums[difference] ?? 0) + m.calories;
    }
  }

  for (int i = 0; i < 7; i++) {
    last7[6 - i] = dailySums[i] ?? 0;
  }
  
  return last7;
});

/// Meals for a specific date (Optimized Stream Family)
final mealsByDateProvider = StreamProvider.family<List<MealEntry>, DateTime>((ref, date) {
  final service = ref.watch(firestoreServiceProvider);
  if (service == null) return Stream.value([]);
  return service.streamMealsByDate(date);
});
