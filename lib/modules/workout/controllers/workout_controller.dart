import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import '../../../core/services/supabase_service.dart';
import '../../../data/models/workout_routine_model.dart';
import '../../../data/models/workout_session_model.dart';
import '../../../data/models/exercise_model.dart';
import '../../../routes/app_routes.dart';
import '../../progress/controllers/progress_controller.dart';

class ExerciseOverloadAnalysis {
  final String exerciseName;
  final double currentMaxWeight;
  final double previousMaxWeight;
  final int currentTotalReps;
  final int previousTotalReps;
  final double currentVolume;
  final double previousVolume;
  final bool isPr;
  final String statusText;
  final String nextSessionAdvice;

  ExerciseOverloadAnalysis({
    required this.exerciseName,
    required this.currentMaxWeight,
    required this.previousMaxWeight,
    required this.currentTotalReps,
    required this.previousTotalReps,
    required this.currentVolume,
    required this.previousVolume,
    required this.isPr,
    required this.statusText,
    required this.nextSessionAdvice,
  });
}

class WorkoutCompletionSummary {
  final WorkoutSession session;
  final List<ExerciseOverloadAnalysis> exerciseAnalyses;
  final int prCount;
  final String coachRecommendation;

  WorkoutCompletionSummary({
    required this.session,
    required this.exerciseAnalyses,
    required this.prCount,
    required this.coachRecommendation,
  });
}

class WorkoutController extends GetxController {
  final SupabaseService _supabase = SupabaseService();
  final _uuid = const Uuid();

  final routines = <WorkoutRoutine>[].obs;
  final exercises = <ExerciseModel>[].obs;
  final workoutSessions = <WorkoutSession>[].obs;
  final isLoading = false.obs;

  // Selected Day Index for the active routine on the dashboard
  final selectedDayIndex = 0.obs;

  // Cached previous performances: exerciseName -> PreviousExerciseRecord
  final previousRecords = <String, PreviousExerciseRecord?>{}.obs;

  // Active Live Workout Session State
  final activeSession = Rxn<WorkoutSession>();
  final activeSessionDurationSeconds = 0.obs;
  Timer? _sessionTimer;

  // Rest Timer State
  final restSecondsRemaining = 0.obs;
  final isRestTimerActive = false.obs;
  Timer? _restTimer;

  // Last Completed Workout Summary
  final lastSummary = Rxn<WorkoutCompletionSummary>();

  WorkoutRoutine? get activeRoutine {
    if (routines.isEmpty) return null;
    return routines.firstWhere((r) => r.isActive, orElse: () => routines.first);
  }

  RoutineDay? get selectedRoutineDay {
    final routine = activeRoutine;
    if (routine == null || routine.days.isEmpty) return null;
    final idx = selectedDayIndex.value.clamp(0, routine.days.length - 1);
    return routine.days[idx];
  }

  @override
  void onInit() {
    super.onInit();
    loadWorkoutData();
  }

  Future<void> loadWorkoutData() async {
    try {
      isLoading.value = true;
      exercises.value = await _supabase.getExercises();
      routines.value = await _supabase.getRoutines();
      workoutSessions.value = await _supabase.getWorkoutSessions();

      // Pre-cache previous performance records for all planned exercises
      await preloadPreviousRecords();
    } catch (e) {
      debugPrint('Error loading workout data: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> preloadPreviousRecords() async {
    final active = activeRoutine;
    if (active == null) return;

    for (var day in active.days) {
      for (var ex in day.exercises) {
        if (!previousRecords.containsKey(ex.exerciseName)) {
          final record = await _supabase.getPreviousPerformanceForExercise(ex.exerciseName);
          previousRecords[ex.exerciseName] = record;
        }
      }
    }
  }

  // ==========================================
  // ROUTINE / PLAN MANAGEMENT
  // ==========================================
  Future<void> saveRoutine(WorkoutRoutine routine) async {
    await _supabase.saveRoutine(routine);
    await loadWorkoutData();
    Get.snackbar(
      'Workout Plan Saved! 📋',
      '"${routine.name}" has been saved permanently to your plans.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green.withValues(alpha: 0.85),
      colorText: Colors.white,
    );
  }

  Future<void> setActivePlan(String routineId) async {
    await _supabase.setActiveRoutine(routineId);
    selectedDayIndex.value = 0;
    await loadWorkoutData();
    Get.snackbar(
      'Plan Activated 🎯',
      'Active workout plan updated.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green.withValues(alpha: 0.85),
      colorText: Colors.white,
    );
  }

  Future<void> duplicatePlan(String routineId) async {
    final cloned = await _supabase.duplicateRoutine(routineId);
    await loadWorkoutData();
    Get.snackbar(
      'Plan Duplicated',
      'Created copy: "${cloned.name}".',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.blueAccent.withValues(alpha: 0.85),
      colorText: Colors.white,
    );
  }

  Future<void> deleteRoutine(String id) async {
    await _supabase.deleteRoutine(id);
    await loadWorkoutData();
    Get.snackbar(
      'Plan Deleted',
      'Workout plan removed.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.redAccent.withValues(alpha: 0.85),
      colorText: Colors.white,
    );
  }

  Future<void> addCustomExercise(ExerciseModel exercise) async {
    await _supabase.addCustomExercise(exercise);
    exercises.value = await _supabase.getExercises();
    Get.snackbar(
      'Exercise Created',
      '${exercise.name} added to your library.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green.withValues(alpha: 0.85),
      colorText: Colors.white,
    );
  }

  Future<ExerciseModel> getOrCreateExercise(String name, {String targetMuscle = 'General'}) async {
    final ex = await _supabase.getOrCreateExerciseByName(name, targetMuscle: targetMuscle);
    exercises.value = await _supabase.getExercises();
    return ex;
  }

  // ==========================================
  // LIVE WORKOUT SESSION TRACKING
  // ==========================================
  Future<void> startWorkoutFromRoutineDay(WorkoutRoutine routine, RoutineDay day) async {
    final sessionId = _uuid.v4();
    final List<WorkoutSessionExercise> sessionExercises = [];

    // Pre-fetch previous performance for each planned exercise
    for (int i = 0; i < day.exercises.length; i++) {
      final rEx = day.exercises[i];
      final sessionExId = _uuid.v4();
      final List<WorkoutSet> sets = [];

      final prev = await _supabase.getPreviousPerformanceForExercise(rEx.exerciseName);
      previousRecords[rEx.exerciseName] = prev;

      final count = rEx.plannedSets.isNotEmpty ? rEx.plannedSets.length : rEx.targetSets;
      for (int s = 1; s <= count; s++) {
        double startingWeight = rEx.targetWeight;
        int startingReps = rEx.targetReps;

        if (s - 1 < rEx.plannedSets.length) {
          startingWeight = rEx.plannedSets[s - 1].targetWeight;
          startingReps = rEx.plannedSets[s - 1].targetReps;
        }

        if (startingWeight == 0 && prev != null && prev.sets.isNotEmpty) {
          final matchingPrevSet = s <= prev.sets.length ? prev.sets[s - 1] : prev.sets.last;
          startingWeight = matchingPrevSet.weight;
          if (startingReps == 0) startingReps = matchingPrevSet.reps;
        }

        sets.add(
          WorkoutSet(
            id: _uuid.v4(),
            sessionExerciseId: sessionExId,
            setNumber: s,
            reps: startingReps > 0 ? startingReps : (rEx.targetRepMin > 0 ? rEx.targetRepMin : 10),
            weight: startingWeight,
            setType: 'Normal',
            isCompleted: false,
            restSeconds: rEx.restSeconds,
          ),
        );
      }

      sessionExercises.add(
        WorkoutSessionExercise(
          id: sessionExId,
          sessionId: sessionId,
          exerciseId: rEx.exerciseId,
          exerciseName: rEx.exerciseName,
          targetMuscle: rEx.targetMuscle,
          orderIndex: i,
          notes: rEx.notes,
          sets: sets,
        ),
      );
    }

    activeSession.value = WorkoutSession(
      id: sessionId,
      userId: _supabase.currentUserId ?? 'local-user-id',
      routineId: routine.id,
      routineDayId: day.id,
      name: '${routine.name} • ${day.dayName}',
      startedAt: DateTime.now(),
      status: 'in_progress',
      exercises: sessionExercises,
    );

    _startSessionTimer();
    Get.toNamed(AppRoutes.activeWorkout);
  }

  void startQuickWorkout() {
    final sessionId = _uuid.v4();
    activeSession.value = WorkoutSession(
      id: sessionId,
      userId: _supabase.currentUserId ?? 'local-user-id',
      name: 'Freestyle Gym Session',
      startedAt: DateTime.now(),
      status: 'in_progress',
      exercises: [],
    );

    _startSessionTimer();
    Get.toNamed(AppRoutes.activeWorkout);
  }

  void _startSessionTimer() {
    activeSessionDurationSeconds.value = 0;
    _sessionTimer?.cancel();
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      activeSessionDurationSeconds.value++;
    });
  }

  Future<void> addExerciseToActiveSession(ExerciseModel exercise) async {
    final session = activeSession.value;
    if (session == null) return;

    final prev = await _supabase.getPreviousPerformanceForExercise(exercise.name);
    previousRecords[exercise.name] = prev;

    final sessionExId = _uuid.v4();
    final newEx = WorkoutSessionExercise(
      id: sessionExId,
      sessionId: session.id,
      exerciseId: exercise.id,
      exerciseName: exercise.name,
      targetMuscle: exercise.targetMuscle,
      orderIndex: session.exercises.length,
      sets: [
        WorkoutSet(
          id: _uuid.v4(),
          sessionExerciseId: sessionExId,
          setNumber: 1,
          reps: prev != null && prev.sets.isNotEmpty ? prev.sets.first.reps : 10,
          weight: prev != null && prev.sets.isNotEmpty ? prev.sets.first.weight : 20.0,
          isCompleted: false,
        ),
      ],
    );

    final updatedExercises = List<WorkoutSessionExercise>.from(session.exercises)..add(newEx);
    activeSession.value = WorkoutSession(
      id: session.id,
      userId: session.userId,
      routineId: session.routineId,
      routineDayId: session.routineDayId,
      name: session.name,
      startedAt: session.startedAt,
      status: session.status,
      exercises: updatedExercises,
    );
  }

  Future<void> addDirectExerciseToActiveSession({
    required String exerciseName,
    required String targetMuscle,
    required List<PlannedSetData> plannedSets,
    int restSeconds = 90,
  }) async {
    final session = activeSession.value;
    if (session == null) return;

    final exercise = await _supabase.getOrCreateExerciseByName(exerciseName, targetMuscle: targetMuscle);
    final prev = await _supabase.getPreviousPerformanceForExercise(exercise.name);
    previousRecords[exercise.name] = prev;

    final sessionExId = _uuid.v4();
    final List<WorkoutSet> sets = [];

    final count = plannedSets.isNotEmpty ? plannedSets.length : 3;
    for (int s = 1; s <= count; s++) {
      double w = s - 1 < plannedSets.length ? plannedSets[s - 1].targetWeight : 20.0;
      int r = s - 1 < plannedSets.length ? plannedSets[s - 1].targetReps : 10;
      if (w == 0 && prev != null && prev.sets.isNotEmpty) {
        final mSet = s <= prev.sets.length ? prev.sets[s - 1] : prev.sets.last;
        w = mSet.weight;
        if (r == 0) r = mSet.reps;
      }
      sets.add(
        WorkoutSet(
          id: _uuid.v4(),
          sessionExerciseId: sessionExId,
          setNumber: s,
          reps: r > 0 ? r : 10,
          weight: w,
          setType: 'Normal',
          isCompleted: false,
          restSeconds: restSeconds,
        ),
      );
    }

    final newEx = WorkoutSessionExercise(
      id: sessionExId,
      sessionId: session.id,
      exerciseId: exercise.id,
      exerciseName: exercise.name,
      targetMuscle: exercise.targetMuscle,
      orderIndex: session.exercises.length,
      sets: sets,
    );

    final updatedExercises = List<WorkoutSessionExercise>.from(session.exercises)..add(newEx);
    activeSession.value = WorkoutSession(
      id: session.id,
      userId: session.userId,
      routineId: session.routineId,
      routineDayId: session.routineDayId,
      name: session.name,
      startedAt: session.startedAt,
      status: session.status,
      exercises: updatedExercises,
    );
  }

  void removeExerciseFromActiveSession(int exIdx) {
    final session = activeSession.value;
    if (session == null || exIdx >= session.exercises.length) return;

    final updated = List<WorkoutSessionExercise>.from(session.exercises)..removeAt(exIdx);
    activeSession.value = WorkoutSession(
      id: session.id,
      userId: session.userId,
      routineId: session.routineId,
      routineDayId: session.routineDayId,
      name: session.name,
      startedAt: session.startedAt,
      status: session.status,
      exercises: updated,
    );
  }

  void updateExerciseSetCount(int exerciseIndex, int targetCount) {
    final session = activeSession.value;
    if (session == null || exerciseIndex >= session.exercises.length) return;
    if (targetCount < 1 || targetCount > 30) return;

    final ex = session.exercises[exerciseIndex];
    final currentSets = List<WorkoutSet>.from(ex.sets);
    final currentCount = currentSets.length;

    if (targetCount == currentCount) return;

    if (targetCount > currentCount) {
      // Expand: add new sets while preserving all existing sets and their values
      final lastSet = currentSets.isNotEmpty ? currentSets.last : null;
      final defaultWeight = lastSet?.weight ?? 0.0;
      final defaultReps = (lastSet != null && lastSet.reps > 0) ? lastSet.reps : 10;
      final defaultRest = (lastSet != null && lastSet.restSeconds > 0) ? lastSet.restSeconds : 90;

      for (int i = currentCount; i < targetCount; i++) {
        currentSets.add(
          WorkoutSet(
            id: _uuid.v4(),
            sessionExerciseId: ex.id,
            setNumber: i + 1,
            reps: defaultReps,
            weight: defaultWeight,
            setType: 'Normal',
            isCompleted: false,
            restSeconds: defaultRest,
          ),
        );
      }
    } else {
      // Contract: remove only the excess sets from the end, preserving earlier sets
      currentSets.removeRange(targetCount, currentCount);
    }

    final updatedExercises = List<WorkoutSessionExercise>.from(session.exercises);
    updatedExercises[exerciseIndex] = ex.copyWith(sets: currentSets);

    activeSession.value = WorkoutSession(
      id: session.id,
      userId: session.userId,
      routineId: session.routineId,
      routineDayId: session.routineDayId,
      name: session.name,
      startedAt: session.startedAt,
      status: session.status,
      exercises: updatedExercises,
    );
  }

  void addSetToExercise(int exerciseIndex) {
    final session = activeSession.value;
    if (session == null || exerciseIndex >= session.exercises.length) return;

    final ex = session.exercises[exerciseIndex];
    final lastSet = ex.sets.isNotEmpty ? ex.sets.last : null;
    final newSet = WorkoutSet(
      id: _uuid.v4(),
      sessionExerciseId: ex.id,
      setNumber: ex.sets.length + 1,
      reps: lastSet?.reps ?? 10,
      weight: lastSet?.weight ?? 20,
      setType: 'Normal',
      isCompleted: false,
    );

    final updatedSets = List<WorkoutSet>.from(ex.sets)..add(newSet);
    final updatedEx = ex.copyWith(sets: updatedSets);

    final updatedExercises = List<WorkoutSessionExercise>.from(session.exercises);
    updatedExercises[exerciseIndex] = updatedEx;

    activeSession.value = WorkoutSession(
      id: session.id,
      userId: session.userId,
      routineId: session.routineId,
      routineDayId: session.routineDayId,
      name: session.name,
      startedAt: session.startedAt,
      status: session.status,
      exercises: updatedExercises,
    );
  }

  void removeSet(int exerciseIndex, int setIndex) {
    final session = activeSession.value;
    if (session == null || exerciseIndex >= session.exercises.length) return;
    final ex = session.exercises[exerciseIndex];
    if (setIndex >= ex.sets.length || ex.sets.length <= 1) return;

    final updatedSets = List<WorkoutSet>.from(ex.sets)..removeAt(setIndex);
    // Re-index sets
    for (int i = 0; i < updatedSets.length; i++) {
      updatedSets[i] = updatedSets[i].copyWith(setNumber: i + 1);
    }

    final updatedExercises = List<WorkoutSessionExercise>.from(session.exercises);
    updatedExercises[exerciseIndex] = ex.copyWith(sets: updatedSets);

    activeSession.value = WorkoutSession(
      id: session.id,
      userId: session.userId,
      routineId: session.routineId,
      routineDayId: session.routineDayId,
      name: session.name,
      startedAt: session.startedAt,
      status: session.status,
      exercises: updatedExercises,
    );
  }

  void toggleSetCompletion(int exerciseIndex, int setIndex) {
    final session = activeSession.value;
    if (session == null || exerciseIndex >= session.exercises.length) return;

    final ex = session.exercises[exerciseIndex];
    if (setIndex >= ex.sets.length) return;

    final s = ex.sets[setIndex];
    final updatedSet = s.copyWith(isCompleted: !s.isCompleted);

    final updatedSets = List<WorkoutSet>.from(ex.sets);
    updatedSets[setIndex] = updatedSet;

    final updatedExercises = List<WorkoutSessionExercise>.from(session.exercises);
    updatedExercises[exerciseIndex] = ex.copyWith(sets: updatedSets);

    activeSession.value = WorkoutSession(
      id: session.id,
      userId: session.userId,
      routineId: session.routineId,
      routineDayId: session.routineDayId,
      name: session.name,
      startedAt: session.startedAt,
      status: session.status,
      exercises: updatedExercises,
    );

    // If completed, launch rest timer
    if (updatedSet.isCompleted) {
      startRestTimer(s.restSeconds > 0 ? s.restSeconds : 90);
    }
  }

  void adjustWeight(int exerciseIndex, int setIndex, double delta) {
    final session = activeSession.value;
    if (session == null || exerciseIndex >= session.exercises.length) return;
    final ex = session.exercises[exerciseIndex];
    if (setIndex >= ex.sets.length) return;

    final currentW = ex.sets[setIndex].weight;
    final newW = (currentW + delta).clamp(0.0, 500.0);
    updateSetWeight(exerciseIndex, setIndex, newW);
  }

  void adjustReps(int exerciseIndex, int setIndex, int delta) {
    final session = activeSession.value;
    if (session == null || exerciseIndex >= session.exercises.length) return;
    final ex = session.exercises[exerciseIndex];
    if (setIndex >= ex.sets.length) return;

    final currentR = ex.sets[setIndex].reps;
    final newR = (currentR + delta).clamp(0, 100);
    updateSetReps(exerciseIndex, setIndex, newR);
  }

  void updateSetWeight(int exerciseIndex, int setIndex, double weight) {
    final session = activeSession.value;
    if (session == null || exerciseIndex >= session.exercises.length) return;
    final ex = session.exercises[exerciseIndex];
    if (setIndex >= ex.sets.length) return;

    final updatedSet = ex.sets[setIndex].copyWith(weight: weight);
    final updatedSets = List<WorkoutSet>.from(ex.sets)..[setIndex] = updatedSet;
    final updatedExercises = List<WorkoutSessionExercise>.from(session.exercises)
      ..[exerciseIndex] = ex.copyWith(sets: updatedSets);

    activeSession.value = WorkoutSession(
      id: session.id,
      userId: session.userId,
      routineId: session.routineId,
      routineDayId: session.routineDayId,
      name: session.name,
      startedAt: session.startedAt,
      status: session.status,
      exercises: updatedExercises,
    );
  }

  void updateSetReps(int exerciseIndex, int setIndex, int reps) {
    final session = activeSession.value;
    if (session == null || exerciseIndex >= session.exercises.length) return;
    final ex = session.exercises[exerciseIndex];
    if (setIndex >= ex.sets.length) return;

    final updatedSet = ex.sets[setIndex].copyWith(reps: reps);
    final updatedSets = List<WorkoutSet>.from(ex.sets)..[setIndex] = updatedSet;
    final updatedExercises = List<WorkoutSessionExercise>.from(session.exercises)
      ..[exerciseIndex] = ex.copyWith(sets: updatedSets);

    activeSession.value = WorkoutSession(
      id: session.id,
      userId: session.userId,
      routineId: session.routineId,
      routineDayId: session.routineDayId,
      name: session.name,
      startedAt: session.startedAt,
      status: session.status,
      exercises: updatedExercises,
    );
  }

  void updateSetType(int exerciseIndex, int setIndex, String setType) {
    final session = activeSession.value;
    if (session == null || exerciseIndex >= session.exercises.length) return;
    final ex = session.exercises[exerciseIndex];
    if (setIndex >= ex.sets.length) return;

    final updatedSet = ex.sets[setIndex].copyWith(setType: setType);
    final updatedSets = List<WorkoutSet>.from(ex.sets)..[setIndex] = updatedSet;
    final updatedExercises = List<WorkoutSessionExercise>.from(session.exercises)
      ..[exerciseIndex] = ex.copyWith(sets: updatedSets);

    activeSession.value = WorkoutSession(
      id: session.id,
      userId: session.userId,
      routineId: session.routineId,
      routineDayId: session.routineDayId,
      name: session.name,
      startedAt: session.startedAt,
      status: session.status,
      exercises: updatedExercises,
    );
  }

  // Rest Timer
  void startRestTimer(int seconds) {
    _restTimer?.cancel();
    restSecondsRemaining.value = seconds;
    isRestTimerActive.value = true;

    _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (restSecondsRemaining.value > 0) {
        restSecondsRemaining.value--;
      } else {
        stopRestTimer();
      }
    });
  }

  void addRestSeconds(int seconds) {
    restSecondsRemaining.value += seconds;
  }

  void stopRestTimer() {
    _restTimer?.cancel();
    isRestTimerActive.value = false;
    restSecondsRemaining.value = 0;
  }

  // ==========================================
  // PROGRESSIVE OVERLOAD & COMPLETION SUMMARY
  // ==========================================
  Future<void> finishWorkout() async {
    final session = activeSession.value;
    if (session == null) return;

    _sessionTimer?.cancel();
    stopRestTimer();

    final completedSession = WorkoutSession(
      id: session.id,
      userId: session.userId,
      routineId: session.routineId,
      routineDayId: session.routineDayId,
      name: session.name,
      startedAt: session.startedAt,
      completedAt: DateTime.now(),
      durationSeconds: activeSessionDurationSeconds.value,
      status: 'completed',
      exercises: session.exercises,
    );

    // Compute Progressive Overload Analyses
    final analyses = <ExerciseOverloadAnalysis>[];
    int prCount = 0;

    for (var ex in completedSession.exercises) {
      final prev = previousRecords[ex.exerciseName];
      final currentCompletedSets = ex.sets.where((s) => s.isCompleted && s.reps > 0).toList();

      if (currentCompletedSets.isEmpty) continue;

      double currentMaxW = currentCompletedSets.fold(0.0, (m, s) => s.weight > m ? s.weight : m);
      int currentTotalReps = currentCompletedSets.fold(0, (r, s) => r + s.reps);
      double currentVol = currentCompletedSets.fold(0.0, (v, s) => v + (s.weight * s.reps));

      double prevMaxW = 0;
      int prevTotalReps = 0;
      double prevVol = 0;

      if (prev != null && prev.sets.isNotEmpty) {
        prevMaxW = prev.sets.fold(0.0, (m, s) => s.weight > m ? s.weight : m);
        prevTotalReps = prev.sets.fold(0, (r, s) => r + s.reps);
        prevVol = prev.sets.fold(0.0, (v, s) => v + (s.weight * s.reps));
      }

      bool isPr = currentMaxW > prevMaxW && prevMaxW > 0;
      if (isPr) prCount++;

      String statusText = 'Completed';
      String advice = '';

      if (prevMaxW > 0) {
        if (currentMaxW > prevMaxW) {
          statusText = '+${(currentMaxW - prevMaxW).toStringAsFixed(1)} kg Weight PR! 🚀';
          advice = 'Great overload! Consolidate this weight next time for 8–10 clean reps.';
        } else if (currentTotalReps > prevTotalReps) {
          statusText = '+${currentTotalReps - prevTotalReps} Reps Progression! 📈';
          advice = 'Rep progression achieved. Once you hit the top of your rep range on all sets, increase weight by 2.5kg.';
        } else if (currentVol > prevVol) {
          statusText = '+${(currentVol - prevVol).toStringAsFixed(0)} kg Volume Increase! 🔥';
          advice = 'Solid capacity. Keep pushing the top sets.';
        } else {
          statusText = 'Strength Maintained ✅';
          advice = 'Next session aim for +1 rep on your first 2 working sets.';
        }
      } else {
        statusText = 'Baseline Established 🎯';
        advice = 'Baseline recorded. Aim to add +1 rep or +2.5kg next session.';
      }

      analyses.add(
        ExerciseOverloadAnalysis(
          exerciseName: ex.exerciseName,
          currentMaxWeight: currentMaxW,
          previousMaxWeight: prevMaxW,
          currentTotalReps: currentTotalReps,
          previousTotalReps: prevTotalReps,
          currentVolume: currentVol,
          previousVolume: prevVol,
          isPr: isPr,
          statusText: statusText,
          nextSessionAdvice: advice,
        ),
      );
    }

    final summary = WorkoutCompletionSummary(
      session: completedSession,
      exerciseAnalyses: analyses,
      prCount: prCount,
      coachRecommendation: prCount > 0
          ? 'Outstanding progressive overload! You set $prCount new personal records today. Ensure you consume 30-40g of protein within 2 hours.'
          : 'Great consistency! Your training stimulus was delivered. Rest, rehydrate, and recover.',
    );

    lastSummary.value = summary;

    // Save permanently to Supabase
    await _supabase.saveWorkoutSession(completedSession);
    activeSession.value = null;
    await loadWorkoutData();
    if (Get.isRegistered<ProgressController>()) {
      Get.find<ProgressController>().loadProgressData();
    }

    // Navigate to completion summary
    Get.offNamed(AppRoutes.activeWorkout); // pop active workout
    Get.toNamed(AppRoutes.workoutHistory); // or summary dialog
  }

  Future<void> deleteWorkoutSession(String sessionId) async {
    await _supabase.deleteWorkoutSession(sessionId);
    await loadWorkoutData();
    if (Get.isRegistered<ProgressController>()) {
      Get.find<ProgressController>().loadProgressData();
    }
    Get.snackbar(
      'Session Deleted',
      'Workout session removed from history.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.redAccent.withValues(alpha: 0.85),
      colorText: Colors.white,
    );
  }

  @override
  void onClose() {
    _sessionTimer?.cancel();
    _restTimer?.cancel();
    super.onClose();
  }
}
