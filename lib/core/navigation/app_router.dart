import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutrisense_ai/features/home/home_screen.dart';
import 'package:nutrisense_ai/features/food/food_screen.dart';
import 'package:nutrisense_ai/features/insights/insights_screen.dart';
import 'package:nutrisense_ai/features/settings/settings_screen.dart';
import 'package:nutrisense_ai/services/profile_provider.dart';
import 'package:nutrisense_ai/core/app_theme.dart';
import 'package:nutrisense_ai/services/auth_provider.dart';
import 'dart:ui';
import 'package:flutter/services.dart';

import 'package:nutrisense_ai/features/auth/auth_screen.dart';
import 'package:nutrisense_ai/features/food/food_log_screen.dart';
import 'package:nutrisense_ai/features/activity/activity_screen.dart';
import 'package:nutrisense_ai/features/onboarding/onboarding_wizard.dart';
import 'package:nutrisense_ai/features/medical/medical_records_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refreshListenable = ValueNotifier<AsyncValue?>(null);
  ref.listen(
    authStateChangesProvider,
    (prev, next) => refreshListenable.value = next,
  );

  // Only refresh when the profile is actually loaded to avoid redirect loops during boot
  ref.listen(userProfileProvider, (prev, next) {
    if (next.hasValue && next.value != null) {
      final profile = next.value!;
      final user = FirebaseAuth.instance.currentUser;

      // SILENT IDENTITY SYNC: 🧬
      // If profile exists but is missing Google photo/email, sync it automatically
      if (user != null && (profile.photoUrl == null || profile.email == null || profile.email!.isEmpty)) {
        final updated = profile.copyWith(
          photoUrl: profile.photoUrl ?? user.photoURL,
          email: profile.email ?? user.email,
        );
        // Fire and forget update to stay silent
        ref.read(profileControllerProvider).saveProfile(updated);
      }
      
      refreshListenable.value = next;
    }
  });

  return GoRouter(
    initialLocation: '/home',
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final authState = ref.read(authStateChangesProvider);
      final profileState = ref.read(userProfileProvider);

      final user = authState.value;
      final profile = profileState.value;
      final isAuthPath = state.matchedLocation == '/login';
      final isOnboardingPath = state.matchedLocation == '/onboarding';

      // 1. STABILIZATION GUARD: If loading, don't redirect yet to prevent "Ghost Sign-out" loops
      if (authState.isLoading) return null;

      // 2. Not Logged In
      if (user == null) {
        return isAuthPath ? null : '/login';
      }

      // 3. Logged In but on Login Page
      if (isAuthPath) return '/home';

      // 4. Loading Guard: Wait for profile data to arrive before making onboarding decisions
      if (profileState.isLoading || !profileState.hasValue) return null;

      // 5. New User Handling: ONLY redirect if we are 100% sure the profile is missing
      if (profile == null && !isOnboardingPath) {
        return '/onboarding';
      }

      // 6. Profile exists but user is on Onboarding page (e.g. after manual entry)
      if (profile != null && isOnboardingPath) return '/home';

      return null;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainNavigationShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/food',
                builder: (context, state) => const FoodScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/vault',
                builder: (context, state) => const MedicalRecordsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/insights',
                builder: (context, state) => const InsightsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(path: '/login', builder: (context, state) => const AuthScreen()),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingWizard(),
      ),
    ],
  );
});

class MainNavigationShell extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;
  const MainNavigationShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopScope(
      canPop: navigationShell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (navigationShell.currentIndex != 0) {
          navigationShell.goBranch(0);
        }
      },
      child: Scaffold(
        extendBody: true,
        body: Stack(
          children: [
            navigationShell,
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildSplitHubNavBar(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSplitHubNavBar(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Row(
          children: [
            // DEDICATED ACTION PILL (Left)
            GestureDetector(
              onTap: () {
                HapticFeedback.heavyImpact();
                _showQuickAddSheet(context);
              },
              child: Container(
                width: 65,
                height: 65,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryColor.withOpacity(0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
            ),
            const SizedBox(width: 12),

            // MAIN NAVIGATION HUB PILL (Right)
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(25),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    height: 65,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white.withOpacity(0.12)
                          : Colors.white.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white.withOpacity(0.15)
                            : Colors.black.withOpacity(0.05),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildPillItem(context, 0, Icons.home_rounded, "Home"),
                        _buildPillItem(
                          context,
                          1,
                          Icons.restaurant_rounded,
                          "Food",
                        ),
                        _buildPillItem(
                          context,
                          2,
                          Icons.health_and_safety_rounded,
                          "Vault",
                        ),
                        _buildPillItem(
                          context,
                          3,
                          Icons.analytics_rounded,
                          "Insights",
                        ),
                        _buildPillItem(context, 4, Icons.person_rounded, "Profile"),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPillItem(
    BuildContext context,
    int index,
    IconData icon,
    String label,
  ) {
    final isSelected = navigationShell.currentIndex == index;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        if (navigationShell.currentIndex == index) {
          // If already on this branch, ensure we pop any pushed routes (like ActivityScreen)
          while (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        }
        navigationShell.goBranch(index);
      },
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: isSelected ? 12 : 8,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color:
              isSelected
                  ? AppTheme.primaryColor.withOpacity(0.1)
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected 
                  ? AppTheme.primaryColor 
                  : (Theme.of(context).brightness == Brightness.dark ? Colors.white38 : Colors.black45),
              size: 22, // Slightly increased for legibility
            ),
            if (isSelected) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showQuickAddSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder:
          (ctx) => BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(35)),
              ),
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 24),
                    decoration: BoxDecoration(
                      color: Colors.black12,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const Text(
                    "Quick Actions",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildAddOption(
                    context,
                    Icons.camera_alt_rounded,
                    "Scan Meal",
                    "Log food using AI vision",
                    Colors.orange,
                    onTap: () {
                      Navigator.pop(ctx);
                      navigationShell.goBranch(1);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const FoodLogScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildAddOption(
                    context,
                    Icons.directions_run_rounded,
                    "Add Activity",
                    "Log workouts & burn metrics",
                    Colors.green,
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ActivityScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildAddOption(
                    context,
                    Icons.health_and_safety_rounded,
                    "New Record",
                    "Analyze medical documents",
                    const Color(0xFFD14D72),
                    onTap: () {
                      Navigator.pop(ctx);
                      navigationShell.goBranch(2);
                    },
                  ),
                ],
              ),
            ),
          ),
    );
  }

  Widget _buildAddOption(
    BuildContext context,
    IconData icon,
    String label,
    String sub,
    Color color, {
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        title: Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 16,
            color: AppTheme.textPrimary,
          ),
        ),
        subtitle: Text(
          sub,
          style: TextStyle(
            fontSize: 12,
            color: AppTheme.textSecondary.withOpacity(0.7),
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}
