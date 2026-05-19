import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:nutrisense_ai/core/app_theme.dart';
import 'package:nutrisense_ai/widgets/glass_card.dart';

class AIInsightBeautyCard extends StatelessWidget {
  final String rawInsight;

  const AIInsightBeautyCard({super.key, required this.rawInsight});

  @override
  Widget build(BuildContext context) {
    final sections = _parseSections(rawInsight)
        .where((s) => !s['title']!.toLowerCase().contains('metadata'))
        .toList();

    return Column(
      children: sections.map((section) => _buildSectionItem(section)).toList(),
    );
  }

  List<Map<String, String>> _parseSections(String text) {
    final List<Map<String, String>> sections = [];
    final regex = RegExp(r'#{2,3} (.*?)\n([\s\S]*?)(?=\n#{2,3} |$)', multiLine: true);
    final matches = regex.allMatches(text);

    if (matches.isEmpty) {
      sections.add({'title': 'AI Insight', 'content': text, 'icon': '✨'});
    } else {
      for (final match in matches) {
        final title = match.group(1)!.trim();
        final content = match.group(2)!.trim();
        sections.add({
          'title': title.replaceAll(RegExp(r'[^\w\s]'), '').trim(),
          'content': content,
          'icon': _getIconForTitle(title),
        });
      }
    }
    return sections;
  }

  String _getIconForTitle(String title) {
    if (title.contains('Summary') || title.contains('🍱')) return '🍱';
    if (title.contains('Insights') || title.contains('💡')) return '💡';
    if (title.contains('Tip') || title.contains('🚀')) return '🚀';
    return '✨';
  }

  Widget _buildSectionItem(Map<String, String> section) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GlassCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  section['icon']!,
                  style: const TextStyle(fontSize: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    section['title']!.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                      color: AppTheme.accentColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            MarkdownBody(
              data: section['content']!,
              styleSheet: MarkdownStyleSheet(
                p: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600, // Balanced weight
                  color: AppTheme.textPrimary, // Neutral base
                  height: 1.6,
                ),
                strong: const TextStyle(fontWeight: FontWeight.w900, color: AppTheme.accentColor),
                listBullet: const TextStyle(color: AppTheme.accentColor, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
