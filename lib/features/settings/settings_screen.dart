import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutrisense_ai/core/app_theme.dart';
import 'package:nutrisense_ai/widgets/gradient_scaffold.dart';
import 'package:nutrisense_ai/widgets/glass_card.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nutrisense_ai/models/user_profile.dart';
import 'package:nutrisense_ai/services/profile_provider.dart';
import 'package:nutrisense_ai/services/auth_provider.dart';
import 'package:nutrisense_ai/services/theme_service.dart';
import 'package:nutrisense_ai/features/reminders/reminders_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider).value;
    final themeMode = ref.watch(themeProvider);
    final isDark = themeMode == ThemeMode.dark;

    return GradientScaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _buildPremiumHeader(context, profile),
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SectionHeader("SYSTEM MODALITY"),
                const SizedBox(height: 16),
                _buildThemeToggle(context, isDark),
                const SizedBox(height: 32),
                
                const _SectionHeader("HEALTH TARGETS"),
                const SizedBox(height: 16),
                _buildGoalCard(
                  context,
                  LucideIcons.zap,
                  "Daily Calories",
                  "${profile?.dailyCalorieGoal ?? 2000} kcal",
                  const Color(0xFFF9CA24),
                  () => _showGoalEditDialog(
                    "Calories",
                    profile?.dailyCalorieGoal ?? 2000,
                    1200,
                    5000,
                    "kcal",
                  ),
                ),
                _buildGoalCard(
                  context,
                  LucideIcons.droplets,
                  "Daily Water",
                  "${profile?.dailyHydrationGoalMl ?? 2000} ml",
                  const Color(0xFF0984E3),
                  () => _showGoalEditDialog(
                    "Hydration",
                    profile?.dailyHydrationGoalMl ?? 2000,
                    1000,
                    4000,
                    "ml",
                  ),
                ),
                const SizedBox(height: 32),
                const _SectionHeader("APP SETTINGS"),
                const SizedBox(height: 16),
                _buildSettingItem(
                  context,
                  LucideIcons.user,
                  "Edit Profile",
                  "Name, weight, and height",
                  () => _showEditProfileSheet(context, profile),
                ),
                _buildSettingItem(
                  context,
                  LucideIcons.bell,
                  "Notifications",
                  "Reminder settings",
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RemindersScreen()),
                  ),
                ),

                const SizedBox(height: 48),
                _buildSignOutButton(context),
                const SizedBox(height: 24),
                Center(
                  child: Text(
                    "VERSION 1.2.0-BETA • GUIDO",
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textSecondary.withOpacity(0.5),
                      letterSpacing: 1.5,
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

  void _showGoalEditDialog(
    String title,
    int current,
    double min,
    double max,
    String unit,
  ) {
    double tempValue = current.toDouble();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setModalState) => Container(
                  padding: const EdgeInsets.fromLTRB(
                    32,
                    24,
                    32,
                    140,
                  ), // Massive bottom padding to clear floating nav
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(35),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white24 : Colors.grey[300],
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        "Adjust $title",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: theme.textTheme.titleLarge?.color,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Set your daily $title target in $unit",
                        style: TextStyle(
                          color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7),
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        "${tempValue.toInt()} $unit",
                        style: TextStyle(
                          fontSize: 42,
                          fontWeight: FontWeight.w900,
                          color: theme.primaryColor,
                        ),
                      ),
                      Slider(
                        value: tempValue,
                        min: min,
                        max: max,
                        activeColor: theme.primaryColor,
                        onChanged: (val) {
                          if (val.toInt() != tempValue.toInt()) {
                            HapticFeedback.selectionClick();
                          }
                          setModalState(() => tempValue = val);
                        },
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () async {
                            HapticFeedback.heavyImpact();
                            final profile = ref.read(userProfileProvider).value;
                            if (profile != null) {
                              final updated =
                                  title == "Calories"
                                      ? profile.copyWith(
                                        dailyCalorieGoal: tempValue.toInt(),
                                      )
                                      : profile.copyWith(
                                        dailyHydrationGoalMl: tempValue.toInt(),
                                      );
                              await ref
                                  .read(profileControllerProvider)
                                  .saveProfile(updated);
                            }
                            Navigator.pop(context);
                          },
                          child: const Text("Update Target"),
                        ),
                      ),
                    ],
                  ),
                ),
          ),
    );
  }

  Widget _buildGoalCard(
    BuildContext context,
    IconData icon,
    String title,
    String value,
    Color color,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.mediumImpact();
          onTap();
        },
        child: GlassCard(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 16),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              const Spacer(),
              Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  color: Theme.of(context).textTheme.titleLarge?.color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSignOutButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
          foregroundColor: Theme.of(context).primaryColor,
          elevation: 0,
        ),
        onPressed: () => _showSignOutDialog(context),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(LucideIcons.logOut, size: 18),
            SizedBox(width: 12),
            Text("Sign Out Securely"),
          ],
        ),
      ),
    );
  }

  void _showSignOutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            title: const Text(
              "Sign Out? 🧪",
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
            content: const Text(
              "Are you sure you want to exit the health laboratory session? Your daily data will remain synced.",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel"),
              ),
              TextButton(
                onPressed: () async {
                  await ref.read(authServiceProvider).logOut();
                  context.go('/login');
                },
                child: const Text(
                  "Sign Out",
                  style: TextStyle(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
    );
  }

  void _showEditProfileSheet(BuildContext context, UserProfile? profile) {
    if (profile == null) return;
    final nameController = TextEditingController(text: profile.name);
    final weightController = TextEditingController(
      text: profile.weightKg.toString(),
    );
    final heightController = TextEditingController(
      text: profile.heightCm.toString(),
    );

    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder:
          (context) => Container(
            padding: EdgeInsets.fromLTRB(
              32,
              24,
              32,
              MediaQuery.of(context).viewInsets.bottom +
                  140, // EXTREME PADDING to clear NAVBAR 💎
            ),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(35)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : Colors.grey[300],
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  "Bio-Identity 🧬",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: Theme.of(context).textTheme.titleLarge?.color,
                  ),
                ),
                Text(
                  "Update your physical lab metrics",
                  style: TextStyle(
                    color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 32),
                _buildEditField(
                  "Full Name",
                  nameController,
                  Icons.person_outline_rounded,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildEditField(
                        "Weight (kg)",
                        weightController,
                        Icons.monitor_weight_outlined,
                        isNumber: true,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildEditField(
                        "Height (cm)",
                        heightController,
                        Icons.height_rounded,
                        isNumber: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 98),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      HapticFeedback.heavyImpact();
                      final updated = profile.copyWith(
                        name: nameController.text,
                        weightKg:
                            double.tryParse(weightController.text) ??
                            profile.weightKg,
                        heightCm:
                            double.tryParse(heightController.text) ??
                            profile.heightCm,
                      );
                      await ref
                          .read(profileControllerProvider)
                          .saveProfile(updated);
                      Navigator.pop(context);
                    },
                    child: const Text("Save Bio-Data"),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  Widget _buildEditField(
    String label,
    TextEditingController controller,
    IconData icon, {
    bool isNumber = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7),
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: Theme.of(context).primaryColor, size: 20),
            filled: true,
            fillColor: Theme.of(context).primaryColor.withOpacity(0.05),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPremiumHeader(BuildContext context, UserProfile? profile) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(28, 64, 28, 40),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark 
              ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
              : [AppTheme.primaryColor, const Color(0xFFE1788D)],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "SYSTEM HUB",
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),
              GestureDetector(
                onTap: () => context.pop(),
                child: const Icon(LucideIcons.x, color: Colors.white, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Container(
                width: 65,
                height: 65,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withOpacity(0.5),
                    width: 2,
                  ),
                  image:
                      profile?.photoUrl != null && profile!.photoUrl!.isNotEmpty
                          ? DecorationImage(
                            image: NetworkImage(profile.photoUrl!),
                            fit: BoxFit.cover,
                          )
                          : null,
                ),
                child:
                    profile?.photoUrl != null && profile!.photoUrl!.isNotEmpty
                        ? null
                        : const Center(
                          child: Text("👤", style: TextStyle(fontSize: 32)),
                        ),
              ),
              const SizedBox(width: 20),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile?.name ?? "User",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                  Text(
                    profile?.email ?? "nutrisense.beta@clinical.ai",
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSettingItem(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          borderRadius: 16,
          child: Row(
            children: [
              Icon(icon, size: 20, color: AppTheme.primaryColor),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: Theme.of(context).textTheme.titleLarge?.color,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              const Icon(
                LucideIcons.chevronRight,
                size: 16,
                color: AppTheme.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
  Widget _buildThemeToggle(BuildContext context, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        borderRadius: 16,
        child: Row(
          children: [
            Icon(LucideIcons.moon, size: 20, color: Theme.of(context).primaryColor),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Obsidian Dark Mode",
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87,
                    ),
                  ),
                  Text(
                    "Switch to next-gen deep theme",
                    style: TextStyle(
                        fontSize: 12, 
                        fontWeight: FontWeight.w600, 
                        color: Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.black54),
                  ),
                ],
              ),
            ),
            Switch.adaptive(
              value: isDark,
              activeColor: Theme.of(context).primaryColor,
              onChanged: (val) {
                HapticFeedback.mediumImpact();
                ref.read(themeProvider.notifier).setThemeMode(val ? ThemeMode.dark : ThemeMode.light);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w900,
        color: Theme.of(context).brightness == Brightness.dark 
            ? Colors.white.withOpacity(0.5) 
            : AppTheme.textSecondary,
        letterSpacing: 1.5,
      ),
    );
  }
}
