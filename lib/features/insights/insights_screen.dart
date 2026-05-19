import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutrisense_ai/widgets/glass_card.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:nutrisense_ai/core/app_theme.dart';
import 'package:nutrisense_ai/services/meal_provider.dart';
import 'package:nutrisense_ai/services/profile_provider.dart';
import 'package:nutrisense_ai/services/insight_provider.dart';
import 'package:nutrisense_ai/services/medical_provider.dart';
import 'package:nutrisense_ai/services/activity_provider.dart';
import 'package:nutrisense_ai/widgets/gradient_scaffold.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nutrisense_ai/utils/insight_parser.dart';
import 'package:intl/intl.dart';

import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:nutrisense_ai/features/insights/widgets/premium_share_card.dart';
import 'package:nutrisense_ai/services/weekly_report_service.dart';
import 'package:skeleton_loader/skeleton_loader.dart';

class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  final ScreenshotController _screenshotController = ScreenshotController();
  bool _isSharing = false;

  Future<void> _shareInsight() async {
    final profile = ref.read(userProfileProvider).value;
    final nutrients = ref.read(totalNutrientsTodayProvider);
    final calorieGoal = profile?.dailyCalorieGoal ?? 2000;
    final caloriesConsumed = (nutrients['calories'] ?? 0).toInt();

    setState(() => _isSharing = true);
    HapticFeedback.mediumImpact();

    try {
      // Capture the dedicated share card instead of the screen
      final image = await _screenshotController.captureFromWidget(
        PremiumShareCard(
          name: profile?.name ?? "NutriSense User",
          photoUrl: profile?.photoUrl,
          consumed: caloriesConsumed,
          goal: calorieGoal,
          aiInsight: "Your nutrition is perfectly aligned with your goals today! 🚀",
        ),
        delay: const Duration(milliseconds: 200),
        context: context,
        pixelRatio: 2.0,
      );

      // captureFromWidget returns Uint8List, usually not null.
      final tempDir = await getTemporaryDirectory();
      final file = await File('${tempDir.path}/nutrisense_win.png').create();
      await file.writeAsBytes(image);

      setState(() => _isSharing = false);
      await Share.shareXFiles(
        [XFile(file.path)], 
        text: 'Fueling my journey with NutriSense AI! 📈✨',
      );
    } catch (e) {
      debugPrint("Sharing failed: $e");
      if (mounted) setState(() => _isSharing = false);
    }
  }

  Future<void> _exportWeeklyPDF() async {
    final profile = ref.read(userProfileProvider).value;
    if (profile == null) return;

    final weeklyTrend = ref.read(last7DaysCaloriesProvider);
    final manualInsight = ref.read(manualDailyInsightProvider);
    final nutrients = ref.read(totalNutrientsTodayProvider);
    final meals = ref.read(mealsProvider).value ?? [];

    HapticFeedback.heavyImpact();

    await WeeklyReportService.generateAndPrintReport(
      profile: profile,
      weeklyMeals: meals,
      calorieTrend: weeklyTrend,
      macros: nutrients,
      aiSummary: manualInsight.value ?? "Weekly metabolic synchronization in progress. Target alignment remains optimal.",
    );
  }

  @override
  Widget build(BuildContext context) {
    final mealsAsync = ref.watch(mealsProvider);
    final profile = ref.watch(userProfileProvider).value;
    final calorieGoal = profile?.dailyCalorieGoal ?? 2000;
    final selectedDate = ref.watch(selectedInsightDateProvider);
    final nutrientsForDate = ref.watch(nutrientsByDateProvider(selectedDate));

    return Stack(
      children: [
        GradientScaffold(
          primaryColor: AppTheme.primaryColor,
          body: mealsAsync.when(
            data: (_) {
              final weeklyTrend = ref.watch(last7DaysCaloriesProvider);
              final activityTrend = ref.watch(last7DaysActivityCaloriesProvider);
              
              return RefreshIndicator(
                color: AppTheme.primaryColor,
                backgroundColor: Colors.white,
                onRefresh: () async {
                  HapticFeedback.mediumImpact();
                  // Refresh all relevant providers
                  ref.invalidate(mealsProvider);
                  ref.invalidate(userProfileProvider);
                  // Wait for the next value to ensure the spinner stays visible during fetch
                  await ref.read(mealsProvider.future);
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
                children: [
                  _buildHeader(),
                  const SizedBox(height: 24),
                  _buildDateSelector(ref, selectedDate),
                  const SizedBox(height: 32),
                  _buildAnimatedWeeklyChart(weeklyTrend, calorieGoal),
                  const SizedBox(height: 32),
                  _buildFoodVsActivityChart(weeklyTrend, activityTrend),
                  const SizedBox(height: 32),
                  _buildPremiumMacroRatio(nutrientsForDate),
                  const SizedBox(height: 32),
                  _buildAIIntelligenceSection(ref, selectedDate),
                ],
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor)),
            error: (err, _) => Center(
              child: Text(
                "Error: $err", 
                style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark 
                      ? Colors.white 
                      : AppTheme.textPrimary
                ),
              ),
            ),
          ),
        ),
        if (_isSharing)
          _buildSharingOverlay(),
      ],
    );
  }

  Widget _buildSharingOverlay() {
    return Container(
      color: Colors.black54,
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
          ),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Color(0xFFD14D72)),
              SizedBox(height: 24),
              Text(
                "Creating your masterpiece...",
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  color: Color(0xFF2D3436),
                ),
              ),
              SizedBox(height: 8),
              Text(
                "Optimizing branding & AI insights",
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("HEALTH INTELLIGENCE", style: TextStyle(color: AppTheme.accentColor, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
            Text(
              "Your Performance 📈", 
              style: TextStyle(
                color: Colors.white, // Hardcoded white to contrast against navy/pink backgrounds
                fontSize: 32, 
                fontWeight: FontWeight.w900, 
                letterSpacing: -1
              ),
            ),
            Text(
              "Visualizing your last 7 days of nutrition.", 
              style: TextStyle(
                color: Colors.white70, 
                fontSize: 13, 
                fontWeight: FontWeight.w600
              ),
            ),
          ],
        ),
        Row(
          children: [
            IconButton(
              onPressed: _exportWeeklyPDF,
              icon: const Icon(LucideIcons.fileText, color: AppTheme.primaryColor),
              tooltip: "Export Weekly PDF",
            ),
            IconButton(
              onPressed: _shareInsight,
              icon: const Icon(LucideIcons.share2, color: AppTheme.accentColor),
              tooltip: "Share Momentum",
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDateSelector(WidgetRef ref, DateTime selectedDate) {
    final today = DateTime.now();
    final isToday = selectedDate.year == today.year && 
                    selectedDate.month == today.month && 
                    selectedDate.day == today.day;
    
    // Generate dates: 30 days back to today (reversed to map Today to index 0)
    final dates = List.generate(31, (i) => today.subtract(Duration(days: i)));
    
    // Find index of selected date (Today is 0)
    final initialPage = dates.indexWhere((d) => 
      d.year == selectedDate.year && d.month == selectedDate.month && d.day == selectedDate.day);
    
    final controller = PageController(
      viewportFraction: 0.22,
      initialPage: initialPage != -1 ? initialPage : 0,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("INSIGHTS LOG", style: TextStyle(color: AppTheme.primaryColor, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                  Text(
                    isToday ? "Today 📊" : DateFormat('EEE, MMM d').format(selectedDate),
                    style: const TextStyle(color: AppTheme.textPrimary, fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -0.5),
                  ),
                ],
              ),
              if (!isToday)
                IconButton(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    ref.read(selectedInsightDateProvider.notifier).goToToday();
                  },
                  icon: const Icon(LucideIcons.calendarCheck, color: AppTheme.primaryColor),
                  style: IconButton.styleFrom(backgroundColor: AppTheme.primaryColor.withOpacity(0.1)),
                ),
            ],
          ),
        ),
        // Magnetic Date Carousel
        SizedBox(
          height: 110,
          child: PageView.builder(
            controller: controller,
            scrollDirection: Axis.horizontal,
            reverse: true, // Today on the right-ish/start, scrolling back in time
            onPageChanged: (index) {
              HapticFeedback.lightImpact(); // More refined mechanical tick
              ref.read(selectedInsightDateProvider.notifier).setDate(dates[index]);
            },
            itemCount: dates.length,
            itemBuilder: (context, index) {
              final date = dates[index];
              final isSelected = date.year == selectedDate.year &&
                                date.month == selectedDate.month &&
                                date.day == selectedDate.day;

              return AnimatedBuilder(
                animation: controller,
                builder: (context, child) {
                  double scale = 0.8;
                  if (controller.position.haveDimensions) {
                    double page = controller.page ?? controller.initialPage.toDouble();
                    double delta = (page - index).abs();
                    scale = (1.0 - (delta * 0.15)).clamp(0.8, 1.12); // Refined magnification curve
                  } else {
                    scale = isSelected ? 1.12 : 0.8;
                  }

                  return Transform.scale(
                    scale: scale,
                    child: Opacity(
                      opacity: (scale - 0.7).clamp(0.4, 1.0),
                      child: GestureDetector(
                        onTap: () {
                          controller.animateToPage(
                            index,
                            duration: const Duration(milliseconds: 400),
                            curve: Curves.easeOutCubic,
                          );
                        },
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected 
                                ? AppTheme.primaryColor 
                                : (Theme.of(context).brightness == Brightness.dark 
                                    ? Colors.white.withOpacity(0.08) 
                                    : Colors.white),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: isSelected 
                                  ? Colors.transparent 
                                  : (Theme.of(context).brightness == Brightness.dark 
                                      ? Colors.white.withOpacity(0.12) 
                                      : Colors.black.withOpacity(0.04)),
                            ),
                            boxShadow: [
                              isSelected 
                                ? BoxShadow(
                                    color: AppTheme.primaryColor.withOpacity(0.3),
                                    blurRadius: 15,
                                    offset: const Offset(0, 8),
                                  )
                                : BoxShadow(
                                    color: Colors.black.withOpacity(0.03),
                                    blurRadius: 5,
                                    offset: const Offset(0, 2),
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
                                  color: isSelected ? Colors.white70 : AppTheme.textSecondary,
                                  letterSpacing: 0.5,
                                ),
                              ),
                                const SizedBox(height: 6),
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
        ),
      ],
    );
  }

  Widget _buildAnimatedWeeklyChart(List<int> trend, int goal) {
    int maxHistory = 0;
    if (trend.isNotEmpty) {
      maxHistory = trend.reduce((a, b) => a > b ? a : b);
    }
    final chartCeiling = maxHistory > goal ? maxHistory : (goal > 0 ? goal : 2000);

    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "CALORIE VELOCITY", 
                style: TextStyle(
                  fontWeight: FontWeight.w900, 
                  color: Theme.of(context).brightness == Brightness.dark 
                      ? Colors.white 
                      : AppTheme.textPrimary, 
                  fontSize: 13, 
                  letterSpacing: 0.5
                )
              ),
              Icon(LucideIcons.trendingUp, color: AppTheme.accentColor.withOpacity(0.5), size: 20),
            ],
          ),
          const SizedBox(height: 32),
          SizedBox(
            height: 220,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: chartCeiling.toDouble() * 1.3,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    tooltipBorderRadius: BorderRadius.circular(12),
                    tooltipPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    tooltipMargin: 8,
                      getTooltipColor: (_) => Theme.of(context).brightness == Brightness.dark 
                          ? const Color(0xFF1E293B).withOpacity(0.95) 
                          : Colors.white.withOpacity(0.95),
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        return BarTooltipItem(
                          "${rod.toY.toInt()} kcal",
                          TextStyle(
                            color: Theme.of(context).brightness == Brightness.dark 
                                ? Colors.white 
                                : AppTheme.textPrimary, 
                            fontWeight: FontWeight.w900, 
                            fontSize: 13
                          ),
                        );
                      },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      getTitlesWidget: (val, meta) {
                        final now = DateTime.now();
                        final date = now.subtract(Duration(days: 6 - val.toInt()));
                        return SideTitleWidget(
                          meta: meta,
                          space: 12,
                          child: Text(
                            DateFormat('E').format(date).toUpperCase(),
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: Theme.of(context).brightness == Brightness.dark 
                                  ? Colors.white54 
                                  : AppTheme.textSecondary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(7, (i) {
                  final val = i < trend.length ? trend[i] : 0;
                  final isExceeded = val > goal;
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: val.toDouble(),
                        color: isExceeded ? Colors.redAccent.withOpacity(0.8) : AppTheme.primaryColor.withOpacity(0.8),
                        width: 18,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: chartCeiling.toDouble(),
                          color: Theme.of(context).brightness == Brightness.dark 
                              ? Colors.white.withOpacity(0.03) 
                              : AppTheme.primaryColor.withOpacity(0.05),
                        ),
                      ),
                    ],
                  );
                }),
              ),
              swapAnimationDuration: const Duration(milliseconds: 1000),
              swapAnimationCurve: Curves.elasticOut,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegendPill("On Target", AppTheme.primaryColor),
              const SizedBox(width: 16),
              _buildLegendPill("Exceeded", Colors.redAccent),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFoodVsActivityChart(List<int> foodTrend, List<int> activityTrend) {
    int maxVal = 0;
    if (foodTrend.isNotEmpty) maxVal = foodTrend.reduce((a, b) => a > b ? a : b);
    if (activityTrend.isNotEmpty) {
      final maxAct = activityTrend.reduce((a, b) => a > b ? a : b);
      if (maxAct > maxVal) maxVal = maxAct;
    }
    final chartCeiling = maxVal > 0 ? maxVal.toDouble() * 1.2 : 2000.0;

    const Color intakeColor = AppTheme.primaryColor;
    const Color activityColor = Color(0xFF45B7D1); // Metabolic Blue

    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "METABOLIC SYMMETRY", 
                style: TextStyle(
                  fontWeight: FontWeight.w900, 
                  color: Theme.of(context).brightness == Brightness.dark 
                      ? Colors.white 
                      : AppTheme.textPrimary, 
                  fontSize: 13, 
                  letterSpacing: 0.5
                )
              ),
              Icon(LucideIcons.activity, color: activityColor.withOpacity(0.5), size: 20),
            ],
          ),
          const SizedBox(height: 32),
          SizedBox(
            height: 220,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: chartCeiling,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    tooltipBorderRadius: BorderRadius.circular(12),
                    getTooltipColor: (_) => Theme.of(context).brightness == Brightness.dark 
                        ? const Color(0xFF1E293B).withOpacity(0.95) 
                        : Colors.white.withOpacity(0.95),
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final isIntake = rodIndex == 0;
                      return BarTooltipItem(
                        "${isIntake ? 'Intake' : 'Burn'}\n${rod.toY.toInt()} kcal",
                        TextStyle(
                          color: isIntake ? intakeColor : activityColor, 
                          fontWeight: FontWeight.w900, 
                          fontSize: 12
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      getTitlesWidget: (val, meta) {
                        final now = DateTime.now();
                        final date = now.subtract(Duration(days: 6 - val.toInt()));
                        return SideTitleWidget(
                          meta: meta,
                          space: 12,
                          child: Text(
                            DateFormat('E').format(date).toUpperCase(),
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: Theme.of(context).brightness == Brightness.dark 
                                  ? Colors.white54 
                                  : AppTheme.textSecondary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(7, (i) {
                  final foodVal = i < foodTrend.length ? foodTrend[i] : 0;
                  final activityVal = i < activityTrend.length ? activityTrend[i] : 0;
                  
                  return BarChartGroupData(
                    x: i,
                    barsSpace: 4,
                    barRods: [
                      BarChartRodData(
                        toY: foodVal.toDouble(),
                        color: intakeColor.withOpacity(0.85),
                        width: 10,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                      ),
                      BarChartRodData(
                        toY: activityVal.toDouble(),
                        color: activityColor.withOpacity(0.85),
                        width: 10,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                      ),
                    ],
                  );
                }),
              ),
              swapAnimationDuration: const Duration(milliseconds: 1000),
              swapAnimationCurve: Curves.elasticOut,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegendPill("Food Intake", intakeColor),
              const SizedBox(width: 16),
              _buildLegendPill("Activity Burn", activityColor),
            ],
          ),
        ],
      ),
    );
  }


  Widget _buildLegendPill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: color.withOpacity(0.8))),
        ],
      ),
    );
  }

  Widget _buildPremiumMacroRatio(Map<String, double> nutrients) {
    final protein = nutrients['protein'] ?? 0;
    final carbs = nutrients['carbs'] ?? 0;
    final fats = nutrients['fats'] ?? 0;
    final total = (protein + carbs + fats).clamp(1.0, double.infinity);

    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "NUTRIENT DISTRIBUTION", 
            style: TextStyle(
              fontWeight: FontWeight.w900, 
              color: Theme.of(context).brightness == Brightness.dark 
                  ? Colors.white 
                  : AppTheme.textPrimary, 
              fontSize: 13, 
              letterSpacing: 0.5
            )
          ),
          const SizedBox(height: 32),
          Row(
            children: [
              Expanded(
                flex: 4, // Slightly increased from relative 2 to give enough room but smaller chart
                child: SizedBox(
                  height: 160,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 4,
                      centerSpaceRadius: 32, // Reduced from 45
                      sections: [
                        PieChartSectionData(value: protein, color: AppTheme.primaryColor, title: "", radius: 18), // Reduced from 25
                        PieChartSectionData(value: carbs, color: AppTheme.accentColor, title: "", radius: 18),
                        PieChartSectionData(value: fats, color: Colors.orange, title: "", radius: 18),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 20), // Explicit gap to prevent overlap
              Expanded(
                flex: 6, // Adjusted ratio to prioritize label space on small screens
                child: Column(
                  children: [
                    _buildMacroRow("PROTEIN", protein, total, AppTheme.primaryColor, LucideIcons.beef),
                    const SizedBox(height: 12),
                    _buildMacroRow("CARBS", carbs, total, AppTheme.accentColor, LucideIcons.wheat),
                    const SizedBox(height: 12),
                    _buildMacroRow("FATS", fats, total, Colors.orange, LucideIcons.droplets),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMacroRow(String label, double value, double total, Color color, IconData icon) {
    final percent = (value / total * 100).toInt();
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(label, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: AppTheme.textSecondary, letterSpacing: 0.5)),
                  Text("$percent%", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: color)),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: value / total,
                  backgroundColor: color.withOpacity(0.1),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                  minHeight: 3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAIIntelligenceSection(WidgetRef ref, DateTime selectedDate) {
    final manualInsight = ref.watch(manualDailyInsightProvider);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Icon(LucideIcons.sparkles, color: AppTheme.primaryColor, size: 24),
                SizedBox(width: 12),
                Text(
                  "AI COMPANION REPORT", 
                  style: TextStyle(
                    fontWeight: FontWeight.w900, 
                    color: AppTheme.primaryColor, 
                    fontSize: 12, 
                    letterSpacing: 1.5
                  )
                ),
              ],
            ),
            // Vault synced indicator stays if data exists
            _buildVaultSyncIndicator(ref),
          ],
        ),
        const SizedBox(height: 20),
        manualInsight.when(
          data: (insight) {
            if (insight == null) {
              return _buildGenerateInsightPrompt(ref);
            }
            return _buildInsightContent(insight);
          },
          loading: () => _buildAILoadingState(),
          error: (err, _) => _buildAIErrorState(),
        ),
      ],
    );
  }

  Widget _buildVaultSyncIndicator(WidgetRef ref) {
    final medicalRecords = ref.watch(medicalRecordsProvider).value ?? [];
    final hasMedicalSync = medicalRecords.any((r) => r.aiAnalysis != null);
    if (!hasMedicalSync) return const SizedBox.shrink();
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.blueAccent.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blueAccent.withOpacity(0.2)),
      ),
      child: const Row(
        children: [
          Icon(LucideIcons.shieldCheck, color: Colors.blueAccent, size: 12),
          SizedBox(width: 6),
          Text(
            "VAULT SYNCED",
            style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: Colors.blueAccent, letterSpacing: 0.5),
          ),
        ],
      ),
    );
  }

  Widget _buildGenerateInsightPrompt(WidgetRef ref) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.heavyImpact();
        ref.read(manualDailyInsightProvider.notifier).generateInsight();
      },
      child: GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
        color: AppTheme.primaryColor.withOpacity(0.05),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.2), width: 1.5),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: AppTheme.primaryColor.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 8)),
                ],
              ),
              child: const Icon(LucideIcons.brainCircuit, color: Colors.white, size: 32),
            ),
            const SizedBox(height: 24),
            const Text(
              "Sync Daily Intelligence",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 8),
            const Text(
              "Bridge your Vault data and today's nutrition into a meta-analysis.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("START ANALYSIS", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: AppTheme.primaryColor)),
                  SizedBox(width: 8),
                  Icon(LucideIcons.arrowRight, size: 16, color: AppTheme.primaryColor),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAILoadingState() {
    return SkeletonLoader(
      builder: Container(
        height: 200,
        margin: const EdgeInsets.only(top: 10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
      ),
      items: 1,
      period: const Duration(seconds: 2),
      highlightColor: AppTheme.primaryColor.withOpacity(0.1),
    );
  }

  Widget _buildAIErrorState() {
    return const GlassCard(
      padding: EdgeInsets.all(24),
      child: Text("Metabolic synthesis failed. Please try again.", style: TextStyle(color: Colors.redAccent)),
    );
  }

  Widget _buildInsightContent(String insight) {
    final sections = InsightParser.parse(insight)
        .where((s) => !s.title.toLowerCase().contains('metadata'))
        .toList();
    return Column(
      children: sections.map((section) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: _buildInsightSectionCard(section),
      )).toList(),
    );
  }

  Widget _buildInsightSectionCard(InsightSection section) {
    final bulletPoints = InsightParser.extractBulletPoints(section.content);
    
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: Colors.white,
        border: Border.all(
          color: AppTheme.primaryColor.withOpacity(0.12),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (section.emoji.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(section.emoji, style: const TextStyle(fontSize: 18)),
                  ),
                if (section.emoji.isNotEmpty)
                  const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "METABOLIC FOCUS", 
                        style: TextStyle(
                          fontSize: 8, 
                          fontWeight: FontWeight.w900, 
                          color: AppTheme.primaryColor.withOpacity(0.5), 
                          letterSpacing: 1.5
                        )
                      ),
                      Text(
                        section.title.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.textPrimary,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            
            if (bulletPoints.isEmpty)
              Text(
                section.content,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                  height: 1.6,
                ),
              )
            else
              ...bulletPoints.map((point) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 8, right: 12),
                        child: Container(
                          width: 5,
                          height: 5,
                          decoration: const BoxDecoration(
                            color: AppTheme.primaryColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          point,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary.withOpacity(0.85),
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
          ],
        ),
      ),
    );
  }
}
