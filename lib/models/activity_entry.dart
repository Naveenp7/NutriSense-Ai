import 'package:uuid/uuid.dart';

class ActivityEntry {
  final String id;
  final String type;
  final int durationMinutes;
  final int caloriesBurned;
  final DateTime timestamp;

  ActivityEntry({
    String? id,
    required this.type,
    required this.durationMinutes,
    required this.caloriesBurned,
    DateTime? timestamp,
  }) : id = id ?? const Uuid().v4(),
       timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'duration_minutes': durationMinutes,
    'calories_burned': caloriesBurned,
    'timestamp': timestamp.toIso8601String(),
  };

  factory ActivityEntry.fromJson(Map<String, dynamic> json) => ActivityEntry(
    id: json['id'],
    type: json['type'] ?? '',
    durationMinutes: json['duration_minutes'] ?? 0,
    caloriesBurned: json['calories_burned'] ?? 0,
    timestamp: DateTime.tryParse(json['timestamp'] ?? '') ?? DateTime.now(),
  );

  bool get isToday {
    final now = DateTime.now();
    return timestamp.year == now.year &&
           timestamp.month == now.month &&
           timestamp.day == now.day;
  }
}
