import 'package:flutter_test/flutter_test.dart';
import 'package:mahee/data/models/exercise_pr_model.dart';
import 'package:mahee/data/models/workout_routine_model.dart';
import 'package:mahee/data/models/workout_session_model.dart';

void main() {
  group('Plans -> Training -> Analysis Models & Math', () {
    test('WorkoutRoutine & RoutineDay serialize cleanly for DB and local cache', () {
      final prog = WorkoutRoutine(
        id: 'prog-1',
        userId: 'user-1',
        name: 'Powerlifting',
        durationWeeks: 12,
        isActive: true,
        days: [
          RoutineDay(
            id: 'day-1',
            routineId: 'prog-1',
            userId: 'user-1',
            weekday: 'Saturday',
            dayName: 'Chest & Triceps',
            dayTitle: 'Chest & Triceps',
            orderIndex: 0,
            exercises: [
              RoutineDayExercise(
                id: 'ex-1',
                routineDayId: 'day-1',
                userId: 'user-1',
                exerciseName: 'Bench Press',
                targetMuscle: 'Chest',
                equipmentType: 'Barbell',
                targetSets: 3,
                targetReps: 10,
                orderIndex: 0,
              ),
            ],
          ),
        ],
      );

      final roundTrip = WorkoutRoutine.fromJson(prog.toJson());
      expect(roundTrip.name, 'Powerlifting');
      expect(roundTrip.durationWeeks, 12);
      expect(roundTrip.isActive, isTrue);
      expect(roundTrip.days.length, 1);
      expect(roundTrip.days.first.dayName, 'Saturday – Chest & Triceps');
      expect(roundTrip.days.first.exercises.first.equipmentType, 'Barbell');
      expect(roundTrip.days.first.exercises.first.targetSets, 3);
      expect(roundTrip.days.first.exercises.first.targetReps, 10);
    });

    test('Training Volume Formula & Bodyweight Exclusion', () {
      final session = WorkoutSession(
        id: 'sess-1',
        userId: 'user-1',
        name: 'Powerlifting • Saturday – Chest & Triceps',
        startedAt: DateTime(2026, 11, 29),
        exercises: [
          WorkoutSessionExercise(
            id: 'ex-log-1',
            sessionId: 'sess-1',
            exerciseName: 'Bench Press',
            equipmentType: 'Barbell',
            targetSets: 3,
            targetReps: 10,
            isCompleted: true,
            sets: [
              WorkoutSet(id: 's1', sessionExerciseId: 'ex-log-1', setNumber: 1, weight: 60, reps: 10, isCompleted: true),
              WorkoutSet(id: 's2', sessionExerciseId: 'ex-log-1', setNumber: 2, weight: 60, reps: 10, isCompleted: true),
              WorkoutSet(id: 's3', sessionExerciseId: 'ex-log-1', setNumber: 3, weight: 60, reps: 10, isCompleted: true),
            ],
          ),
          WorkoutSessionExercise(
            id: 'ex-log-2',
            sessionId: 'sess-1',
            exerciseName: 'Pull Up',
            equipmentType: 'Bodyweight',
            targetSets: 2,
            targetReps: 10,
            isCompleted: true,
            sets: [
              // Unweighted bodyweight set (0 additional kg) -> does not inflate weighted tonnage
              WorkoutSet(
                id: 's4',
                sessionExerciseId: 'ex-log-2',
                setNumber: 1,
                weight: 0,
                isBodyweight: true,
                reps: 10,
                isCompleted: true,
              ),
              // Weighted dip/pullup (+10kg) -> only additional load counted in tonnage
              WorkoutSet(
                id: 's5',
                sessionExerciseId: 'ex-log-2',
                setNumber: 2,
                weight: 10,
                additionalWeightKg: 10,
                isBodyweight: true,
                reps: 8,
                isCompleted: true,
              ),
            ],
          ),
        ],
      );

      // 60*10*3 = 1800, plus 10*8 = 80 -> 1880 total weighted tonnage
      expect(session.totalVolume, closeTo(1880.0, 0.001));
      expect(session.totalCompletedSets, 5);
      expect(session.totalCompletedReps, 48);

      // Estimated 1RM check (Epley): 60 * (1 + 10/30) = 80 kg
      expect(session.exercises.first.bestEstimated1rm, closeTo(80.0, 0.001));
    });

    test('Progressive Overload Weight Increase Percentage (60kg -> 65kg = +8.33%)', () {
      const prevMax = 60.0;
      const currMax = 65.0;
      final pct = ((currMax - prevMax) / prevMax) * 100.0;
      expect(pct.toStringAsFixed(2), '8.33');
    });

    test('ExercisePersonalRecord tracks previous PR vs new PR', () {
      final pr = ExercisePersonalRecord(
        id: 'pr-1',
        userId: 'user-1',
        exerciseKey: 'bench press',
        exerciseName: 'Bench Press',
        maxWeightKg: 65,
        bestEstimated1rmKg: 86.67,
        bestSetReps: 10,
        bestSetWeightKg: 65,
        previousMaxWeightKg: 60,
        previousEstimated1rmKg: 80,
        previousBestReps: 10,
        achievedAt: DateTime(2026, 11, 29),
        updatedAt: DateTime(2026, 11, 29),
      );

      final roundTrip = ExercisePersonalRecord.fromJson(pr.toJson());
      expect(roundTrip.hasImprovedWeight, isTrue);
      expect(roundTrip.hasImproved1rm, isTrue);
      expect(roundTrip.hasImprovedReps, isFalse);
    });
  });
}

