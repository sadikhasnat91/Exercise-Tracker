class WorkoutSession {
  final String id;
  final String userId;
  final String? routineId;
  final String? routineDayId;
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
    required this.name,
    required this.startedAt,
    this.completedAt,
    this.durationSeconds = 0,
    this.status = 'completed',
    this.notes,
    this.exercises = const [],
  });

  factory WorkoutSession.fromJson(Map<String, dynamic> json) {
    return WorkoutSession(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      routineId: json['routine_id'] as String?,
      routineDayId: json['routine_day_id'] as String?,
      name: json['name'] as String,
      startedAt: DateTime.tryParse(json['started_at'] ?? '') ?? DateTime.now(),
      completedAt: json['completed_at'] != null ? DateTime.tryParse(json['completed_at']) : null,
      durationSeconds: json['duration_seconds'] as int? ?? 0,
      status: json['status'] as String? ?? 'completed',
      notes: json['notes'] as String?,
      exercises: (json['workout_session_exercises'] as List<dynamic>?)
              ?.map((e) => WorkoutSessionExercise.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'routine_id': routineId,
      'routine_day_id': routineDayId,
      'name': name,
      'started_at': startedAt.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'duration_seconds': durationSeconds,
      'status': status,
      'notes': notes,
    };
  }

  // Calculate total volume (sum of reps * weight for all completed sets)
  double get totalVolume {
    double vol = 0;
    for (var ex in exercises) {
      for (var s in ex.sets) {
        if (s.isCompleted) {
          vol += (s.reps * s.weight);
        }
      }
    }
    return vol;
  }

  int get totalCompletedSets {
    int count = 0;
    for (var ex in exercises) {
      for (var s in ex.sets) {
        if (s.isCompleted) count++;
      }
    }
    return count;
  }
}

class WorkoutSessionExercise {
  final String id;
  final String sessionId;
  final String? exerciseId;
  final String exerciseName;
  final String? targetMuscle;
  final int orderIndex;
  final String? notes;
  final List<WorkoutSet> sets;

  WorkoutSessionExercise({
    required this.id,
    required this.sessionId,
    this.exerciseId,
    required this.exerciseName,
    this.targetMuscle,
    this.orderIndex = 0,
    this.notes,
    this.sets = const [],
  });

  factory WorkoutSessionExercise.fromJson(Map<String, dynamic> json) {
    return WorkoutSessionExercise(
      id: json['id'] as String,
      sessionId: json['session_id'] as String,
      exerciseId: json['exercise_id'] as String?,
      exerciseName: json['exercise_name'] as String,
      targetMuscle: json['target_muscle'] as String?,
      orderIndex: json['order_index'] as int? ?? 0,
      notes: json['notes'] as String?,
      sets: (json['workout_sets'] as List<dynamic>?)
              ?.map((s) => WorkoutSet.fromJson(s as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'session_id': sessionId,
      'exercise_id': exerciseId,
      'exercise_name': exerciseName,
      'target_muscle': targetMuscle,
      'order_index': orderIndex,
      'notes': notes,
    };
  }

  WorkoutSessionExercise copyWith({
    String? exerciseName,
    String? targetMuscle,
    int? orderIndex,
    String? notes,
    List<WorkoutSet>? sets,
  }) {
    return WorkoutSessionExercise(
      id: id,
      sessionId: sessionId,
      exerciseId: exerciseId,
      exerciseName: exerciseName ?? this.exerciseName,
      targetMuscle: targetMuscle ?? this.targetMuscle,
      orderIndex: orderIndex ?? this.orderIndex,
      notes: notes ?? this.notes,
      sets: sets ?? this.sets,
    );
  }
}

class WorkoutSet {
  final String id;
  final String sessionExerciseId;
  final int setNumber;
  final int reps;
  final double weight;
  final String setType; // Normal, Superset, Drop Set, Giant Set, Warmup
  final bool isCompleted;
  final int restSeconds;

  WorkoutSet({
    required this.id,
    required this.sessionExerciseId,
    required this.setNumber,
    required this.reps,
    required this.weight,
    this.setType = 'Normal',
    this.isCompleted = true,
    this.restSeconds = 60,
  });

  factory WorkoutSet.fromJson(Map<String, dynamic> json) {
    return WorkoutSet(
      id: json['id'] as String,
      sessionExerciseId: json['session_exercise_id'] as String,
      setNumber: json['set_number'] as int? ?? 1,
      reps: json['reps'] as int? ?? 0,
      weight: (json['weight'] as num?)?.toDouble() ?? 0.0,
      setType: json['set_type'] as String? ?? 'Normal',
      isCompleted: json['is_completed'] as bool? ?? true,
      restSeconds: json['rest_seconds'] as int? ?? 60,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'session_exercise_id': sessionExerciseId,
      'set_number': setNumber,
      'reps': reps,
      'weight': weight,
      'set_type': setType,
      'is_completed': isCompleted,
      'rest_seconds': restSeconds,
    };
  }

  WorkoutSet copyWith({
    int? setNumber,
    int? reps,
    double? weight,
    String? setType,
    bool? isCompleted,
    int? restSeconds,
  }) {
    return WorkoutSet(
      id: id,
      sessionExerciseId: sessionExerciseId,
      setNumber: setNumber ?? this.setNumber,
      reps: reps ?? this.reps,
      weight: weight ?? this.weight,
      setType: setType ?? this.setType,
      isCompleted: isCompleted ?? this.isCompleted,
      restSeconds: restSeconds ?? this.restSeconds,
    );
  }
}

