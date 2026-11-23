import 'dart:convert';
import 'exercise_model.dart';

class WorkoutRoutine {
  final String id;
  final String userId;
  final String name;
  final String splitType; // Push/Pull/Legs, Upper/Lower, Full Body, Bro Split, Custom
  final String? description;
  final bool isActive;
  final List<RoutineDay> days;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  WorkoutRoutine({
    required this.id,
    required this.userId,
    required this.name,
    this.splitType = 'Push/Pull/Legs',
    this.description,
    this.isActive = true,
    this.days = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory WorkoutRoutine.fromJson(Map<String, dynamic> json) {
    return WorkoutRoutine(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      name: json['name'] as String,
      splitType: json['split_type'] as String? ?? 'Custom',
      description: json['description'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      days: (json['routine_days'] as List<dynamic>?)
              ?.map((d) => RoutineDay.fromJson(d as Map<String, dynamic>))
              .toList() ??
          [],
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at']) : null,
      updatedAt: json['updated_at'] != null ? DateTime.tryParse(json['updated_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'split_type': splitType,
      'description': description,
      'is_active': isActive,
    };
  }

  WorkoutRoutine copyWith({
    String? name,
    String? splitType,
    String? description,
    bool? isActive,
    List<RoutineDay>? days,
  }) {
    return WorkoutRoutine(
      id: id,
      userId: userId,
      name: name ?? this.name,
      splitType: splitType ?? this.splitType,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      days: days ?? this.days,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}

class RoutineDay {
  final String id;
  final String routineId;
  final String dayName;
  final int? dayOfWeek; // 1=Mon ... 7=Sun
  final int orderIndex;
  final String? notes;
  final List<RoutineDayExercise> exercises;

  RoutineDay({
    required this.id,
    required this.routineId,
    required this.dayName,
    this.dayOfWeek,
    this.orderIndex = 0,
    this.notes,
    this.exercises = const [],
  });

  factory RoutineDay.fromJson(Map<String, dynamic> json) {
    return RoutineDay(
      id: json['id'] as String,
      routineId: json['routine_id'] as String,
      dayName: json['day_name'] as String,
      dayOfWeek: json['day_of_week'] as int?,
      orderIndex: json['order_index'] as int? ?? 0,
      notes: json['notes'] as String?,
      exercises: (json['routine_day_exercises'] as List<dynamic>?)
              ?.map((e) => RoutineDayExercise.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'routine_id': routineId,
      'day_name': dayName,
      'day_of_week': dayOfWeek,
      'order_index': orderIndex,
      'notes': notes,
    };
  }

  RoutineDay copyWith({
    String? dayName,
    int? dayOfWeek,
    int? orderIndex,
    String? notes,
    List<RoutineDayExercise>? exercises,
  }) {
    return RoutineDay(
      id: id,
      routineId: routineId,
      dayName: dayName ?? this.dayName,
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      orderIndex: orderIndex ?? this.orderIndex,
      notes: notes ?? this.notes,
      exercises: exercises ?? this.exercises,
    );
  }
}

class PlannedSetData {
  final int setNumber;
  double targetWeight;
  int targetReps;

  PlannedSetData({
    required this.setNumber,
    this.targetWeight = 0.0,
    this.targetReps = 10,
  });

  factory PlannedSetData.fromJson(Map<String, dynamic> json) {
    return PlannedSetData(
      setNumber: json['set_number'] as int? ?? 1,
      targetWeight: (json['target_weight'] as num?)?.toDouble() ?? 0.0,
      targetReps: json['target_reps'] as int? ?? 10,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'set_number': setNumber,
      'target_weight': targetWeight,
      'target_reps': targetReps,
    };
  }

  PlannedSetData copyWith({
    int? setNumber,
    double? targetWeight,
    int? targetReps,
  }) {
    return PlannedSetData(
      setNumber: setNumber ?? this.setNumber,
      targetWeight: targetWeight ?? this.targetWeight,
      targetReps: targetReps ?? this.targetReps,
    );
  }
}

class RoutineDayExercise {
  final String id;
  final String routineDayId;
  final String exerciseId;
  final String exerciseName;
  final String targetMuscle;
  final int orderIndex;
  final int targetSets;
  final int targetReps;
  final int targetRepMin;
  final int targetRepMax;
  final double targetWeight;
  final int restSeconds;
  final String? notes;
  final ExerciseModel? exercise;
  final List<PlannedSetData> plannedSets;

  RoutineDayExercise({
    required this.id,
    required this.routineDayId,
    required this.exerciseId,
    required this.exerciseName,
    this.targetMuscle = 'General',
    this.orderIndex = 0,
    this.targetSets = 3,
    this.targetReps = 10,
    this.targetRepMin = 8,
    this.targetRepMax = 12,
    this.targetWeight = 0,
    this.restSeconds = 90,
    this.notes,
    this.exercise,
    this.plannedSets = const [],
  });

  factory RoutineDayExercise.fromJson(Map<String, dynamic> json) {
    final exerciseMap = json['exercises'] as Map<String, dynamic>?;
    final int tReps = json['target_reps'] as int? ?? 10;
    final double tWeight = (json['target_weight'] as num?)?.toDouble() ?? 0.0;
    final int tSets = json['target_sets'] as int? ?? 3;

    List<PlannedSetData> pSets = [];
    String? cleanNotes = json['notes'] as String?;

    if (cleanNotes != null && cleanNotes.startsWith('{')) {
      try {
        final decoded = jsonDecode(cleanNotes);
        if (decoded is Map) {
          cleanNotes = decoded['user_notes'] as String?;
          if (decoded['sets'] is List) {
            pSets = (decoded['sets'] as List)
                .map((s) => PlannedSetData.fromJson(s as Map<String, dynamic>))
                .toList();
          }
        }
      } catch (_) {}
    }

    if (pSets.isEmpty && json['planned_sets'] != null && json['planned_sets'] is List) {
      pSets = (json['planned_sets'] as List)
          .map((s) => PlannedSetData.fromJson(s as Map<String, dynamic>))
          .toList();
    }

    if (pSets.isEmpty && tSets > 0) {
      pSets = List.generate(
        tSets,
        (i) => PlannedSetData(
          setNumber: i + 1,
          targetWeight: tWeight,
          targetReps: tReps,
        ),
      );
    }

    return RoutineDayExercise(
      id: json['id'] as String,
      routineDayId: json['routine_day_id'] as String,
      exerciseId: json['exercise_id'] as String,
      exerciseName: exerciseMap?['name'] as String? ?? json['exercise_name'] as String? ?? 'Exercise',
      targetMuscle: exerciseMap?['target_muscle'] as String? ?? json['target_muscle'] as String? ?? 'General',
      orderIndex: json['order_index'] as int? ?? 0,
      targetSets: pSets.isNotEmpty ? pSets.length : tSets,
      targetReps: pSets.isNotEmpty ? pSets.first.targetReps : tReps,
      targetRepMin: json['target_rep_min'] as int? ?? (tReps > 2 ? tReps - 2 : tReps),
      targetRepMax: json['target_rep_max'] as int? ?? (tReps + 2),
      targetWeight: pSets.isNotEmpty ? pSets.first.targetWeight : tWeight,
      restSeconds: json['rest_seconds'] as int? ?? 90,
      notes: cleanNotes,
      exercise: exerciseMap != null ? ExerciseModel.fromJson(exerciseMap) : null,
      plannedSets: pSets,
    );
  }

  Map<String, dynamic> toJson() {
    String encodedNotes = notes ?? '';
    if (plannedSets.isNotEmpty) {
      final payload = {
        'user_notes': notes ?? '',
        'sets': plannedSets.map((s) => s.toJson()).toList(),
      };
      encodedNotes = jsonEncode(payload);
    }

    return {
      'id': id,
      'routine_day_id': routineDayId,
      'exercise_id': exerciseId,
      'exercise_name': exerciseName,
      'target_muscle': targetMuscle,
      'order_index': orderIndex,
      'target_sets': plannedSets.isNotEmpty ? plannedSets.length : targetSets,
      'target_reps': plannedSets.isNotEmpty ? plannedSets.first.targetReps : targetReps,
      'target_rep_min': targetRepMin,
      'target_rep_max': targetRepMax,
      'target_weight': plannedSets.isNotEmpty ? plannedSets.first.targetWeight : targetWeight,
      'rest_seconds': restSeconds,
      'notes': encodedNotes,
      'planned_sets': plannedSets.map((s) => s.toJson()).toList(),
    };
  }

  String get repRangeText => (targetRepMin > 0 && targetRepMax > targetRepMin)
      ? '$targetRepMin–$targetRepMax'
      : '$targetReps';

  RoutineDayExercise copyWith({
    String? id,
    String? exerciseId,
    String? exerciseName,
    String? targetMuscle,
    int? orderIndex,
    int? targetSets,
    int? targetReps,
    int? targetRepMin,
    int? targetRepMax,
    double? targetWeight,
    int? restSeconds,
    String? notes,
    ExerciseModel? exercise,
    List<PlannedSetData>? plannedSets,
  }) {
    final sets = plannedSets ?? this.plannedSets;
    return RoutineDayExercise(
      id: id ?? this.id,
      routineDayId: routineDayId,
      exerciseId: exerciseId ?? this.exerciseId,
      exerciseName: exerciseName ?? this.exerciseName,
      targetMuscle: targetMuscle ?? this.targetMuscle,
      orderIndex: orderIndex ?? this.orderIndex,
      targetSets: targetSets ?? (sets.isNotEmpty ? sets.length : this.targetSets),
      targetReps: targetReps ?? (sets.isNotEmpty ? sets.first.targetReps : this.targetReps),
      targetRepMin: targetRepMin ?? this.targetRepMin,
      targetRepMax: targetRepMax ?? this.targetRepMax,
      targetWeight: targetWeight ?? (sets.isNotEmpty ? sets.first.targetWeight : this.targetWeight),
      restSeconds: restSeconds ?? this.restSeconds,
      notes: notes ?? this.notes,
      exercise: exercise ?? this.exercise,
      plannedSets: sets,
    );
  }
}
