import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:nutrisense_ai/widgets/shimmer_loading.dart';
import 'package:nutrisense_ai/widgets/gradient_scaffold.dart';
import 'package:nutrisense_ai/widgets/glass_card.dart';
import 'package:nutrisense_ai/core/utils/ai_parser_utils.dart';
import 'package:nutrisense_ai/services/ai_provider.dart';
import 'package:nutrisense_ai/services/profile_provider.dart';
import 'package:nutrisense_ai/services/meal_provider.dart';
import 'package:nutrisense_ai/models/meal_entry.dart';
import 'package:flutter/services.dart';

class FoodLogScreen extends ConsumerStatefulWidget {
  const FoodLogScreen({super.key});

  @override
  ConsumerState<FoodLogScreen> createState() => _FoodLogScreenState();
}

class _FoodLogScreenState extends ConsumerState<FoodLogScreen> {
  File? _selectedImage;
  bool _isAnalyzing = false;
  String? _analysisResult;
  MealType _selectedMealType = MealType.lunch;

  final ImagePicker _picker = ImagePicker();

  // Controllers for editable macros
  final _nameController = TextEditingController();
  final _calController = TextEditingController();
  final _proteinController = TextEditingController();
  final _carbsController = TextEditingController();
  final _fatsController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _calController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatsController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? image = await _picker.pickImage(source: source);
    if (image != null) {
      HapticFeedback.mediumImpact();
      setState(() {
        _selectedImage = File(image.path);
        _analysisResult = null;
      });
    }
  }

  Future<void> _analyzeFood() async {
    if (_selectedImage == null) {
      _showError("Please pick a food photo first.");
      return;
    }

    setState(() => _isAnalyzing = true);

    try {
      final profile = ref.read(userProfileProvider).value;
      final aiService = ref.read(aiServiceProvider);
      final result = await aiService.analyzeFood(
        _selectedImage!,
        profile: profile,
      );
      setState(() {
        _analysisResult = result;
        _isAnalyzing = false;

        // Initialize controllers with AI results
        _calController.text = AIParserUtils.parseCalories(result).toString();
        _proteinController.text =
            AIParserUtils.parseNutrient(result, 'protein_g').toInt().toString();
        _carbsController.text =
            AIParserUtils.parseNutrient(result, 'carbs_g').toInt().toString();
        _fatsController.text =
            AIParserUtils.parseNutrient(result, 'fats_g').toInt().toString();
        _nameController.text = AIParserUtils.parseFoodName(result);
      });
      HapticFeedback.heavyImpact();
    } catch (e) {
      _showError("Error analyzing food: $e");
      setState(() => _isAnalyzing = false);
    }
  }

  void _logMeal() {
    if (_analysisResult == null) return;

    final calories = int.tryParse(_calController.text) ?? 200;
    final protein = double.tryParse(_proteinController.text) ?? 0;
    final carbs = double.tryParse(_carbsController.text) ?? 0;
    final fats = double.tryParse(_fatsController.text) ?? 0;
    final foodName =
        _nameController.text.isNotEmpty
            ? _nameController.text
            : "Analyzed Meal";

    final meal = MealEntry(
      name: foodName,
      calories: calories,
      protein: protein,
      carbs: carbs,
      fats: fats,
      mealType: _selectedMealType,
      aiAnalysis: _analysisResult,
    );

    ref.read(mealControllerProvider).addMeal(meal);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "$foodName logged as ${_selectedMealType.name} — $calories kcal",
        ),
        backgroundColor: Colors.green,
      ),
    );

    Navigator.pop(context);
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
      );
    }
  }

  void _showManualEntryDialog() {
    final nameCtrl = TextEditingController();
    final calCtrl = TextEditingController();
    final proteinCtrl = TextEditingController();
    final carbsCtrl = TextEditingController();
    final fatsCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder:
          (ctx) => Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              24,
              24,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Log Meal Manually",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: "Food Name",
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: calCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: "Calories",
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: proteinCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: "Protein (g)",
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: carbsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: "Carbs (g)",
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: fatsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: "Fats (g)",
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      if (nameCtrl.text.isEmpty || calCtrl.text.isEmpty) return;
                      final meal = MealEntry(
                        name: nameCtrl.text,
                        calories: int.tryParse(calCtrl.text) ?? 0,
                        protein: double.tryParse(proteinCtrl.text) ?? 0,
                        carbs: double.tryParse(carbsCtrl.text) ?? 0,
                        fats: double.tryParse(fatsCtrl.text) ?? 0,
                        mealType: _selectedMealType,
                      );
                      ref.read(mealControllerProvider).addMeal(meal);
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("${nameCtrl.text} logged!"),
                          backgroundColor: Colors.green,
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD14D72),
                      padding: const EdgeInsets.all(16),
                    ),
                    child: const Text("Log Meal"),
                  ),
                ),
                const SizedBox(height: 100), // Clear the navigation hub
              ],
            ),
          ),
    );
  }

  Widget _buildAnalysisSection(String title, String content) {
    Color accentColor;
    IconData icon;
    if (title.contains('Summary')) {
      accentColor = Colors.greenAccent;
      icon = Icons.summarize_outlined;
    } else if (title.contains('Insights')) {
      accentColor = Colors.blueAccent;
      icon = Icons.insights;
    } else if (title.contains('Tip')) {
      accentColor = Colors.orangeAccent;
      icon = Icons.tips_and_updates_outlined;
    } else {
      accentColor = Colors.grey.shade400;
      icon = Icons.info_outline;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accentColor, size: 18),
              const SizedBox(width: 8),
              Text(
                title.toUpperCase(),
                style: TextStyle(
                  color: accentColor,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          MarkdownBody(
            data: content,
            styleSheet: MarkdownStyleSheet(
              p: const TextStyle(height: 1.5, fontSize: 13),
              listBullet: TextStyle(color: accentColor),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        title: const Text("Log Food"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _showManualEntryDialog,
            icon: const Icon(Icons.edit_note, size: 28),
            tooltip: "Manual Entry",
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Meal type selector
          GlassCard(
            padding: const EdgeInsets.all(8),
            child: Row(
              children:
                  MealType.values.map((type) {
                    final isSelected = _selectedMealType == type;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedMealType = type),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color:
                                isSelected
                                    ? const Color(0xFFD14D72)
                                    : Colors.transparent,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Text(
                            type.name[0].toUpperCase() + type.name.substring(1),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color:
                                  isSelected
                                      ? Colors.white
                                      : Colors.grey.shade600,
                              fontWeight:
                                  isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
            ),
          ),
          const SizedBox(height: 24),

          // Image picker area
          GestureDetector(
            onTap: () => _showImageSourceDialog(),
            child: GlassCard(
              height: 320,
              padding: EdgeInsets.zero,
              child: Stack(
                children: [
                  if (_selectedImage == null)
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD14D72).withAlpha(15),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              LucideIcons.camera,
                              size: 40,
                              color: Color(0xFFD14D72),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            "Pick food photo",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          const Text(
                            "AI Vision will estimate macros",
                            style: TextStyle(fontSize: 13, color: Colors.grey),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(32),
                      child: Image.file(
                        _selectedImage!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                      ),
                    ),
                    Positioned(
                      top: 16,
                      right: 16,
                      child: CircleAvatar(
                        backgroundColor: Colors.black38,
                        child: IconButton(
                          icon: const Icon(Icons.refresh, color: Colors.white),
                          onPressed: () => _showImageSourceDialog(),
                        ),
                      ),
                    ),
                  ],
                  if (_isAnalyzing)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(32),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(24),
                        child: SingleChildScrollView(
                          physics: NeverScrollableScrollPhysics(),
                          child: ShimmerResultCard(),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),

          if (_selectedImage != null &&
              !_isAnalyzing &&
              _analysisResult == null)
            ElevatedButton.icon(
              onPressed: _analyzeFood,
              icon: const Icon(LucideIcons.sparkles),
              label: const Text("Analyze with AI Vision"),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD14D72),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),

          if (_analysisResult != null) ...[
            // Floating Macro Bubbles summary
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildFloatingMacro(
                  _calController,
                  "kcal",
                  const Color(0xFFD14D72),
                  isInt: true,
                ),
                _buildFloatingMacro(
                  _proteinController,
                  "protein",
                  const Color(0xFFE1788D),
                ),
                _buildFloatingMacro(
                  _carbsController,
                  "carbs",
                  const Color(0xFF1E293B),
                ),
              ],
            ),
            const SizedBox(height: 24),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD14D72).withAlpha(15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.auto_awesome,
                          color: Color(0xFFD14D72),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        "Nutritional Insights",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 48),
                  ...AIParserUtils.splitIntoSections(
                    AIParserUtils.getCleanDisplayResult(_analysisResult!),
                  ).entries.map((e) => _buildAnalysisSection(e.key, e.value)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed:
                              () => setState(() {
                                _analysisResult = null;
                                _selectedImage = null;
                              }),
                          child: const Text("Retake"),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _logMeal,
                          child: const Text("Add to Log"),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 120), // Spacer to clear the Floating Split Hub
        ],
      ),
    );
  }

  Widget _buildFloatingMacro(
    TextEditingController controller,
    String label,
    Color color, {
    bool isInt = false,
  }) {
    return GestureDetector(
      onTap: () => _showEditValueDialog(label, controller, isInt),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: color.withAlpha(20),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(color: color.withOpacity(0.1)),
        ),
        child: Column(
          children: [
            Text(
              isInt ? controller.text : "${controller.text}g",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                color: Colors.grey,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditValueDialog(
    String label,
    TextEditingController controller,
    bool isInt,
  ) {
    HapticFeedback.lightImpact();
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text("Edit $label"),
            content: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: InputDecoration(
                suffixText: isInt ? null : "g",
                border: const OutlineInputBorder(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("Save"),
              ),
            ],
          ),
    ).then((_) => setState(() {}));
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder:
          (ctx) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Choose Image Source",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),
                  ListTile(
                    leading: const Icon(
                      Icons.camera_alt,
                      color: Color(0xFFD14D72),
                    ),
                    title: const Text("Camera"),
                    onTap: () {
                      Navigator.pop(ctx);
                      _pickImage(ImageSource.camera);
                    },
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.photo_library,
                      color: Color(0xFFD14D72),
                    ),
                    title: const Text("Gallery"),
                    onTap: () {
                      Navigator.pop(ctx);
                      _pickImage(ImageSource.gallery);
                    },
                  ),
                  const SizedBox(height: 100), // Clear navigation hub
                ],
              ),
            ),
          ),
    );
  }
}
