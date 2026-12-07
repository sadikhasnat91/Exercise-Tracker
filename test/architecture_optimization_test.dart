import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mahee/core/services/local_storage_service.dart';
import 'package:mahee/core/utils/concurrency_utils.dart';
import 'package:mahee/data/models/workout_session_model.dart';
import 'package:mahee/modules/progress/controllers/progress_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Concurrency, Security & Caching Architecture', () {
    test('AsyncLock serializes 50 overlapping concurrent read-modify-write tasks', () async {
      final lock = AsyncLock();
      int counter = 0;

      await Future.wait(
        List.generate(50, (i) {
          return lock.synchronized(() async {
            final snapshot = counter;
            await Future<void>.delayed(Duration(microseconds: (50 - i) * 10));
            counter = snapshot + 1;
          });
        }),
      );

      expect(counter, 50);
    });

    test('RequestCoalescer deduplicates 50 concurrent identical fetches into 1 call', () async {
      final coalescer = RequestCoalescer<String>(ttl: const Duration(seconds: 5));
      int fetchCount = 0;

      final results = await Future.wait(
        List.generate(50, (_) {
          return coalescer.run('user1:profile', () async {
            fetchCount++;
            await Future<void>.delayed(const Duration(milliseconds: 15));
            return 'profile-payload';
          });
        }),
      );

      expect(fetchCount, 1);
      expect(results.every((r) => r == 'profile-payload'), isTrue);

      // Subsequent call within TTL hits memory cache
      final cached = await coalescer.run('user1:profile', () async {
        fetchCount++;
        return 'new-payload';
      });
      expect(fetchCount, 1);
      expect(cached, 'profile-payload');

      // Prefix invalidation clears cache
      coalescer.invalidatePrefix('user1:');
      final refetched = await coalescer.run('user1:profile', () async {
        fetchCount++;
        return 'fresh-payload';
      });
      expect(fetchCount, 2);
      expect(refetched, 'fresh-payload');
    });

    test('RetryPolicy retries transient failures and aborts immediately on 403/400', () async {
      int transientAttempts = 0;
      final value = await RetryPolicy.execute<String>(
        () async {
          transientAttempts++;
          if (transientAttempts < 3) {
            throw TimeoutException('Network timeout');
          }
          return 'ok';
        },
        maxAttempts: 3,
        initialDelay: const Duration(milliseconds: 5),
      );
      expect(transientAttempts, 3);
      expect(value, 'ok');

      int authErrorAttempts = 0;
      await expectLater(
        RetryPolicy.execute<void>(
          () async {
            authErrorAttempts++;
            throw Exception('PostgrestException 403 RLS forbidden');
          },
          maxAttempts: 3,
          initialDelay: const Duration(milliseconds: 5),
        ),
        throwsException,
      );
      expect(authErrorAttempts, 1);
    });

    test('CredentialHasher produces unique salted SHA-256 digests and verifies safely', () {
      const secret = 'StrongPass!2026';
      final h1 = CredentialHasher.hashPassword(secret, CredentialHasher.generateSalt());
      final h2 = CredentialHasher.hashPassword(secret, CredentialHasher.generateSalt());

      expect(h1, isNot(equals(h2)));
      expect(h1.contains(r'$'), isTrue);
      expect(CredentialHasher.verifyPassword(secret, h1), isTrue);
      expect(CredentialHasher.verifyPassword(secret, h2), isTrue);
      expect(CredentialHasher.verifyPassword('wrong-password', h1), isFalse);
      expect(CredentialHasher.verifyPassword(secret, 'plaintext-no-salt'), isFalse);
    });

    test('LocalStorageService preserves all unique ops & deduplicates duplicates under concurrency', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = LocalStorageService();
      await storage.init();

      // Clear any leftover queue from singleton state
      await storage.replacePendingSyncOps([]);

      // Fire 25 parallel enqueue operations across 20 unique IDs (5 intentional duplicates)
      await Future.wait(
        List.generate(25, (i) {
          final logicalIdx = i % 20;
          return storage.enqueuePendingSync(
            PendingSyncOp(
              id: 'item-$logicalIdx',
              userId: 'user-test',
              entityType: 'session',
              action: 'upsert',
              payload: {'seq': i},
              createdAt: DateTime.now(),
            ),
          );
        }),
      );

      final ops = await storage.getPendingSyncOps();
      expect(ops.length, 20);
      expect(storage.pendingCount.value, 20);
    });
  });

  group('Analytics Memoization Stress Benchmark', () {
    test('ProgressController caches heavy analytics across 1,000 sessions / 5,000 sets', () {
      final controller = ProgressController();
      final now = DateTime.now();

      final largeDataset = List.generate(1000, (idx) {
        final date = now.subtract(Duration(days: idx % 180));
        return WorkoutSession(
          id: 'sess-$idx',
          userId: 'bench-user',
          name: 'Bench Day $idx',
          startedAt: date,
          durationSeconds: 3600,
          exercises: [
            WorkoutSessionExercise(
              id: 'ex-$idx',
              sessionId: 'sess-$idx',
              exerciseName: idx.isEven ? 'Bench Press' : 'Barbell Back Squat',
              equipmentType: 'Barbell',
              targetSets: 5,
              targetReps: 8,
              isCompleted: true,
              sets: List.generate(
                5,
                (sIdx) => WorkoutSet(
                  id: 'set-$idx-$sIdx',
                  sessionExerciseId: 'ex-$idx',
                  setNumber: sIdx + 1,
                  weight: 80.0 + (idx % 20),
                  reps: 8,
                  isCompleted: true,
                ),
              ),
            ),
          ],
        );
      });

      controller.workoutSessions.value = largeDataset;

      // Cold compute pass
      final coldSw = Stopwatch()..start();
      final coldDaily = controller.dailyVolumeChartPoints;
      final coldPr = controller.overallPrProgressionPoints;
      final coldHeatmap = controller.weeklyMuscleScores;
      coldSw.stop();

      // Warm cached pass (e.g. rapid Obx rebuilds during scroll/timer tick)
      final warmSw = Stopwatch()..start();
      for (int i = 0; i < 50; i++) {
        controller.dailyVolumeChartPoints;
        controller.overallPrProgressionPoints;
        controller.weeklyMuscleScores;
      }
      warmSw.stop();

      expect(coldDaily.length, 7);
      expect(coldPr, isNotEmpty);
      expect(coldHeatmap, isNotEmpty);
      expect(warmSw.elapsedMicroseconds, lessThanOrEqualTo(coldSw.elapsedMicroseconds + 5000));

      // Verify cache invalidates cleanly on dataset update
      controller.workoutSessions.add(
        WorkoutSession(
          id: 'sess-new',
          userId: 'bench-user',
          name: 'New PR Day',
          startedAt: now,
          exercises: [
            WorkoutSessionExercise(
              id: 'ex-new',
              sessionId: 'sess-new',
              exerciseName: 'Bench Press',
              equipmentType: 'Barbell',
              targetSets: 1,
              targetReps: 1,
              isCompleted: true,
              sets: [
                WorkoutSet(
                  id: 'set-new-1',
                  sessionExerciseId: 'ex-new',
                  setNumber: 1,
                  weight: 200.0,
                  reps: 1,
                  isCompleted: true,
                ),
              ],
            ),
          ],
        ),
      );
      expect(controller.workoutSessions.length, 1001);
      expect(
        controller.overallPrProgressionPoints.any((p) => p.maxWeightKg == 200.0),
        isTrue,
      );
    });
  });
}

