import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutrisense_ai/widgets/glass_card.dart';
import 'package:nutrisense_ai/widgets/gradient_scaffold.dart';
import 'package:nutrisense_ai/core/app_theme.dart';
import 'package:nutrisense_ai/models/user_profile.dart';
import 'package:nutrisense_ai/services/profile_provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OnboardingWizard extends ConsumerStatefulWidget {
  const OnboardingWizard({super.key});

  @override
  ConsumerState<OnboardingWizard> createState() => _OnboardingWizardState();
}

class _OnboardingWizardState extends ConsumerState<OnboardingWizard> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Form State
  String? _selectedGoal;
  final _nameController = TextEditingController();
  double _weight = 70.0;
  double _height = 170.0;
  int _age = 25;
  String _gender = 'male';

  final List<String> _goals = ['Weight Loss', 'Build Muscle', 'Maintenance', 'General Health'];
  
  void _nextPage() {
    if (_currentPage < 3) {
      _pageController.nextPage(duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
    } else {
      _completeOnboarding();
    }
  }

  Future<void> _completeOnboarding() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Center(
        child: GlassCard(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppTheme.primaryColor),
              const SizedBox(height: 24),
              const Text("Calculating your AI plan...", style: TextStyle(fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
              const SizedBox(height: 8),
              Text("Analyzing metrics for $_selectedGoal", style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
            ],
          ),
        ),
      ),
    );

    final currentUser = FirebaseAuth.instance.currentUser;

    final profile = UserProfile(
      name: _nameController.text.isEmpty ? (currentUser?.displayName ?? "User") : _nameController.text,
      age: _age,
      gender: _gender,
      heightCm: _height,
      weightKg: _weight,
      activityLevel: 'moderate',
      healthConditions: [],
      dietPreferences: [],
      goals: [_selectedGoal ?? 'General Health'],
      dailyCalorieGoal: _calculateCalories(),
      photoUrl: currentUser?.photoURL,
      email: currentUser?.email,
    );

    await Future.delayed(const Duration(seconds: 2));
    await ref.read(profileControllerProvider).saveProfile(profile);
    
    if (mounted) {
      // 1. Explicitly pop the dialog using the rootNavigator
      Navigator.of(context, rootNavigator: true).pop();
      
      // 2. Short micro-delay to allow the pop animation to finish settling
      await Future.delayed(const Duration(milliseconds: 100));
      
      // 3. Final safety check before final navigation
      if (mounted) {
        context.go('/home');
      }
    }
  }

  int _calculateCalories() {
    double bmr = 10 * _weight + 6.25 * _height - 5 * _age + (_gender == 'male' ? 5 : -161);
    double tdee = bmr * 1.55;
    
    if (_selectedGoal == 'Weight Loss') return (tdee - 500).toInt();
    if (_selectedGoal == 'Build Muscle') return (tdee + 300).toInt();
    return tdee.toInt();
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                children: List.generate(4, (index) => Expanded(
                  child: Container(
                    height: 4,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: index <= _currentPage ? AppTheme.primaryColor : Colors.black.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                )),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (i) => setState(() => _currentPage = i),
                children: [
                  _buildGoalPage(),
                  _buildNamePage(),
                  _buildPhysicalPage(),
                  _buildSummaryPage(),
                ],
              ),
            ),
            _buildBottomNav(),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalPage() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("What's your goal?", style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
            const SizedBox(height: 8),
            const Text("We'll personalize your AI experience based on this.", style: TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.w600)),
            const SizedBox(height: 32),
            ..._goals.map((goal) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: GestureDetector(
                onTap: () => setState(() => _selectedGoal = goal),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _selectedGoal == goal ? AppTheme.primaryColor : Colors.black.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _selectedGoal == goal ? AppTheme.primaryColor : Colors.black.withOpacity(0.05)),
                    boxShadow: _selectedGoal == goal ? [
                      BoxShadow(
                        color: AppTheme.primaryColor.withOpacity(0.2),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      )
                    ] : null,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _selectedGoal == goal ? Icons.check_circle : Icons.radio_button_unchecked,
                        color: _selectedGoal == goal ? Colors.white : AppTheme.textSecondary.withOpacity(0.4),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        goal,
                        style: TextStyle(
                          fontSize: 18, 
                          fontWeight: FontWeight.w900,
                          color: _selectedGoal == goal ? Colors.white : AppTheme.textPrimary
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildNamePage() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Who are we coaching?", style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
            const SizedBox(height: 32),
            GlassCard(
              padding: const EdgeInsets.all(24),
              child: TextField(
                controller: _nameController,
                autofocus: true,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppTheme.textPrimary),
                decoration: InputDecoration(
                  hintText: "Enter your name",
                  border: InputBorder.none,
                  hintStyle: TextStyle(color: AppTheme.textSecondary.withOpacity(0.3)),
                ),
              ),
            ),
            const SizedBox(height: 48),
            const Text("GENDER", style: TextStyle(color: AppTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1)),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildGenderBtn("male", LucideIcons.user),
                const SizedBox(width: 16),
                _buildGenderBtn("female", LucideIcons.user),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGenderBtn(String gender, IconData icon) {
    final isSelected = _gender == gender;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _gender = gender),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryColor : Colors.black.withOpacity(0.04),
            borderRadius: BorderRadius.circular(24),
            boxShadow: isSelected ? [
              BoxShadow(
                color: AppTheme.primaryColor.withOpacity(0.2),
                blurRadius: 12,
                offset: const Offset(0, 4),
              )
            ] : null,
          ),
          child: Column(
            children: [
              Icon(icon, color: isSelected ? Colors.white : AppTheme.textSecondary.withOpacity(0.4), size: 28),
              const SizedBox(height: 12),
              Text(
                gender.toUpperCase(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: isSelected ? Colors.white : AppTheme.textSecondary,
                  letterSpacing: 1
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhysicalPage() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Your Metrics 📏", style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
            const SizedBox(height: 32),
            _buildSliderValue("Weight", "${_weight.toInt()} kg", _weight, 30, 150, (v) => setState(() => _weight = v)),
            const SizedBox(height: 40),
            _buildSliderValue("Height", "${_height.toInt()} cm", _height, 100, 250, (v) => setState(() => _height = v)),
            const SizedBox(height: 40),
            _buildSliderValue("Age", "$_age years", _age.toDouble(), 10, 100, (v) => setState(() => _age = v.toInt())),
          ],
        ),
      ),
    );
  }

  Widget _buildSliderValue(String label, String display, double val, double min, double max, Function(double) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label.toUpperCase(), style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1)),
            Text(display, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 24, fontWeight: FontWeight.w900)),
          ],
        ),
        const SizedBox(height: 8),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: AppTheme.primaryColor,
            inactiveTrackColor: AppTheme.primaryColor.withOpacity(0.1),
            thumbColor: AppTheme.primaryColor,
            overlayColor: AppTheme.primaryColor.withOpacity(0.1),
            trackHeight: 4,
          ),
          child: Slider(
            value: val, 
            min: min, 
            max: max, 
            onChanged: (v) {
              HapticFeedback.selectionClick();
              onChanged(v);
            }
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryPage() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const Icon(LucideIcons.sparkles, size: 64, color: AppTheme.primaryColor),
            const SizedBox(height: 24),
            const Text("Almost there!", style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppTheme.textPrimary)),
            const SizedBox(height: 16),
            const Text(
              "Our AI is ready to build your personalized plan. Double check your stats and let's go!",
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary, height: 1.6, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 48), // Replaced Spacer
            GlassCard(
              padding: const EdgeInsets.all(28),
              child: Column(
                children: [
                  _buildSummaryRow("GOAL", _selectedGoal ?? "Health"),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(color: Colors.black12, height: 1),
                  ),
                  _buildSummaryRow("PROFILE", "${_gender.toUpperCase()}, $_age"),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(color: Colors.black12, height: 1),
                  ),
                  _buildSummaryRow("HEIGHT", "${_height.toInt()} cm"),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(color: Colors.black12, height: 1),
                  ),
                  _buildSummaryRow("WEIGHT", "${_weight.toInt()} kg"),
                ],
              ),
            ),
            const SizedBox(height: 48), // Replaced Spacer
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String val) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1)),
        Text(val, style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w900, fontSize: 16)),
      ],
    );
  }

  Widget _buildBottomNav() {
    final canGoNext = _currentPage != 0 || _selectedGoal != null;
    
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (_currentPage > 0)
            IconButton(
              onPressed: () {
                HapticFeedback.lightImpact();
                _pageController.previousPage(duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
              },
              icon: const Icon(LucideIcons.arrowLeft, color: AppTheme.textPrimary),
            )
          else
            const SizedBox(width: 48),
          
          ElevatedButton(
            onPressed: canGoNext ? _nextPage : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              elevation: 4,
              shadowColor: AppTheme.primaryColor.withOpacity(0.3),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _currentPage == 3 ? "BEGIN JOURNEY" : "CONTINUE",
                  style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.5),
                ),
                const SizedBox(width: 8),
                const Icon(LucideIcons.arrowRight, size: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
