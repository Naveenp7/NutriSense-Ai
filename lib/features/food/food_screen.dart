import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutrisense_ai/widgets/glass_card.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:nutrisense_ai/features/food/food_log_screen.dart';
import 'package:nutrisense_ai/features/food/meal_detail_screen.dart';
import 'package:nutrisense_ai/services/profile_provider.dart';
import 'package:nutrisense_ai/services/meal_provider.dart';
import 'package:nutrisense_ai/models/meal_entry.dart';
import 'package:nutrisense_ai/core/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'package:nutrisense_ai/widgets/gradient_scaffold.dart';

final selectedDateProvider = StateProvider<DateTime>((ref) => DateTime.now());

class FoodScreen extends ConsumerWidget {
  const FoodScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedDateProvider);
    final meals = ref.watch(mealsByDateProvider(selectedDate));
    final profile = ref.watch(userProfileProvider).value;
    final calorieGoal = profile?.dailyCalorieGoal ?? 2000;
    

    return GradientScaffold(
      body: Column(
        children: [
          _buildHeader(context, selectedDate),
          _buildCalendarStrip(context, ref, selectedDate),
          Expanded(
            child: meals.when(
              data: (mealList) => AnimationLimiter(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 120),
                  children: [
                    _buildCalorieSummary(context, mealList.fold(0, (sum, m) => sum + m.calories), calorieGoal),
                    const SizedBox(height: 32),
                    ...MealType.values.map((type) => _buildMealSection(
                      context, 
                      ref, 
                      type, 
                      mealList.where((m) => m.mealType == type).toList(),
                    )),
                  ],
                ),
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text("Error: $err")),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, DateTime selectedDate) {
    final isToday = DateUtils.isSameDay(selectedDate, DateTime.now());
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("FOOD LOG", style: TextStyle(color: AppTheme.primaryColor, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
              Text(
                isToday ? "Today 🍛" : DateFormat('EEE, MMM d').format(selectedDate),
                style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark 
                      ? Colors.white 
                      : AppTheme.textPrimary,
                  fontSize: 32, 
                  fontWeight: FontWeight.w900, 
                  letterSpacing: -1
                ),
              ),
            ],
          ),
          IconButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FoodLogScreen())),
            icon: const Icon(Icons.add_circle, color: AppTheme.primaryColor, size: 32),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarStrip(BuildContext context, WidgetRef ref, DateTime selectedDate) {
    final controller = PageController(viewportFraction: 0.25, initialPage: 15);
    final dates = List.generate(31, (i) => DateTime.now().add(Duration(days: i - 15)));

    return SizedBox(
      height: 140,
      child: PageView.builder(
        controller: controller,
        itemCount: dates.length,
        onPageChanged: (index) {
          HapticFeedback.selectionClick();
          ref.read(selectedDateProvider.notifier).state = dates[index];
        },
        itemBuilder: (context, index) {
          final date = dates[index];
          final isSelected = date.year == selectedDate.year &&
                            date.month == selectedDate.month &&
                            date.day == selectedDate.day;

          return AnimatedBuilder(
            animation: controller,
            builder: (context, child) {
              double value = 1.0;
              if (controller.position.haveDimensions) {
                value = (controller.page! - index).abs();
                value = (1 - (value * 0.3)).clamp(0.8, 1.15); // Magnification curve
              } else {
                value = isSelected ? 1.15 : 0.8;
              }

              return Transform.scale(
                scale: value,
                child: Opacity(
                  opacity: value < 0.9 ? 0.6 : 1.0,
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      controller.animateToPage(
                        index,
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeOutCubic,
                      );
                      ref.read(selectedDateProvider.notifier).state = date;
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected 
                            ? AppTheme.primaryColor 
                            : (Theme.of(context).brightness == Brightness.dark 
                                ? Colors.white.withOpacity(0.08) 
                                : Colors.white.withOpacity(0.9)),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: isSelected 
                              ? Colors.transparent 
                              : (Theme.of(context).brightness == Brightness.dark 
                                  ? Colors.white.withOpacity(0.12) 
                                  : Colors.black.withOpacity(0.05)),
                        ),
                        boxShadow: [
                          if (isSelected)
                            BoxShadow(
                              color: AppTheme.primaryColor.withOpacity(0.3),
                              blurRadius: 15,
                              offset: const Offset(0, 8),
                            ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            DateFormat('EEE').format(date).toUpperCase(),
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: isSelected ? Colors.white70 : Colors.grey.shade400,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            date.day.toString(),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: isSelected 
                                  ? Colors.white 
                                  : (Theme.of(context).brightness == Brightness.dark 
                                      ? Colors.white 
                                      : AppTheme.textPrimary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildCalorieSummary(BuildContext context, int total, int goal) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("TOTAL INTAKE", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: AppTheme.textSecondary)),
              Text(
                "$total kcal", 
                style: TextStyle(
                  fontSize: 24, 
                  fontWeight: FontWeight.w900, 
                  color: Theme.of(context).brightness == Brightness.dark 
                      ? Colors.white 
                      : AppTheme.textPrimary
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Text(
              "${(total / goal * 100).toInt()}% of goal",
              style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.w900, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMealSection(BuildContext context, WidgetRef ref, MealType type, List<MealEntry> meals) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                type.name.toUpperCase(),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppTheme.textSecondary, letterSpacing: 1.0),
              ),
              Text(
                "${meals.fold(0, (sum, m) => sum + m.calories)} kcal",
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
        if (meals.isEmpty)
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FoodLogScreen())),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.5),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.grey.withOpacity(0.1), width: 1),
              ),
              child: Row(
                children: [
                  Icon(Icons.add_rounded, color: Colors.grey.shade400),
                  const SizedBox(width: 12),
                  const Text("Add meal", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          )
        else
          ...meals.map((meal) => _buildMealItem(context, ref, meal)),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildMealItem(BuildContext context, WidgetRef ref, MealEntry meal) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => MealDetailScreen(meal: meal),
            ),
          );
        },
        child: GlassCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.1), shape: BoxShape.circle),
                child: Icon(_getMealIcon(meal.mealType), color: AppTheme.primaryColor, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meal.name, 
                      style: TextStyle(
                        fontWeight: FontWeight.bold, 
                        fontSize: 16, 
                        color: Theme.of(context).brightness == Brightness.dark 
                            ? Colors.white 
                            : AppTheme.textPrimary
                      ),
                    ),
                    Text(
                      "${meal.calories} kcal", 
                      style: const TextStyle(
                        fontSize: 13, 
                        color: AppTheme.textSecondary, 
                        fontWeight: FontWeight.w600
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  ref.read(mealControllerProvider).removeMeal(meal.id);
                },
                icon: const Icon(Icons.close, color: Colors.grey, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getMealIcon(MealType type) {
    switch (type) {
      case MealType.breakfast: return Icons.coffee;
      case MealType.lunch: return Icons.restaurant;
      case MealType.dinner: return Icons.nightlight_round;
      case MealType.snack: return Icons.cookie;
    }
  }
}
