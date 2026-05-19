import 'package:uuid/uuid.dart';

class MedicalRecord {
  final String id;
  final String title;
  final DateTime date;
  final String type; // prescription, blood_test, vaccination, xray, other
  final String? aiAnalysis;
  final String? filePath;

  MedicalRecord({
    String? id,
    required this.title,
    DateTime? date,
    this.type = 'other',
    this.aiAnalysis,
    this.filePath,
  }) : id = id ?? const Uuid().v4(),
       date = date ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'date': date.toIso8601String(),
    'type': type,
    'ai_analysis': aiAnalysis,
    'file_path': filePath,
  };

  factory MedicalRecord.fromJson(Map<String, dynamic> json) => MedicalRecord(
    id: json['id'],
    title: json['title'] ?? '',
    date: DateTime.tryParse(json['date'] ?? '') ?? DateTime.now(),
    type: json['type'] ?? 'other',
    aiAnalysis: json['ai_analysis'],
    filePath: json['file_path'],
  );
}
