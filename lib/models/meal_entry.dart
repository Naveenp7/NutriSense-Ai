import 'dart:convert';
import 'package:uuid/uuid.dart';

enum MealType { breakfast, lunch, dinner, snack }

class MealEntry {
  final String id;
  final String name;
  final int calories;
  final double protein;
  final double carbs;
  final double fats;
  final MealType mealType;
  final DateTime timestamp;
  final String? aiAnalysis;

  MealEntry({
    String? id,
    required this.name,
    required this.calories,
    this.protein = 0,
    this.carbs = 0,
    this.fats = 0,
    required this.mealType,
    DateTime? timestamp,
    this.aiAnalysis,
  }) : id = id ?? const Uuid().v4(),
       timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'calories': calories,
    'protein': protein,
    'carbs': carbs,
    'fats': fats,
    'meal_type': mealType.name,
    'timestamp': timestamp.toIso8601String(),
    'ai_analysis': aiAnalysis,
  };

  factory MealEntry.fromJson(Map<String, dynamic> json) => MealEntry(
    id: json['id'],
    name: json['name'] ?? '',
    calories: json['calories'] ?? 0,
    protein: (json['protein'] ?? 0).toDouble(),
    carbs: (json['carbs'] ?? 0).toDouble(),
    fats: (json['fats'] ?? 0).toDouble(),
    mealType: MealType.values.firstWhere(
      (e) => e.name.toLowerCase() == (json['meal_type'] as String? ?? '').toLowerCase(),
      orElse: () => MealType.snack,
    ),
    timestamp: DateTime.tryParse(json['timestamp'] ?? '') ?? DateTime.now(),
    aiAnalysis: json['ai_analysis'],
  );

  String toJsonString() => jsonEncode(toJson());

  /// Check if this meal was logged today
  bool get isToday {
    final now = DateTime.now();
    return timestamp.year == now.year &&
           timestamp.month == now.month &&
           timestamp.day == now.day;
  }
}
