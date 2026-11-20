class ExerciseModel {
  final String id;
  final String? userId;
  final String name;
  final String targetMuscle; // Chest, Back, Shoulders, Biceps, Triceps, Legs, Core, Cardio
  final List<String> secondaryMuscles;
  final String equipment; // Barbell, Dumbbell, Cable, Machine, Bodyweight
  final bool isCustom;

  ExerciseModel({
    required this.id,
    this.userId,
    required this.name,
    required this.targetMuscle,
    this.secondaryMuscles = const [],
    this.equipment = 'Barbell',
    this.isCustom = false,
  });

  factory ExerciseModel.fromJson(Map<String, dynamic> json) {
    return ExerciseModel(
      id: json['id'] as String,
      userId: json['user_id'] as String?,
      name: json['name'] as String,
      targetMuscle: json['target_muscle'] as String? ?? 'General',
      secondaryMuscles: (json['secondary_muscles'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      equipment: json['equipment'] as String? ?? 'Barbell',
      isCustom: json['is_custom'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'target_muscle': targetMuscle,
      'secondary_muscles': secondaryMuscles,
      'equipment': equipment,
      'is_custom': isCustom,
    };
  }
}

