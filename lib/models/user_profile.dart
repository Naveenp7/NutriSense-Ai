import 'dart:convert';

class UserProfile {
  final String name;
  final int age;
  final String gender;
  final double heightCm;
  final double weightKg;
  final String activityLevel;
  final List<String> healthConditions;
  final List<String> dietPreferences;
  final List<String> goals;
  final int dailyCalorieGoal;
  final int activityGoalMinutes;
  final int dailyHydrationGoalMl;
  final String? photoUrl;
  final String? email;

  UserProfile({
    required this.name,
    required this.age,
    required this.gender,
    required this.heightCm,
    required this.weightKg,
    required this.activityLevel,
    required this.healthConditions,
    required this.dietPreferences,
    required this.goals,
    this.dailyCalorieGoal = 2000,
    this.activityGoalMinutes = 60,
    this.dailyHydrationGoalMl = 2000,
    this.photoUrl,
    this.email,
  });

  double get bmi => weightKg / ((heightCm / 100) * (heightCm / 100));

  Map<String, dynamic> toJson() => {
    'name': name,
    'age': age,
    'gender': gender,
    'height_cm': heightCm,
    'weight_kg': weightKg,
    'activity_level': activityLevel,
    'health_conditions': healthConditions,
    'diet_preferences': dietPreferences,
    'goals': goals,
    'daily_calorie_goal': dailyCalorieGoal,
    'activity_goal_minutes': activityGoalMinutes,
    'daily_hydration_goal_ml': dailyHydrationGoalMl,
    'photo_url': photoUrl,
    'email': email,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    name: json['name'] ?? '',
    age: json['age'] ?? 0,
    gender: json['gender'] ?? '',
    heightCm: (json['height_cm'] ?? 0).toDouble(),
    weightKg: (json['weight_kg'] ?? 0).toDouble(),
    activityLevel: json['activity_level'] ?? 'sedentary',
    healthConditions: List<String>.from(json['health_conditions'] ?? []),
    dietPreferences: List<String>.from(json['diet_preferences'] ?? []),
    goals: List<String>.from(json['goals'] ?? []),
    dailyCalorieGoal: json['daily_calorie_goal'] ?? 2000,
    activityGoalMinutes: json['activity_goal_minutes'] ?? 60,
    dailyHydrationGoalMl: json['daily_hydration_goal_ml'] ?? 2000,
    photoUrl: json['photo_url'],
    email: json['email'],
  );

  UserProfile copyWith({
    String? name,
    int? age,
    String? gender,
    double? heightCm,
    double? weightKg,
    String? activityLevel,
    List<String>? healthConditions,
    List<String>? dietPreferences,
    List<String>? goals,
    int? dailyCalorieGoal,
    int? activityGoalMinutes,
    int? dailyHydrationGoalMl,
    String? photoUrl,
    String? email,
  }) {
    return UserProfile(
      name: name ?? this.name,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      activityLevel: activityLevel ?? this.activityLevel,
      healthConditions: healthConditions ?? this.healthConditions,
      dietPreferences: dietPreferences ?? this.dietPreferences,
      goals: goals ?? this.goals,
      dailyCalorieGoal: dailyCalorieGoal ?? this.dailyCalorieGoal,
      activityGoalMinutes: activityGoalMinutes ?? this.activityGoalMinutes,
      dailyHydrationGoalMl: dailyHydrationGoalMl ?? this.dailyHydrationGoalMl,
      photoUrl: photoUrl ?? this.photoUrl,
      email: email ?? this.email,
    );
  }

  String toJsonString() => jsonEncode(toJson());
  factory UserProfile.fromJsonString(String s) => UserProfile.fromJson(jsonDecode(s));

  @override
  String toString() => toJson().toString();
}
