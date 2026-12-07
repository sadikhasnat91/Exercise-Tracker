import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../core/services/muscle_anatomy_service.dart';
import '../../../core/services/supabase_service.dart';
import '../../../data/models/body_weight_model.dart';
import '../../../data/models/exercise_pr_model.dart';
import '../../../data/models/fitness_goal_model.dart';
import '../../../data/models/user_profile_model.dart';
import '../../../data/models/workout_session_model.dart';
import '../../profile/controllers/profile_controller.dart';

class VolumeChartPoint {
  final String label;
  final double volumeKg;
  final int sessionsCount;
  final int setsCount;

  const VolumeChartPoint({
    required this.label,
    required this.volumeKg,
    required this.sessionsCount,
    required this.setsCount,
  });
}

class ExerciseStrengthPoint {
  final DateTime date;
  final String label;
  final double maxWeightKg;
  final double estimated1rmKg;
  final double volumeKg;

  const ExerciseStrengthPoint({
    required this.date,
    required this.label,
    required this.maxWeightKg,
    required this.estimated1rmKg,
    required this.volumeKg,
  });
}

class OverloadHistoryEvent {
  final DateTime date;
  final String exerciseName;
  final String badgeText;
  final String detailText;
  final bool isRegression;

  const OverloadHistoryEvent({
    required this.date,
    required this.exerciseName,
    required this.badgeText,
    required this.detailText,
    required this.isRegression,
  });
}

class ProgressController extends GetxController {
  final SupabaseService _supabase = SupabaseService();

  final weightLogs = <BodyWeightLog>[].obs;
  final workoutSessions = <WorkoutSession>[].obs;
  final personalRecords = <ExercisePersonalRecord>[].obs;
  final profile = Rxn<UserProfile>();
  final goal = Rxn<FitnessGoal>();
  final isLoading = false.obs;
  final errorMessage = RxnString();

  // Analysis filter: 'Daily', 'Weekly', 'Monthly'
  final selectedAnalysisFilter = 'Daily'.obs;
  final selectedDailyDate = DateTime.now().obs;
  final selectedStrengthExercise = ''.obs;

  // Memoization cache keyed by workoutSessions state + current date
  String? _cacheGuardKey;
  final Map<String, dynamic> _analyticsCache = {};

  void _ensureFreshCache() {
    final now = DateTime.now();
    final len = workoutSessions.length;
    final firstId = len > 0 ? workoutSessions.first.id : '';
    final lastId = len > 0 ? workoutSessions.last.id : '';
    final guard = '$len|$firstId|$lastId|${now.year}-${now.month}-${now.day}';
    if (_cacheGuardKey != guard) {
      _cacheGuardKey = guard;
      _analyticsCache.clear();
    }
  }

  @visibleForTesting
  void invalidateAnalyticsCache() {
    _cacheGuardKey = null;
    _analyticsCache.clear();
  }

  T _memoize<T>(String key, T Function() compute) {
    _ensureFreshCache();
    if (_analyticsCache.containsKey(key)) {
      return _analyticsCache[key] as T;
    }
    final value = compute();
    _analyticsCache[key] = value;
    return value;
  }

  @override
  void onInit() {
    super.onInit();
    ever(workoutSessions, (_) => invalidateAnalyticsCache());
    loadProgressData();
  }

  Future<void> loadProgressData() async {
    try {
      isLoading.value = true;
      errorMessage.value = null;
      final results = await Future.wait<dynamic>([
        _supabase.getProfile(),
        _supabase.getGoal(),
        _supabase.getBodyWeightLogs(),
        _supabase.getWorkoutSessions(),
        _supabase.getPersonalRecords(),
      ]);
      profile.value = results[0] as UserProfile?;
      goal.value = results[1] as FitnessGoal?;
      weightLogs.value = results[2] as List<BodyWeightLog>;
      invalidateAnalyticsCache();
      workoutSessions.value = results[3] as List<WorkoutSession>;
      personalRecords.value = results[4] as List<ExercisePersonalRecord>;

      final exercises = distinctLoggedExercises;
      if (exercises.isNotEmpty && !exercises.contains(selectedStrengthExercise.value)) {
        selectedStrengthExercise.value = exercises.first;
      }
    } catch (e) {
      errorMessage.value = 'Error loading analysis data: $e';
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
      'Weight Logged',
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

  // ==========================================
  // DATE-BASED ANALYSIS AGGREGATIONS
  // ==========================================
  DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime _startOfWeek(DateTime d) {
    // Saturday-based or Monday-based standard calendar week (use Monday as start of ISO week)
    final day = _dayOnly(d);
    return day.subtract(Duration(days: day.weekday - 1));
  }

  // A. DAILY ANALYSIS
  List<WorkoutSession> get dailySessions {
    final target = _dayOnly(selectedDailyDate.value);
    final key = 'dailySessions:${target.year}-${target.month}-${target.day}';
    return _memoize(key, () {
      return workoutSessions.where((s) => _dayOnly(s.startedAt) == target).toList();
    });
  }

  double get dailyTotalVolumeKg => dailySessions.fold(0.0, (sum, s) => sum + s.totalVolume);
  int get dailyExercisesCompleted => dailySessions.fold(0, (sum, s) => sum + s.completedExercisesCount);
  int get dailyTotalSets => dailySessions.fold(0, (sum, s) => sum + s.totalCompletedSets);
  int get dailyTotalReps => dailySessions.fold(0, (sum, s) => sum + s.totalCompletedReps);
  int get dailyDurationMinutes => (dailySessions.fold(0, (sum, s) => sum + s.durationSeconds) / 60).round();

  // B. WEEKLY ANALYSIS
  List<WorkoutSession> get currentWeekSessions => _memoize('currentWeekSessions', () {
        final start = _startOfWeek(DateTime.now());
        final end = start.add(const Duration(days: 7));
        return workoutSessions.where((s) => !s.startedAt.isBefore(start) && s.startedAt.isBefore(end)).toList();
      });

  List<WorkoutSession> get previousWeekSessions => _memoize('previousWeekSessions', () {
        final start = _startOfWeek(DateTime.now()).subtract(const Duration(days: 7));
        final end = start.add(const Duration(days: 7));
        return workoutSessions.where((s) => !s.startedAt.isBefore(start) && s.startedAt.isBefore(end)).toList();
      });

  double get weeklyTotalVolumeKg => currentWeekSessions.fold(0.0, (sum, s) => sum + s.totalVolume);
  double get previousWeekVolumeKg => previousWeekSessions.fold(0.0, (sum, s) => sum + s.totalVolume);
  double get weeklyVolumeDeltaPct {
    if (previousWeekVolumeKg <= 0) return 0.0;
    return ((weeklyTotalVolumeKg - previousWeekVolumeKg) / previousWeekVolumeKg) * 100.0;
  }

  int get weeklyTotalSets => currentWeekSessions.fold(0, (sum, s) => sum + s.totalCompletedSets);
  int get weeklyTotalReps => currentWeekSessions.fold(0, (sum, s) => sum + s.totalCompletedReps);

  double get weeklyConsistencyRate {
    final targetDays = goal.value?.weeklyWorkoutDays ?? 4;
    final count = currentWeekSessions.length;
    return targetDays > 0 ? (count / targetDays).clamp(0.0, 1.0) : 0.0;
  }

  // C. MONTHLY ANALYSIS
  List<WorkoutSession> get currentMonthSessions => _memoize('currentMonthSessions', () {
        final now = DateTime.now();
        return workoutSessions.where((s) => s.startedAt.year == now.year && s.startedAt.month == now.month).toList();
      });

  List<WorkoutSession> get previousMonthSessions => _memoize('previousMonthSessions', () {
        final now = DateTime.now();
        final prevMonth = DateTime(now.year, now.month - 1, 1);
        return workoutSessions
            .where((s) => s.startedAt.year == prevMonth.year && s.startedAt.month == prevMonth.month)
            .toList();
      });

  double get monthlyTotalVolumeKg => currentMonthSessions.fold(0.0, (sum, s) => sum + s.totalVolume);
  double get previousMonthVolumeKg => previousMonthSessions.fold(0.0, (sum, s) => sum + s.totalVolume);
  double get monthlyVolumeDeltaPct {
    if (previousMonthVolumeKg <= 0) return 0.0;
    return ((monthlyTotalVolumeKg - previousMonthVolumeKg) / previousMonthVolumeKg) * 100.0;
  }

  int get monthlyTotalSets => currentMonthSessions.fold(0, (sum, s) => sum + s.totalCompletedSets);
  int get monthlyTotalReps => currentMonthSessions.fold(0, (sum, s) => sum + s.totalCompletedReps);

  double get monthlyConsistencyRate {
    final weeklyTarget = goal.value?.weeklyWorkoutDays ?? 4;
    final monthlyTarget = weeklyTarget * 4;
    return monthlyTarget > 0 ? (currentMonthSessions.length / monthlyTarget).clamp(0.0, 1.0) : 0.0;
  }

  double get totalLifetimeVolume => _memoize('totalLifetimeVolume', () {
        return workoutSessions.fold(0.0, (sum, s) => sum + s.totalVolume);
      });

  // ==========================================
  // 5 INTERACTIVE GRAPH DATASETS
  // ==========================================

  /// 1. Daily Training Volume Graph (Last 7 days)
  List<VolumeChartPoint> get dailyVolumeChartPoints => _memoize('dailyVolumeChartPoints', () {
        final today = _dayOnly(DateTime.now());
        final points = <VolumeChartPoint>[];
        for (int i = 6; i >= 0; i--) {
          final day = today.subtract(Duration(days: i));
          final matches = workoutSessions.where((s) => _dayOnly(s.startedAt) == day).toList();
          points.add(
            VolumeChartPoint(
              label: DateFormat('E\nd').format(day),
              volumeKg: matches.fold(0.0, (sum, s) => sum + s.totalVolume),
              sessionsCount: matches.length,
              setsCount: matches.fold(0, (sum, s) => sum + s.totalCompletedSets),
            ),
          );
        }
        return points;
      });

  /// 2. Weekly Training Volume Graph (Last 8 weeks)
  List<VolumeChartPoint> get weeklyVolumeChartPoints => _memoize('weeklyVolumeChartPoints', () {
        final thisWeekStart = _startOfWeek(DateTime.now());
        final points = <VolumeChartPoint>[];
        for (int i = 7; i >= 0; i--) {
          final start = thisWeekStart.subtract(Duration(days: i * 7));
          final end = start.add(const Duration(days: 7));
          final matches = workoutSessions
              .where((s) => !s.startedAt.isBefore(start) && s.startedAt.isBefore(end))
              .toList();
          points.add(
            VolumeChartPoint(
              label: DateFormat('M/d').format(start),
              volumeKg: matches.fold(0.0, (sum, s) => sum + s.totalVolume),
              sessionsCount: matches.length,
              setsCount: matches.fold(0, (sum, s) => sum + s.totalCompletedSets),
            ),
          );
        }
        return points;
      });

  /// 3. Monthly Training Volume Graph (Last 6 months)
  List<VolumeChartPoint> get monthlyVolumeChartPoints => _memoize('monthlyVolumeChartPoints', () {
        final now = DateTime.now();
        final points = <VolumeChartPoint>[];
        for (int i = 5; i >= 0; i--) {
          final monthDate = DateTime(now.year, now.month - i, 1);
          final matches = workoutSessions
              .where((s) => s.startedAt.year == monthDate.year && s.startedAt.month == monthDate.month)
              .toList();
          points.add(
            VolumeChartPoint(
              label: DateFormat('MMM').format(monthDate),
              volumeKg: matches.fold(0.0, (sum, s) => sum + s.totalVolume),
              sessionsCount: matches.length,
              setsCount: matches.fold(0, (sum, s) => sum + s.totalCompletedSets),
            ),
          );
        }
        return points;
      });

  /// Distinct logged exercise names across all actual sessions
  List<String> get distinctLoggedExercises => _memoize('distinctLoggedExercises', () {
        final Map<String, String> byKey = {};
        for (final s in workoutSessions) {
          for (final ex in s.exercises) {
            if (ex.sets.any((set) => set.isCompleted && set.reps > 0)) {
              final key = ex.exerciseName.trim().toLowerCase();
              byKey.putIfAbsent(key, () => ex.exerciseName.trim());
            }
          }
        }
        return byKey.values.toList()..sort();
      });

  /// 4. Individual Exercise Strength Progression Graph
  List<ExerciseStrengthPoint> strengthSeriesForExercise(String exerciseName) {
    if (exerciseName.trim().isEmpty) return [];
    final key = exerciseName.trim().toLowerCase();
    return _memoize('strengthSeries:$key', () {
      final sorted = List<WorkoutSession>.from(workoutSessions)
        ..sort((a, b) => a.startedAt.compareTo(b.startedAt));

      final points = <ExerciseStrengthPoint>[];
      for (final s in sorted) {
        for (final ex in s.exercises) {
          if (ex.exerciseName.trim().toLowerCase() == key &&
              ex.sets.any((set) => set.isCompleted && set.reps > 0)) {
            points.add(
              ExerciseStrengthPoint(
                date: s.startedAt,
                label: DateFormat('M/d').format(s.startedAt),
                maxWeightKg: ex.maxWeight,
                estimated1rmKg: ex.bestEstimated1rm,
                volumeKg: ex.totalVolume,
              ),
            );
          }
        }
      }
      return points;
    });
  }

  /// 5. Overall PR Progression Graph (tracks running cumulative PR milestones by date)
  List<ExerciseStrengthPoint> get overallPrProgressionPoints => _memoize('overallPrProgressionPoints', () {
        final sorted = List<WorkoutSession>.from(workoutSessions)
          ..sort((a, b) => a.startedAt.compareTo(b.startedAt));

        final Map<String, double> bestWeightSoFar = {};
        final Map<String, double> best1rmSoFar = {};
        final points = <ExerciseStrengthPoint>[];

        for (final s in sorted) {
          bool hitPrInSession = false;
          double sessionTop1rm = 0.0;
          double sessionTopWeight = 0.0;

          for (final ex in s.exercises) {
            if (!ex.sets.any((set) => set.isCompleted && set.reps > 0)) continue;
            final key = ex.exerciseName.trim().toLowerCase();
            final prevW = bestWeightSoFar[key] ?? 0.0;
            final prev1rm = best1rmSoFar[key] ?? 0.0;

            if (ex.maxWeight > prevW) {
              bestWeightSoFar[key] = ex.maxWeight;
              hitPrInSession = true;
            }
            if (ex.bestEstimated1rm > prev1rm) {
              best1rmSoFar[key] = ex.bestEstimated1rm;
              hitPrInSession = true;
            }
            if (ex.maxWeight > sessionTopWeight) sessionTopWeight = ex.maxWeight;
            if (ex.bestEstimated1rm > sessionTop1rm) sessionTop1rm = ex.bestEstimated1rm;
          }

          if (hitPrInSession && (sessionTopWeight > 0 || sessionTop1rm > 0)) {
            final totalPrPower = best1rmSoFar.values.fold(0.0, (a, b) => a + b);
            points.add(
              ExerciseStrengthPoint(
                date: s.startedAt,
                label: DateFormat('M/d').format(s.startedAt),
                maxWeightKg: sessionTopWeight,
                estimated1rmKg: totalPrPower,
                volumeKg: s.totalVolume,
              ),
            );
          }
        }
        return points;
      });

  /// Real Progressive Overload History calculated chronologically across consecutive logged sessions
  List<OverloadHistoryEvent> get progressiveOverloadHistory => _memoize('progressiveOverloadHistory', () {
        final sorted = List<WorkoutSession>.from(workoutSessions)
          ..sort((a, b) => a.startedAt.compareTo(b.startedAt));

        final Map<String, WorkoutSessionExercise> lastSeen = {};
        final events = <OverloadHistoryEvent>[];

        for (final s in sorted) {
          for (final ex in s.exercises) {
            if (!ex.sets.any((set) => set.isCompleted && set.reps > 0)) continue;
            final key = ex.exerciseName.trim().toLowerCase();
            final prev = lastSeen[key];

            if (prev != null) {
              if (ex.maxWeight > prev.maxWeight && prev.maxWeight > 0) {
                final pct = ((ex.maxWeight - prev.maxWeight) / prev.maxWeight) * 100.0;
                events.add(
                  OverloadHistoryEvent(
                    date: s.startedAt,
                    exerciseName: ex.exerciseName,
                    badgeText: '+${pct.toStringAsFixed(2)}% Weight',
                    detailText: '${prev.maxWeight.toStringAsFixed(1)} → ${ex.maxWeight.toStringAsFixed(1)} kg',
                    isRegression: false,
                  ),
                );
              } else if (ex.totalVolume > prev.totalVolume && prev.totalVolume > 0) {
                final pct = ((ex.totalVolume - prev.totalVolume) / prev.totalVolume) * 100.0;
                events.add(
                  OverloadHistoryEvent(
                    date: s.startedAt,
                    exerciseName: ex.exerciseName,
                    badgeText: '+${pct.toStringAsFixed(1)}% Volume',
                    detailText: '${prev.totalVolume.toStringAsFixed(0)} → ${ex.totalVolume.toStringAsFixed(0)} kg',
                    isRegression: false,
                  ),
                );
              } else if (ex.totalReps > prev.totalReps) {
                events.add(
                  OverloadHistoryEvent(
                    date: s.startedAt,
                    exerciseName: ex.exerciseName,
                    badgeText: '+${ex.totalReps - prev.totalReps} Reps',
                    detailText: '${prev.totalReps} → ${ex.totalReps} reps',
                    isRegression: false,
                  ),
                );
              } else if (ex.maxWeight < prev.maxWeight || ex.totalVolume < prev.totalVolume) {
                final pct = prev.totalVolume > 0 ? ((ex.totalVolume - prev.totalVolume) / prev.totalVolume) * 100.0 : 0.0;
                events.add(
                  OverloadHistoryEvent(
                    date: s.startedAt,
                    exerciseName: ex.exerciseName,
                    badgeText: '${pct.toStringAsFixed(1)}% Regression',
                    detailText: '${prev.totalVolume.toStringAsFixed(0)} → ${ex.totalVolume.toStringAsFixed(0)} kg vol',
                    isRegression: true,
                  ),
                );
              }
            }
            lastSeen[key] = ex;
          }
        }

        return events.reversed.take(12).toList();
      });

  // ==========================================
  // WEEKLY 3D MUSCLE ACTIVATION HEATMAP (KEPT)
  // ==========================================
  Map<MuscleGroup, double> get weeklyMuscleScores => _memoize('weeklyMuscleScores', () {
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
      });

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
      mechanics: '$weeklyTotalCompletedSets Sets',
      coachingCues: const ['Bright Volt = Highest weekly set volume', 'Cyan = Moderate/synergist volume'],
    );
  }

  int get weeklyTotalCompletedSets => _memoize('weeklyTotalCompletedSets', () {
        final past7Days = DateTime.now().subtract(const Duration(days: 7));
        int count = 0;
        for (final s in workoutSessions.where((s) => s.startedAt.isAfter(past7Days))) {
          for (final ex in s.exercises) {
            count += ex.sets.where((set) => set.isCompleted).length;
          }
        }
        return count;
      });

  Map<String, int> get weeklySplitCategorySets => _memoize('weeklySplitCategorySets', () {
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
      });
}
