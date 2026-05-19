import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:nutrisense_ai/widgets/glass_card.dart';
import 'package:nutrisense_ai/services/profile_provider.dart';
import 'package:nutrisense_ai/services/meal_provider.dart';
import 'package:nutrisense_ai/services/activity_provider.dart';
import 'package:nutrisense_ai/services/ai_provider.dart';

class AnalysisScreen extends ConsumerStatefulWidget {
  const AnalysisScreen({super.key});

  @override
  ConsumerState<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends ConsumerState<AnalysisScreen> {
  String? _aiInsight;
  Map<String, String> _sections = {};
  bool _isLoadingInsight = false;

  Future<void> _getAIInsights() async {
    final profile = ref.read(userProfileProvider).value;
    final intake = ref.read(totalCaloriesTodayProvider);
    final burned = ref.read(totalCaloriesBurnedTodayProvider);

    setState(() => _isLoadingInsight = true);
    try {
      final aiService = ref.read(aiServiceProvider);
      final rawResult = await aiService.getHealthInsights(
        intake,
        burned,
        profile: profile,
      );

      // Perform heavy string cleaning and splitting in a background isolate
      final cleanResult = await compute(_getCleanDisplayResult, rawResult);
      final sections = await compute(_splitIntoSections, cleanResult);

      setState(() {
        _aiInsight = cleanResult;
        _sections = sections;
        _isLoadingInsight = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _aiInsight = "Error generating insights: $e";
          _isLoadingInsight = false;
        });
      }
    }
  }

  // Heavy lifting moved to top-level or static functions for compute()
  static String _getCleanDisplayResult(String raw) {
    final regex = RegExp(r'```json[\s\S]*?```', multiLine: true);
    String clean = raw.replaceAll(regex, '').trim();
    if (clean.toLowerCase().startsWith("okay, i've analyzed") ||
        clean.toLowerCase().startsWith("based on your")) {
      final lines = clean.split('\n');
      if (lines.length > 1) {
        clean = lines.sublist(1).join('\n').trim();
      }
    }
    return clean;
  }

  static Map<String, String> _splitIntoSections(String content) {
    final Map<String, String> result = {};
    final regex = RegExp(r'### (.*?)\n([\s\S]*?)(?=\n### |$)', multiLine: true);
    final matches = regex.allMatches(content);

    if (matches.isEmpty) {
      result['Analysis'] = content;
    } else {
      for (final match in matches) {
        result[match.group(1)!.trim()] = match.group(2)!.trim();
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider).value;
    final totalCalories = ref.watch(totalCaloriesTodayProvider);
    final totalBurned = ref.watch(totalCaloriesBurnedTodayProvider);
    final nutrients = ref.watch(totalNutrientsTodayProvider);
    final last7Days = ref.watch(last7DaysCaloriesProvider);
    final calorieGoal = profile?.dailyCalorieGoal ?? 2000;
    final netCalories = totalCalories - totalBurned;

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFCE4EC), Color(0xFFFDF2F5)],
            stops: [0.0, 0.4],
          ),
        ),
        child: SafeArea(
          child: AnimationLimiter(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                _buildHeader(context),
                const SizedBox(height: 32),
                AnimationConfiguration.staggeredList(
                  position: 0,
                  duration: const Duration(milliseconds: 600),
                  child: SlideAnimation(
                    verticalOffset: 50.0,
                    child: FadeInAnimation(
                      child: _buildCalorieBalanceCard(
                        totalCalories,
                        totalBurned,
                        netCalories,
                        calorieGoal,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                AnimationConfiguration.staggeredList(
                  position: 1,
                  duration: const Duration(milliseconds: 600),
                  child: SlideAnimation(
                    verticalOffset: 50.0,
                    child: FadeInAnimation(
                      child: _buildNutrientBreakdownCard(nutrients),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                AnimationConfiguration.staggeredList(
                  position: 2,
                  duration: const Duration(milliseconds: 600),
                  child: SlideAnimation(
                    verticalOffset: 50.0,
                    child: FadeInAnimation(child: _buildBMICard(profile)),
                  ),
                ),
                const SizedBox(height: 32),
                const Text(
                  "Weekly Trends",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 16),
                _buildWeeklyChart(last7Days, calorieGoal),
                const SizedBox(height: 32),

                ElevatedButton.icon(
                  onPressed: _isLoadingInsight ? null : _getAIInsights,
                  icon:
                      _isLoadingInsight
                          ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                          : const Icon(LucideIcons.sparkles),
                  label: Text(
                    _isLoadingInsight
                        ? "Generating insights..."
                        : "Get AI Health Insights",
                  ),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 64),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),

                if (_aiInsight != null) ...[
                  const SizedBox(height: 40),
                  const Padding(
                    padding: EdgeInsets.only(left: 8, bottom: 16),
                    child: Text(
                      "HEALTH CONSULTANT REPORT",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFD14D72),
                        letterSpacing: 2.0,
                      ),
                    ),
                  ),
                  ..._buildSegmentedInsights(),
                ],
                const SizedBox(height: 48),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildSegmentedInsights() {
    if (_sections.isEmpty) return [];

    return _sections.entries.map((entry) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: AnimationConfiguration.staggeredList(
          position: _sections.keys.toList().indexOf(entry.key),
          duration: const Duration(milliseconds: 400),
          child: SlideAnimation(
            verticalOffset: 30.0,
            child: FadeInAnimation(
              child: _buildStyledInsightCard(entry.key, entry.value),
            ),
          ),
        ),
      );
    }).toList();
  }

  Widget _buildStyledInsightCard(String title, String content) {
    Color accentColor;
    IconData icon;

    final lowerTitle = title.toLowerCase();
    if (lowerTitle.contains('summary')) {
      accentColor = Colors.green.shade600;
      icon = Icons.summarize_rounded;
    } else if (lowerTitle.contains('metabolic') ||
        lowerTitle.contains('insights')) {
      accentColor = Colors.blue.shade600;
      icon = Icons.insights_rounded;
    } else if (lowerTitle.contains('tip') || lowerTitle.contains('recommend')) {
      accentColor = Colors.orange.shade700;
      icon = Icons.lightbulb_rounded;
    } else {
      accentColor = const Color(0xFFD14D72);
      icon = Icons.auto_awesome_rounded;
    }

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentColor.withAlpha(20),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accentColor, size: 22),
              ),
              const SizedBox(width: 12),
              Text(
                title.replaceAll('###', '').trim().toUpperCase(),
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  color: accentColor,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          MarkdownBody(
            data: content,
            styleSheet: MarkdownStyleSheet(
              p: const TextStyle(
                height: 1.6,
                fontSize: 14,
                color: Color(0xFF334155),
                fontWeight: FontWeight.normal,
              ),
              listBullet: TextStyle(
                color: accentColor,
                fontWeight: FontWeight.bold,
              ),
              strong: const TextStyle(
                fontWeight: FontWeight.w900,
                color: Color(0xFF1E293B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "INSIGHTS",
          style: TextStyle(
            color: Color(0xFFD14D72),
            fontSize: 13,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
        Text(
          "Health Analysis 📊",
          style: TextStyle(
            color: Color(0xFF1E293B),
            fontSize: 32,
            fontWeight: FontWeight.w900,
            letterSpacing: -1,
          ),
        ),
      ],
    );
  }

  Widget _buildCalorieBalanceCard(int intake, int burned, int net, int goal) {
    final deficit = goal - net;
    final isDeficit = deficit > 0;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Weight Progress",
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 18,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildBalanceStat(
                "INTAKE",
                "$intake",
                "kcal",
                const Color(0xFFD14D72),
              ),
              _buildBalanceStat(
                "BURNED",
                "$burned",
                "kcal",
                const Color(0xFFE1788D),
              ),
              _buildBalanceStat("NET", "$net", "kcal", const Color(0xFF1E293B)),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color:
                  isDeficit
                      ? Colors.green.withAlpha(15)
                      : Colors.orange.withAlpha(15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Icon(
                  isDeficit ? Icons.check_circle_rounded : Icons.info_rounded,
                  color: isDeficit ? Colors.green : Colors.orange,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    intake == 0 && burned == 0
                        ? "No data yet. Log meals and activities to see insights."
                        : isDeficit
                        ? "You're in a ${deficit}kcal deficit. This promotes steady weight loss."
                        : "You're ${-deficit}kcal over your limit. Consider more activity tomorrow.",
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceStat(
    String label,
    String value,
    String unit,
    Color color,
  ) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: Colors.grey,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: color,
            letterSpacing: -0.5,
          ),
        ),
        Text(
          unit,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.grey,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildNutrientBreakdownCard(Map<String, double> nutrients) {
    final protein = nutrients['protein'] ?? 0;
    final carbs = nutrients['carbs'] ?? 0;
    final fats = nutrients['fats'] ?? 0;
    final total = protein + carbs + fats;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Macro Proportions",
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 18,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 20),
          if (total == 0)
            const Center(
              child: Text(
                "Start logging to see macros",
                style: TextStyle(
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
            )
          else ...[
            _buildNutrientBar(
              "Protein",
              protein,
              total,
              const Color(0xFFD14D72),
            ),
            const SizedBox(height: 12),
            _buildNutrientBar("Carbs", carbs, total, const Color(0xFFE1788D)),
            const SizedBox(height: 12),
            _buildNutrientBar("Fats", fats, total, const Color(0xFF1E293B)),
          ],
        ],
      ),
    );
  }

  Widget _buildNutrientBar(
    String label,
    double value,
    double total,
    Color color,
  ) {
    final percent = total > 0 ? (value / total * 100).toInt() : 0;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
            Text(
              "${value.toInt()}g ($percent%)",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: total > 0 ? value / total : 0,
            backgroundColor: color.withAlpha(20),
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 10,
          ),
        ),
      ],
    );
  }

  Widget _buildBMICard(dynamic profile) {
    if (profile == null) return const SizedBox.shrink();
    final bmi = profile.bmi;
    String category;
    Color color;
    if (bmi < 18.5) {
      category = "Underweight";
      color = Colors.blue;
    } else if (bmi < 25) {
      category = "Ideal";
      color = Colors.green;
    } else if (bmi < 30) {
      category = "Overweight";
      color = Colors.orange;
    } else {
      category = "Obese";
      color = Colors.red;
    }

    return GlassCard(
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.withAlpha(20),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.monitor_weight_rounded, color: color, size: 32),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Body Mass Index",
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "${bmi.toStringAsFixed(1)} — $category",
                  style: TextStyle(
                    color: color,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.info_outline, color: Colors.grey, size: 18),
        ],
      ),
    );
  }

  Widget _buildWeeklyChart(List<int> data, int goal) {
    final maxHistory = data.isEmpty ? 1 : data.reduce((a, b) => a > b ? a : b);
    final chartCeiling =
        maxHistory > goal ? maxHistory : (goal > 0 ? goal : 2000);
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final now = DateTime.now();
    final startOfWeek = now.subtract(const Duration(days: 6));

    return GlassCard(
      child:
          data.every((d) => d == 0)
              ? const Center(
                child: Column(
                  children: [
                    Icon(Icons.bar_chart_rounded, size: 48, color: Colors.grey),
                    SizedBox(height: 12),
                    Text(
                      "No trends yet",
                      style: TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              )
              : Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Calorie Trend",
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      Text(
                        "Goal: $goal kcal",
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    height: 120,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: List.generate(7, (index) {
                        final date = startOfWeek.add(Duration(days: index));
                        final dayName = days[date.weekday - 1];
                        final val = data[index];
                        final heightFactor = (val / chartCeiling).clamp(
                          0.08,
                          1.0,
                        );
                        final isToday = index == 6;

                        return Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (val > 0)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    val > 999
                                        ? "${(val / 1000).toStringAsFixed(1)}k"
                                        : "$val",
                                    style: const TextStyle(
                                      fontSize: 8,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ),
                              Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                height: 100 * heightFactor,
                                decoration: BoxDecoration(
                                  gradient:
                                      val >= goal && goal > 0
                                          ? const LinearGradient(
                                            colors: [
                                              Color(0xFFD14D72),
                                              Color(0xFFE1788D),
                                            ],
                                            begin: Alignment.bottomCenter,
                                            end: Alignment.topCenter,
                                          )
                                          : LinearGradient(
                                            colors: [
                                              const Color(
                                                0xFFD14D72,
                                              ).withAlpha(40),
                                              const Color(
                                                0xFFD14D72,
                                              ).withAlpha(80),
                                            ],
                                          ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                dayName,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight:
                                      isToday
                                          ? FontWeight.w900
                                          : FontWeight.bold,
                                  color:
                                      isToday
                                          ? const Color(0xFFD14D72)
                                          : Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
    );
  }
}
