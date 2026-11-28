import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/muscle_anatomy_service.dart';
import '../../../core/services/supabase_service.dart';
import '../../../data/models/body_weight_model.dart';
import '../../../data/models/user_profile_model.dart';
import '../../../data/models/fitness_goal_model.dart';
import '../../../data/models/workout_session_model.dart';
import '../../profile/controllers/profile_controller.dart';

class ProgressController extends GetxController {
  final SupabaseService _supabase = SupabaseService();

  final weightLogs = <BodyWeightLog>[].obs;
  final workoutSessions = <WorkoutSession>[].obs;
  final profile = Rxn<UserProfile>();
  final goal = Rxn<FitnessGoal>();
  final isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadProgressData();
  }

  Future<void> loadProgressData() async {
    try {
      isLoading.value = true;
      profile.value = await _supabase.getProfile();
      goal.value = await _supabase.getGoal();
      weightLogs.value = await _supabase.getBodyWeightLogs();
      workoutSessions.value = await _supabase.getWorkoutSessions();
    } catch (e) {
      debugPrint('Error loading progress data: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logWeight(double weight, DateTime date, String? notes) async {
    await _supabase.logBodyWeight(weight, date, notes);
    await loadProgressData();
    if (Get.isRegistered<ProfileController>()) {
      Get.find<ProfileController>().loadProfileAndGoals();
    }
    Get.snackbar(
      'Weight Logged ⚖️',
      'Body weight entry saved to progress trend.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green.withValues(alpha: 0.85),
      colorText: Colors.white,
    );
  }

  Future<void> deleteWeightLog(String logId) async {
    await _supabase.deleteBodyWeightLog(logId);
    await loadProgressData();
    if (Get.isRegistered<ProfileController>()) {
      Get.find<ProfileController>().loadProfileAndGoals();
    }
  }

  double get weeklyConsistencyRate {
    final g = goal.value;
    final targetDays = g?.weeklyWorkoutDays ?? 4;
    final past7Days = DateTime.now().subtract(const Duration(days: 7));
    final count = workoutSessions.where((s) => s.startedAt.isAfter(past7Days)).length;
    return targetDays > 0 ? (count / targetDays).clamp(0.0, 1.0) : 0.0;
  }

  double get totalLifetimeVolume {
    double vol = 0;
    for (var s in workoutSessions) {
      vol += s.totalVolume;
    }
    return vol;
  }

  /// Computes weighted muscle activation scores from real completed sets in the past 7 days
  Map<MuscleGroup, double> get weeklyMuscleScores {
    final past7Days = DateTime.now().subtract(const Duration(days: 7));
    final recentSessions = workoutSessions.where((s) => s.startedAt.isAfter(past7Days));
    final Map<MuscleGroup, double> scores = {};

    for (final session in recentSessions) {
      for (final ex in session.exercises) {
        final completedSets = ex.sets.where((s) => s.isCompleted).length;
        if (completedSets <= 0) continue;

        final mapping = MuscleAnatomyService.resolveExercise(
          ex.exerciseName,
          targetMuscleFallback: ex.targetMuscle,
        );
        for (final pm in mapping.primaryMuscles) {
          scores[pm] = (scores[pm] ?? 0) + completedSets * 1.0;
        }
        for (final sm in mapping.secondaryMuscles) {
          scores[sm] = (scores[sm] ?? 0) + completedSets * 0.5;
        }
      }
    }
    return scores;
  }

  /// Dynamic 3D Heatmap mapping built directly from the user's real past-7-day workouts
  ExerciseMuscleMapping get weeklyMuscleHeatmapMapping {
    final scores = weeklyMuscleScores;
    if (scores.isEmpty) {
      return const ExerciseMuscleMapping(
        exerciseName: 'Weekly Training Heatmap',
        primaryOrientation: BodyOrientation.front,
        primaryMuscles: [],
        secondaryMuscles: [],
        movementType: 'No Logs',
        mechanics: 'Past 7 Days',
        coachingCues: ['Complete workouts this week to illuminate trained muscles in 3D.'],
      );
    }

    final maxScore = scores.values.reduce((a, b) => a > b ? a : b);
    final List<MuscleGroup> primary = [];
    final List<MuscleGroup> secondary = [];

    scores.forEach((group, score) {
      if (score >= maxScore * 0.5) {
        primary.add(group);
      } else {
        secondary.add(group);
      }
    });

    // Pick orientation where the highest trained muscle resides
    MuscleGroup topGroup = primary.first;
    double topVal = -1;
    scores.forEach((g, v) {
      if (v > topVal) {
        topVal = v;
        topGroup = g;
      }
    });
    final topInfo = MuscleAnatomyService.muscleRegistry[topGroup];

    return ExerciseMuscleMapping(
      exerciseName: '7-Day Muscle Activation',
      primaryOrientation: topInfo?.orientation ?? BodyOrientation.front,
      primaryMuscles: primary,
      secondaryMuscles: secondary,
      movementType: '7-Day Heatmap',
      mechanics: '${weeklyTotalCompletedSets} Sets',
      coachingCues: const ['Bright Volt = Highest weekly set volume', 'Cyan = Moderate/synergist volume'],
    );
  }

  int get weeklyTotalCompletedSets {
    final past7Days = DateTime.now().subtract(const Duration(days: 7));
    int count = 0;
    for (final s in workoutSessions.where((s) => s.startedAt.isAfter(past7Days))) {
      for (final ex in s.exercises) {
        count += ex.sets.where((set) => set.isCompleted).length;
      }
    }
    return count;
  }

  /// Real completed set counts grouped by major training splits over the past 7 days
  Map<String, int> get weeklySplitCategorySets {
    final past7Days = DateTime.now().subtract(const Duration(days: 7));
    final Map<String, int> counts = {
      'Push (Chest & Triceps)': 0,
      'Pull (Back & Biceps)': 0,
      'Legs (Quads, Hams & Glutes)': 0,
      'Shoulders & Core': 0,
    };

    for (final s in workoutSessions.where((s) => s.startedAt.isAfter(past7Days))) {
      for (final ex in s.exercises) {
        final completed = ex.sets.where((set) => set.isCompleted).length;
        if (completed <= 0) continue;

        final mapping = MuscleAnatomyService.resolveExercise(
          ex.exerciseName,
          targetMuscleFallback: ex.targetMuscle,
        );
        final primary = mapping.primaryMuscles.isNotEmpty ? mapping.primaryMuscles.first : MuscleGroup.chest;
        if (primary == MuscleGroup.chest || primary == MuscleGroup.upperChest || primary == MuscleGroup.triceps) {
          counts['Push (Chest & Triceps)'] = counts['Push (Chest & Triceps)']! + completed;
        } else if (primary == MuscleGroup.latissimusDorsi ||
            primary == MuscleGroup.upperBack ||
            primary == MuscleGroup.lowerBack ||
            primary == MuscleGroup.biceps ||
            primary == MuscleGroup.forearms) {
          counts['Pull (Back & Biceps)'] = counts['Pull (Back & Biceps)']! + completed;
        } else if (primary == MuscleGroup.quads ||
            primary == MuscleGroup.hamstrings ||
            primary == MuscleGroup.glutes ||
            primary == MuscleGroup.calves ||
            primary == MuscleGroup.adductors) {
          counts['Legs (Quads, Hams & Glutes)'] = counts['Legs (Quads, Hams & Glutes)']! + completed;
        } else {
          counts['Shoulders & Core'] = counts['Shoulders & Core']! + completed;
        }
      }
    }
    return counts;
  }

  /// Real Personal Records computed from logged workout sessions
  List<Map<String, dynamic>> get realExercisePrs {
    final Map<String, Map<String, dynamic>> bestByExercise = {};

    for (final session in workoutSessions) {
      for (final ex in session.exercises) {
        for (final s in ex.sets) {
          if (!s.isCompleted || s.weight <= 0) continue;
          final key = ex.exerciseName.trim();
          final existing = bestByExercise[key];
          if (existing == null || s.weight > (existing['kg'] as double)) {
            bestByExercise[key] = {
              'lift': key.toUpperCase(),
              'kg': s.weight,
              'reps': s.reps,
              'muscle': ex.targetMuscle ?? 'General',
            };
          }
        }
      }
    }

    final list = bestByExercise.values.toList()
      ..sort((a, b) => (b['kg'] as double).compareTo(a['kg'] as double));

    final palette = [AppColors.accent, AppColors.cyan, AppColors.orange, AppColors.emerald];
    final icons = [
      Icons.fitness_center_rounded,
      Icons.accessibility_new_rounded,
      Icons.bolt_rounded,
      Icons.arrow_upward_rounded,
    ];

    final top4 = list.take(4).toList();
    for (int i = 0; i < top4.length; i++) {
      top4[i]['color'] = palette[i % palette.length];
      top4[i]['icon'] = icons[i % icons.length];
    }
    return top4;
  }
}

