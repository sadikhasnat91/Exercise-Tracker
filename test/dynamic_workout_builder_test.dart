import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mahee/data/models/workout_routine_model.dart';
import 'package:mahee/core/bindings/initial_binding.dart';
import 'package:mahee/routes/app_pages.dart';
import 'package:mahee/routes/app_routes.dart';
import 'package:mahee/modules/workout/controllers/workout_controller.dart';
import 'package:mahee/modules/workout/views/dynamic_exercise_builder_sheet.dart';
import 'package:mahee/modules/workout/views/workout_history_view.dart';
import 'package:mahee/modules/workout/views/plan_management_view.dart';
import 'package:mahee/modules/workout/views/plan_detail_view.dart';
import 'package:mahee/modules/dashboard/views/dashboard_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PlannedSetData & Dynamic RoutineDayExercise Model Tests', () {
    test('PlannedSetData serialization and deserialization', () {
      final set1 = PlannedSetData(setNumber: 1, targetWeight: 80.0, targetReps: 8);
      final json = set1.toJson();

      expect(json['set_number'], 1);
      expect(json['target_weight'], 80.0);
      expect(json['target_reps'], 8);

      final deserialized = PlannedSetData.fromJson(json);
      expect(deserialized.setNumber, 1);
      expect(deserialized.targetWeight, 80.0);
      expect(deserialized.targetReps, 8);
    });

    test('RoutineDayExercise stores and serializes multiple independent planned sets', () {
      final plannedSets = [
        PlannedSetData(setNumber: 1, targetWeight: 80.0, targetReps: 8),
        PlannedSetData(setNumber: 2, targetWeight: 80.0, targetReps: 8),
        PlannedSetData(setNumber: 3, targetWeight: 75.0, targetReps: 10),
        PlannedSetData(setNumber: 4, targetWeight: 70.0, targetReps: 12),
      ];

      final exercise = RoutineDayExercise(
        id: 'ex-bench',
        routineDayId: 'day-push',
        exerciseId: 'bench-id',
        exerciseName: 'Bench Press',
        targetMuscle: 'Chest',
        orderIndex: 0,
        targetSets: 4,
        targetReps: 8,
        restSeconds: 120,
        notes: 'Keep scapula retracted',
        plannedSets: plannedSets,
      );

      final json = exercise.toJson();
      expect(json['target_sets'], 4);
      expect(json['exercise_name'], 'Bench Press');
      expect(json['notes'], contains('scapula retracted'));
      expect(json['notes'], contains('80.0'));

      final restored = RoutineDayExercise.fromJson(json);
      expect(restored.exerciseName, 'Bench Press');
      expect(restored.targetSets, 4);
      expect(restored.plannedSets.length, 4);
      expect(restored.plannedSets[0].targetWeight, 80.0);
      expect(restored.plannedSets[0].targetReps, 8);
      expect(restored.plannedSets[2].targetWeight, 75.0);
      expect(restored.plannedSets[2].targetReps, 10);
      expect(restored.plannedSets[3].targetWeight, 70.0);
      expect(restored.plannedSets[3].targetReps, 12);
      expect(restored.notes, 'Keep scapula retracted');
    });

    test('RoutineDayExercise generates matching planned sets if none provided', () {
      final legacyExercise = RoutineDayExercise.fromJson({
        'id': 'ex-legacy',
        'routine_day_id': 'day-1',
        'exercise_id': 'ex-1',
        'exercise_name': 'Incline Dumbbell Press',
        'target_sets': 3,
        'target_reps': 10,
        'target_weight': 28.0,
        'rest_seconds': 90,
      });

      expect(legacyExercise.targetSets, 3);
      expect(legacyExercise.plannedSets.length, 3);
      expect(legacyExercise.plannedSets[0].targetWeight, 28.0);
      expect(legacyExercise.plannedSets[0].targetReps, 10);
      expect(legacyExercise.plannedSets[1].targetWeight, 28.0);
      expect(legacyExercise.plannedSets[2].targetWeight, 28.0);
    });
  });

  group('DynamicExerciseBuilderSheet Widget Tests', () {
    testWidgets('Renders text input field and automatically generates dynamic set boxes', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      Get.testMode = true;
      Get.put(WorkoutController());

      String savedName = '';
      int savedSets = 0;
      List<PlannedSetData> savedPlannedSets = [];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DynamicExerciseBuilderSheet(
              onSave: ({
                required String name,
                required String targetMuscle,
                required int targetSets,
                required int targetReps,
                required int restSeconds,
                required List<PlannedSetData> plannedSets,
                String? notes,
              }) {
                savedName = name;
                savedSets = targetSets;
                savedPlannedSets = plannedSets;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Text Input field exists
      expect(find.byType(TextField), findsWidgets);
      expect(find.text('EXERCISE NAME'), findsOneWidget);
      expect(find.text('NUMBER OF SETS'), findsOneWidget);

      // Default is 4 sets, verify 4 set boxes are generated
      expect(find.text('SET 1'), findsOneWidget);
      expect(find.text('SET 2'), findsOneWidget);
      expect(find.text('SET 3'), findsOneWidget);
      expect(find.text('SET 4'), findsOneWidget);
      expect(find.text('DYNAMIC SETS (4 GENERATED)'), findsOneWidget);

      // Type exercise name: "Bench Press"
      final exerciseNameInput = find.widgetWithText(TextField, 'e.g. Bench Press, Squat, Cable Lateral Raise');
      await tester.enterText(exerciseNameInput, 'Bench Press');
      await tester.pumpAndSettle();

      // Tap + button to increment sets to 5
      final addSetButton = find.byIcon(Icons.add).first;
      await tester.tap(addSetButton);
      await tester.pumpAndSettle();

      // Verify SET 5 now appears dynamically!
      expect(find.text('SET 5'), findsOneWidget);
      expect(find.text('DYNAMIC SETS (5 GENERATED)'), findsOneWidget);

      // Tap - button twice to reduce to 3 sets
      final removeSetButton = find.byIcon(Icons.remove).first;
      await tester.tap(removeSetButton);
      await tester.pumpAndSettle();
      await tester.tap(removeSetButton);
      await tester.pumpAndSettle();

      // Verify reduced to 3 sets
      expect(find.text('SET 1'), findsOneWidget);
      expect(find.text('SET 2'), findsOneWidget);
      expect(find.text('SET 3'), findsOneWidget);
      expect(find.text('SET 4'), findsNothing);
      expect(find.text('SET 5'), findsNothing);
      expect(find.text('DYNAMIC SETS (3 GENERATED)'), findsOneWidget);

      // Tap Submit button
      final submitButton = find.text('ADD EXERCISE TO WORKOUT');
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      // Verify callback received the typed name and dynamic sets
      expect(savedName, 'Bench Press');
      expect(savedSets, 3);
      expect(savedPlannedSets.length, 3);
    });

    testWidgets('Direct deep-link / reload on /workout-history initializes WorkoutController cleanly', (WidgetTester tester) async {
      Get.testMode = true;
      Get.reset(); // clear any previously registered controllers

      await tester.pumpWidget(
        GetMaterialApp(
          initialBinding: InitialBinding(),
          initialRoute: AppRoutes.workoutHistory,
          getPages: AppPages.routes,
        ),
      );
      await tester.pumpAndSettle();

      // Verify WorkoutHistoryView is rendered without any controller missing exception
      expect(find.byType(WorkoutHistoryView), findsOneWidget);
      expect(find.text('Workout History & Progress'), findsOneWidget);
      expect(Get.isRegistered<WorkoutController>(), isTrue);
    });

    testWidgets('DashboardView has dedicated Plan navigation tab and switches smoothly', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      Get.testMode = true;
      Get.reset();

      await tester.pumpWidget(
        GetMaterialApp(
          initialBinding: InitialBinding(),
          home: const DashboardView(),
          getPages: AppPages.routes,
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      // Verify bottom navigation bar has 'Workouts' and 'Plan'
      expect(find.text('Workouts'), findsOneWidget);
      expect(find.text('Plan'), findsOneWidget);

      // Tap on 'Plan' tab
      await tester.tap(find.text('Plan'));
      await tester.pump(const Duration(milliseconds: 500));

      // Verify PlanManagementView is now visible in IndexedStack
      expect(find.byType(PlanManagementView), findsOneWidget);
      expect(find.text('Workout Planner'), findsOneWidget);
    });

    testWidgets('PlanDetailView displays plan notes, day notes, and exercise notes', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      Get.testMode = true;
      Get.reset();

      final sampleRoutine = WorkoutRoutine(
        id: 'sample-plan-1',
        userId: 'test-user',
        name: 'Hypertrophy Program',
        splitType: 'Push/Pull/Legs',
        description: 'Focus on muscle growth. Keep two reps in reserve on most working sets.',
        isActive: true,
        days: [
          RoutineDay(
            id: 'day-push',
            routineId: 'sample-plan-1',
            dayName: 'Push Day',
            notes: 'Warm up properly before bench press. Avoid increasing weight too quickly.',
            exercises: [
              RoutineDayExercise(
                id: 'ex-bench',
                routineDayId: 'day-push',
                exerciseId: 'bench-id',
                exerciseName: 'Bench Press',
                targetMuscle: 'Chest',
                targetSets: 4,
                targetReps: 8,
                restSeconds: 120,
                notes: 'Pause briefly at bottom. Maintain proper form.',
                plannedSets: [
                  PlannedSetData(setNumber: 1, targetWeight: 80, targetReps: 8),
                  PlannedSetData(setNumber: 2, targetWeight: 80, targetReps: 8),
                  PlannedSetData(setNumber: 3, targetWeight: 75, targetReps: 10),
                  PlannedSetData(setNumber: 4, targetWeight: 75, targetReps: 10),
                ],
              ),
            ],
          ),
        ],
      );

      final controller = WorkoutController();
      Get.put<WorkoutController>(controller);
      controller.routines.value = [sampleRoutine];

      await tester.pumpWidget(
        GetMaterialApp(
          home: PlanDetailView(initialRoutine: sampleRoutine),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Plan Name and Split
      expect(find.text('Hypertrophy Program'), findsWidgets);
      expect(find.text('Push/Pull/Legs'), findsOneWidget);
      expect(find.text('ACTIVE PLAN'), findsOneWidget);

      // Verify Plan Notes
      expect(find.text('PLAN NOTES'), findsOneWidget);
      expect(find.text('Focus on muscle growth. Keep two reps in reserve on most working sets.'), findsOneWidget);

      // Verify Day Name and Day Notes
      expect(find.text('Push Day'), findsOneWidget);
      expect(find.text('Warm up properly before bench press. Avoid increasing weight too quickly.'), findsOneWidget);

      // Verify Exercise Name, Notes, and Planned Sets
      expect(find.text('Bench Press'), findsOneWidget);
      expect(find.text('Pause briefly at bottom. Maintain proper form.'), findsOneWidget);
      expect(find.text('S1: 80kg × 8'), findsOneWidget);
      expect(find.text('S2: 80kg × 8'), findsOneWidget);
      expect(find.text('S3: 75kg × 10'), findsOneWidget);
      expect(find.text('S4: 75kg × 10'), findsOneWidget);
    });
  });
}
