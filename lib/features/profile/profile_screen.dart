import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutrisense_ai/widgets/glass_card.dart';
import 'package:nutrisense_ai/widgets/gradient_scaffold.dart';
import 'package:nutrisense_ai/core/app_theme.dart';
import 'package:nutrisense_ai/services/profile_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    final user = FirebaseAuth.instance.currentUser;

    return GradientScaffold(
      body: profileAsync.when(
        data: (profile) => ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
          children: [
            _buildHeader(),
            const SizedBox(height: 32),
            _buildProfileCard(user, profile),
            const SizedBox(height: 32),
            const Text("HEALTH TARGETS", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppTheme.textSecondary, letterSpacing: 1.5)),
            const SizedBox(height: 16),
            _buildGoalItem("Daily Calories", "${profile?.dailyCalorieGoal ?? 2000} kcal", Icons.bolt_rounded, Colors.orange),
            const SizedBox(height: 12),
            _buildGoalItem("Daily Water", "${profile?.dailyHydrationGoalMl ?? 2000} ml", Icons.water_drop_rounded, Colors.blue),
            const SizedBox(height: 32),
            const Text("APP SETTINGS", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppTheme.textSecondary, letterSpacing: 1.5)),
            const SizedBox(height: 16),
            _buildSettingItem(context, "Edit Profile", Icons.edit_rounded, Colors.grey),
            _buildSettingItem(context, "Notifications", Icons.notifications_active_rounded, Colors.grey),
            _buildSettingItem(context, "Security & Privacy", Icons.security_rounded, Colors.grey),
            const SizedBox(height: 48),
            _buildLogoutBtn(context),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text("Error: $err")),
      ),
    );
  }

  Widget _buildHeader() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("MY PROFILE", style: TextStyle(color: AppTheme.primaryColor, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
        Text("Your Account 👤", style: TextStyle(color: AppTheme.textPrimary, fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: -1)),
      ],
    );
  }

  Widget _buildProfileCard(User? user, dynamic profile) {
    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          CircleAvatar(
            radius: 35,
            backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
            backgroundImage: user?.photoURL != null ? NetworkImage(user!.photoURL!) : null,
            child: user?.photoURL == null ? const Icon(Icons.person, color: AppTheme.primaryColor, size: 30) : null,
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(profile?.name ?? user?.displayName ?? "Health Explorer", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                Text(user?.email ?? "No email", style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          IconButton(onPressed: () {}, icon: const Icon(Icons.chevron_right_rounded, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildGoalItem(String title, String value, IconData icon, Color color) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      child: Row(
        children: [
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withAlpha(20), shape: BoxShape.circle), child: Icon(icon, color: color, size: 20)),
          const SizedBox(width: 16),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const Spacer(),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
        ],
      ),
    );
  }

  Widget _buildSettingItem(BuildContext context, String title, IconData icon, Color color) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color, size: 22),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
      onTap: () {
        HapticFeedback.lightImpact();
      },
    );
  }

  Widget _buildLogoutBtn(BuildContext context) {
    return ElevatedButton(
      onPressed: () {
        HapticFeedback.heavyImpact();
        FirebaseAuth.instance.signOut();
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.redAccent.withOpacity(0.1),
        foregroundColor: Colors.redAccent,
        padding: const EdgeInsets.symmetric(vertical: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: 0,
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.logout_rounded),
          SizedBox(width: 8),
          const Text("Sign Out", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        ],
      ),
    );
  }
}
