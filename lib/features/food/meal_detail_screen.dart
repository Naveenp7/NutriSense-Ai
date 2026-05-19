import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutrisense_ai/models/meal_entry.dart';
import 'package:nutrisense_ai/widgets/glass_card.dart';
import 'package:nutrisense_ai/services/meal_provider.dart';
import 'package:intl/intl.dart';

class MealDetailScreen extends ConsumerWidget {
  final MealEntry meal;

  const MealDetailScreen({super.key, required this.meal});

  String _getCleanDisplayResult(String raw) {
    final regex = RegExp(r'```json[\s\S]*?```', multiLine: true);
    String clean = raw.replaceAll(regex, '').trim();
    if (clean.toLowerCase().startsWith("okay, i've analyzed")) {
      final lines = clean.split('\n');
      if (lines.length > 1) {
        clean = lines.sublist(1).join('\n').trim();
      }
    }
    return clean;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text("Meal Details"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            onPressed: () => _confirmDelete(context, ref),
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark 
                ? [const Color(0xFF0F172A), const Color(0xFF1E293B)]
                : [const Color(0xFFFCE4EC), const Color(0xFFFDF2F5)],
            stops: const [0.0, 0.4],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            _buildHeaderCard(context),
            const SizedBox(height: 32),
            _buildMacrosSection(context),
            const SizedBox(height: 32),
            if (meal.aiAnalysis != null) ...[
              Padding(
                padding: const EdgeInsets.only(left: 8, bottom: 16),
                child: Text(
                  "HEALTH INSIGHTS",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: isDark ? const Color(0xFFF472B6) : const Color(0xFFD14D72),
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              _buildAnalysisSection(context),
            ],
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Meal?"),
        content: const Text("This action cannot be undone and will remove the meal from your history."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          TextButton(
            onPressed: () {
              ref.read(mealControllerProvider).removeMeal(meal.id);
              Navigator.pop(ctx);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Meal deleted"), backgroundColor: Colors.redAccent),
              );
            },
            child: const Text("Delete", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderCard(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassCard(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFFD14D72).withAlpha(15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.restaurant_menu, 
              color: isDark ? const Color(0xFFF472B6) : const Color(0xFFD14D72), 
              size: 40
            ),
          ),
          const SizedBox(height: 24),
          Text(
            meal.name,
            style: TextStyle(
              fontSize: 26, 
              fontWeight: FontWeight.w900, 
              color: isDark ? Colors.white : const Color(0xFF1E293B), 
              letterSpacing: -0.5
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            DateFormat('EEEE, MMM dd • hh:mm a').format(meal.timestamp),
            style: TextStyle(
              color: isDark ? Colors.white60 : Colors.grey, 
              fontSize: 14, 
              fontWeight: FontWeight.w600
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark 
                    ? [const Color(0xFFDB2777), const Color(0xFFF472B6)] 
                    : [const Color(0xFFE1788D), const Color(0xFFD14D72)]
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: (isDark ? const Color(0xFFF472B6) : const Color(0xFFD14D72)).withAlpha(51), 
                  blurRadius: 10, 
                  offset: const Offset(0, 4)
                )
              ],
            ),
            child: Text(
              "${meal.calories} kcal",
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMacrosSection(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Expanded(child: _buildMacroCard(context, "Protein", "${meal.protein.toInt()}g", isDark ? const Color(0xFF60A5FA) : const Color(0xFFD14D72))),
        const SizedBox(width: 12),
        Expanded(child: _buildMacroCard(context, "Carbs", "${meal.carbs.toInt()}g", isDark ? const Color(0xFFFBBF24) : const Color(0xFFE1788D))),
        const SizedBox(width: 12),
        Expanded(child: _buildMacroCard(context, "Fats", "${meal.fats.toInt()}g", isDark ? const Color(0xFF34D399) : const Color(0xFF1E293B))),
      ],
    );
  }

  Widget _buildMacroCard(BuildContext context, String label, String value, Color color) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
      child: Column(
        children: [
          Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color, letterSpacing: -0.5)),
          const SizedBox(height: 4),
          Text(
            label, 
            style: TextStyle(
              fontSize: 11, 
              color: isDark ? Colors.white60 : Colors.grey, 
              fontWeight: FontWeight.w800, 
              letterSpacing: 0.5
            )
          ),
        ],
      ),
    );
  }

  Widget _buildAnalysisSection(BuildContext context) {
    final cleanContent = _getCleanDisplayResult(meal.aiAnalysis!);
    final sections = _splitIntoSections(cleanContent);

    return Column(
      children: sections.entries.map((entry) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: _buildStyledInsightCard(context, entry.key, entry.value),
        );
      }).toList(),
    );
  }

  Map<String, String> _splitIntoSections(String content) {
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

  Widget _buildStyledInsightCard(BuildContext context, String title, String content) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Color accentColor;
    IconData icon;
    
    if (title.contains('Summary')) {
      accentColor = isDark ? Colors.greenAccent : Colors.green.shade600;
      icon = Icons.summarize_rounded;
    } else if (title.contains('Insights')) {
      accentColor = isDark ? Colors.blueAccent : Colors.blue.shade600;
      icon = Icons.insights_rounded;
    } else if (title.contains('Tip')) {
      accentColor = isDark ? Colors.orangeAccent : Colors.orange.shade700;
      icon = Icons.lightbulb_rounded;
    } else {
      accentColor = isDark ? const Color(0xFFF472B6) : const Color(0xFFD14D72);
      icon = Icons.info_rounded;
    }

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: accentColor.withAlpha(20), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: accentColor, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                title.toUpperCase(),
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: accentColor, letterSpacing: 1.1),
              ),
            ],
          ),
          const SizedBox(height: 20),
          MarkdownBody(
            data: content,
            styleSheet: MarkdownStyleSheet(
              p: TextStyle(
                height: 1.6, 
                fontSize: 14, 
                color: isDark ? Colors.white.withOpacity(0.9) : const Color(0xFF334155), 
                fontWeight: FontWeight.w500
              ),
              listBullet: TextStyle(color: accentColor, fontWeight: FontWeight.bold),
              strong: TextStyle(
                fontWeight: FontWeight.w900, 
                color: isDark ? Colors.white : const Color(0xFF1E293B)
              ),
            ),
          ),
        ],
      ),
    );
  }
}
