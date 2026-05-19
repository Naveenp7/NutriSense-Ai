import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nutrisense_ai/widgets/glass_card.dart';
import 'package:nutrisense_ai/widgets/goal_ring.dart';
import 'package:nutrisense_ai/services/profile_provider.dart';
import 'package:nutrisense_ai/services/activity_provider.dart';
import 'package:nutrisense_ai/models/activity_entry.dart';
import 'package:nutrisense_ai/widgets/gradient_scaffold.dart';
import 'package:nutrisense_ai/core/app_theme.dart';
import 'package:flutter/services.dart';

class ActivityScreen extends ConsumerWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).value;
    final todayActivities = ref.watch(todayActivitiesProvider);
    final totalDuration = ref.watch(totalDurationTodayProvider);
    final totalBurned = ref.watch(totalCaloriesBurnedTodayProvider);
    final activityGoal = profile?.activityGoalMinutes ?? 60;

    final userName = profile?.name ?? "";
    final initials =
        userName.isNotEmpty
            ? userName
                .split(' ')
                .map((w) => w.isNotEmpty ? w[0] : '')
                .take(2)
                .join()
                .toUpperCase()
            : "?";

    return GradientScaffold(
      primaryColor: AppTheme.primaryColor,
      body: todayActivities.when(
        data:
            (activities) => ListView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 120),
              children: [
                _buildHeader(context, initials),
                const SizedBox(height: 32),
                _buildPremiumProgressCard(context, totalDuration, activityGoal),
                const SizedBox(height: 32),
                _buildStatsGrid(context, activities.length, totalDuration, totalBurned),
                const SizedBox(height: 48),
                Text(
                  "QUICK LOG ⚡",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: Theme.of(context).brightness == Brightness.dark 
                        ? Colors.white.withOpacity(0.5) 
                        : AppTheme.textSecondary,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                _buildActivityGrid(context, ref),
                if (activities.isNotEmpty) ...[
                  const SizedBox(height: 48),
                  Text(
                    "RECENT EFFORTS 🏆",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Theme.of(context).brightness == Brightness.dark 
                          ? Colors.white.withOpacity(0.5) 
                          : AppTheme.textSecondary,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...activities.reversed.map(
                    (a) => _buildActivityLogItem(context, ref, a),
                  ),
                ],
              ],
            ),
        loading:
            () => const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor),
            ),
        error:
            (err, _) => Center(
              child: Text(
                "Error: $err",
                style: const TextStyle(color: AppTheme.textPrimary),
              ),
            ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String initials) {
    final hour = DateTime.now().hour;
    String quote = "Consistency is key.";
    if (hour < 12)
      quote = "Ignite your metabolism early ⚡";
    else if (hour < 18)
      quote = "Keep the momentum going strong!";
    else
      quote = "Perfect time for a light cooldown.";

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Colors.white24,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: AppTheme.textPrimary,
                  size: 18,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "ACTIVITY HUB",
                  style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark 
                        ? Colors.white.withOpacity(0.5) 
                        : AppTheme.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
                Text(
                  "Push Your Limits 🏃",
                  style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark 
                        ? Colors.white 
                        : AppTheme.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                  ),
                ),
                Text(
                  quote,
                  style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark 
                        ? Colors.white70 
                        : AppTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppTheme.textSecondary.withOpacity(0.1),
              width: 2,
            ),
          ),
          child: CircleAvatar(
            radius: 20,
            backgroundColor: AppTheme.textPrimary.withOpacity(0.05),
            child: Text(
              initials,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w900,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPremiumProgressCard(BuildContext context, int done, int goal) {
    final remaining = (goal - done).clamp(0, goal);
    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              GoalRing(
                consumed: done,
                goal: goal,
                color: AppTheme.primaryColor,
                size: 180,
                strokeWidth: 16,
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "$done",
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                      color: Theme.of(context).brightness == Brightness.dark 
                          ? Colors.white 
                          : AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    "MINUTES",
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: Theme.of(context).brightness == Brightness.dark 
                          ? Colors.white.withOpacity(0.5) 
                          : AppTheme.textSecondary,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildSimpleStat(context, "$remaining", "MIN LEFT"),
              Container(
                width: 1,
                height: 20,
                color: AppTheme.textSecondary.withOpacity(0.1),
              ),
              _buildSimpleStat(context, "$goal", "TOTAL GOAL"),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDuration(int minutes) {
    if (minutes < 60) return "${minutes}m";
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? "${h}h" : "${h}h ${m}m";
  }

  Widget _buildSimpleStat(BuildContext context, String val, String label) {
    return Column(
      children: [
        Text(
          val,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: Theme.of(context).brightness == Brightness.dark 
                ? Colors.white 
                : AppTheme.textPrimary,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w900,
            color: Theme.of(context).brightness == Brightness.dark 
                ? Colors.white.withOpacity(0.5) 
                : AppTheme.textSecondary,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildStatsGrid(BuildContext context, int count, int duration, int calories) {
    return Row(
      children: [
        Expanded(
          child: _buildGlassStat(
            context,
            LucideIcons.listTodo,
            "$count",
            "TASKS",
            AppTheme.primaryColor,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildGlassStat(
            context,
            LucideIcons.clock,
            _formatDuration(duration),
            "DURATION",
            const Color(0xFF6C5CE7),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildGlassStat(
            context,
            LucideIcons.flame,
            "$calories",
            "BURNED",
            const Color(0xFFE17055),
          ),
        ),
      ],
    );
  }

  Widget _buildGlassStat(
    BuildContext context,
    IconData icon,
    String value,
    String label,
    Color color,
  ) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: Theme.of(context).brightness == Brightness.dark 
                  ? Colors.white 
                  : AppTheme.textPrimary,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.w900,
              color: Theme.of(context).brightness == Brightness.dark 
                  ? Colors.white.withOpacity(0.5) 
                  : AppTheme.textSecondary,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityGrid(BuildContext context, WidgetRef ref) {
    final activities = [
      _ActivityDef(
        icon: LucideIcons.footprints,
        title: "Walking",
        metFactor: 3.5,
        color: AppTheme.primaryColor,
      ),
      _ActivityDef(
        icon: LucideIcons.play,
        title: "Running",
        metFactor: 8.0,
        color: const Color(0xFFEE5253),
      ),
      _ActivityDef(
        icon: LucideIcons.bike,
        title: "Cycling",
        metFactor: 6.0,
        color: const Color(0xFF00B894),
      ),
      _ActivityDef(
        icon: LucideIcons.waves,
        title: "Swimming",
        metFactor: 7.0,
        color: const Color(0xFF0984E3),
      ),
      _ActivityDef(
        icon: LucideIcons.flower,
        title: "Yoga",
        metFactor: 3.0,
        color: const Color(0xFF6C5CE7),
      ),
      _ActivityDef(
        icon: LucideIcons.dumbbell,
        title: "Gym",
        metFactor: 5.0,
        color: const Color(0xFF2D3436),
      ),
    ];

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 0.9,
      children:
          activities.map((a) => _buildActivityTile(context, ref, a)).toList(),
    );
  }

  Widget _buildActivityTile(
    BuildContext context,
    WidgetRef ref,
    _ActivityDef activity,
  ) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.mediumImpact();
        _showDurationDialog(context, ref, activity);
      },
      child: GlassCard(
        padding: EdgeInsets.zero,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                activity.color.withOpacity(0.12),
                activity.color.withOpacity(0.04),
              ],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(activity.icon, color: activity.color, size: 28),
              const SizedBox(height: 10),
              Text(
                activity.title,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  color: Theme.of(context).brightness == Brightness.dark 
                      ? Colors.white 
                      : AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDurationDialog(
    BuildContext context,
    WidgetRef ref,
    _ActivityDef activity,
  ) {
    final hourCtrl = TextEditingController(text: "0");
    final minuteCtrl = TextEditingController(text: "30");
    final profile = ref.read(userProfileProvider).value;
    final weight = profile?.weightKg ?? 70;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (ctx) => Container(
            padding: EdgeInsets.fromLTRB(
              24,
              24,
              24,
              MediaQuery.of(ctx).viewInsets.bottom + 100,
            ), // Increased safe padding
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark 
                  ? const Color(0xFF1E293B) 
                  : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(activity.icon, color: activity.color, size: 24),
                    const SizedBox(width: 12),
                    Text(
                      "Log ${activity.title}",
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Theme.of(context).brightness == Brightness.dark 
                            ? Colors.white 
                            : AppTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: hourCtrl,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                        decoration: InputDecoration(
                          labelText: "HOURS",
                          labelStyle: TextStyle(
                            color: Theme.of(context).brightness == Brightness.dark 
                                ? Colors.white70 
                                : AppTheme.textSecondary,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                          filled: true,
                          fillColor: Theme.of(context).brightness == Brightness.dark 
                              ? Colors.white.withOpacity(0.05) 
                              : AppTheme.textPrimary.withOpacity(0.05),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      ":",
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: minuteCtrl,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                        decoration: InputDecoration(
                          labelText: "MINUTES",
                          labelStyle: TextStyle(
                            color: Theme.of(context).brightness == Brightness.dark 
                                ? Colors.white70 
                                : AppTheme.textSecondary,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                          filled: true,
                          fillColor: Theme.of(context).brightness == Brightness.dark 
                              ? Colors.white.withOpacity(0.05) 
                              : AppTheme.textPrimary.withOpacity(0.05),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () {
                      final h = int.tryParse(hourCtrl.text) ?? 0;
                      final m = int.tryParse(minuteCtrl.text) ?? 0;
                      final totalMinutes = (h * 60) + m;
                      
                      if (totalMinutes <= 0) return;
                      final caloriesBurned =
                          ((activity.metFactor * weight * 3.5) / 200 * totalMinutes)
                              .round();
                      final entry = ActivityEntry(
                        type: activity.title,
                        durationMinutes: totalMinutes,
                        caloriesBurned: caloriesBurned,
                      );
                      ref.read(activityControllerProvider).addActivity(entry);
                      HapticFeedback.heavyImpact();
                      Navigator.pop(ctx);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: activity.color,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      "SAVE WORKOUT",
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  Widget _buildActivityLogItem(
    BuildContext context,
    WidgetRef ref,
    ActivityEntry entry,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Dismissible(
        key: Key(entry.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          decoration: BoxDecoration(
            color: Colors.redAccent.withOpacity(0.8),
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Icon(LucideIcons.trash2, color: Colors.white),
        ),
        onDismissed: (_) {
          HapticFeedback.lightImpact();
          ref.read(activityControllerProvider).removeActivity(entry.id);
        },
        child: GlassCard(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.zap,
                  color: Colors.orangeAccent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.type,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: Theme.of(context).brightness == Brightness.dark 
                            ? Colors.white 
                            : AppTheme.textPrimary,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      "${_formatDuration(entry.durationMinutes)} • ${entry.caloriesBurned} calories",
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).brightness == Brightness.dark 
                            ? Colors.white70 
                            : AppTheme.textSecondary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                color: AppTheme.textSecondary.withOpacity(0.2),
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityDef {
  final IconData icon;
  final String title;
  final double metFactor;
  final Color color;
  _ActivityDef({
    required this.icon,
    required this.title,
    required this.metFactor,
    required this.color,
  });
}
