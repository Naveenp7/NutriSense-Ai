import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:nutrisense_ai/services/auth_provider.dart';
import 'package:nutrisense_ai/services/profile_provider.dart';
import 'package:nutrisense_ai/services/theme_service.dart';
import 'package:nutrisense_ai/widgets/glass_card.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).value;
    final themeMode = ref.watch(themeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final theme = Theme.of(context);
    final photoUrl = profile?.photoUrl;
    final primaryColor = theme.primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: Text("Settings & Profile", style: TextStyle(fontWeight: FontWeight.w900, color: theme.textTheme.titleLarge?.color)),
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(LucideIcons.chevronLeft, color: theme.textTheme.titleLarge?.color),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark 
                ? [theme.primaryColor.withOpacity(0.1), theme.scaffoldBackgroundColor]
                : [const Color(0xFFFCE4EC), const Color(0xFFFDF2F5)],
            stops: const [0.0, 0.4],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.white,
                    backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
                    child: photoUrl == null
                        ? Icon(LucideIcons.user, size: 40, color: primaryColor)
                        : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: primaryColor, shape: BoxShape.circle),
                      child: const Icon(LucideIcons.camera, color: Colors.white, size: 16),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                profile?.name ?? "User",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: theme.textTheme.titleLarge?.color),
              ),
            ),
            const SizedBox(height: 32),
            Text(
              "PERSONAL DETAILS",
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: primaryColor, letterSpacing: 2.0),
            ),
            const SizedBox(height: 16),
            GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildSettingItem(LucideIcons.user, "Full Name", profile?.name ?? "Not set", context: context),
                  _buildSettingItem(LucideIcons.calendar, "Age", "${profile?.age ?? 0} years", context: context),
                  _buildSettingItem(LucideIcons.ruler, "Height", "${profile?.heightCm.toInt() ?? 0} cm", context: context),
                  _buildSettingItem(LucideIcons.weight, "Weight", "${profile?.weightKg.toInt() ?? 0} kg", context: context),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Text(
              "ACCOUNT",
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: primaryColor, letterSpacing: 2.0),
            ),
            const SizedBox(height: 16),
            GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                   _buildSettingItem(
                    LucideIcons.moon, 
                    "Obsidian Dark Mode", 
                    isDark ? "Active" : "Off", 
                    isSwitch: true, 
                    switchValue: isDark,
                    onSwitchChanged: (val) {
                      HapticFeedback.mediumImpact();
                      ref.read(themeProvider.notifier).setThemeMode(val ? ThemeMode.dark : ThemeMode.light);
                    },
                    context: context,
                  ),
                  _buildSettingItem(LucideIcons.bell, "Notifications", "Enabled", isSwitch: true, switchValue: true, context: context),
                  _buildSettingItem(LucideIcons.shield, "Privacy Policy", "View details", context: context),
                  _buildSettingItem(
                    LucideIcons.logOut,
                    "Logout",
                    "Sign out of account",
                    onTap: () async {
                      final confirmed = await _showLogoutDialog(context);
                      if (confirmed == true) {
                        await ref.read(authServiceProvider).logOut();
                      }
                    },
                    textColor: Colors.redAccent,
                    context: context,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingItem(
    IconData icon, 
    String title, 
    String value, {
    bool isSwitch = false, 
    bool switchValue = false,
    ValueChanged<bool>? onSwitchChanged,
    VoidCallback? onTap, 
    Color? textColor,
    required BuildContext context,
  }) {
    final theme = Theme.of(context);
    final iconColor = textColor ?? theme.textTheme.titleLarge?.color?.withOpacity(0.8) ?? Colors.black;
    final titleColor = textColor ?? theme.textTheme.titleLarge?.color ?? Colors.black;

    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: iconColor, size: 20),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: titleColor, fontSize: 15)),
      trailing: isSwitch
          ? Switch.adaptive(
              value: switchValue, 
              activeColor: theme.primaryColor, 
              onChanged: onSwitchChanged,
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(value, style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6), fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(width: 8),
                Icon(LucideIcons.chevronRight, size: 16, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.3)),
              ],
            ),
    );
  }

  Future<bool?> _showLogoutDialog(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Logout"),
        content: const Text("Are you sure you want to sign out?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Logout", style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }
}
