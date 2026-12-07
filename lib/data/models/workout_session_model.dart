class WorkoutSession {
  final String id;
  final String userId;
  final String? routineId; // maps to program_id (nullable, ON DELETE SET NULL)
  final String? routineDayId; // maps to training_day_id (nullable, ON DELETE SET NULL)
  final String? programName;
  final String? dayLabel;
  final String name;
  final DateTime startedAt;
  final DateTime? completedAt;
  final int durationSeconds;
  final String status; // in_progress, completed, abandoned
  final String? notes;
  final List<WorkoutSessionExercise> exercises;

  WorkoutSession({
    required this.id,
    required this.userId,
    this.routineId,
    this.routineDayId,
    this.programName,
    this.dayLabel,
    required this.name,
    required this.startedAt,
    this.completedAt,
    this.durationSeconds = 0,
    this.status = 'completed',
    this.notes,
    this.exercises = const [],
  });

  factory WorkoutSession.fromJson(Map<String, dynamic> json) {
    final rawEx = (json['workout_exercise_logs'] ?? json['workout_session_exercises']) as List<dynamic>? ?? [];
    final parsedExercises = rawEx
        .map((e) => WorkoutSessionExercise.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    return WorkoutSession(
      id: json['id'] as String,
      userId: json['user_id'] as String? ?? 'local-user-id',
      routineId: (json['program_id'] ?? json['routine_id']) as String?,
      routineDayId: (json['training_day_id'] ?? json['routine_day_id']) as String?,
      programName: json['program_name'] as String?,
      dayLabel: json['day_label'] as String?,
      name: json['name'] as String? ?? 'Workout Session',
      startedAt: DateTime.tryParse(json['started_at']?.toString() ?? '') ?? DateTime.now(),
      completedAt: json['completed_at'] != null ? DateTime.tryParse(json['completed_at'].toString()) : null,
      durationSeconds: json['duration_seconds'] as int? ?? 0,
      status: json['status'] as String? ?? 'completed',
      notes: json['notes'] as String?,
      exercises: parsedExercises,
    );
  }

  /// Valid weighted training volume = sum(weight * reps) across valid completed sets.
  double get totalVolume {
    double vol = 0;
    for (final ex in exercises) {
      vol += ex.totalVolume;
    }
    return vol;
  }

  int get totalCompletedSets {
    int count = 0;
    for (final ex in exercises) {
      count += ex.sets.where((s) => s.isCompleted).length;
    }
    return count;
  }

  int get totalCompletedReps {
    int count = 0;
    for (final ex in exercises) {
      count += ex.totalReps;
    }
    return count;
  }

  int get completedExercisesCount {
    return exercises.where((e) => e.isCompleted || e.sets.any((s) => s.isCompleted)).length;
  }

  /// Supabase row payload for `workout_sessions`.
  Map<String, dynamic> toSessionDbJson() {
    return {
      'id': id,
      'user_id': userId,
      'program_id': routineId,
      'training_day_id': routineDayId,
      'program_name': programName,
      'day_label': dayLabel,
      'name': name,
      'started_at': startedAt.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'duration_seconds': durationSeconds,
      'status': status,
      'notes': notes,
      'total_volume': totalVolume,
      'total_sets': totalCompletedSets,
      'total_reps': totalCompletedReps,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  /// Full nested JSON for SharedPreferences cache & offline sync.
  Map<String, dynamic> toJson() {
    return {
      ...toSessionDbJson(),
      'workout_exercise_logs': exercises.map((e) => e.toJson()).toList(),
    };
  }
}

class WorkoutSessionExercise {
  final String id;
  final String sessionId;
  final String userId;
  final String? exerciseId; // nullable program_exercise_id metadata
  final String exerciseName;
  final String equipmentType;
  final String? targetMuscle;
  final int targetSets;
  final int targetReps;
  final bool isCompleted;
  final int orderIndex;
  final String? notes;
  final List<WorkoutSet> sets;

  WorkoutSessionExercise({
    required this.id,
    required this.sessionId,
    this.userId = 'local-user-id',
    this.exerciseId,
    required this.exerciseName,
    this.equipmentType = 'Barbell',
    this.targetMuscle,
    this.targetSets = 3,
    this.targetReps = 10,
    this.isCompleted = false,
    this.orderIndex = 0,
    this.notes,
    this.sets = const [],
  });

  double get totalVolume {
    double vol = 0.0;
    for (final s in sets) {
      vol += s.tonnage;
    }
    return vol;
  }

  double get maxWeight {
    double m = 0.0;
    for (final s in sets) {
      if (s.isCompleted && s.effectiveWeight > m) {
        m = s.effectiveWeight;
      }
    }
    return m;
  }

  int get totalReps {
    int total = 0;
    for (final s in sets) {
      if (s.isCompleted && s.reps > 0) total += s.reps;
    }
    return total;
  }

  double get bestEstimated1rm {
    double best = 0.0;
    for (final s in sets) {
      if (s.isCompleted) {
        final e = s.estimated1rm;
        if (e > best) best = e;
      }
    }
    return best;
  }

  int get bestSetReps {
    int best = 0;
    for (final s in sets) {
      if (s.isCompleted && s.reps > best) best = s.reps;
    }
    return best;
  }

  double get bestSetWeightForMaxReps {
    int bestReps = 0;
    double weight = 0.0;
    for (final s in sets) {
      if (s.isCompleted && s.reps > bestReps) {
        bestReps = s.reps;
        weight = s.effectiveWeight;
      }
    }
    return weight;
  }

  factory WorkoutSessionExercise.fromJson(Map<String, dynamic> json) {
    final rawSets = (json['workout_set_logs'] ?? json['workout_sets']) as List<dynamic>? ?? [];
    final parsedSets = rawSets
        .map((s) => WorkoutSet.fromJson(s as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.setNumber.compareTo(b.setNumber));

    return WorkoutSessionExercise(
      id: json['id'] as String,
      sessionId: json['session_id'] as String,
      userId: json['user_id'] as String? ?? 'local-user-id',
      exerciseId: (json['program_exercise_id'] ?? json['exercise_id']) as String?,
      exerciseName: json['exercise_name'] as String? ?? 'Exercise',
      equipmentType: json['equipment_type'] as String? ?? 'Barbell',
      targetMuscle: json['target_muscle'] as String?,
      targetSets: json['target_sets'] as int? ?? (parsedSets.isNotEmpty ? parsedSets.length : 3),
      targetReps: json['target_reps'] as int? ?? 10,
      isCompleted: json['is_completed'] as bool? ?? parsedSets.any((s) => s.isCompleted),
      orderIndex: json['order_index'] as int? ?? 0,
      notes: json['notes'] as String?,
      sets: parsedSets,
    );
  }

  /// Supabase row payload for `workout_exercise_logs`.
  Map<String, dynamic> toExerciseLogDbJson(String ownerUserId) {
    return {
      'id': id,
      'session_id': sessionId,
      'user_id': ownerUserId,
      'program_exercise_id': exerciseId,
      'exercise_name': exerciseName,
      'equipment_type': equipmentType,
      'target_muscle': targetMuscle ?? 'General',
      'target_sets': targetSets,
      'target_reps': targetReps,
      'is_completed': isCompleted || sets.any((s) => s.isCompleted),
      'order_index': orderIndex,
      'total_volume': totalVolume,
      'max_weight': maxWeight,
      'total_reps': totalReps,
      'best_estimated_1rm': bestEstimated1rm,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      ...toExerciseLogDbJson(userId),
      'notes': notes,
      'workout_set_logs': sets.map((s) => s.toJson()).toList(),
    };
  }

  WorkoutSessionExercise copyWith({
    String? userId,
    String? exerciseName,
    String? equipmentType,
    String? targetMuscle,
    int? targetSets,
    int? targetReps,
    bool? isCompleted,
    int? orderIndex,
    String? notes,
    List<WorkoutSet>? sets,
  }) {
    return WorkoutSessionExercise(
      id: id,
      sessionId: sessionId,
      userId: userId ?? this.userId,
      exerciseId: exerciseId,
      exerciseName: exerciseName ?? this.exerciseName,
      equipmentType: equipmentType ?? this.equipmentType,
      targetMuscle: targetMuscle ?? this.targetMuscle,
      targetSets: targetSets ?? this.targetSets,
      targetReps: targetReps ?? this.targetReps,
      isCompleted: isCompleted ?? this.isCompleted,
      orderIndex: orderIndex ?? this.orderIndex,
      notes: notes ?? this.notes,
      sets: sets ?? this.sets,
    );
  }
}

class WorkoutSet {
  final String id;
  final String sessionExerciseId;
  final String userId;
  final int setNumber;
  final int reps;
  final double weight; // kg (or additional kg when isBodyweight == true)
  final double additionalWeightKg;
  final bool isBodyweight;
  final String setType;
  final bool isCompleted;
  final int restSeconds;

  WorkoutSet({
    required this.id,
    required this.sessionExerciseId,
    this.userId = 'local-user-id',
    required this.setNumber,
    required this.reps,
    required this.weight,
    this.additionalWeightKg = 0.0,
    this.isBodyweight = false,
    this.setType = 'Normal',
    this.isCompleted = true,
    this.restSeconds = 90,
  });

  /// Effective weighted load used in tonnage calculations.
  double get effectiveWeight => isBodyweight ? (additionalWeightKg > 0 ? additionalWeightKg : weight) : weight;

  /// Only valid weighted sets with reps > 0 and weight > 0 count toward tonnage.
  double get tonnage {
    if (!isCompleted || reps <= 0) return 0.0;
    final w = effectiveWeight;
    if (w <= 0) return 0.0;
    return w * reps;
  }

  /// Epley formula for estimated 1RM.
  double get estimated1rm {
    final w = effectiveWeight;
    if (!isCompleted || w <= 0 || reps <= 0) return 0.0;
    if (reps == 1) return w;
    return w * (1.0 + reps / 30.0);
  }

  factory WorkoutSet.fromJson(Map<String, dynamic> json) {
    final w = (json['weight_kg'] ?? json['weight'] as num?)?.toDouble() ?? 0.0;
    final addW = (json['additional_weight_kg'] as num?)?.toDouble() ?? 0.0;
    final isBw = json['is_bodyweight'] as bool? ?? false;

    return WorkoutSet(
      id: json['id'] as String,
      sessionExerciseId: (json['exercise_log_id'] ?? json['session_exercise_id']) as String,
      userId: json['user_id'] as String? ?? 'local-user-id',
      setNumber: json['set_number'] as int? ?? 1,
      reps: json['reps'] as int? ?? 0,
      weight: isBw && w == 0 ? addW : w,
      additionalWeightKg: addW > 0 ? addW : (isBw ? w : 0.0),
      isBodyweight: isBw,
      setType: json['set_type'] as String? ?? 'Normal',
      isCompleted: json['is_completed'] as bool? ?? true,
      restSeconds: json['rest_seconds'] as int? ?? 90,
    );
  }

  /// Supabase row payload for `workout_set_logs`.
  Map<String, dynamic> toSetLogDbJson(String ownerUserId) {
    final addW = isBodyweight ? (additionalWeightKg > 0 ? additionalWeightKg : weight) : 0.0;
    return {
      'id': id,
      'exercise_log_id': sessionExerciseId,
      'user_id': ownerUserId,
      'set_number': setNumber,
      'weight_kg': weight,
      'additional_weight_kg': addW,
      'reps': reps,
      'is_bodyweight': isBodyweight,
      'is_completed': isCompleted,
    };
  }

  Map<String, dynamic> toJson() => toSetLogDbJson(userId);

  WorkoutSet copyWith({
    String? userId,
    int? setNumber,
    int? reps,
    double? weight,
    double? additionalWeightKg,
    bool? isBodyweight,
    String? setType,
    bool? isCompleted,
    int? restSeconds,
  }) {
    return WorkoutSet(
      id: id,
      sessionExerciseId: sessionExerciseId,
      userId: userId ?? this.userId,
      setNumber: setNumber ?? this.setNumber,
      reps: reps ?? this.reps,
      weight: weight ?? this.weight,
      additionalWeightKg: additionalWeightKg ?? this.additionalWeightKg,
      isBodyweight: isBodyweight ?? this.isBodyweight,
      setType: setType ?? this.setType,
      isCompleted: isCompleted ?? this.isCompleted,
      restSeconds: restSeconds ?? this.restSeconds,
    );
  }
}
