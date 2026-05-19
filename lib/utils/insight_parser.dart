class InsightSection {
  final String title;
  final String content;
  final String emoji;

  InsightSection({
    required this.title,
    required this.content,
    required this.emoji,
  });
}

class InsightParser {
  static List<InsightSection> parse(String markdown) {
    final sections = <InsightSection>[];
    
    // Split by ### headers
    final parts = markdown.split(RegExp(r'### '));
    
    for (final part in parts) {
      if (part.trim().isEmpty) continue;
      
      final lines = part.split('\n');
      final header = lines.first.trim();
      final content = lines.skip(1).join('\n').trim();
      
      // Extract emoji and title
      final emojiMatch = RegExp(r'^([\p{Emoji}])+\s*(.*)$', unicode: true).firstMatch(header);
      
      String emoji = '';
      String title = header;
      
      if (emojiMatch != null) {
        emoji = emojiMatch.group(1) ?? '';
        title = emojiMatch.group(2)?.trim() ?? header;
      }
      
      sections.add(InsightSection(
        title: title,
        content: _formatContent(content),
        emoji: emoji,
      ));
    }
    
    return sections;
  }
  
  static String _formatContent(String content) {
    // Clean up markdown formatting and ignore regex-style placeholders
    return content
        .replaceAll(RegExp(r'\*\*'), '') // Remove bold markers
        .replaceAll(RegExp(r'\*'), '')   // Remove italic markers
        .replaceAll(RegExp(r'`'), '')    // Remove code markers
        .replaceAll(RegExp(r'\$\d+'), '') // Explicitly strip any accidental '$1', '$2' placeholders
        .trim();
  }
  
  static List<String> extractBulletPoints(String content) {
    final lines = content.split('\n');
    final points = <String>[];
    
    for (final line in lines) {
      final trimmed = line.trim();
      
      // Skip lines that are just dashes, dots, or empty
      if (trimmed.isEmpty || 
          trimmed == '--' || 
          trimmed == '---' || 
          trimmed == '..' || 
          trimmed == '...') continue;

      String point = "";
      if (trimmed.startsWith('-') || trimmed.startsWith('•')) {
        point = trimmed.replaceFirst(RegExp(r'^[-•]\s*'), '').trim();
      } else if (!trimmed.startsWith(RegExp(r'^#+\s'))) {
        point = trimmed;
      }

      if (point.length > 2 && point != '--' && point != '---') {
        points.add(point);
      }
    }
    
    return points;
  }
}
