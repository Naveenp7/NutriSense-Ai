import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutrisense_ai/services/ai_provider.dart';
import 'package:nutrisense_ai/services/meal_provider.dart';
import 'package:nutrisense_ai/services/activity_provider.dart';
import 'package:nutrisense_ai/services/profile_provider.dart';
import 'package:nutrisense_ai/services/firestore_service.dart';
import 'package:nutrisense_ai/services/medical_provider.dart';

/// State notifier for selected date in insights
class SelectedDateNotifier extends StateNotifier<DateTime> {
  SelectedDateNotifier() : super(DateTime.now());

  void setDate(DateTime date) {
    state = date;
  }

  void goToToday() {
    state = DateTime.now();
  }

  void goToPreviousDay() {
    state = state.subtract(const Duration(days: 1));
  }

  void goToNextDay() {
    state = state.add(const Duration(days: 1));
  }
}

final selectedInsightDateProvider =
    StateNotifierProvider<SelectedDateNotifier, DateTime>((ref) {
      return SelectedDateNotifier();
    });

/// Get meals for a specific date
final insultsDateMealsProvider = StreamProvider.family<List<int>, DateTime>((
  ref,
  date,
) {
  final service = ref.watch(firestoreServiceProvider);
  if (service == null) return Stream.value([]);
  return service.streamMealsByDate(date).map((meals) {
    return meals.map((m) => m.calories).toList();
  });
});

/// Get total calories for a specific date
final caloriesByDateProvider = Provider.family<int, DateTime>((ref, date) {
  final allMeals = ref.watch(mealsProvider).value ?? [];
  final dayMeals = allMeals.where(
    (m) =>
        m.timestamp.year == date.year &&
        m.timestamp.month == date.month &&
        m.timestamp.day == date.day,
  );
  int dayCals = 0;
  for (final m in dayMeals) {
    dayCals += m.calories;
  }
  return dayCals;
});

/// Get nutrients for a specific date
final nutrientsByDateProvider = Provider.family<Map<String, double>, DateTime>((
  ref,
  date,
) {
  final allMeals = ref.watch(mealsProvider).value ?? [];
  final dayMeals = allMeals.where(
    (m) =>
        m.timestamp.year == date.year &&
        m.timestamp.month == date.month &&
        m.timestamp.day == date.day,
  );
  double protein = 0, carbs = 0, fats = 0, calories = 0;
  for (final m in dayMeals) {
    protein += m.protein;
    carbs += m.carbs;
    fats += m.fats;
    calories += m.calories;
  }
  return {
    'protein': protein,
    'carbs': carbs,
    'fats': fats,
    'calories': calories,
  };
});

/// Get burned calories for a specific date (from activity provider)
final burnedCaloriesByDateProvider = Provider.family<int, DateTime>((
  ref,
  date,
) {
  final allActivities = ref.watch(activitiesProvider).value ?? [];
  final dayActivities = allActivities.where(
    (a) =>
        a.timestamp.year == date.year &&
        a.timestamp.month == date.month &&
        a.timestamp.day == date.day,
  );
  int burnedCals = 0;
  for (final a in dayActivities) {
    burnedCals += a.caloriesBurned;
  }
  return burnedCals;
});

final dailyHealthInsightProvider = FutureProvider<String>((ref) async {
  final intake = ref.watch(totalCaloriesTodayProvider);
  final burned = ref.watch(totalCaloriesBurnedTodayProvider);
  final aiService = ref.watch(aiServiceProvider);

  final todayMeals = ref.watch(todayMealsListProvider);
  final profile = ref.watch(userProfileProvider).value;

  if (profile == null) {
     return "Complete your profile to get personalized AI insights.";
  }
  final foodItemsList = todayMeals.map((m) => "${m.name} (${m.calories} kcal)").toList();
  final foodItems = foodItemsList.isEmpty 
      ? "No meals logged yet today." 
      : foodItemsList.join(", ");

  try {
    final result = await aiService
        .getDailyCoaching(
          intake, 
          burned, 
          profile: profile,
          foodItems: foodItems,
        )
        .timeout(
          const Duration(seconds: 40),
          onTimeout: () => _getDefaultInsight(intake, burned),
        );
    return result;
  } catch (e) {
    return _getDefaultInsight(intake, burned);
  }
});

/// Insight for a specific date
final healthInsightByDateProvider = FutureProvider.family<String, DateTime>((
  ref,
  date,
) async {
  final intake = ref.watch(caloriesByDateProvider(date));
  final burned = ref.watch(burnedCaloriesByDateProvider(date));
  final profile = ref.watch(userProfileProvider).value;
  final aiService = ref.watch(aiServiceProvider);
  final medicalRecords = ref.watch(medicalRecordsProvider).value ?? [];

  if (profile == null)
    return "Complete your profile to get personalized AI insights.";

  // Intelligence Bridge: Aggregate medical insights
  final medicalContext = medicalRecords
      .where((r) => r.aiAnalysis != null)
      .map((r) => "Record: ${r.title} (${r.type})\nAnalysis: ${r.aiAnalysis}")
      .join("\n\n");

  final allMeals = ref.watch(mealsProvider).value ?? [];
  final dayMeals = allMeals.where(
    (m) =>
        m.timestamp.year == date.year &&
        m.timestamp.month == date.month &&
        m.timestamp.day == date.day,
  );
  final foodItems = dayMeals.map((m) => "${m.name} (${m.calories} kcal)").join(", ");

  try {
    final result = await aiService
        .getDeepClinicalInsights(
          intake, 
          burned, 
          profile: profile,
          foodItems: foodItems.isNotEmpty ? foodItems : null,
          medicalContext: medicalContext.isNotEmpty ? medicalContext : null,
        )
        .timeout(
          const Duration(seconds: 40),
          onTimeout: () => _getDefaultInsight(intake, burned),
        );
    return result;
  } catch (e) {
    return _getDefaultInsight(intake, burned);
  }
});

/// Manual trigger for daily health insight
final manualDailyInsightProvider =
    StateNotifierProvider<ManualInsightNotifier, AsyncValue<String?>>((ref) {
      return ManualInsightNotifier(ref);
    });

class ManualInsightNotifier extends StateNotifier<AsyncValue<String?>> {
  final Ref ref;
  ManualInsightNotifier(this.ref) : super(const AsyncData(null));

  Future<void> generateInsight() async {
    state = const AsyncLoading();

    final intake = ref.read(totalCaloriesTodayProvider);
    final burned = ref.read(totalCaloriesBurnedTodayProvider);
    final profile = ref.read(userProfileProvider).value;
    final aiService = ref.read(aiServiceProvider);

    if (profile == null) {
      state = const AsyncData(
        "Complete your profile to get personalized AI insights.",
      );
      return;
    }

    final todayMeals = ref.read(todayMealsListProvider);
    final foodItemsList = todayMeals.map((m) => "${m.name} (${m.calories} kcal)").toList();
    final foodItems = foodItemsList.isEmpty 
        ? "No meals logged yet today." 
        : foodItemsList.join(", ");

    try {
      final result = await aiService
          .getDeepClinicalInsights(
            intake, 
            burned, 
            profile: profile,
            foodItems: foodItems,
          )
          .timeout(const Duration(seconds: 40));
      state = AsyncData(result);
    } catch (e) {
      // High-Quality Clinical Fallback if AI fails
      state = AsyncData(_getDefaultInsight(intake, burned));
    }
  }

  void reset() {
    state = const AsyncData(null);
  }
}

String _getDefaultInsight(int intake, int burned) {
  final balance = intake - burned;
  if (balance > 300) {
    return "### 📊 Daily Summary\n- Calorie Intake: ${intake} kcal\n- Calories Burned: ${burned} kcal\n\n### 💡 Insight\nYou've consumed **${balance} kcal** more than burned. Consider lighter meals tomorrow or increase activity.";
  } else if (balance < -300) {
    return "### 📊 Daily Summary\n- Calorie Intake: ${intake} kcal\n- Calories Burned: ${burned} kcal\n\n### 💡 Insight\nYou're in a deficit of **${balance.abs()} kcal**. Ensure you're eating enough to fuel your activities!";
  } else {
    return "### 📊 Daily Summary\n- Calorie Intake: ${intake} kcal\n- Calories Burned: ${burned} kcal\n\n### 💡 Insight\nGreat balance! You're maintaining a healthy calorie equilibrium. Keep up the consistency!";
  }
}
