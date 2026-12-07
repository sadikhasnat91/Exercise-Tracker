import 'exercise_model.dart';

const List<String> kProgramWeekdays = [
  'Saturday',
  'Sunday',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Flexible',
];

const List<String> kEquipmentTypes = [
  'Barbell',
  'Dumbbell',
  'Machine',
  'Cable',
  'Bodyweight',
  'Kettlebell',
  'Resistance Band',
  'Other',
];

int? weekdayNameToDartInt(String weekday) {
  switch (weekday.toLowerCase()) {
    case 'monday':
      return DateTime.monday;
    case 'tuesday':
      return DateTime.tuesday;
    case 'wednesday':
      return DateTime.wednesday;
    case 'thursday':
      return DateTime.thursday;
    case 'friday':
      return DateTime.friday;
    case 'saturday':
      return DateTime.saturday;
    case 'sunday':
      return DateTime.sunday;
    default:
      return null;
  }
}

String dartIntToWeekdayName(int weekday) {
  switch (weekday) {
    case DateTime.monday:
      return 'Monday';
    case DateTime.tuesday:
      return 'Tuesday';
    case DateTime.wednesday:
      return 'Wednesday';
    case DateTime.thursday:
      return 'Thursday';
    case DateTime.friday:
      return 'Friday';
    case DateTime.saturday:
      return 'Saturday';
    case DateTime.sunday:
      return 'Sunday';
    default:
      return 'Flexible';
  }
}

class WorkoutRoutine {
  final String id;
  final String userId;
  final String name;
  final int durationWeeks;
  final String splitType;
  final String? description;
  final bool isActive;
  final List<RoutineDay> days;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  WorkoutRoutine({
    required this.id,
    required this.userId,
    required this.name,
    this.durationWeeks = 12,
    this.splitType = 'Custom',
    this.description,
    this.isActive = false,
    this.days = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory WorkoutRoutine.fromJson(Map<String, dynamic> json) {
    final rawDays = (json['program_training_days'] ?? json['routine_days']) as List<dynamic>? ?? [];
    final parsedDays = rawDays
        .map((d) => RoutineDay.fromJson(d as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    return WorkoutRoutine(
      id: json['id'] as String,
      userId: json['user_id'] as String? ?? 'local-user-id',
      name: json['name'] as String? ?? 'Workout Program',
      durationWeeks: json['duration_weeks'] as int? ?? 12,
      splitType: json['split_type'] as String? ?? 'Program',
      description: (json['notes'] ?? json['description']) as String?,
      isActive: json['is_active'] as bool? ?? false,
      days: parsedDays,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
      updatedAt: json['updated_at'] != null ? DateTime.tryParse(json['updated_at'].toString()) : null,
    );
  }

  /// Supabase row payload for `workout_programs`.
  Map<String, dynamic> toProgramDbJson() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'duration_weeks': durationWeeks,
      'notes': description,
      'is_active': isActive,
      'updated_at': (updatedAt ?? DateTime.now()).toIso8601String(),
    };
  }

  /// Full nested JSON for SharedPreferences cache & offline queue.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'duration_weeks': durationWeeks,
      'split_type': splitType,
      'notes': description,
      'description': description,
      'is_active': isActive,
      'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
      'updated_at': (updatedAt ?? DateTime.now()).toIso8601String(),
      'program_training_days': days.map((d) => d.toJson()).toList(),
    };
  }

  WorkoutRoutine copyWith({
    String? userId,
    String? name,
    int? durationWeeks,
    String? splitType,
    String? description,
    bool? isActive,
    List<RoutineDay>? days,
  }) {
    return WorkoutRoutine(
      id: id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      durationWeeks: durationWeeks ?? this.durationWeeks,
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
  final String userId;
  final String weekday;
  final String dayTitle;
  final int orderIndex;
  final String? notes;
  final List<RoutineDayExercise> exercises;

  RoutineDay({
    required this.id,
    required this.routineId,
    this.userId = 'local-user-id',
    this.weekday = 'Saturday',
    required String dayName,
    String? dayTitle,
    int? dayOfWeek,
    this.orderIndex = 0,
    this.notes,
    this.exercises = const [],
  }) : dayTitle = (dayTitle != null && dayTitle.trim().isNotEmpty) ? dayTitle.trim() : dayName.trim();

  String get dayName => weekday == 'Flexible' || weekday.isEmpty ? dayTitle : '$weekday – $dayTitle';

  int? get dayOfWeek => weekdayNameToDartInt(weekday);

  factory RoutineDay.fromJson(Map<String, dynamic> json) {
    final rawEx = (json['program_exercises'] ?? json['routine_day_exercises']) as List<dynamic>? ?? [];
    final parsedExercises = rawEx
        .map((e) => RoutineDayExercise.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    final rawWeekday = json['weekday'] as String?;
    final legacyDow = json['day_of_week'] as int?;
    final resolvedWeekday = (rawWeekday != null && rawWeekday.isNotEmpty)
        ? rawWeekday
        : (legacyDow != null ? dartIntToWeekdayName(legacyDow) : 'Flexible');

    final rawTitle = (json['day_title'] ?? json['day_name'] ?? 'Training Day') as String;

    return RoutineDay(
      id: json['id'] as String,
      routineId: (json['program_id'] ?? json['routine_id']) as String,
      userId: json['user_id'] as String? ?? 'local-user-id',
      weekday: resolvedWeekday,
      dayName: rawTitle,
      dayTitle: rawTitle,
      orderIndex: json['order_index'] as int? ?? 0,
      notes: json['notes'] as String?,
      exercises: parsedExercises,
    );
  }

  /// Supabase row payload for `program_training_days`.
  Map<String, dynamic> toDayDbJson(String ownerUserId) {
    return {
      'id': id,
      'program_id': routineId,
      'user_id': ownerUserId,
      'weekday': weekday,
      'day_title': dayTitle,
      'order_index': orderIndex,
      'notes': notes,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'program_id': routineId,
      'routine_id': routineId,
      'user_id': userId,
      'weekday': weekday,
      'day_title': dayTitle,
      'day_name': dayTitle,
      'order_index': orderIndex,
      'notes': notes,
      'program_exercises': exercises.map((e) => e.toJson()).toList(),
    };
  }

  RoutineDay copyWith({
    String? userId,
    String? weekday,
    String? dayName,
    String? dayTitle,
    int? orderIndex,
    String? notes,
    List<RoutineDayExercise>? exercises,
  }) {
    return RoutineDay(
      id: id,
      routineId: routineId,
      userId: userId ?? this.userId,
      weekday: weekday ?? this.weekday,
      dayName: dayTitle ?? dayName ?? this.dayTitle,
      dayTitle: dayTitle ?? dayName ?? this.dayTitle,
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
  final String userId;
  final String exerciseId;
  final String exerciseName;
  final String targetMuscle;
  final String equipmentType;
  final int orderIndex;
  final int targetSets;
  final int targetReps;
  final double targetWeight;
  final int restSeconds;
  final String? notes;
  final ExerciseModel? exercise;

  RoutineDayExercise({
    required this.id,
    required this.routineDayId,
    this.userId = 'local-user-id',
    this.exerciseId = '',
    required this.exerciseName,
    this.targetMuscle = 'General',
    this.equipmentType = 'Barbell',
    this.orderIndex = 0,
    this.targetSets = 3,
    this.targetReps = 10,
    this.targetWeight = 0.0,
    this.restSeconds = 90,
    this.notes,
    this.exercise,
  });

  int get targetRepMin => targetReps;
  int get targetRepMax => targetReps;
  String get repRangeText => '$targetReps';
  List<PlannedSetData> get plannedSets => List.generate(
        targetSets > 0 ? targetSets : 1,
        (i) => PlannedSetData(setNumber: i + 1, targetWeight: targetWeight, targetReps: targetReps),
      );

  factory RoutineDayExercise.fromJson(Map<String, dynamic> json) {
    final exerciseMap = json['exercises'] as Map<String, dynamic>?;
    return RoutineDayExercise(
      id: json['id'] as String,
      routineDayId: (json['training_day_id'] ?? json['routine_day_id']) as String,
      userId: json['user_id'] as String? ?? 'local-user-id',
      exerciseId: json['exercise_id'] as String? ?? '',
      exerciseName: (json['exercise_name'] ?? exerciseMap?['name'] ?? 'Exercise') as String,
      targetMuscle: (json['target_muscle'] ?? exerciseMap?['target_muscle'] ?? 'General') as String,
      equipmentType: (json['equipment_type'] ?? exerciseMap?['equipment'] ?? 'Barbell') as String,
      orderIndex: json['order_index'] as int? ?? 0,
      targetSets: json['target_sets'] as int? ?? 3,
      targetReps: json['target_reps'] as int? ?? 10,
      targetWeight: (json['target_weight'] as num?)?.toDouble() ?? 0.0,
      restSeconds: json['rest_seconds'] as int? ?? 90,
      notes: json['notes'] as String?,
      exercise: exerciseMap != null ? ExerciseModel.fromJson(exerciseMap) : null,
    );
  }

  /// Supabase row payload for `program_exercises`.
  Map<String, dynamic> toExerciseDbJson(String ownerUserId) {
    return {
      'id': id,
      'training_day_id': routineDayId,
      'user_id': ownerUserId,
      'exercise_name': exerciseName,
      'target_muscle': targetMuscle,
      'equipment_type': equipmentType,
      'target_sets': targetSets,
      'target_reps': targetReps,
      'rest_seconds': restSeconds,
      'order_index': orderIndex,
      'notes': notes,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'training_day_id': routineDayId,
      'routine_day_id': routineDayId,
      'user_id': userId,
      'exercise_id': exerciseId,
      'exercise_name': exerciseName,
      'target_muscle': targetMuscle,
      'equipment_type': equipmentType,
      'order_index': orderIndex,
      'target_sets': targetSets,
      'target_reps': targetReps,
      'target_weight': targetWeight,
      'rest_seconds': restSeconds,
      'notes': notes,
    };
  }

  RoutineDayExercise copyWith({
    String? id,
    String? userId,
    String? exerciseId,
    String? exerciseName,
    String? targetMuscle,
    String? equipmentType,
    int? orderIndex,
    int? targetSets,
    int? targetReps,
    double? targetWeight,
    int? restSeconds,
    String? notes,
    ExerciseModel? exercise,
  }) {
    return RoutineDayExercise(
      id: id ?? this.id,
      routineDayId: routineDayId,
      userId: userId ?? this.userId,
      exerciseId: exerciseId ?? this.exerciseId,
      exerciseName: exerciseName ?? this.exerciseName,
      targetMuscle: targetMuscle ?? this.targetMuscle,
      equipmentType: equipmentType ?? this.equipmentType,
      orderIndex: orderIndex ?? this.orderIndex,
      targetSets: targetSets ?? this.targetSets,
      targetReps: targetReps ?? this.targetReps,
      targetWeight: targetWeight ?? this.targetWeight,
      restSeconds: restSeconds ?? this.restSeconds,
      notes: notes ?? this.notes,
      exercise: exercise ?? this.exercise,
    );
  }
}
