import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import '../../../core/services/supabase_service.dart';
import '../../../data/models/workout_routine_model.dart';
import '../../../data/models/workout_session_model.dart';
import '../../../data/models/exercise_model.dart';
import '../../../data/models/exercise_pr_model.dart';
import '../../../routes/app_routes.dart';
import '../../progress/controllers/progress_controller.dart';

enum OverloadDirection { improved, maintained, regressed, baseline }

class ExerciseOverloadAnalysis {
  final String exerciseName;
  final String equipmentType;
  final double currentMaxWeight;
  final double previousMaxWeight;
  final double weightChangePct;
  final int currentTotalReps;
  final int previousTotalReps;
  final int repsChange;
  final double currentVolume;
  final double previousVolume;
  final double volumeChangePct;
  final double currentEstimated1rm;
  final double previousEstimated1rm;
  final int currentBestSetReps;
  final int previousBestSetReps;
  final OverloadDirection direction;
  final bool isWeightPr;
  final bool is1rmPr;
  final bool isRepPr;
  final String headlineIndicator;
  final String statusText;
  final String nextSessionAdvice;

  ExerciseOverloadAnalysis({
    required this.exerciseName,
    this.equipmentType = 'Barbell',
    required this.currentMaxWeight,
    required this.previousMaxWeight,
    required this.weightChangePct,
    required this.currentTotalReps,
    required this.previousTotalReps,
    required this.repsChange,
    required this.currentVolume,
    required this.previousVolume,
    required this.volumeChangePct,
    required this.currentEstimated1rm,
    required this.previousEstimated1rm,
    required this.currentBestSetReps,
    required this.previousBestSetReps,
    required this.direction,
    required this.isWeightPr,
    required this.is1rmPr,
    required this.isRepPr,
    required this.headlineIndicator,
    required this.statusText,
    required this.nextSessionAdvice,
  });

  bool get isPr => isWeightPr || is1rmPr || isRepPr;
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
  final personalRecords = <ExercisePersonalRecord>[].obs;
  final isLoading = false.obs;
  final isSavingWorkout = false.obs;
  final errorMessage = RxnString();

  // Active Day Index inside the Active Program
  final selectedDayIndex = 0.obs;

  // Cached previous performances: normalized exercise key -> PreviousExerciseRecord
  final previousRecords = <String, PreviousExerciseRecord?>{}.obs;

  // Live Training Draft (automatically loaded from Active Program's selected day)
  final activeSession = Rxn<WorkoutSession>();
  final activeSessionDurationSeconds = 0.obs;
  final isSessionTimerRunning = false.obs;
  Timer? _sessionTimer;

  // Rest Timer State
  final restSecondsRemaining = 0.obs;
  final isRestTimerActive = false.obs;
  Timer? _restTimer;

  // Last Completed Workout Summary (Overload + PRs)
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

  Future<void> loadWorkoutData({bool preserveDraft = false}) async {
    try {
      isLoading.value = true;
      errorMessage.value = null;
      final results = await Future.wait<dynamic>([
        _supabase.getExercises(),
        _supabase.getRoutines(),
        _supabase.getWorkoutSessions(),
        _supabase.getPersonalRecords(),
      ]);
      exercises.value = results[0] as List<ExerciseModel>;
      routines.value = results[1] as List<WorkoutRoutine>;
      workoutSessions.value = results[2] as List<WorkoutSession>;
      personalRecords.value = results[3] as List<ExercisePersonalRecord>;

      _selectTodayMatchingDay();
      await preloadPreviousRecords();

      if (!preserveDraft || activeSession.value == null) {
        buildTrainingDraftFromActiveDay();
      }
    } catch (e) {
      errorMessage.value = 'Unable to load workout data: $e';
      debugPrint('Error loading workout data: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void _selectTodayMatchingDay() {
    final active = activeRoutine;
    if (active == null || active.days.isEmpty) {
      selectedDayIndex.value = 0;
      return;
    }
    final todayName = dartIntToWeekdayName(DateTime.now().weekday).toLowerCase();
    final matchIdx = active.days.indexWhere((d) => d.weekday.toLowerCase() == todayName);
    if (matchIdx >= 0) {
      selectedDayIndex.value = matchIdx;
    } else if (selectedDayIndex.value >= active.days.length) {
      selectedDayIndex.value = 0;
    }
  }

  void selectTrainingDay(int index) {
    final active = activeRoutine;
    if (active == null || index < 0 || index >= active.days.length) return;
    selectedDayIndex.value = index;
    buildTrainingDraftFromActiveDay();
  }

  Future<void> preloadPreviousRecords() async {
    final active = activeRoutine;
    if (active == null) return;

    // Index all completed exercise histories in a single O(sessions * exercises) pass
    // using the already-loaded workoutSessions (newest-first) instead of N sequential queries.
    final neededKeys = <String, List<String>>{};
    for (final day in active.days) {
      for (final ex in day.exercises) {
        final key = ex.exerciseName.trim().toLowerCase();
        neededKeys.putIfAbsent(key, () => []).add(ex.exerciseName);
      }
    }
    if (neededKeys.isEmpty) return;

    final Map<String, PreviousExerciseRecord> indexed = {};
    final sessionsSorted = workoutSessions.isNotEmpty
        ? workoutSessions
        : await _supabase.getWorkoutSessions();

    for (final session in sessionsSorted) {
      if (indexed.length >= neededKeys.length) break;
      for (final ex in session.exercises) {
        final key = ex.exerciseName.trim().toLowerCase();
        if (!neededKeys.containsKey(key) || indexed.containsKey(key)) continue;
        final completedSets = ex.sets.where((s) => s.isCompleted && s.reps > 0).toList();
        if (completedSets.isEmpty) continue;

        final maxWeight = completedSets.fold(
          0.0,
          (max, s) => s.effectiveWeight > max ? s.effectiveWeight : max,
        );
        final summary = completedSets
            .map((s) =>
                '${s.effectiveWeight.toStringAsFixed(s.effectiveWeight.truncateToDouble() == s.effectiveWeight ? 0 : 1)}kg × ${s.reps}')
            .join(' • ');
        indexed[key] = PreviousExerciseRecord(
          exerciseName: ex.exerciseName,
          sessionDate: session.startedAt,
          sessionName: session.name,
          sets: completedSets,
          suggestedStartingWeight: maxWeight > 0 ? maxWeight : 0.0,
          summaryText: summary,
        );
      }
    }

    for (final entry in neededKeys.entries) {
      final rec = indexed[entry.key];
      for (final originalName in entry.value) {
        previousRecords[originalName] = rec;
      }
    }
  }

  /// Automatically builds the Training workout sheet from the currently active program's selected day.
  void buildTrainingDraftFromActiveDay() {
    final routine = activeRoutine;
    final day = selectedRoutineDay;
    if (routine == null || day == null) {
      activeSession.value = null;
      _stopSessionTimer();
      return;
    }

    final sessionId = _uuid.v4();
    final uid = _supabase.currentUserId ?? 'local-user-id';
    final List<WorkoutSessionExercise> sessionExercises = [];

    for (int i = 0; i < day.exercises.length; i++) {
      final pEx = day.exercises[i];
      final sessionExId = _uuid.v4();
      final isBw = pEx.equipmentType.toLowerCase() == 'bodyweight';
      final prev = previousRecords[pEx.exerciseName];
      final count = pEx.targetSets > 0 ? pEx.targetSets : 3;

      final List<WorkoutSet> sets = [];
      for (int s = 1; s <= count; s++) {
        double startWeight = pEx.targetWeight;
        int startReps = pEx.targetReps > 0 ? pEx.targetReps : 10;

        if (startWeight == 0 && prev != null && prev.sets.isNotEmpty) {
          final matchingPrev = s <= prev.sets.length ? prev.sets[s - 1] : prev.sets.last;
          startWeight = matchingPrev.effectiveWeight;
        }

        sets.add(
          WorkoutSet(
            id: _uuid.v4(),
            sessionExerciseId: sessionExId,
            userId: uid,
            setNumber: s,
            reps: startReps,
            weight: startWeight,
            additionalWeightKg: isBw ? startWeight : 0.0,
            isBodyweight: isBw,
            setType: 'Normal',
            isCompleted: false,
            restSeconds: pEx.restSeconds,
          ),
        );
      }

      sessionExercises.add(
        WorkoutSessionExercise(
          id: sessionExId,
          sessionId: sessionId,
          userId: uid,
          exerciseId: pEx.id,
          exerciseName: pEx.exerciseName,
          equipmentType: pEx.equipmentType,
          targetMuscle: pEx.targetMuscle,
          targetSets: pEx.targetSets,
          targetReps: pEx.targetReps,
          isCompleted: false,
          orderIndex: i,
          notes: pEx.notes,
          sets: sets,
        ),
      );
    }

    activeSession.value = WorkoutSession(
      id: sessionId,
      userId: uid,
      routineId: routine.id,
      routineDayId: day.id,
      programName: routine.name,
      dayLabel: day.dayName,
      name: '${routine.name} • ${day.dayName}',
      startedAt: DateTime.now(),
      status: 'in_progress',
      exercises: sessionExercises,
    );

    _stopSessionTimer();
    activeSessionDurationSeconds.value = 0;
  }

  // ==========================================
  // PLANS – DIGITAL NOTEBOOK CRUD
  // ==========================================
  Future<void> saveRoutine(WorkoutRoutine routine) async {
    await _supabase.saveRoutine(routine);
    await loadWorkoutData();
  }

  Future<void> setActivePlan(String routineId) async {
    await _supabase.setActiveRoutine(routineId);
    selectedDayIndex.value = 0;
    await loadWorkoutData();
    Get.snackbar(
      'Active Program Updated',
      'Training now follows "${activeRoutine?.name ?? 'Selected Program'}".',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green.withValues(alpha: 0.85),
      colorText: Colors.white,
    );
  }

  Future<void> duplicatePlan(String routineId) async {
    final cloned = await _supabase.duplicateRoutine(routineId);
    await loadWorkoutData(preserveDraft: true);
    Get.snackbar(
      'Program Duplicated',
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
      'Program Deleted',
      'Program removed. Historical workout records remain preserved.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.redAccent.withValues(alpha: 0.85),
      colorText: Colors.white,
    );
  }

  Future<void> addCustomExercise(ExerciseModel exercise) async {
    await _supabase.addCustomExercise(exercise);
    exercises.value = await _supabase.getExercises();
  }

  Future<ExerciseModel> getOrCreateExercise(String name, {String targetMuscle = 'General'}) async {
    final ex = await _supabase.getOrCreateExerciseByName(name, targetMuscle: targetMuscle);
    exercises.value = await _supabase.getExercises();
    return ex;
  }

  // ==========================================
  // TRAINING SESSION INTERACTION
  // ==========================================
  Future<void> startWorkoutFromRoutineDay(WorkoutRoutine routine, RoutineDay day) async {
    final idx = routine.days.indexWhere((d) => d.id == day.id);
    if (idx >= 0) selectedDayIndex.value = idx;
    await preloadPreviousRecords();
    buildTrainingDraftFromActiveDay();
    startSessionTimer();
    Get.toNamed(AppRoutes.activeWorkout);
  }

  void startSessionTimer() {
    if (isSessionTimerRunning.value) return;
    isSessionTimerRunning.value = true;
    _sessionTimer?.cancel();
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      activeSessionDurationSeconds.value++;
    });
  }

  void _stopSessionTimer() {
    _sessionTimer?.cancel();
    isSessionTimerRunning.value = false;
  }

  void _ensureTimerStarted() {
    if (!isSessionTimerRunning.value) {
      startSessionTimer();
    }
  }

  void toggleExerciseCompletion(int exerciseIndex) {
    final session = activeSession.value;
    if (session == null || exerciseIndex >= session.exercises.length) return;
    _ensureTimerStarted();

    final ex = session.exercises[exerciseIndex];
    final nextDone = !ex.isCompleted;
    final updatedSets = ex.sets.map((s) => s.copyWith(isCompleted: nextDone)).toList();

    final updatedExercises = List<WorkoutSessionExercise>.from(session.exercises);
    updatedExercises[exerciseIndex] = ex.copyWith(isCompleted: nextDone, sets: updatedSets);
    _commitSessionUpdate(session, updatedExercises);
  }

  void addSetToExercise(int exerciseIndex) {
    final session = activeSession.value;
    if (session == null || exerciseIndex >= session.exercises.length) return;
    _ensureTimerStarted();

    final ex = session.exercises[exerciseIndex];
    final lastSet = ex.sets.isNotEmpty ? ex.sets.last : null;
    final isBw = ex.equipmentType.toLowerCase() == 'bodyweight';

    final newSet = WorkoutSet(
      id: _uuid.v4(),
      sessionExerciseId: ex.id,
      userId: session.userId,
      setNumber: ex.sets.length + 1,
      reps: lastSet?.reps ?? ex.targetReps,
      weight: lastSet?.weight ?? 0.0,
      additionalWeightKg: lastSet?.additionalWeightKg ?? 0.0,
      isBodyweight: isBw,
      isCompleted: false,
    );

    final updatedSets = List<WorkoutSet>.from(ex.sets)..add(newSet);
    final updatedExercises = List<WorkoutSessionExercise>.from(session.exercises);
    updatedExercises[exerciseIndex] = ex.copyWith(sets: updatedSets);
    _commitSessionUpdate(session, updatedExercises);
  }

  void removeSet(int exerciseIndex, int setIndex) {
    final session = activeSession.value;
    if (session == null || exerciseIndex >= session.exercises.length) return;
    final ex = session.exercises[exerciseIndex];
    if (setIndex >= ex.sets.length || ex.sets.length <= 1) return;

    final updatedSets = List<WorkoutSet>.from(ex.sets)..removeAt(setIndex);
    for (int i = 0; i < updatedSets.length; i++) {
      updatedSets[i] = updatedSets[i].copyWith(setNumber: i + 1);
    }

    final updatedExercises = List<WorkoutSessionExercise>.from(session.exercises);
    updatedExercises[exerciseIndex] = ex.copyWith(
      sets: updatedSets,
      isCompleted: updatedSets.every((s) => s.isCompleted),
    );
    _commitSessionUpdate(session, updatedExercises);
  }

  void toggleSetCompletion(int exerciseIndex, int setIndex) {
    final session = activeSession.value;
    if (session == null || exerciseIndex >= session.exercises.length) return;
    final ex = session.exercises[exerciseIndex];
    if (setIndex >= ex.sets.length) return;
    _ensureTimerStarted();

    final current = ex.sets[setIndex];
    final nextCompleted = !current.isCompleted;
    final updatedSets = List<WorkoutSet>.from(ex.sets);
    updatedSets[setIndex] = current.copyWith(isCompleted: nextCompleted);

    final allDone = updatedSets.isNotEmpty && updatedSets.every((s) => s.isCompleted);
    final updatedExercises = List<WorkoutSessionExercise>.from(session.exercises);
    updatedExercises[exerciseIndex] = ex.copyWith(isCompleted: allDone, sets: updatedSets);
    _commitSessionUpdate(session, updatedExercises);

    if (nextCompleted && current.restSeconds > 0) {
      startRestTimer(current.restSeconds);
    }
  }

  void updateSetWeight(int exerciseIndex, int setIndex, double weightKg) {
    final session = activeSession.value;
    if (session == null || exerciseIndex >= session.exercises.length) return;
    final ex = session.exercises[exerciseIndex];
    if (setIndex >= ex.sets.length) return;
    _ensureTimerStarted();

    final clamped = weightKg.clamp(0.0, 1000.0);
    final s = ex.sets[setIndex];
    final updatedSets = List<WorkoutSet>.from(ex.sets);
    updatedSets[setIndex] = s.copyWith(
      weight: clamped,
      additionalWeightKg: s.isBodyweight ? clamped : 0.0,
    );

    final updatedExercises = List<WorkoutSessionExercise>.from(session.exercises);
    updatedExercises[exerciseIndex] = ex.copyWith(sets: updatedSets);
    _commitSessionUpdate(session, updatedExercises);
  }

  void updateSetReps(int exerciseIndex, int setIndex, int reps) {
    final session = activeSession.value;
    if (session == null || exerciseIndex >= session.exercises.length) return;
    final ex = session.exercises[exerciseIndex];
    if (setIndex >= ex.sets.length) return;
    _ensureTimerStarted();

    final updatedSets = List<WorkoutSet>.from(ex.sets);
    updatedSets[setIndex] = ex.sets[setIndex].copyWith(reps: reps.clamp(0, 200));

    final updatedExercises = List<WorkoutSessionExercise>.from(session.exercises);
    updatedExercises[exerciseIndex] = ex.copyWith(sets: updatedSets);
    _commitSessionUpdate(session, updatedExercises);
  }

  void adjustWeight(int exerciseIndex, int setIndex, double deltaKg) {
    final session = activeSession.value;
    if (session == null || exerciseIndex >= session.exercises.length) return;
    final ex = session.exercises[exerciseIndex];
    if (setIndex >= ex.sets.length) return;
    updateSetWeight(exerciseIndex, setIndex, ex.sets[setIndex].weight + deltaKg);
  }

  void adjustReps(int exerciseIndex, int setIndex, int delta) {
    final session = activeSession.value;
    if (session == null || exerciseIndex >= session.exercises.length) return;
    final ex = session.exercises[exerciseIndex];
    if (setIndex >= ex.sets.length) return;
    updateSetReps(exerciseIndex, setIndex, ex.sets[setIndex].reps + delta);
  }

  void _commitSessionUpdate(WorkoutSession session, List<WorkoutSessionExercise> updatedExercises) {
    activeSession.value = WorkoutSession(
      id: session.id,
      userId: session.userId,
      routineId: session.routineId,
      routineDayId: session.routineDayId,
      programName: session.programName,
      dayLabel: session.dayLabel,
      name: session.name,
      startedAt: session.startedAt,
      completedAt: session.completedAt,
      durationSeconds: activeSessionDurationSeconds.value,
      status: session.status,
      notes: session.notes,
      exercises: updatedExercises,
    );
  }

  // Legacy helpers kept compatible for ActiveWorkoutView if accessed directly
  Future<void> addExerciseToActiveSession(ExerciseModel exercise) async {
    final session = activeSession.value;
    if (session == null) return;
    final sessionExId = _uuid.v4();
    final isBw = exercise.equipment.toLowerCase() == 'bodyweight';
    final newEx = WorkoutSessionExercise(
      id: sessionExId,
      sessionId: session.id,
      userId: session.userId,
      exerciseName: exercise.name,
      equipmentType: exercise.equipment,
      targetMuscle: exercise.targetMuscle,
      orderIndex: session.exercises.length,
      sets: [
        WorkoutSet(
          id: _uuid.v4(),
          sessionExerciseId: sessionExId,
          userId: session.userId,
          setNumber: 1,
          reps: 10,
          weight: 0.0,
          isBodyweight: isBw,
          isCompleted: false,
        ),
      ],
    );
    _commitSessionUpdate(session, [...session.exercises, newEx]);
  }

  Future<void> addDirectExerciseToActiveSession({
    required String exerciseName,
    required String targetMuscle,
    required List<PlannedSetData> plannedSets,
    int restSeconds = 90,
  }) async {
    final session = activeSession.value;
    if (session == null) return;
    final sessionExId = _uuid.v4();
    final sets = <WorkoutSet>[];
    final count = plannedSets.isNotEmpty ? plannedSets.length : 3;
    for (int s = 1; s <= count; s++) {
      final p = s - 1 < plannedSets.length ? plannedSets[s - 1] : null;
      sets.add(
        WorkoutSet(
          id: _uuid.v4(),
          sessionExerciseId: sessionExId,
          userId: session.userId,
          setNumber: s,
          reps: p?.targetReps ?? 10,
          weight: p?.targetWeight ?? 0.0,
          isCompleted: false,
          restSeconds: restSeconds,
        ),
      );
    }
    final newEx = WorkoutSessionExercise(
      id: sessionExId,
      sessionId: session.id,
      userId: session.userId,
      exerciseName: exerciseName,
      targetMuscle: targetMuscle,
      orderIndex: session.exercises.length,
      sets: sets,
    );
    _commitSessionUpdate(session, [...session.exercises, newEx]);
  }

  void removeExerciseFromActiveSession(int exIdx) {
    final session = activeSession.value;
    if (session == null || exIdx >= session.exercises.length) return;
    final updated = List<WorkoutSessionExercise>.from(session.exercises)..removeAt(exIdx);
    _commitSessionUpdate(session, updated);
  }

  void updateExerciseSetCount(int exerciseIndex, int targetCount) {
    final session = activeSession.value;
    if (session == null || exerciseIndex >= session.exercises.length) return;
    final current = session.exercises[exerciseIndex].sets.length;
    if (targetCount > current) {
      for (int i = current; i < targetCount; i++) {
        addSetToExercise(exerciseIndex);
      }
    } else if (targetCount < current && targetCount >= 1) {
      for (int i = current - 1; i >= targetCount; i--) {
        removeSet(exerciseIndex, i);
      }
    }
  }

  void updateSetType(int exerciseIndex, int setIndex, String setType) {
    final session = activeSession.value;
    if (session == null || exerciseIndex >= session.exercises.length) return;
    final ex = session.exercises[exerciseIndex];
    if (setIndex >= ex.sets.length) return;
    final updatedSets = List<WorkoutSet>.from(ex.sets);
    updatedSets[setIndex] = ex.sets[setIndex].copyWith(setType: setType);
    final updatedExercises = List<WorkoutSessionExercise>.from(session.exercises);
    updatedExercises[exerciseIndex] = ex.copyWith(sets: updatedSets);
    _commitSessionUpdate(session, updatedExercises);
  }

  // Rest Timer
  void startRestTimer(int seconds) {
    _restTimer?.cancel();
    restSecondsRemaining.value = seconds;
    isRestTimerActive.value = true;

    _restTimer = Timer.periodic(const Duration(seconds: 1), (_) {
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
  // SAVE WORKOUT + PROGRESSIVE OVERLOAD + REAL PR DETECTION
  // ==========================================
  Future<WorkoutCompletionSummary?> finishWorkout({bool openSummaryRoute = true}) async {
    final session = activeSession.value;
    if (session == null) return null;

    // Require at least one completed set
    final hasAnyCompleted = session.exercises.any((e) => e.sets.any((s) => s.isCompleted && s.reps > 0));
    if (!hasAnyCompleted) {
      Get.snackbar(
        'No Completed Sets',
        'Mark at least one set as completed before saving your workout.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange.withValues(alpha: 0.9),
        colorText: Colors.white,
      );
      return null;
    }

    try {
      isSavingWorkout.value = true;
      _stopSessionTimer();
      stopRestTimer();

      final completedExercises = session.exercises.map((ex) {
        final completedSets = ex.sets.where((s) => s.isCompleted && s.reps > 0).toList();
        return ex.copyWith(
          isCompleted: ex.isCompleted || completedSets.isNotEmpty,
        );
      }).toList();

      final completedSession = WorkoutSession(
        id: session.id,
        userId: session.userId,
        routineId: session.routineId,
        routineDayId: session.routineDayId,
        programName: session.programName,
        dayLabel: session.dayLabel,
        name: session.name,
        startedAt: session.startedAt,
        completedAt: DateTime.now(),
        durationSeconds: activeSessionDurationSeconds.value > 0 ? activeSessionDurationSeconds.value : 60,
        status: 'completed',
        notes: session.notes,
        exercises: completedExercises,
      );

      // Build lookup map of existing historical PRs BEFORE saving this session
      final Map<String, ExercisePersonalRecord> priorPrByKey = {
        for (final pr in personalRecords) pr.exerciseKey: pr,
      };

      final analyses = <ExerciseOverloadAnalysis>[];
      int prCount = 0;

      for (final ex in completedSession.exercises) {
        final completedSets = ex.sets.where((s) => s.isCompleted && s.reps > 0).toList();
        if (completedSets.isEmpty) continue;

        final key = ex.exerciseName.trim().toLowerCase();
        final currentMaxW = ex.maxWeight;
        final currentTotalReps = ex.totalReps;
        final currentVol = ex.totalVolume;
        final current1rm = ex.bestEstimated1rm;
        final currentBestReps = ex.bestSetReps;

        // Find the immediate previous corresponding workout for this exercise
        final prevEx = _findPreviousLoggedExercise(key);
        final prevMaxW = prevEx?.maxWeight ?? 0.0;
        final prevTotalReps = prevEx?.totalReps ?? 0;
        final prevVol = prevEx?.totalVolume ?? 0.0;
        final prev1rm = prevEx?.bestEstimated1rm ?? 0.0;

        final double weightPct = prevMaxW > 0 ? ((currentMaxW - prevMaxW) / prevMaxW) * 100.0 : 0.0;
        final int repsDelta = prevTotalReps > 0 ? (currentTotalReps - prevTotalReps) : 0;
        final double volPct = prevVol > 0 ? ((currentVol - prevVol) / prevVol) * 100.0 : 0.0;

        // Real PR check against historical PRs
        final priorPr = priorPrByKey[key];
        final bool isWeightPr = priorPr != null
            ? (currentMaxW > priorPr.maxWeightKg)
            : (currentMaxW > 0);
        final bool is1rmPr = priorPr != null
            ? (current1rm > priorPr.bestEstimated1rmKg + 0.05)
            : (current1rm > 0);
        final bool isRepPr = priorPr != null
            ? (currentBestReps > priorPr.bestSetReps)
            : (currentBestReps > 0);

        // Count as a "New PR" only when beating an existing record (or setting first weighted record)
        if (priorPr != null && (isWeightPr || is1rmPr || isRepPr)) {
          prCount++;
        }

        OverloadDirection direction;
        String headline;
        String statusText;
        String advice;

        if (prevEx == null) {
          direction = OverloadDirection.baseline;
          headline = 'Baseline Established';
          statusText = 'First recorded session for ${ex.exerciseName}';
          advice = 'Your baseline is saved. Next session, aim to add +1 rep or +2.5 kg.';
        } else if (currentMaxW > prevMaxW && prevMaxW > 0) {
          direction = OverloadDirection.improved;
          headline = 'Progressive Overload: +${weightPct.toStringAsFixed(2)}% Weight Increase';
          statusText = 'Up from ${prevMaxW.toStringAsFixed(1)} kg to ${currentMaxW.toStringAsFixed(1)} kg';
          advice = 'Great weight progression! Hit clean reps with controlled tempo before adding more weight.';
        } else if (currentVol > prevVol && prevVol > 0 && currentMaxW >= prevMaxW) {
          direction = OverloadDirection.improved;
          headline = 'Progressive Overload: +${volPct.toStringAsFixed(2)}% Volume Increase';
          statusText = repsDelta > 0
              ? '+$repsDelta total reps (${prevVol.toStringAsFixed(0)} → ${currentVol.toStringAsFixed(0)} kg vol)'
              : '${prevVol.toStringAsFixed(0)} → ${currentVol.toStringAsFixed(0)} kg total volume';
          advice = 'Strong capacity gain! Keep building reps toward the top of your target range.';
        } else if (currentTotalReps > prevTotalReps && currentMaxW >= prevMaxW) {
          direction = OverloadDirection.improved;
          headline = 'Progressive Overload: +$repsDelta Reps Increase';
          statusText = 'Total reps increased from $prevTotalReps to $currentTotalReps';
          advice = 'Solid rep progression. Once all sets match your target reps, add +2.5 kg.';
        } else if (currentMaxW < prevMaxW || (prevVol > 0 && currentVol < prevVol) || currentTotalReps < prevTotalReps) {
          direction = OverloadDirection.regressed;
          if (currentMaxW < prevMaxW && prevMaxW > 0) {
            headline = 'Performance Regression: ${weightPct.toStringAsFixed(2)}% Weight';
            statusText = 'Max weight dropped (${prevMaxW.toStringAsFixed(1)} → ${currentMaxW.toStringAsFixed(1)} kg)';
          } else if (prevVol > 0 && currentVol < prevVol) {
            headline = 'Performance Regression: ${volPct.toStringAsFixed(2)}% Volume';
            statusText = 'Total volume dropped (${prevVol.toStringAsFixed(0)} → ${currentVol.toStringAsFixed(0)} kg)';
          } else {
            headline = 'Performance Regression: $repsDelta Reps';
            statusText = 'Total reps dropped ($prevTotalReps → $currentTotalReps reps)';
          }
          advice = 'Check sleep, hydration, and recovery. Repeat this load next session to bounce back.';
        } else {
          direction = OverloadDirection.maintained;
          headline = 'Performance Maintained';
          statusText = 'Matched previous session (${currentVol.toStringAsFixed(0)} kg volume)';
          advice = 'Consistent stimulus. Push for +1 rep on your top set next workout.';
        }

        analyses.add(
          ExerciseOverloadAnalysis(
            exerciseName: ex.exerciseName,
            equipmentType: ex.equipmentType,
            currentMaxWeight: currentMaxW,
            previousMaxWeight: prevMaxW,
            weightChangePct: weightPct,
            currentTotalReps: currentTotalReps,
            previousTotalReps: prevTotalReps,
            repsChange: repsDelta,
            currentVolume: currentVol,
            previousVolume: prevVol,
            volumeChangePct: volPct,
            currentEstimated1rm: current1rm,
            previousEstimated1rm: prev1rm,
            currentBestSetReps: currentBestReps,
            previousBestSetReps: priorPr?.bestSetReps ?? 0,
            direction: direction,
            isWeightPr: priorPr != null && isWeightPr,
            is1rmPr: priorPr != null && is1rmPr,
            isRepPr: priorPr != null && isRepPr,
            headlineIndicator: headline,
            statusText: statusText,
            nextSessionAdvice: advice,
          ),
        );
      }

      final improvedCount = analyses.where((a) => a.direction == OverloadDirection.improved).length;
      final summary = WorkoutCompletionSummary(
        session: completedSession,
        exerciseAnalyses: analyses,
        prCount: prCount,
        coachRecommendation: prCount > 0
            ? 'Outstanding session! You achieved progressive overload on $improvedCount exercise(s) and set $prCount new Personal Record(s).'
            : improvedCount > 0
                ? 'Strong progression! Progressive overload detected on $improvedCount exercise(s).'
                : 'Workout saved to your training log. Stay consistent and aim to beat today\'s numbers next session.',
      );

      lastSummary.value = summary;

      await _supabase.saveWorkoutSession(completedSession);
      await loadWorkoutData();
      if (Get.isRegistered<ProgressController>()) {
        await Get.find<ProgressController>().loadProgressData();
      }

      if (openSummaryRoute) {
        if (Get.currentRoute == AppRoutes.activeWorkout) {
          Get.offNamed(AppRoutes.workoutSummary);
        } else {
          Get.toNamed(AppRoutes.workoutSummary);
        }
      }

      return summary;
    } finally {
      isSavingWorkout.value = false;
    }
  }

  WorkoutSessionExercise? _findPreviousLoggedExercise(String exerciseKey) {
    for (final s in workoutSessions) {
      for (final ex in s.exercises) {
        if (ex.exerciseName.trim().toLowerCase() == exerciseKey &&
            ex.sets.any((set) => set.isCompleted && set.reps > 0)) {
          return ex;
        }
      }
    }
    return null;
  }

  Future<void> deleteWorkoutSession(String sessionId) async {
    await _supabase.deleteWorkoutSession(sessionId);
    await loadWorkoutData(preserveDraft: true);
    if (Get.isRegistered<ProgressController>()) {
      await Get.find<ProgressController>().loadProgressData();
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
