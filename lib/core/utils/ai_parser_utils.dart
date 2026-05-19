import 'dart:convert';

class AIParserUtils {
  static Map<String, dynamic>? extractJson(String text) {
    try {
      final trimmed = text.trim();
      if (trimmed.startsWith('{')) return jsonDecode(trimmed);

      final regex = RegExp(r'```json\s*([\s\S]*?)\s*```', multiLine: true);
      final match = regex.firstMatch(text);
      if (match != null) {
        return jsonDecode(match.group(1)!);
      }

      final start = text.indexOf('{');
      final end = text.lastIndexOf('}');
      if (start != -1 && end != -1 && end > start) {
        return jsonDecode(text.substring(start, end + 1));
      }
    } catch (_) {}
    return null;
  }

  static int parseCalories(String text) {
    final json = extractJson(text);
    if (json != null && json.containsKey('total_calories')) {
      return int.tryParse(json['total_calories'].toString()) ?? 0;
    }
    
    final regex = RegExp(r'(\d+)\s*(?:kcal|calories|cal)', caseSensitive: false);
    final match = regex.firstMatch(text);
    if (match != null) return int.tryParse(match.group(1)!) ?? 0;
    return 200;
  }

  static double parseNutrient(String text, String nutrient) {
    final json = extractJson(text);
    if (json != null) {
      if (nutrient == 'protein' && json.containsKey('protein_g')) return double.tryParse(json['protein_g'].toString()) ?? 0;
      if (nutrient == 'carbs' && json.containsKey('carbs_g')) return double.tryParse(json['carbs_g'].toString()) ?? 0;
      if (nutrient == 'fats' && json.containsKey('fats_g')) return double.tryParse(json['fats_g'].toString()) ?? 0;
      if (json.containsKey(nutrient)) return double.tryParse(json[nutrient].toString()) ?? 0;
    }
    
    // Improved Regex: Find digits followed by 'g' prefix/suffix near nutrient name
    // e.g. "Protein: 45g" or "45g protein" or "Protein Density: 45g"
    final regex = RegExp('${nutrient}[^\\d]*(\\d+(?:\\.\\d+)?)', caseSensitive: false);
    final match = regex.firstMatch(text);
    if (match != null) return double.tryParse(match.group(1)!) ?? 0;
    
    // Reverse check: "45g Protein"
    final revRegex = RegExp('(\\d+(?:\\.\\d+)?)\\s*g?\\s*${nutrient}', caseSensitive: false);
    final revMatch = revRegex.firstMatch(text);
    return revMatch != null ? double.tryParse(revMatch.group(1)!) ?? 0 : 0;
  }

  static String parseFoodName(String text) {
    final json = extractJson(text);
    if (json != null) {
      if (json.containsKey('main_dish_title')) return json['main_dish_title'];
      if (json.containsKey('food_items')) {
        final items = json['food_items'] as List;
        if (items.isNotEmpty) return items.map((e) => e['name'] ?? '').join(', ');
      }
    }
    
    final titleMatch = RegExp(r'"main_dish_title"\s*:\s*"([^"]+)"').firstMatch(text);
    if (titleMatch != null) return titleMatch.group(1)!;

    // New: Look for the first bullet point in the Summary if no JSON title is found
    // Matches patterns like: "- Grilled Chicken: **300** kcal" or "- Piece of Pizza"
    final bulletMatch = RegExp(r'^\s*[-*+]\s*([^:*]+)(?::| \*\*)', multiLine: true).firstMatch(text);
    if (bulletMatch != null) {
      final name = bulletMatch.group(1)!.trim();
      if (name.isNotEmpty) return name;
    }

    final lines = text.split('\n');
    for (var line in lines) {
      var l = line.trim();
      
      // Clean up common bullet points and dashes
      l = l.replaceFirst(RegExp(r'^\s*[-*+]\s*'), '').trim();
      
      // Stop before colon or bold markers if present
      if (l.contains(':')) l = l.split(':').first.trim();
      if (l.contains(' **')) l = l.split(' **').first.trim();

      if (l.isNotEmpty && !l.startsWith('```') && !l.startsWith('#') && !l.contains('{') && !l.contains('}') && !l.contains('":')) {
        return l.length > 40 ? "${l.substring(0, 37)}..." : l;
      }
    }
    return "Analyzed Meal";
  }

  static String getCleanDisplayResult(String raw) {
    // Stage 1: Purge Markdown JSON blocks
    final jsonRegex = RegExp(r'```json[\s\S]*?```', multiLine: true);
    String clean = raw.replaceAll(jsonRegex, '').trim();
    
    // Stage 2: Purge inline "Metadata" or "Metadata (HIDDEN)" blocks
    // Matches patterns like: "Metadata: { ... }" or "Metadata (HIDDEN) { ... }" or "### 🦾 Metadata (HIDDEN)"
    final metadataRegex = RegExp(r'(?:### )?.*Metadata\s*(?:\(HIDDEN\))?[:\s]*\{[\s\S]*?\}', caseSensitive: false, multiLine: true);
    clean = clean.replaceAll(metadataRegex, '').trim();

    // Stage 3: Purge any remaining section headers for Metadata
    final metadataHeaderRegex = RegExp(r'### .*Metadata.*(\n[\s\S]*?)(?=\n### |$)', caseSensitive: false);
    clean = clean.replaceAll(metadataHeaderRegex, '').trim();

    // Stage 4: Purge any remaining loose code markers
    clean = clean.replaceAll('```', '').trim();

    // Stage 4: Purge stylistic filler phrases
    final filler = [
      "Okay, I've analyzed",
      "I've identified",
      "Based on your profile",
      "According to your goals",
    ];
    for (var f in filler) {
      if (clean.toLowerCase().startsWith(f.toLowerCase())) {
        final lines = clean.split('\n');
        if (lines.length > 1) {
          clean = lines.sublist(1).join('\n').trim();
        }
      }
    }
    return clean;
  }

  static Map<String, String> splitIntoSections(String content) {
    final Map<String, String> result = {};
    final regex = RegExp(r'### (.*?)\n([\s\S]*?)(?=\n### |$)', multiLine: true);
    final matches = regex.allMatches(content);

    if (matches.isEmpty) {
      result['Analysis'] = content;
    } else {
      for (final match in matches) {
        final sectionName = match.group(1)!.trim();
        // Skip metadata sections entirely
        if (sectionName.toLowerCase().contains('metadata') || sectionName.toLowerCase().contains('hidden')) {
          continue;
        }
        result[sectionName] = match.group(2)!.trim();
      }
    }
    return result;
  }
}
