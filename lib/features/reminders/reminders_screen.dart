import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nutrisense_ai/widgets/glass_card.dart';
import 'package:nutrisense_ai/services/reminder_provider.dart';
import 'package:nutrisense_ai/services/notification_service.dart';
import 'package:nutrisense_ai/models/reminder_entry.dart';
import 'package:nutrisense_ai/widgets/gradient_scaffold.dart';
import 'package:flutter/services.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  bool _isExactAlarmEnabled = true;
  bool _isBatteryOptimizationDisabled = true;
  String? _selectedCategoryFilter;
  bool _hideProactiveNudge = false;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    final alarmsEnabled =
        await NotificationService.isExactAlarmPermissionGranted();
    final batteryDisabled =
        await NotificationService.isBatteryOptimizationDisabled();
    if (mounted) {
      setState(() {
        _isExactAlarmEnabled = alarmsEnabled;
        _isBatteryOptimizationDisabled = batteryDisabled;
      });
    }
  }

  String _formatStoredTime(String storedTime, BuildContext context) {
    try {
      final parts = storedTime.split(':');
      final tod = TimeOfDay(
        hour: int.parse(parts[0]),
        minute: int.parse(parts[1]),
      );
      return tod.format(context);
    } catch (_) {
      return storedTime;
    }
  }

  String _toStorageFormat(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final remindersAsync = ref.watch(remindersProvider);

    return GradientScaffold(
      primaryColor: const Color(0xFFC24664), // COSMIC PINK
      body: remindersAsync.when(
        data: (reminders) {
          if (reminders.isEmpty) {
            Future.microtask(
              () => ref.read(reminderControllerProvider).seedDefaultReminders(),
            );
          }

          return RefreshIndicator(
            onRefresh: _checkPermissions,
            child: AnimationLimiter(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 32,
                ),
                children: AnimationConfiguration.toStaggeredList(
                  duration: const Duration(milliseconds: 600),
                  childAnimationBuilder:
                      (widget) => SlideAnimation(
                        verticalOffset: 50.0,
                        child: FadeInAnimation(child: widget),
                      ),
                  children: [
                    _buildHeader(context),
                    const SizedBox(height: 12),
                    _buildSummaryStats(reminders),
                    const SizedBox(height: 28),
                    _buildSystemStatusCard(context),
                    _buildBatteryOptimizationCard(context),

                    Text(
                      "Categories",
                      style: TextStyle(
                        color: Theme.of(context).brightness == Brightness.dark 
                            ? Colors.white 
                            : Colors.black87,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildCategoryGrid(),

                    if (!_hideProactiveNudge) ...[
                      const SizedBox(height: 32),
                      _buildProactiveNudge(),
                    ],

                    const SizedBox(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "My Reminders",
                          style: TextStyle(
                            color: Theme.of(context).brightness == Brightness.dark 
                                ? Colors.white 
                                : Colors.black87,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Text(
                          "${reminders.length} total",
                          style: const TextStyle(
                            color: Colors.black45,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: const BoxDecoration(
                            color: Color(0xFF7CB342),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          "Active",
                          style: TextStyle(
                            color: Colors.black54,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ...reminders
                        .where((r) => _selectedCategoryFilter == null || _selectedCategoryFilter == 'smart' || r.iconName == _selectedCategoryFilter)
                        .map((r) => _buildReminderItem(context, r)),
                    const SizedBox(height: 120),
                  ],
                ),
              ),
            ),
          );
        },
        loading:
            () => const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
        error:
            (err, _) => Center(
              child: Text(
                "Error: $err",
                style: const TextStyle(color: Colors.white),
              ),
            ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "HEALTH TRACKER",
                style: TextStyle(
                  color: Color(
                    0x99FFFFFF,
                  ), // Removed .withOpacity to allow const
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),
              SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    "Reminders",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(width: 8),
                  Text("🔔", style: TextStyle(fontSize: 28)),
                ],
              ),
              SizedBox(height: 4),
              Text(
                "Manage your health alerts",
                style: TextStyle(
                  color: Color(
                    0xCCFFFFFF,
                  ), // Removed .withOpacity to allow const
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        _buildActionIcon(
          onTap: () async {
            HapticFeedback.lightImpact();
            await NotificationService.showTestNotification();
          },
          icon: LucideIcons.bell,
          color: Colors.white.withOpacity(0.15),
        ),
        const SizedBox(width: 10),
        _buildActionIcon(
          onTap: () async {
            HapticFeedback.lightImpact();
            await NotificationService.scheduleTestNotification();
          },
          icon: LucideIcons.clock,
          color: Colors.white.withOpacity(0.25),
        ),
        const SizedBox(width: 10),
        _buildActionIcon(
          onTap: () {
            HapticFeedback.mediumImpact();
            _showAddReminderDialog(context);
          },
          icon: LucideIcons.plus,
          color: const Color(0xFFC24664),
          iconSize: 26,
        ),
      ],
    );
  }

  Widget _buildSummaryStats(List<ReminderEntry> reminders) {
    final activeCount = reminders.where((r) => r.isActive).length;
    final types = reminders.map((r) => r.iconName).toSet().length;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildStatChip("${reminders.length} Total"),
          const SizedBox(width: 8),
          _buildStatChip("$activeCount Active"),
          const SizedBox(width: 8),
          _buildStatChip("$types Types"),
        ],
      ),
    );
  }

  Widget _buildStatChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildCategoryGrid() {
    final cats = [
      {'icon': '💊', 'title': 'Medicine', 'sub': 'Schedules', 'color': const Color(0xFFE57373), 'id': 'medicine'},
      {'icon': '💧', 'title': 'Hydration', 'sub': 'Water Tracking', 'color': const Color(0xFF81D4FA), 'id': 'water'},
      {'icon': '🥗', 'title': 'Nutrition', 'sub': 'Meal Timings', 'color': const Color(0xFFAED581), 'id': 'meal'},
      {'icon': '🤖', 'title': 'Smart AI', 'sub': 'Dynamic Alerts', 'color': const Color(0xFFB39DDB), 'id': 'smart'},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: cats.map((c) {
          final isSelected = _selectedCategoryFilter == c['id'];
          final color = c['color'] as Color;
          return GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              if (c['id'] == 'smart') {
                _showSmartAiDialog(context);
                return;
              }
              setState(() {
                if (isSelected) {
                  _selectedCategoryFilter = null; // Toggle off
                } else {
                  _selectedCategoryFilter = c['id'] as String;
                }
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 140,
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isSelected ? [color, color.withOpacity(0.7)] : [color.withOpacity(0.2), color.withOpacity(0.1)],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isSelected ? color.withOpacity(0.5) : color.withOpacity(0.2),
                  width: isSelected ? 2 : 1,
                ),
                boxShadow: isSelected ? [
                  BoxShadow(
                    color: color.withOpacity(0.4),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ] : [],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c['icon'] as String, style: const TextStyle(fontSize: 32)),
                  const SizedBox(height: 24),
                  Text(
                    c['title'] as String,
                    style: TextStyle(
                      color: isSelected 
                          ? Colors.white 
                          : (Theme.of(context).brightness == Brightness.dark 
                              ? Colors.white 
                              : Colors.black87),
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    c['sub'] as String,
                    style: TextStyle(
                      color: isSelected 
                          ? Colors.white.withOpacity(0.8) 
                          : (Theme.of(context).brightness == Brightness.dark 
                              ? Colors.white70 
                              : Colors.black54),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildProactiveNudge() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark 
            ? Colors.red.withOpacity(0.12) 
            : const Color(0xFFFFEBEE).withOpacity(0.5),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isDark 
              ? Colors.red.withOpacity(0.2) 
              : const Color(0xFFFFCDD2).withOpacity(0.5)
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              LucideIcons.droplets,
              color: Color(0xFF42A5F5),
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "You missed water intake today 💧",
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFB71C1C),
                    fontSize: 14,
                  ),
                ),
                Text(
                  "Stay hydrated for better health",
                  style: TextStyle(
                    color: Colors.black45,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              GestureDetector(
                onTap: () {
                   HapticFeedback.lightImpact();
                   setState(() => _hideProactiveNudge = true);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.black.withOpacity(0.1)),
                  ),
                  child: const Text(
                    "✓ Done",
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => _showAddReminderDialog(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE57373),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    "Set alert",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionIcon({
    required VoidCallback onTap,
    required IconData icon,
    required Color color,
    double iconSize = 20,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.2)),
            ),
            child: Icon(icon, color: Colors.white, size: iconSize),
          ),
        ),
      ),
    );
  }

  Widget _buildSystemStatusCard(BuildContext context) {
    if (_isExactAlarmEnabled) return const SizedBox.shrink();
    return _buildStatusWarning(
      title: "Exact Alarms Blocked",
      desc:
          "Android is blocking precision metabolic alerts. Timing may be inaccurate.",
      btnText: "FIX SYSTEM SETTINGS",
      onTap: () => NotificationService.openNotificationSettings(),
      color: Colors.amber,
    );
  }

  Widget _buildBatteryOptimizationCard(BuildContext context) {
    if (_isBatteryOptimizationDisabled) return const SizedBox.shrink();
    return _buildStatusWarning(
      title: "Battery Optimization Active",
      desc:
          "System may suppress nutrition alerts to save power. Reliability is reduced.",
      btnText: "DISABLE OPTIMIZATION",
      onTap: () => NotificationService.requestDisableBatteryOptimization(),
      color: Colors.blue,
    );
  }

  Widget _buildStatusWarning({
    required String title,
    required String desc,
    required String btnText,
    required VoidCallback onTap,
    required MaterialColor color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.shade900.withOpacity(0.8),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.shade400.withOpacity(0.5), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.shade900.withOpacity(0.3),
            blurRadius: 20,
            spreadRadius: -5,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(LucideIcons.triangleAlert, color: color.shade200, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            desc,
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withOpacity(0.8),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: onTap,
              style: TextButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(0.2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text(
                btnText,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getIconForName(String name) {
    switch (name) {
      case 'water':
        return LucideIcons.droplets;
      case 'meal':
        return LucideIcons.utensils;
      case 'medicine':
        return LucideIcons.pill;
      case 'sleep':
        return LucideIcons.moon;
      case 'exercise':
        return LucideIcons.dumbbell;
      default:
        return LucideIcons.bell;
    }
  }

  Widget _buildReminderItem(BuildContext context, ReminderEntry reminder) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Dismissible(
        key: Key(reminder.id),
        direction: DismissDirection.endToStart,
        onDismissed: (_) {
          HapticFeedback.heavyImpact();
          ref.read(reminderControllerProvider).removeReminder(reminder.id);
        },
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          decoration: BoxDecoration(
            color: Colors.red.shade900.withOpacity(0.8),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.trash2, color: Colors.white, size: 28),
              SizedBox(height: 4),
              Text(
                "DELETE",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
        child: GlassCard(
          child: InkWell(
            onLongPress: () {
              HapticFeedback.vibrate();
              ref.read(reminderControllerProvider).removeReminder(reminder.id);
            },
            onTap: () => HapticFeedback.selectionClick(),
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFFC24664).withOpacity(0.3),
                              const Color(0xFFC24664).withOpacity(0.1),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                          ),
                        ),
                        child: Icon(
                          _getIconForName(reminder.iconName),
                          color: const Color(0xFFC24664),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              reminder.title,
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: Theme.of(context).brightness == Brightness.dark 
                                    ? Colors.white 
                                    : Colors.black87,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              reminder.subtitle,
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).brightness == Brightness.dark 
                                    ? Colors.white70 
                                    : Colors.black54,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _formatStoredTime(reminder.time, context),
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 20,
                              color: Theme.of(context).brightness == Brightness.dark 
                                  ? Colors.white 
                                  : Colors.black87,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              _buildCardAction(
                                icon: LucideIcons.pencil,
                                onTap: () {
                                  HapticFeedback.mediumImpact();
                                  _showAddReminderDialog(context, existing: reminder);
                                },
                              ),
                              const SizedBox(width: 8),
                              _buildCardAction(
                                icon: LucideIcons.trash2,
                                onTap: () {
                                  HapticFeedback.heavyImpact();
                                  ref
                                      .read(reminderControllerProvider)
                                      .removeReminder(reminder.id);
                                },
                                isDelete: true,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFC24664).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          reminder.iconName.toUpperCase(),
                          style: const TextStyle(
                            color: Color(0xFFC24664),
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      const Text(
                        "Weekly",
                        style: TextStyle(
                          color: Colors.black26,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCardAction({
    required IconData icon,
    required VoidCallback onTap,
    bool isDelete = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color:
              isDelete
                  ? Colors.red.withOpacity(0.1)
                  : (Theme.of(context).brightness == Brightness.dark 
                      ? Colors.white.withOpacity(0.1) 
                      : Colors.black.withOpacity(0.05)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 14,
          color: isDelete 
              ? Colors.redAccent 
              : (Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.black54),
        ),
      ),
    );
  }

  void _showAddReminderDialog(BuildContext context, {ReminderEntry? existing}) {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final subtitleCtrl = TextEditingController(text: existing?.subtitle ?? '');
    String selectedIcon = existing?.iconName ?? 'bell';
    
    TimeOfDay selectedTime;
    if (existing != null) {
      final parts = existing.time.split(':');
      selectedTime = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    } else {
      selectedTime = TimeOfDay.now();
    }

    final iconOptions = [
      'water',
      'meal',
      'medicine',
      'sleep',
      'exercise',
      'bell',
    ];
    final iconLabels = [
      'Water',
      'Meal',
      'Medicine',
      'Sleep',
      'Exercise',
      'Other',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (ctx) => StatefulBuilder(
            builder:
                (ctx, setModalState) => Container(
                  padding: EdgeInsets.fromLTRB(
                    28,
                    20,
                    28,
                    MediaQuery.of(ctx).viewInsets.bottom + 48,
                  ),
                  decoration: const BoxDecoration(
                    color: Color(0xFF1E1E2C),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(40),
                    ),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 46,
                            height: 5,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                        Text(
                          existing != null ? "Edit Alert 🔔" : "New Metabolic Alert 🔔",
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 24),
                        _buildInput(
                          controller: titleCtrl,
                          hint: "Reminder Title",
                          icon: LucideIcons.type,
                        ),
                        const SizedBox(height: 16),
                        _buildInput(
                          controller: subtitleCtrl,
                          hint: "Description",
                          icon: LucideIcons.textQuote,
                        ),
                        const SizedBox(height: 28),
                        const Text(
                          "CATEGORY",
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 11,
                            color: Colors.white70,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: List.generate(iconOptions.length, (i) {
                              final isSelected = selectedIcon == iconOptions[i];
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: InkWell(
                                  onTap:
                                      () => setModalState(
                                        () => selectedIcon = iconOptions[i],
                                      ),
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          isSelected
                                              ? const Color(0xFFC24664)
                                              : Colors.white.withOpacity(0.05),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color:
                                            isSelected
                                                ? Colors.white.withOpacity(0.3)
                                                : Colors.white.withOpacity(0.1),
                                      ),
                                    ),
                                    child: Text(
                                      iconLabels[i],
                                      style: TextStyle(
                                        color:
                                            isSelected
                                                ? Colors.white
                                                : Colors.white70,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                        const SizedBox(height: 28),
                        const Text(
                          "SCHEDULE",
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 11,
                            color: Colors.white70,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: () async {
                            HapticFeedback.lightImpact();
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: selectedTime,
                            );
                            if (picked != null)
                              setModalState(() => selectedTime = picked);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 20,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.1),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  LucideIcons.clock,
                                  color: Color(0xFFC24664),
                                  size: 24,
                                ),
                                const SizedBox(width: 16),
                                Text(
                                  selectedTime.format(ctx),
                                  style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 40),
                        // FIXED CONTAINER TO CLEAR NAVBAR
                        Container(
                          margin: EdgeInsets.only(
                            bottom: MediaQuery.of(ctx).padding.bottom + 40,
                          ),
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFC24664).withOpacity(0.4),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: () {
                              if (titleCtrl.text.isEmpty) return;
                              HapticFeedback.heavyImpact();

                              final reminder = existing != null
                                  ? existing.copyWith(
                                      title: titleCtrl.text,
                                      subtitle: subtitleCtrl.text,
                                      time: _toStorageFormat(selectedTime),
                                      iconName: selectedIcon,
                                    )
                                  : ReminderEntry(
                                      title: titleCtrl.text,
                                      subtitle: subtitleCtrl.text,
                                      time: _toStorageFormat(selectedTime),
                                      iconName: selectedIcon,
                                      isActive: true, // Auto-activate on create
                                    );

                              // 1. CLOSE PANEL INSTANTLY (Non-blocking)
                              if (context.mounted) {
                                Navigator.pop(context);
                              }

                              // 2. RUN HEAVY WORK IN BACKGROUND (Fire and Forget)
                              Future(() async {
                                await ref
                                    .read(reminderControllerProvider)
                                    .addReminder(reminder);

                                // 3. SHOW CONFIRMATION AFTER EXIT
                                if (context.mounted) {
                                  Future.delayed(
                                    const Duration(milliseconds: 300),
                                    () {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: const Text(
                                              "Metabolic Alert Active 🔔",
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                            backgroundColor: const Color(
                                              0xFFC24664,
                                            ),
                                            behavior: SnackBarBehavior.floating,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                            ),
                                            duration: const Duration(
                                              seconds: 2,
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                  );
                                }
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFC24664),
                              padding: const EdgeInsets.symmetric(vertical: 30),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              elevation: 0,
                            ),
                            child: Text(
                              existing != null ? "SAVE CHANGES 🔔" : "ACTIVATE ALERT 🔔",
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                color: Colors.white,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ),
    );
  }

  Widget _buildInput({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
  }) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
        prefixIcon: Icon(icon, color: Colors.white.withOpacity(0.5), size: 20),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 20),
      ),
    );
  } // Added closing brace for _buildInput

  void _showSmartAiDialog(BuildContext context) {
    final now = TimeOfDay.now();
    final suggestions = <ReminderEntry>[];
    
    // Suggestion 1: 1 Hour from now (Activity)
    final h1 = (now.hour + 1) % 24;
    suggestions.add(ReminderEntry(
      title: "Metabolic Focus Spike ⚡",
      subtitle: "AI suggests a short burst of activity.",
      time: _toStorageFormat(TimeOfDay(hour: h1, minute: now.minute)),
      iconName: 'exercise',
      isActive: true,
    ));

    // Suggestion 2: 3 Hours from now (Hydration)
    final h2 = (now.hour + 3) % 24;
    suggestions.add(ReminderEntry(
      title: "Hydration Optimization 💧",
      subtitle: "Optimal time for a 500ml water intake.",
      time: _toStorageFormat(TimeOfDay(hour: h2, minute: 0)),
      iconName: 'water',
      isActive: true,
    ));

    // Suggestion 3: 8 Hours from now (Recovery)
    final h3 = (now.hour + 8) % 24;
    suggestions.add(ReminderEntry(
      title: "Recovery Protocol 🌙",
      subtitle: "Begin your evening wind-down routine.",
      time: _toStorageFormat(TimeOfDay(hour: h3, minute: 30)),
      iconName: 'sleep',
      isActive: true,
    ));

    final Set<int> selectedIndices = {0, 1}; // Pre-select first two

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          padding: EdgeInsets.fromLTRB(28, 20, 28, MediaQuery.of(ctx).viewInsets.bottom + 48),
          decoration: const BoxDecoration(
            color: Color(0xFF1E1E2C), // Deep premium background matched to other modals
            borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 46, height: 5,
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    const Icon(LucideIcons.bot, color: Color(0xFFB39DDB), size: 32),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        "Smart AI Protocol 🤖",
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  "Based on your current circadian rhythm, AI suggests these optimal alerts:",
                  style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 32),
                ...List.generate(suggestions.length, (i) {
                  final sug = suggestions[i];
                  final isSelected = selectedIndices.contains(i);
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      setModalState(() {
                        if (isSelected) selectedIndices.remove(i);
                        else selectedIndices.add(i);
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFB39DDB).withOpacity(0.15) : Colors.white.withOpacity(0.05),
                        border: Border.all(color: isSelected ? const Color(0xFFB39DDB) : Colors.white.withOpacity(0.1)),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFFB39DDB) : Colors.white.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(_getIconForName(sug.iconName), color: isSelected ? Colors.white : Colors.white54, size: 20),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(sug.title, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
                                const SizedBox(height: 4),
                                Text(sug.subtitle, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12, height: 1.3)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _formatStoredTime(sug.time, context),
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.white),
                              ),
                              const SizedBox(height: 8),
                              Icon(
                                isSelected ? LucideIcons.circleCheck : LucideIcons.circle,
                                color: isSelected ? const Color(0xFFB39DDB) : Colors.white.withOpacity(0.3),
                                size: 20,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 32),
                Container(
                  margin: EdgeInsets.only(
                    bottom: MediaQuery.of(ctx).padding.bottom + 80, // Higher margin to clear navbar
                  ),
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: selectedIndices.isEmpty ? null : () {
                      HapticFeedback.heavyImpact();
                      if (context.mounted) Navigator.pop(context);

                      Future(() async {
                        for (final index in selectedIndices) {
                           // Ensure unique IDs upon injection
                           final newReminder = ReminderEntry(
                             title: suggestions[index].title,
                             subtitle: suggestions[index].subtitle,
                             time: suggestions[index].time,
                             iconName: suggestions[index].iconName,
                             isActive: suggestions[index].isActive,
                           );
                           await ref.read(reminderControllerProvider).addReminder(newReminder);
                        }
                        if (context.mounted) {
                           ScaffoldMessenger.of(context).showSnackBar(
                             SnackBar(
                               content: Text(
                                 "Activated ${selectedIndices.length} AI Alerts 🤖",
                                 style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                               ),
                               backgroundColor: const Color(0xFFB39DDB),
                               behavior: SnackBarBehavior.floating,
                               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                               duration: const Duration(seconds: 2),
                             )
                           );
                        }
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFB39DDB),
                      disabledBackgroundColor: Colors.white.withOpacity(0.1),
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      elevation: 0,
                    ),
                    child: Text(
                      "ACTIVATE SELECTED (${selectedIndices.length})",
                      style: TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 15,
                        color: selectedIndices.isEmpty ? Colors.white30 : Colors.white,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
