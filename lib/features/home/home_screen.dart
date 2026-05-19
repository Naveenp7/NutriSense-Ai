import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutrisense_ai/widgets/glass_card.dart';
import 'package:nutrisense_ai/widgets/goal_ring.dart';
import 'package:nutrisense_ai/models/user_profile.dart';
import 'package:nutrisense_ai/services/activity_provider.dart';
import 'package:nutrisense_ai/services/profile_provider.dart';
import 'package:nutrisense_ai/services/meal_provider.dart';
import 'package:nutrisense_ai/services/reminder_provider.dart';
import 'package:nutrisense_ai/services/insight_provider.dart';
import 'package:nutrisense_ai/services/hydration_provider.dart';
import 'package:nutrisense_ai/services/medical_provider.dart';
import 'package:nutrisense_ai/models/meal_entry.dart';
import 'package:nutrisense_ai/models/reminder_entry.dart';
import 'package:nutrisense_ai/core/app_theme.dart';
import 'package:nutrisense_ai/widgets/gradient_scaffold.dart';
import 'package:nutrisense_ai/widgets/ai_insight_beauty_card.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:confetti/confetti.dart';
import 'package:nutrisense_ai/features/food/food_log_screen.dart';
import 'package:nutrisense_ai/features/activity/activity_screen.dart';
import 'package:nutrisense_ai/models/medical_record.dart' as record_model;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:skeleton_loader/skeleton_loader.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late ConfettiController _confettiController;
  bool _hasCelebratedToday = false;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  void _triggerCelebration() {
    if (!_hasCelebratedToday) {
      _confettiController.play();
      HapticFeedback.heavyImpact();
      setState(() => _hasCelebratedToday = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider).value;
    final totalConsumed = ref.watch(totalCaloriesTodayProvider);
    final totalBurned = ref.watch(totalCaloriesBurnedTodayProvider);
    final totalHydration = ref.watch(dailyHydrationProvider);
    final nutrients = ref.watch(totalNutrientsTodayProvider);
    final calorieGoal = profile?.dailyCalorieGoal ?? 2000;
    final hydrationGoal = profile?.dailyHydrationGoalMl ?? 2000;

    // Check for goal completion and trigger confetti
    if (totalConsumed >= calorieGoal && totalConsumed > 0) {
      // Small delay to ensure UI is ready
      Future.delayed(const Duration(milliseconds: 500), _triggerCelebration);
    }

    final reminders = ref.watch(remindersProvider).value ?? [];

    return GradientScaffold(
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: () async {
              HapticFeedback.mediumImpact();
              ref.invalidate(userProfileProvider);
              ref.invalidate(todayMealsProvider);
              ref.invalidate(todayActivitiesProvider);
              ref.invalidate(remindersProvider);
              ref.invalidate(dailyHealthInsightProvider);
              ref.invalidate(hydrationProvider);
              await Future.delayed(const Duration(milliseconds: 500));
            },
            color: AppTheme.primaryColor,
            child: AnimationLimiter(
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  24,
                  16,
                  24,
                  180,
                ), // Increased bottom padding
                children: [
                  _buildGreeting(profile, totalConsumed, calorieGoal),
                  const SizedBox(height: 32),
                  _buildPremiumDashboard(
                    totalConsumed,
                    totalBurned,
                    totalHydration,
                    calorieGoal,
                    hydrationGoal,
                    nutrients,
                  ),
                  const SizedBox(height: 32),
                  _buildQuickActionGrid(context),
                  const SizedBox(height: 32),

                  ref
                      .watch(medicalRecordsProvider)
                      .when(
                        data: (records) => _buildMedicalVaultCard(records),
                        loading: () => const SizedBox.shrink(),
                        error: (e, _) => const SizedBox.shrink(),
                      ),

                  const SizedBox(height: 32),

                  ref
                      .watch(todayMealsProvider)
                      .when(
                        data: (meals) => _buildMealOverview(meals),
                        loading:
                            () => const GlassCard(
                              child: Center(child: CircularProgressIndicator()),
                            ),
                        error:
                            (e, _) => const GlassCard(
                              child: Center(child: Text("Error loading meals")),
                            ),
                      ),

                  const SizedBox(height: 24),

                  ref
                      .watch(todayActivitiesProvider)
                      .when(
                        data:
                            (activities) => _buildActivitySummary(
                              activities.length,
                              activities.fold(
                                0,
                                (sum, a) => sum + a.durationMinutes,
                              ),
                              totalBurned,
                            ),
                        loading:
                            () => const GlassCard(
                              child: Center(child: CircularProgressIndicator()),
                            ),
                        error:
                            (e, _) => const GlassCard(
                              child: Center(
                                child: Text("Error loading activity"),
                              ),
                            ),
                      ),

                  const SizedBox(height: 24),
                  const SizedBox(height: 24),
                  _buildManualAISection(),
                  const SizedBox(height: 24),
                  const SizedBox(height: 24),
                  _buildRemindersPreview(reminders),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [
                Colors.green,
                Colors.blue,
                Colors.pink,
                Colors.orange,
                Colors.purple,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGreeting(UserProfile? profile, int consumed, int goal) {
    final name = profile?.name.split(' ')[0] ?? 'User';
    final hour = DateTime.now().hour;
    String dynamicGreeting = "Welcome back, $name 👋";
    String aiEncouragement = "Let's keep your health on track today.";

    if (hour < 12) {
      dynamicGreeting = "Good morning, $name! ☕";
      aiEncouragement = "Fuel up properly for a productive day ahead.";
    } else if (hour < 18) {
      dynamicGreeting = "Good afternoon, $name! ☀️";
      aiEncouragement =
          consumed < goal * 0.5
              ? "Time for a healthy lunch?"
              : "You're making great progress!";
    } else {
      dynamicGreeting = "Good evening, $name! 🌙";
      aiEncouragement =
          consumed >= goal
              ? "Incredible work! Goal reached. ✨"
              : "Almost there! One final healthy choice?";
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: AnimationConfiguration.toStaggeredList(
        duration: const Duration(milliseconds: 600),
        childAnimationBuilder: (widget) => FadeInAnimation(child: widget),
        children: [
          ShaderMask(
            shaderCallback:
                (bounds) => LinearGradient(
                  colors: [
                    Theme.of(context).brightness == Brightness.dark 
                        ? Colors.white 
                        : AppTheme.textPrimary,
                    AppTheme.primaryColor.withOpacity(0.8),
                  ],
                ).createShader(bounds),
            child: Text(
              dynamicGreeting,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 34,
                fontWeight: FontWeight.w900,
                letterSpacing: -1.2,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            aiEncouragement,
            style: TextStyle(
              color: Theme.of(context).brightness == Brightness.dark 
                  ? Colors.white.withOpacity(0.6) 
                  : AppTheme.textSecondary,
              fontWeight: FontWeight.w800,
              fontSize: 14,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPremiumDashboard(
    int consumed,
    int burned,
    int hydration,
    int calGoal,
    int hydGoal,
    Map<String, double> nutrients,
  ) {
    final protein = nutrients['protein'] ?? 0;
    final carbs = nutrients['carbs'] ?? 0;
    final fats = nutrients['fats'] ?? 0;

    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              // Outer Ring: Calories
              GoalRing(
                consumed: consumed,
                goal: calGoal,
                color: AppTheme.primaryColor,
                size: 200,
                strokeWidth: 18,
              ),
              // Middle Ring: Activity
              GoalRing(
                consumed: burned,
                goal: 500,
                color: const Color(0xFF6C5CE7), // Activity Purple
                size: 155,
                strokeWidth: 16,
              ),
              // Inner Ring: Hydration
              GoalRing(
                consumed: hydration,
                goal: hydGoal,
                color: const Color(0xFF0984E3), // Hydration Blue
                size: 115,
                strokeWidth: 14,
              ),

              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "$consumed",
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const Text(
                    "KCAL",
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textSecondary,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 32),
          // Macro-Nutrient Section: Biological Glass Pills
          Row(
            children: [
              _buildPremiumMacroPill("PROTEIN", "${protein.toInt()}g", protein / 150, AppTheme.proteinColor, "🍗"),
              const SizedBox(width: 8),
              _buildPremiumMacroPill("CARBS", "${carbs.toInt()}g", carbs / 250, AppTheme.carbsColor, "🍞"),
              const SizedBox(width: 8),
              _buildPremiumMacroPill("FATS", "${fats.toInt()}g", fats / 70, AppTheme.fatColor, "🍯"),
            ],
          ),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildCompactStat(
                "🔥 $burned",
                "BURNED",
                const Color(0xFFE17055),
              ),
              _buildCompactStat(
                "💧 $hydration",
                "ML WATER",
                const Color(0xFF0984E3),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildLiquidWaterAction(),
        ],
      ),
    );
  }

  Widget _buildPremiumMacroPill(String label, String value, double progress, Color color, String emoji) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.white.withOpacity(0.08)
              : Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.08),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
          border: Border.all(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white.withOpacity(0.12)
                : color.withOpacity(0.05),
          ),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Text(emoji, style: const TextStyle(fontSize: 16)),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: color, letterSpacing: 0.5),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 16, 
                  fontWeight: FontWeight.w900, 
                  color: Theme.of(context).brightness == Brightness.dark 
                      ? Colors.white 
                      : AppTheme.textPrimary
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Volumetric Progress Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Stack(
                children: [
                  Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      return Container(
                        height: 6,
                        width: (constraints.maxWidth * progress).clamp(6, constraints.maxWidth),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [color.withOpacity(0.8), color],
                          ),
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(color: color.withOpacity(0.3), blurRadius: 4, offset: const Offset(0, 2)),
                          ],
                        ),
                      );
                    }
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiquidWaterAction() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF0984E3), Color(0xFF74b9ff)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0984E3).withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            HapticFeedback.mediumImpact();
            await ref.read(hydrationControllerProvider).addWater(250);
          },
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.water_drop_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 12),
                const Text(
                  "Log 250ml Water",
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
                  child: const Icon(Icons.add_rounded, color: Colors.white, size: 16),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompactStat(String value, String label, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w900,
            color: AppTheme.textSecondary,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }


  Widget _buildQuickActionGrid(BuildContext context) {
    return Row(
      children: [
        _buildActionBtn(
          context,
          "Scan",
          Icons.camera_alt_rounded,
          const Color(0xFFEE5253), // Action Red-Pink
          () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FoodLogScreen()),
            );
          },
        ),
        const SizedBox(width: 8),
        _buildActionBtn(
          context,
          "Activity",
          Icons.directions_run_rounded,
          AppTheme.primaryColor,
          () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ActivityScreen()),
            );
          },
        ),
        const SizedBox(width: 8),
        _buildActionBtn(
          context,
          "Insights",
          Icons.analytics_rounded,
          const Color(0xFF0984E3), // Insights Blue
          () {
            context.go('/insights');
          },
        ),
      ],
    );
  }

  Widget _buildActionBtn(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: _ActionPill3D(label: label, icon: icon, color: color, onTap: onTap),
    );
  }

  Widget _buildMealOverview(List<MealEntry> meals) {
    final breakfast =
        meals.where((m) => m.mealType == MealType.breakfast).toList();
    final lunch = meals.where((m) => m.mealType == MealType.lunch).toList();
    final dinner = meals.where((m) => m.mealType == MealType.dinner).toList();

    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Meal Overview",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.restaurant_rounded,
                  color: AppTheme.primaryColor,
                  size: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildDetailedMealRow("Breakfast", breakfast),
          const SizedBox(height: 16),
          _buildDetailedMealRow("Lunch", lunch),
          const SizedBox(height: 16),
          _buildDetailedMealRow("Dinner", dinner),
        ],
      ),
    );
  }

  Widget _buildDetailedMealRow(String label, List<MealEntry> meals) {
    final isDone = meals.isNotEmpty;
    final totalCals = meals.fold(0, (sum, m) => sum + m.calories);
    final totalProtein = meals.fold(0.0, (sum, m) => sum + m.protein);
    final totalCarbs = meals.fold(0.0, (sum, m) => sum + m.carbs);
    final totalFats = meals.fold(0.0, (sum, m) => sum + m.fats);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDone ? Colors.white : Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDone ? AppTheme.primaryColor.withOpacity(0.1) : Colors.black.withOpacity(0.03),
        ),
        boxShadow: isDone ? [
          BoxShadow(color: AppTheme.primaryColor.withOpacity(0.06), blurRadius: 15, offset: const Offset(0, 8)),
        ] : [],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    isDone ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded,
                    color: isDone ? AppTheme.primaryColor : Colors.grey.withAlpha(50),
                    size: 22,
                  ),
                  const SizedBox(width: 14),
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: isDone ? FontWeight.w900 : FontWeight.w800,
                      fontSize: 16,
                      color: isDone ? AppTheme.textPrimary : AppTheme.textSecondary.withOpacity(0.5),
                    ),
                  ),
                ],
              ),
              if (isDone)
                Text(
                  "$totalCals kcal",
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: AppTheme.primaryColor),
                )
              else
                Text(
                  "Not Logged",
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.textSecondary.withOpacity(0.3)),
                ),
            ],
          ),
          if (isDone) ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                _buildCompactMacro("P", "${totalProtein.toInt()}g", AppTheme.proteinColor),
                const SizedBox(width: 8),
                _buildCompactMacro("C", "${totalCarbs.toInt()}g", AppTheme.carbsColor),
                const SizedBox(width: 8),
                _buildCompactMacro("F", "${totalFats.toInt()}g", AppTheme.fatColor),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCompactMacro(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: color)),
          const SizedBox(width: 6),
          Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
        ],
      ),
    );
  }

  Widget _buildActivitySummary(int count, int duration, int burned) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: const LinearGradient(
          colors: [Color(0xFFE67E22), Color(0xFFD35400)], // Rich Molten Orange
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(color: const Color(0xFFD35400).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Stack(
          children: [
            Positioned(
              left: -30, bottom: -30,
              child: Container(width: 140, height: 140, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.1))),
            ),
            Padding(
              padding: const EdgeInsets.all(28),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildActivityStat("$count", "Activities", Icons.timer_outlined),
                  _buildActivityStat("${duration}m", "Duration", Icons.bolt_rounded),
                  _buildActivityStat("$burned", "Calories", Icons.local_fire_department_rounded),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityStat(String value, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white.withOpacity(0.5), size: 16),
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white)),
        Text(label.toUpperCase(), style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Colors.white.withOpacity(0.6), letterSpacing: 1)),
      ],
    );
  }

  Widget _buildManualAISection() {
    final manualInsight = ref.watch(manualDailyInsightProvider);

    return manualInsight.when(
      data: (text) {
        if (text == null) {
          return _buildGenerateAIButton();
        }
        return Column(
          children: [
            AIInsightBeautyCard(rawInsight: text),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed:
                  () => ref.read(manualDailyInsightProvider.notifier).reset(),
              icon: const Icon(
                Icons.refresh_rounded,
                size: 16,
                color: AppTheme.textSecondary,
              ),
              label: const Text(
                "Regenerate Analysis",
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
      loading:
          () => SkeletonLoader(
            builder: Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        LucideIcons.sparkles,
                        color: AppTheme.primaryColor,
                        size: 24,
                      ),
                      SizedBox(width: 12),
                      Text(
                        "SYNCHRONIZING AI...",
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: AppTheme.primaryColor,
                          fontSize: 12,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Container(
                    height: 180,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.black.withOpacity(0.05)),
                    ),
                  ),
                ],
              ),
            ),
            items: 1,
            period: const Duration(seconds: 2),
            highlightColor: AppTheme.primaryColor.withOpacity(0.1),
          ),
      error:
          (e, _) => Center(
            child: TextButton.icon(
              onPressed:
                  () =>
                      ref
                          .read(manualDailyInsightProvider.notifier)
                          .generateInsight(),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text("Analysis failed. Retry?"),
            ),
          ),
    );
  }

  Widget _buildGenerateAIButton() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryColor,
            AppTheme.primaryColor.withOpacity(0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.heavyImpact();
            ref.read(manualDailyInsightProvider.notifier).generateInsight();
          },
          borderRadius: BorderRadius.circular(28),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    LucideIcons.sparkles,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "AI DAILY SYNTHESIS",
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                        ),
                      ),
                      Text(
                        "Generate My Analysis",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMedicalVaultCard(List<record_model.MedicalRecord> records) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.heavyImpact();
        context.go('/vault');
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          gradient: const LinearGradient(
            colors: [Color(0xFFD14D72), Color(0xFFE1788D)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFD14D72).withOpacity(0.4),
              blurRadius: 25,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: Stack(
            children: [
              Positioned(
                right: -20, top: -20,
                child: Container(
                  width: 120, height: 120,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.1)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      child: const Icon(Icons.health_and_safety_rounded, color: Colors.white, size: 36),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("HEALTH VAULT", style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                          const SizedBox(height: 4),
                          Text("${records.length} Documents Secured", style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 16),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRemindersPreview(List<ReminderEntry> reminders) {
    if (reminders.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "UPCOMING TASKS",
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        ...reminders
            .take(3)
            .map(
              (r) => ListTile(
                title: Text(
                  r.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(r.time),
                trailing: Icon(
                  r.isActive ? Icons.notifications_active : Icons.check_circle,
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
      ],
    );
  }
}

class _ActionPill3D extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionPill3D({required this.label, required this.icon, required this.color, required this.onTap});

  @override
  State<_ActionPill3D> createState() => _ActionPill3DState();
}

class _ActionPill3DState extends State<_ActionPill3D> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 100));
    _scale = Tween<double>(begin: 1.0, end: 0.92).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(color: widget.color.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 10)),
              BoxShadow(color: Colors.white.withOpacity(0.5), blurRadius: 0, offset: const Offset(0, -1), spreadRadius: -1),
            ],
          ),
          child: GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              children: [
                Icon(widget.icon, color: widget.color, size: 28),
                const SizedBox(height: 10),
                Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: AppTheme.textPrimary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
