import 'package:uuid/uuid.dart';

class ReminderEntry {
  final String id;
  final String title;
  final String subtitle;
  final String time;
  final String iconName;
  final bool isActive;

  ReminderEntry({
    String? id,
    required this.title,
    required this.subtitle,
    required this.time,
    this.iconName = 'bell',
    this.isActive = true,
  }) : id = id ?? const Uuid().v4();

  ReminderEntry copyWith({
    bool? isActive,
    String? title,
    String? subtitle,
    String? time,
    String? iconName,
  }) => ReminderEntry(
    id: id,
    title: title ?? this.title,
    subtitle: subtitle ?? this.subtitle,
    time: time ?? this.time,
    iconName: iconName ?? this.iconName,
    isActive: isActive ?? this.isActive,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'subtitle': subtitle,
    'time': time,
    'icon_name': iconName,
    'is_active': isActive,
  };

  factory ReminderEntry.fromJson(Map<String, dynamic> json) => ReminderEntry(
    id: json['id'],
    title: json['title'] ?? '',
    subtitle: json['subtitle'] ?? '',
    time: json['time'] ?? '',
    iconName: json['icon_name'] ?? 'bell',
    isActive: json['is_active'] ?? true,
  );
}
