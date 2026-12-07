class ExercisePersonalRecord {
  final String id;
  final String userId;
  final String exerciseKey;
  final String exerciseName;
  final String equipmentType;
  final double maxWeightKg;
  final double bestEstimated1rmKg;
  final int bestSetReps;
  final double bestSetWeightKg;
  final double previousMaxWeightKg;
  final double previousEstimated1rmKg;
  final int previousBestReps;
  final DateTime achievedAt;
  final DateTime updatedAt;

  ExercisePersonalRecord({
    required this.id,
    required this.userId,
    required this.exerciseKey,
    required this.exerciseName,
    this.equipmentType = 'Barbell',
    this.maxWeightKg = 0.0,
    this.bestEstimated1rmKg = 0.0,
    this.bestSetReps = 0,
    this.bestSetWeightKg = 0.0,
    this.previousMaxWeightKg = 0.0,
    this.previousEstimated1rmKg = 0.0,
    this.previousBestReps = 0,
    required this.achievedAt,
    required this.updatedAt,
  });

  factory ExercisePersonalRecord.fromJson(Map<String, dynamic> json) {
    final name = (json['exercise_name'] as String? ?? 'Exercise').trim();
    return ExercisePersonalRecord(
      id: json['id'] as String,
      userId: json['user_id'] as String? ?? 'local-user-id',
      exerciseKey: (json['exercise_key'] as String? ?? name.toLowerCase()).trim(),
      exerciseName: name,
      equipmentType: json['equipment_type'] as String? ?? 'Barbell',
      maxWeightKg: (json['max_weight_kg'] as num?)?.toDouble() ?? 0.0,
      bestEstimated1rmKg: (json['best_estimated_1rm_kg'] as num?)?.toDouble() ?? 0.0,
      bestSetReps: json['best_set_reps'] as int? ?? 0,
      bestSetWeightKg: (json['best_set_weight_kg'] as num?)?.toDouble() ?? 0.0,
      previousMaxWeightKg: (json['previous_max_weight_kg'] as num?)?.toDouble() ?? 0.0,
      previousEstimated1rmKg: (json['previous_estimated_1rm_kg'] as num?)?.toDouble() ?? 0.0,
      previousBestReps: json['previous_best_reps'] as int? ?? 0,
      achievedAt: DateTime.tryParse(json['achieved_at']?.toString() ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'exercise_key': exerciseKey,
      'exercise_name': exerciseName,
      'equipment_type': equipmentType,
      'max_weight_kg': maxWeightKg,
      'best_estimated_1rm_kg': bestEstimated1rmKg,
      'best_set_reps': bestSetReps,
      'best_set_weight_kg': bestSetWeightKg,
      'previous_max_weight_kg': previousMaxWeightKg,
      'previous_estimated_1rm_kg': previousEstimated1rmKg,
      'previous_best_reps': previousBestReps,
      'achieved_at': achievedAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  bool get hasImprovedWeight => previousMaxWeightKg > 0 && maxWeightKg > previousMaxWeightKg;
  bool get hasImproved1rm => previousEstimated1rmKg > 0 && bestEstimated1rmKg > previousEstimated1rmKg;
  bool get hasImprovedReps => previousBestReps > 0 && bestSetReps > previousBestReps;
}

