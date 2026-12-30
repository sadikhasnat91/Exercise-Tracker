import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mahee/core/controllers/unit_controller.dart';
import 'package:mahee/data/models/exercise_pr_model.dart';
import 'package:mahee/data/models/workout_routine_model.dart';
import 'package:mahee/data/models/workout_session_model.dart';
import 'package:mahee/modules/progress/controllers/progress_controller.dart';
import 'package:mahee/modules/progress/views/progress_view.dart';
import 'package:mahee/modules/workout/controllers/workout_controller.dart';
import 'package:mahee/modules/workout/views/plan_builder_view.dart';
import 'package:mahee/modules/workout/views/plan_detail_view.dart';
import 'package:mahee/modules/workout/views/plan_management_view.dart';
import 'package:mahee/modules/workout/views/workout_routines_view.dart';
import 'package:mahee/modules/workout/views/workout_summary_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late WorkoutController workoutCtrl;
  late ProgressController progressCtrl;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    Get.testMode = true;
    Get.reset();
    Get.put<UnitController>(UnitController(), permanent: true);

    final sampleProgram = WorkoutRoutine(
      id: 'prog-1',
      userId: 'user-1',
      name: 'Powerlifting Hypertrophy Specialization Program',
      durationWeeks: 12,
      isActive: true,
      description: 'Focus on progressive overload across compound barbell movements.',
      days: [
        RoutineDay(
          id: 'day-1',
          routineId: 'prog-1',
          weekday: 'Saturday',
          dayName: 'Chest & Triceps',
          dayTitle: 'Chest & Triceps',
          orderIndex: 0,
          exercises: [
            RoutineDayExercise(
              id: 'pe-1',
              routineDayId: 'day-1',
              exerciseName: 'Barbell Flat Bench Press (Competition Pause)',
              targetMuscle: 'Chest',
              equipmentType: 'Barbell',
              targetSets: 3,
              targetReps: 10,
              orderIndex: 0,
            ),
            RoutineDayExercise(
              id: 'pe-2',
              routineDayId: 'day-1',
              exerciseName: 'Incline Dumbbell Chest Press',
              targetMuscle: 'Chest',
              equipmentType: 'Dumbbell',
              targetSets: 3,
              targetReps: 12,
              orderIndex: 1,
            ),
          ],
        ),
        RoutineDay(
          id: 'day-2',
          routineId: 'prog-1',
          weekday: 'Monday',
          dayName: 'Back & Biceps',
          dayTitle: 'Back & Biceps',
          orderIndex: 1,
          exercises: [],
        ),
      ],
    );

    final sampleSession1 = WorkoutSession(
      id: 'sess-1',
      userId: 'user-1',
      routineId: 'prog-1',
      routineDayId: 'day-1',
      name: 'Powerlifting • Saturday – Chest & Triceps',
      startedAt: DateTime.now().subtract(const Duration(days: 3)),
      durationSeconds: 2700,
      exercises: [
        WorkoutSessionExercise(
          id: 'se-1',
          sessionId: 'sess-1',
          exerciseName: 'Barbell Flat Bench Press (Competition Pause)',
          equipmentType: 'Barbell',
          targetMuscle: 'Chest',
          isCompleted: true,
          sets: [
            WorkoutSet(id: 's1', sessionExerciseId: 'se-1', setNumber: 1, weight: 60, reps: 10, isCompleted: true),
            WorkoutSet(id: 's2', sessionExerciseId: 'se-1', setNumber: 2, weight: 60, reps: 10, isCompleted: true),
          ],
        ),
      ],
    );

    final sampleSession2 = WorkoutSession(
      id: 'sess-2',
      userId: 'user-1',
      routineId: 'prog-1',
      routineDayId: 'day-1',
      name: 'Powerlifting • Saturday – Chest & Triceps',
      startedAt: DateTime.now(),
      durationSeconds: 3000,
      exercises: [
        WorkoutSessionExercise(
          id: 'se-2',
          sessionId: 'sess-2',
          exerciseName: 'Barbell Flat Bench Press (Competition Pause)',
          equipmentType: 'Barbell',
          targetMuscle: 'Chest',
          isCompleted: true,
          sets: [
            WorkoutSet(id: 's3', sessionExerciseId: 'se-2', setNumber: 1, weight: 65, reps: 10, isCompleted: true),
            WorkoutSet(id: 's4', sessionExerciseId: 'se-2', setNumber: 2, weight: 65, reps: 10, isCompleted: true),
          ],
        ),
      ],
    );

    final samplePr = ExercisePersonalRecord(
      id: 'pr-1',
      userId: 'user-1',
      exerciseKey: 'barbell flat bench press (competition pause)',
      exerciseName: 'Barbell Flat Bench Press (Competition Pause)',
      equipmentType: 'Barbell',
      maxWeightKg: 65,
      bestEstimated1rmKg: 86.67,
      bestSetReps: 10,
      bestSetWeightKg: 65,
      previousMaxWeightKg: 60,
      previousEstimated1rmKg: 80,
      previousBestReps: 10,
      achievedAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    workoutCtrl = Get.put<WorkoutController>(WorkoutController());
    workoutCtrl.routines.value = [sampleProgram];
    workoutCtrl.workoutSessions.value = [sampleSession2, sampleSession1];
    workoutCtrl.personalRecords.value = [samplePr];
    workoutCtrl.buildTrainingDraftFromActiveDay();

    workoutCtrl.lastSummary.value = WorkoutCompletionSummary(
      session: sampleSession2,
      prCount: 1,
      coachRecommendation: 'Great progressive overload!',
      exerciseAnalyses: [
        ExerciseOverloadAnalysis(
          exerciseName: 'Barbell Flat Bench Press (Competition Pause)',
          equipmentType: 'Barbell',
          currentMaxWeight: 65,
          previousMaxWeight: 60,
          weightChangePct: 8.33,
          currentTotalReps: 20,
          previousTotalReps: 20,
          repsChange: 0,
          currentVolume: 1300,
          previousVolume: 1200,
          volumeChangePct: 8.33,
          currentEstimated1rm: 86.67,
          previousEstimated1rm: 80.0,
          currentBestSetReps: 10,
          previousBestSetReps: 10,
          direction: OverloadDirection.improved,
          isWeightPr: true,
          is1rmPr: true,
          isRepPr: false,
          headlineIndicator: 'Progressive Overload: +8.33% Weight Increase',
          statusText: 'Up from 60.0 kg to 65.0 kg',
          nextSessionAdvice: 'Consolidate this weight.',
        ),
      ],
    );

    progressCtrl = Get.put<ProgressController>(ProgressController());
    progressCtrl.workoutSessions.value = [sampleSession2, sampleSession1];
    progressCtrl.personalRecords.value = [samplePr];
    progressCtrl.selectedStrengthExercise.value = 'Barbell Flat Bench Press (Competition Pause)';
  });

  Future<void> pumpAt360(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      GetMaterialApp(
        theme: ThemeData.dark(),
        home: child,
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets('No pixel overflow on PlanManagementView at 360px', (tester) async {
    await pumpAt360(tester, const PlanManagementView());
  });

  testWidgets('No pixel overflow on PlanBuilderView at 360px', (tester) async {
    await pumpAt360(tester, PlanBuilderView(initialRoutine: workoutCtrl.activeRoutine));
  });

  testWidgets('No pixel overflow on PlanDetailView at 360px', (tester) async {
    await pumpAt360(tester, PlanDetailView(initialRoutine: workoutCtrl.activeRoutine));
  });

  testWidgets('No pixel overflow on WorkoutRoutinesView (Training) at 360px', (tester) async {
    await pumpAt360(tester, const WorkoutRoutinesView());
  });

  testWidgets('No pixel overflow on WorkoutSummaryView at 360px', (tester) async {
    await pumpAt360(tester, const WorkoutSummaryView());
  });

  testWidgets('No pixel overflow on ProgressView (Daily/Weekly/Monthly) at 360px', (tester) async {
    await pumpAt360(tester, const ProgressView());
    await tester.tap(find.text('Weekly'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Monthly'));
    await tester.pump(const Duration(milliseconds: 200));
  });

  testWidgets('No pixel overflow on ProgressView Weekly 3D Muscle Heatmap at 1280px desktop', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const GetMaterialApp(
        home: ProgressView(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Weekly'));
    await tester.pump(const Duration(milliseconds: 250));
  });
}

