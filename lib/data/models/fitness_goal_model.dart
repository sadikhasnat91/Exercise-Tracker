class FitnessGoal {
  final String id;
  final String userId;
  final String goalType; // Muscle Gain, Fat Loss, Body Recomposition, Strength Improvement, General Fitness
  final int targetCalories;
  final double targetProtein;
  final double targetCarbs;
  final double targetFat;
  final int weeklyWorkoutDays;
  final DateTime? targetDate;
  final String? notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  FitnessGoal({
    required this.id,
    required this.userId,
    this.goalType = 'Muscle Gain',
    this.targetCalories = 2200,
    this.targetProtein = 140,
    this.targetCarbs = 250,
    this.targetFat = 65,
    this.weeklyWorkoutDays = 4,
    this.targetDate,
    this.notes,
    this.createdAt,
    this.updatedAt,
  });

  factory FitnessGoal.fromJson(Map<String, dynamic> json) {
    return FitnessGoal(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      goalType: json['goal_type'] as String? ?? 'Muscle Gain',
      targetCalories: json['target_calories'] as int? ?? 2200,
      targetProtein: (json['target_protein'] as num?)?.toDouble() ?? 140.0,
      targetCarbs: (json['target_carbs'] as num?)?.toDouble() ?? 250.0,
      targetFat: (json['target_fat'] as num?)?.toDouble() ?? 65.0,
      weeklyWorkoutDays: json['weekly_workout_days'] as int? ?? 4,
      targetDate: json['target_date'] != null ? DateTime.tryParse(json['target_date']) : null,
      notes: json['notes'] as String?,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at']) : null,
      updatedAt: json['updated_at'] != null ? DateTime.tryParse(json['updated_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'goal_type': goalType,
      'target_calories': targetCalories,
      'target_protein': targetProtein,
      'target_carbs': targetCarbs,
      'target_fat': targetFat,
      'weekly_workout_days': weeklyWorkoutDays,
      'target_date': targetDate?.toIso8601String().split('T').first,
      'notes': notes,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  FitnessGoal copyWith({
    String? goalType,
    int? targetCalories,
    double? targetProtein,
    double? targetCarbs,
    double? targetFat,
    int? weeklyWorkoutDays,
    DateTime? targetDate,
    String? notes,
  }) {
    return FitnessGoal(
      id: id,
      userId: userId,
      goalType: goalType ?? this.goalType,
      targetCalories: targetCalories ?? this.targetCalories,
      targetProtein: targetProtein ?? this.targetProtein,
      targetCarbs: targetCarbs ?? this.targetCarbs,
      targetFat: targetFat ?? this.targetFat,
      weeklyWorkoutDays: weeklyWorkoutDays ?? this.weeklyWorkoutDays,
      targetDate: targetDate ?? this.targetDate,
      notes: notes ?? this.notes,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}

