import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../config/supabase_config.dart';
import 'local_storage_service.dart';
import '../../data/models/user_profile_model.dart';
import '../../data/models/fitness_goal_model.dart';
import '../../data/models/exercise_model.dart';
import '../../data/models/workout_routine_model.dart';
import '../../data/models/workout_session_model.dart';
import '../../data/models/body_weight_model.dart';
import '../../data/models/body_photo_model.dart';
import '../../data/models/nutrition_model.dart';
import '../../data/models/reminder_model.dart';
import '../../data/models/ai_chat_model.dart';

class EmailVerificationRequiredException implements Exception {
  final String message;
  EmailVerificationRequiredException(this.message);
  @override
  String toString() => message;
}

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  SupabaseClient? _client;
  bool _isInitialized = false;
  final _uuid = const Uuid();
  final _local = LocalStorageService();

  LocalStorageService get localStorage => _local;

  bool get isConnected => _isInitialized && _client != null && SupabaseConfig.isConfigured;
  SupabaseClient get client {
    if (_client == null) {
      throw Exception("Supabase is not initialized. Check your Supabase configuration.");
    }
    return _client!;
  }

  String? get currentUserId {
    if (isConnected) {
      return _client?.auth.currentUser?.id;
    }
    return 'local-user-id';
  }

  bool get isLoggedInSync {
    if (isConnected) {
      return _client?.auth.currentSession != null;
    }
    return _local.getLoggedInSync();
  }

  Future<void> init() async {
    if (_isInitialized) return;
    await _local.init();

    if (SupabaseConfig.isConfigured) {
      try {
        await Supabase.initialize(
          url: SupabaseConfig.supabaseUrl,
          anonKey: SupabaseConfig.supabaseAnonKey,
        );
        _client = Supabase.instance.client;
        _isInitialized = true;

        // Listen to Supabase auth state changes (session restore, refresh, sign out)
        _client!.auth.onAuthStateChange.listen((data) async {
          final event = data.event;
          final session = data.session;
          if (event == AuthChangeEvent.signedIn || event == AuthChangeEvent.tokenRefreshed) {
            if (session != null) {
              await _local.setLoggedIn(true, userId: session.user.id);
              await syncPendingOperations();
            }
          } else if (event == AuthChangeEvent.signedOut) {
            await _local.clearUserSessionCache();
          }
        });

        // If already logged in on startup, sync any pending offline changes
        if (_client!.auth.currentSession != null) {
          await _local.setLoggedIn(true, userId: _client!.auth.currentUser?.id);
          await syncPendingOperations();
        }

        debugPrint('Supabase initialized successfully.');
        return;
      } catch (e) {
        debugPrint('Supabase initialization failed, falling back to local store: $e');
      }
    } else {
      debugPrint('Supabase not configured. Using local offline storage mode.');
    }

    _isInitialized = true;
  }

  // ==========================================
  // AUTHENTICATION
  // ==========================================
  Future<UserProfile?> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    if (isConnected) {
      try {
        final res = await client.auth.signUp(
          email: email,
          password: password,
          data: {'full_name': fullName},
        );
        if (res.user != null) {
          debugPrint('[SUPABASE][Auth] signUp status=200 user=${res.user!.id}');
          if (res.session == null) {
            debugPrint('[SUPABASE][Auth] signUp status=202 (email verification required)');
            throw EmailVerificationRequiredException(
              'Account created! Please check $email to verify your email address before signing in.',
            );
          }
          await _local.setLoggedIn(true, userId: res.user!.id);
          final profile = UserProfile(
            id: res.user!.id,
            email: email,
            fullName: fullName,
          );
          await updateProfile(profile);
          return profile;
        }
      } catch (e) {
        debugPrint('Supabase signUp error: $e');
        rethrow;
      }
    }

    // Local fallback: persist account credentials & profile
    final prefs = await SharedPreferences.getInstance();
    final profile = UserProfile(
      id: 'local-user-${DateTime.now().millisecondsSinceEpoch}',
      email: email.toLowerCase(),
      fullName: fullName,
    );
    await prefs.setString('local_auth_email', email.toLowerCase());
    await prefs.setString('local_auth_password', password);
    await prefs.setString('local_user_profile', jsonEncode(profile.toJson()));
    await prefs.setBool('is_logged_in', true);
    return profile;
  }

  Future<UserProfile?> signIn({
    required String email,
    required String password,
  }) async {
    if (isConnected) {
      try {
        final res = await client.auth.signInWithPassword(
          email: email,
          password: password,
        );
        if (res.user != null) {
          debugPrint('[SUPABASE][Auth] signIn status=200 user=${res.user!.id}');
          await _local.setLoggedIn(true, userId: res.user!.id);
          await syncPendingOperations();
          return await getProfile();
        }
      } catch (e) {
        debugPrint('Supabase signIn error: $e');
        rethrow;
      }
    }

    // Local fallback: verify stored credentials or built-in demo credentials
    final prefs = await SharedPreferences.getInstance();
    final storedEmail = prefs.getString('local_auth_email');
    final storedPass = prefs.getString('local_auth_password');
    final normalizedEmail = email.trim().toLowerCase();

    final isDemoAccount = normalizedEmail == 'athlete@fitlog.app' && password == 'Strength2026!';
    final isRegisteredLocal = storedEmail != null && normalizedEmail == storedEmail && password == storedPass;

    if (!isDemoAccount && !isRegisteredLocal && storedEmail != null) {
      throw Exception('Invalid email or password. Please check your credentials.');
    }

    if (storedEmail == null && !isDemoAccount) {
      // First-time local login without prior registration: save credentials and create profile
      await prefs.setString('local_auth_email', normalizedEmail);
      await prefs.setString('local_auth_password', password);
    }

    await prefs.setBool('is_logged_in', true);
    final prof = await getProfile();
    if (prof != null && prof.email != normalizedEmail) {
      final updated = prof.copyWith(email: normalizedEmail);
      await updateProfile(updated);
      return updated;
    }
    return prof;
  }

  Future<void> resetPassword(String email) async {
    if (isConnected) {
      await client.auth.resetPasswordForEmail(email.trim());
      return;
    }
    // Local offline mode: verify email matches stored local user
    final prefs = await SharedPreferences.getInstance();
    final storedEmail = prefs.getString('local_auth_email');
    final normalized = email.trim().toLowerCase();
    if (storedEmail != null && storedEmail != normalized && normalized != 'athlete@fitlog.app') {
      throw Exception('No account found with email $email.');
    }
  }

  Future<void> signOut() async {
    if (isConnected) {
      try {
        await client.auth.signOut();
      } catch (e) {
        debugPrint('Supabase signOut error: $e');
      }
    }
    await _local.clearUserSessionCache();
  }

  Future<bool> isLoggedIn() async {
    if (isConnected) {
      return client.auth.currentUser != null;
    }
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('is_logged_in') ?? false;
  }

  // ==========================================
  // USER PROFILE
  // ==========================================
  Future<UserProfile?> getProfile() async {
    final uid = currentUserId;
    if (uid == null) return null;

    if (isConnected) {
      try {
        final data = await client.from('profiles').select().eq('id', uid).maybeSingle();
        if (data != null) {
          return UserProfile.fromJson(data);
        }
      } catch (e) {
        debugPrint('Error fetching profile from Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('local_user_profile');
    if (raw != null) {
      try {
        return UserProfile.fromJson(jsonDecode(raw));
      } catch (_) {}
    }

    // Default profile
    final defaultProf = UserProfile(
      id: uid,
      email: 'athlete@fitlog.app',
      fullName: 'Fitness Athlete',
      age: 24,
      height: 178,
      currentWeight: 75.0,
      targetWeight: 80.0,
      gender: 'Male',
      experienceLevel: 'Intermediate',
    );
    await updateProfile(defaultProf);
    return defaultProf;
  }

  Future<void> updateProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('local_user_profile', jsonEncode(profile.toJson()));

    if (isConnected) {
      try {
        await client.from('profiles').upsert(profile.toJson());
        await _local.markSyncedNow();
      } catch (e) {
        debugPrint('Error updating profile in Supabase, queued for sync: $e');
        await _local.enqueuePendingSync(PendingSyncOp(
          id: profile.id,
          userId: profile.id,
          entityType: 'profile',
          action: 'upsert',
          payload: profile.toJson(),
          createdAt: DateTime.now(),
        ));
      }
    }
  }

  // ==========================================
  // FITNESS GOALS
  // ==========================================
  Future<FitnessGoal> getGoal() async {
    final uid = currentUserId ?? 'local-user-id';

    if (isConnected) {
      try {
        final data = await client.from('fitness_goals').select().eq('user_id', uid).maybeSingle();
        if (data != null) {
          return FitnessGoal.fromJson(data);
        }
      } catch (e) {
        debugPrint('Error fetching goal from Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('local_fitness_goal');
    if (raw != null) {
      try {
        return FitnessGoal.fromJson(jsonDecode(raw));
      } catch (_) {}
    }

    final defaultGoal = FitnessGoal(
      id: _uuid.v4(),
      userId: uid,
      goalType: 'Muscle Gain',
      targetCalories: 2400,
      targetProtein: 160,
      targetCarbs: 260,
      targetFat: 65,
      weeklyWorkoutDays: 4,
    );
    await updateGoal(defaultGoal);
    return defaultGoal;
  }

  Future<void> updateGoal(FitnessGoal goal) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('local_fitness_goal', jsonEncode(goal.toJson()));

    if (isConnected) {
      try {
        await client.from('fitness_goals').upsert(goal.toJson());
        await _local.markSyncedNow();
      } catch (e) {
        debugPrint('Error updating goal in Supabase, queued for sync: $e');
        await _local.enqueuePendingSync(PendingSyncOp(
          id: goal.id,
          userId: goal.userId,
          entityType: 'goal',
          action: 'upsert',
          payload: goal.toJson(),
          createdAt: DateTime.now(),
        ));
      }
    }
  }

  // ==========================================
  // EXERCISES
  // ==========================================
  Future<List<ExerciseModel>> getExercises() async {
    if (isConnected) {
      try {
        final data = await client.from('exercises').select().order('name');
        return (data as List<dynamic>).map((e) => ExerciseModel.fromJson(e)).toList();
      } catch (e) {
        debugPrint('Error fetching exercises from Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('local_exercises');
    if (raw != null) {
      try {
        final list = (jsonDecode(raw) as List<dynamic>).map((e) => ExerciseModel.fromJson(e)).toList();
        if (list.isNotEmpty) return list;
      } catch (_) {}
    }

    // Expanded gym library
    final defaults = [
      // Chest
      ExerciseModel(id: 'ex-1', name: 'Barbell Bench Press', targetMuscle: 'Chest', equipment: 'Barbell'),
      ExerciseModel(id: 'ex-2', name: 'Incline Dumbbell Press', targetMuscle: 'Chest', equipment: 'Dumbbell'),
      ExerciseModel(id: 'ex-3', name: 'Chest Cable Fly', targetMuscle: 'Chest', equipment: 'Cable'),
      ExerciseModel(id: 'ex-4', name: 'Incline Barbell Bench Press', targetMuscle: 'Chest', equipment: 'Barbell'),
      ExerciseModel(id: 'ex-5', name: 'Dumbbell Bench Press', targetMuscle: 'Chest', equipment: 'Dumbbell'),
      ExerciseModel(id: 'ex-6', name: 'Dips (Chest Focus)', targetMuscle: 'Chest', equipment: 'Bodyweight'),
      ExerciseModel(id: 'ex-7', name: 'Pec Deck Machine', targetMuscle: 'Chest', equipment: 'Machine'),
      ExerciseModel(id: 'ex-8', name: 'Push-up', targetMuscle: 'Chest', equipment: 'Bodyweight'),

      // Back
      ExerciseModel(id: 'ex-9', name: 'Barbell Deadlift', targetMuscle: 'Back', equipment: 'Barbell'),
      ExerciseModel(id: 'ex-10', name: 'Pull Up', targetMuscle: 'Back', equipment: 'Bodyweight'),
      ExerciseModel(id: 'ex-11', name: 'Lat Pulldown', targetMuscle: 'Back', equipment: 'Cable'),
      ExerciseModel(id: 'ex-12', name: 'Bent Over Barbell Row', targetMuscle: 'Back', equipment: 'Barbell'),
      ExerciseModel(id: 'ex-13', name: 'Seated Cable Row', targetMuscle: 'Back', equipment: 'Cable'),
      ExerciseModel(id: 'ex-14', name: 'Single-Arm Dumbbell Row', targetMuscle: 'Back', equipment: 'Dumbbell'),
      ExerciseModel(id: 'ex-15', name: 'T-Bar Row', targetMuscle: 'Back', equipment: 'Barbell'),
      ExerciseModel(id: 'ex-16', name: 'Face Pull', targetMuscle: 'Back', equipment: 'Cable'),

      // Shoulders
      ExerciseModel(id: 'ex-17', name: 'Overhead Shoulder Press (OHP)', targetMuscle: 'Shoulders', equipment: 'Barbell'),
      ExerciseModel(id: 'ex-18', name: 'Seated Dumbbell Shoulder Press', targetMuscle: 'Shoulders', equipment: 'Dumbbell'),
      ExerciseModel(id: 'ex-19', name: 'Dumbbell Lateral Raise', targetMuscle: 'Shoulders', equipment: 'Dumbbell'),
      ExerciseModel(id: 'ex-20', name: 'Cable Lateral Raise', targetMuscle: 'Shoulders', equipment: 'Cable'),
      ExerciseModel(id: 'ex-21', name: 'Rear Delt Fly (Machine)', targetMuscle: 'Shoulders', equipment: 'Machine'),
      ExerciseModel(id: 'ex-22', name: 'Dumbbell Front Raise', targetMuscle: 'Shoulders', equipment: 'Dumbbell'),

      // Biceps
      ExerciseModel(id: 'ex-23', name: 'Barbell Bicep Curl', targetMuscle: 'Biceps', equipment: 'Barbell'),
      ExerciseModel(id: 'ex-24', name: 'Dumbbell Hammer Curl', targetMuscle: 'Biceps', equipment: 'Dumbbell'),
      ExerciseModel(id: 'ex-25', name: 'Incline Dumbbell Curl', targetMuscle: 'Biceps', equipment: 'Dumbbell'),
      ExerciseModel(id: 'ex-26', name: 'Preacher Curl', targetMuscle: 'Barbell', equipment: 'Barbell'),
      ExerciseModel(id: 'ex-27', name: 'Cable Bicep Curl', targetMuscle: 'Biceps', equipment: 'Cable'),

      // Triceps
      ExerciseModel(id: 'ex-28', name: 'Tricep Rope Pushdown', targetMuscle: 'Triceps', equipment: 'Cable'),
      ExerciseModel(id: 'ex-29', name: 'EZ Bar Skull Crusher', targetMuscle: 'Triceps', equipment: 'Barbell'),
      ExerciseModel(id: 'ex-30', name: 'Overhead Tricep Extension', targetMuscle: 'Triceps', equipment: 'Dumbbell'),
      ExerciseModel(id: 'ex-31', name: 'Close-Grip Bench Press', targetMuscle: 'Triceps', equipment: 'Barbell'),
      ExerciseModel(id: 'ex-32', name: 'Tricep Dips', targetMuscle: 'Triceps', equipment: 'Bodyweight'),

      // Legs
      ExerciseModel(id: 'ex-33', name: 'Barbell Back Squat', targetMuscle: 'Legs', equipment: 'Barbell'),
      ExerciseModel(id: 'ex-34', name: 'Leg Press', targetMuscle: 'Legs', equipment: 'Machine'),
      ExerciseModel(id: 'ex-35', name: 'Romanian Deadlift (RDL)', targetMuscle: 'Legs', equipment: 'Barbell'),
      ExerciseModel(id: 'ex-36', name: 'Bulgarian Split Squat', targetMuscle: 'Legs', equipment: 'Dumbbell'),
      ExerciseModel(id: 'ex-37', name: 'Leg Extension', targetMuscle: 'Legs', equipment: 'Machine'),
      ExerciseModel(id: 'ex-38', name: 'Lying Leg Curl', targetMuscle: 'Legs', equipment: 'Machine'),
      ExerciseModel(id: 'ex-39', name: 'Standing Calf Raise', targetMuscle: 'Legs', equipment: 'Machine'),
      ExerciseModel(id: 'ex-40', name: 'Barbell Hip Thrust', targetMuscle: 'Legs', equipment: 'Barbell'),

      // Abs / Core
      ExerciseModel(id: 'ex-41', name: 'Hanging Leg Raise', targetMuscle: 'Abs', equipment: 'Bodyweight'),
      ExerciseModel(id: 'ex-42', name: 'Cable Woodchopper', targetMuscle: 'Abs', equipment: 'Cable'),
      ExerciseModel(id: 'ex-43', name: 'Ab Rollout', targetMuscle: 'Abs', equipment: 'Bodyweight'),
      ExerciseModel(id: 'ex-44', name: 'Plank', targetMuscle: 'Abs', equipment: 'Bodyweight'),

      // Cardio
      ExerciseModel(id: 'ex-45', name: 'Treadmill Running', targetMuscle: 'Cardio', equipment: 'Machine'),
      ExerciseModel(id: 'ex-46', name: 'Stationary Bike', targetMuscle: 'Cardio', equipment: 'Machine'),
      ExerciseModel(id: 'ex-47', name: 'Rowing Machine', targetMuscle: 'Cardio', equipment: 'Machine'),
    ];
    await prefs.setString('local_exercises', jsonEncode(defaults.map((e) => e.toJson()).toList()));
    return defaults;
  }

  Future<void> addCustomExercise(ExerciseModel exercise) async {
    if (isConnected) {
      try {
        await client.from('exercises').upsert(exercise.toJson());
      } catch (e) {
        debugPrint('Error saving custom exercise to Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final list = await getExercises();
    list.add(exercise);
    await prefs.setString('local_exercises', jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  Future<ExerciseModel> getOrCreateExerciseByName(String name, {String targetMuscle = 'General'}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return ExerciseModel(id: _uuid.v4(), name: 'Custom Exercise', targetMuscle: targetMuscle, isCustom: true);
    }

    final all = await getExercises();
    for (final e in all) {
      if (e.name.toLowerCase() == trimmed.toLowerCase()) {
        return e;
      }
    }

    // Auto-detect target muscle if general
    String detectedMuscle = targetMuscle;
    if (detectedMuscle == 'General') {
      final lower = trimmed.toLowerCase();
      if (lower.contains('bench') || lower.contains('chest') || lower.contains('pec') || lower.contains('push-up') || lower.contains('pushup') || lower.contains('dip')) {
        detectedMuscle = 'Chest';
      } else if (lower.contains('row') || lower.contains('pull') || lower.contains('lat') || lower.contains('deadlift') || lower.contains('chin')) {
        detectedMuscle = 'Back';
      } else if (lower.contains('shoulder') || lower.contains('overhead') || lower.contains('press') || lower.contains('lateral') || lower.contains('delt')) {
        detectedMuscle = 'Shoulders';
      } else if (lower.contains('squat') || lower.contains('leg') || lower.contains('lunge') || lower.contains('calf') || lower.contains('rdl') || lower.contains('quad') || lower.contains('hamstring') || lower.contains('thrust')) {
        detectedMuscle = 'Legs';
      } else if (lower.contains('curl') || lower.contains('bicep')) {
        detectedMuscle = 'Biceps';
      } else if (lower.contains('tricep') || lower.contains('skull') || lower.contains('extension')) {
        detectedMuscle = 'Triceps';
      } else if (lower.contains('crunch') || lower.contains('plank') || lower.contains('ab') || lower.contains('core')) {
        detectedMuscle = 'Abs';
      } else if (lower.contains('run') || lower.contains('bike') || lower.contains('rowing') || lower.contains('cardio') || lower.contains('jump')) {
        detectedMuscle = 'Cardio';
      }
    }

    final newExercise = ExerciseModel(
      id: _uuid.v4(),
      userId: currentUserId,
      name: trimmed,
      targetMuscle: detectedMuscle,
      isCustom: true,
    );

    await addCustomExercise(newExercise);
    return newExercise;
  }

  // ==========================================
  // WORKOUT ROUTINES
  // ==========================================
  Future<List<WorkoutRoutine>> getRoutines() async {
    final uid = currentUserId ?? 'local-user-id';

    if (isConnected) {
      try {
        final data = await client
            .from('workout_routines')
            .select('*, routine_days(*, routine_day_exercises(*, exercises(*)))')
            .eq('user_id', uid)
            .order('created_at', ascending: true);
        return (data as List<dynamic>).map((r) => WorkoutRoutine.fromJson(r)).toList();
      } catch (e) {
        debugPrint('Error fetching routines from Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('local_routines');
    if (raw != null) {
      try {
        final list = (jsonDecode(raw) as List<dynamic>).map((r) => WorkoutRoutine.fromJson(r)).toList();
        if (list.isNotEmpty) return list;
      } catch (_) {}
    }

    // Create a starter Push / Pull / Legs routine
    final starterRoutine = _createDefaultPplRoutine(uid);
    await saveRoutine(starterRoutine);
    return [starterRoutine];
  }

  Future<void> saveRoutine(WorkoutRoutine routine) async {
    if (isConnected) {
      try {
        await client.from('workout_routines').upsert(routine.toJson());
        for (var day in routine.days) {
          await client.from('routine_days').upsert(day.toJson());
          for (var ex in day.exercises) {
            await client.from('routine_day_exercises').upsert(ex.toJson());
          }
        }
      } catch (e) {
        debugPrint('Error saving routine to Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('local_routines');
    List<WorkoutRoutine> current = [];
    if (raw != null) {
      try {
        current = (jsonDecode(raw) as List<dynamic>).map((r) => WorkoutRoutine.fromJson(r)).toList();
      } catch (_) {}
    }

    final index = current.indexWhere((r) => r.id == routine.id);
    if (index >= 0) {
      current[index] = routine;
    } else {
      current.add(routine);
    }

    // Save with nested structure
    final fullJson = current.map((r) {
      final rMap = r.toJson();
      rMap['routine_days'] = r.days.map((d) {
        final dMap = d.toJson();
        dMap['routine_day_exercises'] = d.exercises.map((e) => e.toJson()).toList();
        return dMap;
      }).toList();
      return rMap;
    }).toList();

    await prefs.setString('local_routines', jsonEncode(fullJson));
  }

  Future<void> deleteRoutine(String routineId) async {
    if (isConnected) {
      try {
        await client.from('workout_routines').delete().eq('id', routineId);
      } catch (e) {
        debugPrint('Error deleting routine from Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('local_routines');
    if (raw != null) {
      try {
        List<WorkoutRoutine> current =
            (jsonDecode(raw) as List<dynamic>).map((r) => WorkoutRoutine.fromJson(r)).toList();
        current.removeWhere((r) => r.id == routineId);
        final fullJson = current.map((r) {
          final rMap = r.toJson();
          rMap['routine_days'] = r.days.map((d) {
            final dMap = d.toJson();
            dMap['routine_day_exercises'] = d.exercises.map((e) => e.toJson()).toList();
            return dMap;
          }).toList();
          return rMap;
        }).toList();
        await prefs.setString('local_routines', jsonEncode(fullJson));
      } catch (_) {}
    }
  }

  Future<void> setActiveRoutine(String routineId) async {
    final routines = await getRoutines();
    for (var r in routines) {
      final updated = r.copyWith(isActive: r.id == routineId);
      await saveRoutine(updated);
    }
  }

  Future<WorkoutRoutine> duplicateRoutine(String routineId) async {
    final routines = await getRoutines();
    final source = routines.firstWhere((r) => r.id == routineId);
    final newRoutineId = _uuid.v4();

    final duplicatedDays = source.days.map((d) {
      final newDayId = _uuid.v4();
      final duplicatedExercises = d.exercises.map((e) {
        return RoutineDayExercise(
          id: _uuid.v4(),
          routineDayId: newDayId,
          exerciseId: e.exerciseId,
          exerciseName: e.exerciseName,
          targetMuscle: e.targetMuscle,
          orderIndex: e.orderIndex,
          targetSets: e.targetSets,
          targetReps: e.targetReps,
          targetRepMin: e.targetRepMin,
          targetRepMax: e.targetRepMax,
          targetWeight: e.targetWeight,
          restSeconds: e.restSeconds,
          notes: e.notes,
        );
      }).toList();

      return RoutineDay(
        id: newDayId,
        routineId: newRoutineId,
        dayName: d.dayName,
        dayOfWeek: d.dayOfWeek,
        orderIndex: d.orderIndex,
        exercises: duplicatedExercises,
      );
    }).toList();

    final newRoutine = WorkoutRoutine(
      id: newRoutineId,
      userId: source.userId,
      name: '${source.name} (Copy)',
      splitType: source.splitType,
      description: source.description,
      isActive: false,
      days: duplicatedDays,
      createdAt: DateTime.now(),
    );

    await saveRoutine(newRoutine);
    return newRoutine;
  }

  Future<PreviousExerciseRecord?> getPreviousPerformanceForExercise(String exerciseName) async {
    final sessions = await getWorkoutSessions();
    for (var session in sessions) {
      for (var ex in session.exercises) {
        if (ex.exerciseName.trim().toLowerCase() == exerciseName.trim().toLowerCase()) {
          final completedSets = ex.sets.where((s) => s.isCompleted && s.reps > 0).toList();
          if (completedSets.isNotEmpty) {
            double maxWeight = completedSets.fold(0.0, (max, s) => s.weight > max ? s.weight : max);
            final summary = completedSets
                .map((s) => '${s.weight.toStringAsFixed(s.weight.truncateToDouble() == s.weight ? 0 : 1)}kg × ${s.reps}')
                .join(' • ');
            return PreviousExerciseRecord(
              exerciseName: exerciseName,
              sessionDate: session.startedAt,
              sessionName: session.name,
              sets: completedSets,
              suggestedStartingWeight: maxWeight > 0 ? maxWeight : 20.0,
              summaryText: summary,
            );
          }
        }
      }
    }
    return null;
  }

  WorkoutRoutine _createDefaultPplRoutine(String uid) {
    final routineId = _uuid.v4();
    final pushDayId = _uuid.v4();
    final pullDayId = _uuid.v4();
    final legsDayId = _uuid.v4();

    return WorkoutRoutine(
      id: routineId,
      userId: uid,
      name: 'Classic Push Pull Legs (PPL)',
      splitType: 'Push/Pull/Legs',
      description: 'The golden standard hyper-trophy split targeting all muscle groups twice per week.',
      isActive: true,
      days: [
        RoutineDay(
          id: pushDayId,
          routineId: routineId,
          dayName: 'Push Day (Chest, Shoulders, Triceps)',
          dayOfWeek: 1, // Monday
          orderIndex: 0,
          exercises: [
            RoutineDayExercise(
              id: _uuid.v4(),
              routineDayId: pushDayId,
              exerciseId: 'ex-1',
              exerciseName: 'Barbell Bench Press',
              targetMuscle: 'Chest',
              orderIndex: 0,
              targetSets: 4,
              targetReps: 8,
              targetWeight: 70,
            ),
            RoutineDayExercise(
              id: _uuid.v4(),
              routineDayId: pushDayId,
              exerciseId: 'ex-2',
              exerciseName: 'Incline Dumbbell Press',
              targetMuscle: 'Chest',
              orderIndex: 1,
              targetSets: 3,
              targetReps: 10,
              targetWeight: 24,
            ),
            RoutineDayExercise(
              id: _uuid.v4(),
              routineDayId: pushDayId,
              exerciseId: 'ex-9',
              exerciseName: 'Lateral Raise',
              targetMuscle: 'Shoulders',
              orderIndex: 2,
              targetSets: 4,
              targetReps: 12,
              targetWeight: 10,
            ),
            RoutineDayExercise(
              id: _uuid.v4(),
              routineDayId: pushDayId,
              exerciseId: 'ex-12',
              exerciseName: 'Tricep Rope Pushdown',
              targetMuscle: 'Triceps',
              orderIndex: 3,
              targetSets: 3,
              targetReps: 12,
              targetWeight: 25,
            ),
          ],
        ),
        RoutineDay(
          id: pullDayId,
          routineId: routineId,
          dayName: 'Pull Day (Back, Rear Delts, Biceps)',
          dayOfWeek: 2, // Tuesday
          orderIndex: 1,
          exercises: [
            RoutineDayExercise(
              id: _uuid.v4(),
              routineDayId: pullDayId,
              exerciseId: 'ex-4',
              exerciseName: 'Pull Up',
              targetMuscle: 'Back',
              orderIndex: 0,
              targetSets: 4,
              targetReps: 8,
              targetWeight: 0,
            ),
            RoutineDayExercise(
              id: _uuid.v4(),
              routineDayId: pullDayId,
              exerciseId: 'ex-6',
              exerciseName: 'Bent Over Row',
              targetMuscle: 'Back',
              orderIndex: 1,
              targetSets: 3,
              targetReps: 10,
              targetWeight: 60,
            ),
            RoutineDayExercise(
              id: _uuid.v4(),
              routineDayId: pullDayId,
              exerciseId: 'ex-10',
              exerciseName: 'Barbell Bicep Curl',
              targetMuscle: 'Biceps',
              orderIndex: 2,
              targetSets: 3,
              targetReps: 10,
              targetWeight: 30,
            ),
          ],
        ),
        RoutineDay(
          id: legsDayId,
          routineId: routineId,
          dayName: 'Legs & Abs (Quads, Hamstrings, Calves)',
          dayOfWeek: 4, // Thursday
          orderIndex: 2,
          exercises: [
            RoutineDayExercise(
              id: _uuid.v4(),
              routineDayId: legsDayId,
              exerciseId: 'ex-14',
              exerciseName: 'Barbell Squat',
              targetMuscle: 'Legs',
              orderIndex: 0,
              targetSets: 4,
              targetReps: 8,
              targetWeight: 80,
            ),
            RoutineDayExercise(
              id: _uuid.v4(),
              routineDayId: legsDayId,
              exerciseId: 'ex-16',
              exerciseName: 'Romanian Deadlift',
              targetMuscle: 'Legs',
              orderIndex: 1,
              targetSets: 3,
              targetReps: 10,
              targetWeight: 70,
            ),
            RoutineDayExercise(
              id: _uuid.v4(),
              routineDayId: legsDayId,
              exerciseId: 'ex-18',
              exerciseName: 'Hanging Leg Raise',
              targetMuscle: 'Core',
              orderIndex: 2,
              targetSets: 3,
              targetReps: 15,
              targetWeight: 0,
            ),
          ],
        ),
      ],
    );
  }

  // ==========================================
  // WORKOUT SESSIONS (LIVE & HISTORY)
  // ==========================================
  Future<List<WorkoutSession>> getWorkoutSessions() async {
    final uid = currentUserId ?? 'local-user-id';

    if (isConnected) {
      try {
        final data = await client
            .from('workout_sessions')
            .select('*, workout_session_exercises(*, workout_sets(*))')
            .eq('user_id', uid)
            .order('started_at', ascending: false);
        return (data as List<dynamic>).map((s) => WorkoutSession.fromJson(s)).toList();
      } catch (e) {
        debugPrint('Error fetching sessions from Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('local_workout_sessions');
    if (raw != null) {
      try {
        return (jsonDecode(raw) as List<dynamic>).map((s) => WorkoutSession.fromJson(s)).toList();
      } catch (_) {}
    }
    return [];
  }

  Future<void> saveWorkoutSession(WorkoutSession session) async {
    if (isConnected) {
      try {
        await client.from('workout_sessions').upsert(session.toJson());
        for (var ex in session.exercises) {
          await client.from('workout_session_exercises').upsert(ex.toJson());
          for (var s in ex.sets) {
            await client.from('workout_sets').upsert(s.toJson());
          }
        }
      } catch (e) {
        debugPrint('Error saving session to Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('local_workout_sessions');
    List<WorkoutSession> current = [];
    if (raw != null) {
      try {
        current = (jsonDecode(raw) as List<dynamic>).map((s) => WorkoutSession.fromJson(s)).toList();
      } catch (_) {}
    }

    current.removeWhere((s) => s.id == session.id);
    current.insert(0, session);

    final fullJson = current.map((s) {
      final sMap = s.toJson();
      sMap['workout_session_exercises'] = s.exercises.map((e) {
        final eMap = e.toJson();
        eMap['workout_sets'] = e.sets.map((set) => set.toJson()).toList();
        return eMap;
      }).toList();
      return sMap;
    }).toList();

    await prefs.setString('local_workout_sessions', jsonEncode(fullJson));
  }

  Future<void> deleteWorkoutSession(String sessionId) async {
    if (isConnected) {
      try {
        await client.from('workout_sessions').delete().eq('id', sessionId);
      } catch (e) {
        debugPrint('Error deleting workout session from Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final current = await getWorkoutSessions();
    current.removeWhere((s) => s.id == sessionId);
    final fullJson = current.map((s) {
      final sMap = s.toJson();
      sMap['workout_session_exercises'] = s.exercises.map((e) {
        final eMap = e.toJson();
        eMap['workout_sets'] = e.sets.map((set) => set.toJson()).toList();
        return eMap;
      }).toList();
      return sMap;
    }).toList();
    await prefs.setString('local_workout_sessions', jsonEncode(fullJson));
  }

  // ==========================================
  // BODY WEIGHT LOGS
  // ==========================================
  Future<List<BodyWeightLog>> getBodyWeightLogs() async {
    final uid = currentUserId ?? 'local-user-id';

    if (isConnected) {
      try {
        final data = await client
            .from('body_weight_logs')
            .select()
            .eq('user_id', uid)
            .order('log_date', ascending: true);
        return (data as List<dynamic>).map((w) => BodyWeightLog.fromJson(w)).toList();
      } catch (e) {
        debugPrint('Error fetching body weight logs from Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('local_body_weight_logs');
    if (raw != null) {
      try {
        return (jsonDecode(raw) as List<dynamic>).map((w) => BodyWeightLog.fromJson(w)).toList();
      } catch (_) {}
    }
    return [];
  }

  Future<void> logBodyWeight(double weight, DateTime date, String? notes) async {
    final uid = currentUserId ?? 'local-user-id';
    final entry = BodyWeightLog(
      id: _uuid.v4(),
      userId: uid,
      weight: weight,
      logDate: date,
      notes: notes,
    );

    if (isConnected) {
      try {
        await client.from('body_weight_logs').upsert(entry.toJson());
        await _local.markSyncedNow();
      } catch (e) {
        debugPrint('Error logging weight to Supabase, queued for sync: $e');
        await _local.enqueuePendingSync(PendingSyncOp(
          id: entry.id,
          userId: uid,
          entityType: 'weight',
          action: 'upsert',
          payload: entry.toJson(),
          createdAt: DateTime.now(),
        ));
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final logs = await getBodyWeightLogs();
    logs.add(entry);
    logs.sort((a, b) => a.logDate.compareTo(b.logDate));
    await prefs.setString('local_body_weight_logs', jsonEncode(logs.map((l) => l.toJson()).toList()));

    // Also update current_weight in profile
    final profile = await getProfile();
    if (profile != null) {
      await updateProfile(profile.copyWith(currentWeight: weight));
    }
  }

  Future<void> deleteBodyWeightLog(String logId) async {
    if (isConnected) {
      try {
        await client.from('body_weight_logs').delete().eq('id', logId);
      } catch (e) {
        debugPrint('Error deleting weight log from Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final logs = await getBodyWeightLogs();
    logs.removeWhere((l) => l.id == logId);
    await prefs.setString('local_body_weight_logs', jsonEncode(logs.map((l) => l.toJson()).toList()));

    if (logs.isNotEmpty) {
      final profile = await getProfile();
      if (profile != null) {
        await updateProfile(profile.copyWith(currentWeight: logs.last.weight));
      }
    }
  }

  // ==========================================
  // BODY PROGRESS PHOTOS & STORAGE
  // ==========================================
  Future<List<BodyProgressPhoto>> getBodyPhotos() async {
    final uid = currentUserId ?? 'local-user-id';

    if (isConnected) {
      try {
        final data = await client
            .from('body_progress_photos')
            .select()
            .eq('user_id', uid)
            .order('log_date', ascending: false);
        return (data as List<dynamic>).map((p) => BodyProgressPhoto.fromJson(p)).toList();
      } catch (e) {
        debugPrint('Error fetching photos from Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('local_body_photos');
    if (raw != null) {
      try {
        return (jsonDecode(raw) as List<dynamic>).map((p) => BodyProgressPhoto.fromJson(p)).toList();
      } catch (_) {}
    }
    return [];
  }

  Future<BodyProgressPhoto> uploadBodyPhoto({
    File? file,
    Uint8List? bytes,
    String? fileName,
    required String poseType,
    String? notes,
  }) async {
    final uid = currentUserId ?? 'local-user-id';
    String photoUrl = file?.path ?? '';

    if (isConnected) {
      try {
        final storageName = '$uid/${DateTime.now().millisecondsSinceEpoch}_${fileName ?? poseType}.jpg';
        if (bytes != null) {
          await client.storage.from('body-photos').uploadBinary(storageName, bytes);
          photoUrl = client.storage.from('body-photos').getPublicUrl(storageName);
        } else if (file != null && !kIsWeb) {
          await client.storage.from('body-photos').upload(storageName, file);
          photoUrl = client.storage.from('body-photos').getPublicUrl(storageName);
        }
      } catch (e) {
        debugPrint('Error uploading photo to Supabase storage, using local fallback: $e');
      }
    }

    // For web/offline persistence, store base64 data URI if photoUrl isn't an HTTP URL
    if (!photoUrl.startsWith('http') && bytes != null) {
      photoUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';
    }

    final photo = BodyProgressPhoto(
      id: _uuid.v4(),
      userId: uid,
      photoUrl: photoUrl,
      poseType: poseType,
      logDate: DateTime.now(),
      notes: notes,
    );

    if (isConnected) {
      try {
        await client.from('body_progress_photos').upsert(photo.toJson());
      } catch (e) {
        debugPrint('Error saving photo record to Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final current = await getBodyPhotos();
    current.insert(0, photo);
    await prefs.setString('local_body_photos', jsonEncode(current.map((p) => p.toJson()).toList()));
    return photo;
  }

  Future<void> updatePhotoAnalysis(String photoId, String analysis) async {
    if (isConnected) {
      try {
        await client.from('body_progress_photos').update({'ai_analysis': analysis}).eq('id', photoId);
      } catch (e) {
        debugPrint('Error updating photo analysis in Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final current = await getBodyPhotos();
    final index = current.indexWhere((p) => p.id == photoId);
    if (index >= 0) {
      current[index] = current[index].copyWith(aiAnalysis: analysis);
      await prefs.setString('local_body_photos', jsonEncode(current.map((p) => p.toJson()).toList()));
    }
  }

  // ==========================================
  // NUTRITION & FOOD ENTRIES
  // ==========================================
  Future<NutritionLog> getNutritionLog(DateTime date) async {
    final uid = currentUserId ?? 'local-user-id';
    final dateStr = date.toIso8601String().split('T').first;

    if (isConnected) {
      try {
        final data = await client
            .from('nutrition_logs')
            .select('*, food_entries(*)')
            .eq('user_id', uid)
            .eq('log_date', dateStr)
            .maybeSingle();
        if (data != null) {
          return NutritionLog.fromJson(data);
        }
      } catch (e) {
        debugPrint('Error fetching nutrition log from Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('local_nutrition_$dateStr');
    if (raw != null) {
      try {
        return NutritionLog.fromJson(jsonDecode(raw));
      } catch (_) {}
    }

    // Default daily log
    final goal = await getGoal();
    return NutritionLog(
      id: _uuid.v4(),
      userId: uid,
      logDate: date,
      targetCalories: goal.targetCalories.toDouble(),
      targetProtein: goal.targetProtein,
      entries: [],
    );
  }

  Future<void> addFoodEntry(FoodEntry entry) async {
    final dateStr = entry.loggedAt.toIso8601String().split('T').first;
    final log = await getNutritionLog(entry.loggedAt);

    final updatedEntries = List<FoodEntry>.from(log.entries)..add(entry);
    double totalCal = 0, totalP = 0, totalC = 0, totalF = 0;
    for (var e in updatedEntries) {
      totalCal += e.calories;
      totalP += e.protein;
      totalC += e.carbs;
      totalF += e.fat;
    }

    final updatedLog = NutritionLog(
      id: log.id,
      userId: log.userId,
      logDate: log.logDate,
      totalCalories: totalCal,
      totalProtein: totalP,
      totalCarbs: totalC,
      totalFat: totalF,
      targetCalories: log.targetCalories,
      targetProtein: log.targetProtein,
      entries: updatedEntries,
    );

    if (isConnected) {
      try {
        await client.from('nutrition_logs').upsert(updatedLog.toJson());
        await client.from('food_entries').upsert(entry.toJson());
      } catch (e) {
        debugPrint('Error saving food entry to Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final logMap = updatedLog.toJson();
    logMap['food_entries'] = updatedEntries.map((e) => e.toJson()).toList();
    await prefs.setString('local_nutrition_$dateStr', jsonEncode(logMap));
  }

  Future<void> deleteFoodEntry(String entryId, DateTime date) async {
    final dateStr = date.toIso8601String().split('T').first;
    final log = await getNutritionLog(date);

    final updatedEntries = log.entries.where((e) => e.id != entryId).toList();
    double totalCal = 0, totalP = 0, totalC = 0, totalF = 0;
    for (var e in updatedEntries) {
      totalCal += e.calories;
      totalP += e.protein;
      totalC += e.carbs;
      totalF += e.fat;
    }

    final updatedLog = NutritionLog(
      id: log.id,
      userId: log.userId,
      logDate: log.logDate,
      totalCalories: totalCal,
      totalProtein: totalP,
      totalCarbs: totalC,
      totalFat: totalF,
      targetCalories: log.targetCalories,
      targetProtein: log.targetProtein,
      entries: updatedEntries,
    );

    if (isConnected) {
      try {
        await client.from('food_entries').delete().eq('id', entryId);
        await client.from('nutrition_logs').upsert(updatedLog.toJson());
      } catch (e) {
        debugPrint('Error deleting food entry in Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final logMap = updatedLog.toJson();
    logMap['food_entries'] = updatedEntries.map((e) => e.toJson()).toList();
    await prefs.setString('local_nutrition_$dateStr', jsonEncode(logMap));
  }

  // ==========================================
  // GYM REMINDERS
  // ==========================================
  Future<List<GymReminder>> getReminders() async {
    final uid = currentUserId ?? 'local-user-id';

    if (isConnected) {
      try {
        final data = await client.from('gym_reminders').select().eq('user_id', uid);
        return (data as List<dynamic>).map((r) => GymReminder.fromJson(r)).toList();
      } catch (e) {
        debugPrint('Error fetching reminders from Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('local_gym_reminders');
    if (raw != null) {
      try {
        return (jsonDecode(raw) as List<dynamic>).map((r) => GymReminder.fromJson(r)).toList();
      } catch (_) {}
    }

    // Default reminder (saved directly without recursive getReminders call)
    final defaultReminder = GymReminder(
      id: _uuid.v4(),
      userId: uid,
      title: 'Gym Time',
      message: 'Time to crush your scheduled workout session!',
      reminderTime: const TimeOfDay(hour: 18, minute: 0),
      daysOfWeek: [1, 2, 3, 4, 5],
      isEnabled: true,
    );
    if (isConnected) {
      try {
        await client.from('gym_reminders').upsert(defaultReminder.toJson());
      } catch (_) {}
    }
    await prefs.setString('local_gym_reminders', jsonEncode([defaultReminder.toJson()]));
    return [defaultReminder];
  }

  Future<void> saveReminder(GymReminder reminder) async {
    if (isConnected) {
      try {
        await client.from('gym_reminders').upsert(reminder.toJson());
        await _local.markSyncedNow();
      } catch (e) {
        debugPrint('Error saving reminder in Supabase, queued for sync: $e');
        await _local.enqueuePendingSync(PendingSyncOp(
          id: reminder.id,
          userId: reminder.userId,
          entityType: 'reminder',
          action: 'upsert',
          payload: reminder.toJson(),
          createdAt: DateTime.now(),
        ));
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final current = await getReminders();
    final idx = current.indexWhere((r) => r.id == reminder.id);
    if (idx >= 0) {
      current[idx] = reminder;
    } else {
      current.add(reminder);
    }
    await prefs.setString('local_gym_reminders', jsonEncode(current.map((r) => r.toJson()).toList()));
  }

  Future<void> deleteReminder(String reminderId) async {
    if (isConnected) {
      try {
        await client.from('gym_reminders').delete().eq('id', reminderId);
      } catch (e) {
        debugPrint('Error deleting reminder in Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final current = await getReminders();
    current.removeWhere((r) => r.id == reminderId);
    await prefs.setString('local_gym_reminders', jsonEncode(current.map((r) => r.toJson()).toList()));
  }

  // ==========================================
  // AI CHAT & SESSIONS
  // ==========================================
  Future<String> _getOrCreateChatSessionId() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = currentUserId ?? 'local-user-id';
    final cacheKey = 'local_ai_chat_session_id_$uid';
    String? sessionId = prefs.getString(cacheKey);

    if (isConnected && _client?.auth.currentUser != null) {
      try {
        final existing = await client
            .from('ai_chat_sessions')
            .select('id')
            .eq('user_id', uid)
            .order('created_at', ascending: true)
            .limit(1)
            .maybeSingle();

        if (existing != null && existing['id'] != null) {
          sessionId = existing['id'] as String;
          await prefs.setString(cacheKey, sessionId);
          return sessionId;
        }

        final newId = (sessionId != null && _isValidUuid(sessionId)) ? sessionId : _uuid.v4();
        await client.from('ai_chat_sessions').upsert({
          'id': newId,
          'user_id': uid,
          'title': 'Fitness Consultation',
        });
        await prefs.setString(cacheKey, newId);
        return newId;
      } catch (e) {
        debugPrint('Error ensuring AI chat session in Supabase: $e');
      }
    }

    if (sessionId == null || !_isValidUuid(sessionId)) {
      sessionId = _uuid.v4();
      await prefs.setString(cacheKey, sessionId);
    }
    return sessionId;
  }

  bool _isValidUuid(String val) {
    final uuidRegex = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');
    return uuidRegex.hasMatch(val);
  }

  Future<List<AiChatMessage>> getChatMessages() async {
    if (isConnected && _client?.auth.currentUser != null) {
      try {
        final sessionId = await _getOrCreateChatSessionId();
        final data = await client
            .from('ai_chat_messages')
            .select()
            .eq('session_id', sessionId)
            .order('created_at', ascending: true);
        final list = (data as List<dynamic>).map((m) => AiChatMessage.fromJson(m)).toList();
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('local_ai_chat', jsonEncode(list.map((m) => m.toJson()).toList()));
        return list;
      } catch (e) {
        debugPrint('Error fetching chat messages from Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('local_ai_chat');
    if (raw != null) {
      try {
        return (jsonDecode(raw) as List<dynamic>).map((m) => AiChatMessage.fromJson(m)).toList();
      } catch (_) {}
    }
    return [];
  }

  Future<void> saveChatMessage(AiChatMessage message) async {
    final resolvedSessionId = _isValidUuid(message.sessionId)
        ? message.sessionId
        : await _getOrCreateChatSessionId();

    final normalized = AiChatMessage(
      id: _isValidUuid(message.id) ? message.id : _uuid.v4(),
      sessionId: resolvedSessionId,
      sender: message.sender,
      message: message.message,
      metadata: message.metadata,
      createdAt: message.createdAt,
    );

    if (isConnected && _client?.auth.currentUser != null) {
      try {
        await client.from('ai_chat_messages').upsert(normalized.toJson());
      } catch (e) {
        debugPrint('Error saving chat message to Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('local_ai_chat');
    List<AiChatMessage> list = [];
    if (raw != null) {
      try {
        list = (jsonDecode(raw) as List<dynamic>).map((m) => AiChatMessage.fromJson(m)).toList();
      } catch (_) {}
    }
    list.add(normalized);
    await prefs.setString('local_ai_chat', jsonEncode(list.map((m) => m.toJson()).toList()));
  }

  Future<void> clearChatMessages() async {
    if (isConnected && _client?.auth.currentUser != null) {
      try {
        final sessionId = await _getOrCreateChatSessionId();
        await client.from('ai_chat_messages').delete().eq('session_id', sessionId);
      } catch (e) {
        debugPrint('Error clearing chat messages in Supabase: $e');
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('local_ai_chat');
  }

  // ==========================================
  // CLOUD <-> LOCAL SYNCHRONIZATION ENGINE
  // ==========================================
  Future<int> syncPendingOperations() async {
    if (!isConnected || _client?.auth.currentSession == null) return 0;
    if (_local.isSyncing.value) return 0;

    final pending = await _local.getPendingSyncOps();
    if (pending.isEmpty) {
      await _local.markSyncedNow();
      return 0;
    }

    _local.isSyncing.value = true;
    int syncedCount = 0;
    final remaining = <PendingSyncOp>[];
    final activeUid = _client!.auth.currentUser!.id;

    try {
      for (final op in pending) {
        try {
          final payload = Map<String, dynamic>.from(op.payload);
          // Re-bind user_id if created while offline
          if (payload.containsKey('user_id')) {
            payload['user_id'] = activeUid;
          }
          if (op.entityType == 'profile' && payload.containsKey('id')) {
            payload['id'] = activeUid;
          }

          switch (op.entityType) {
            case 'profile':
              await client.from('profiles').upsert(payload);
              break;
            case 'goal':
              await client.from('fitness_goals').upsert(payload);
              break;
            case 'weight':
              if (op.action == 'delete') {
                await client.from('body_weight_logs').delete().eq('id', op.id);
              } else {
                await client.from('body_weight_logs').upsert(payload);
              }
              break;
            case 'reminder':
              if (op.action == 'delete') {
                await client.from('gym_reminders').delete().eq('id', op.id);
              } else {
                await client.from('gym_reminders').upsert(payload);
              }
              break;
            case 'routine':
              if (op.action == 'delete') {
                await client.from('workout_routines').delete().eq('id', op.id);
              } else {
                await client.from('workout_routines').upsert(payload);
              }
              break;
            case 'session':
              if (op.action == 'delete') {
                await client.from('workout_sessions').delete().eq('id', op.id);
              } else {
                await client.from('workout_sessions').upsert(payload);
              }
              break;
            case 'food':
              if (op.action == 'delete') {
                await client.from('food_entries').delete().eq('id', op.id);
              } else {
                await client.from('food_entries').upsert(payload);
              }
              break;
          }
          syncedCount++;
        } catch (e) {
          debugPrint('Pending sync op failed (${op.entityType}:${op.id}): $e');
          remaining.add(op);
        }
      }

      await _local.replacePendingSyncOps(remaining);
      if (remaining.isEmpty) {
        await _local.markSyncedNow();
      }
      debugPrint('[SUPABASE][Sync] status=${remaining.isEmpty ? 200 : 207} synced=$syncedCount remaining=${remaining.length}');
    } finally {
      _local.isSyncing.value = false;
    }

    return syncedCount;
  }
}

class PreviousExerciseRecord {
  final String exerciseName;
  final DateTime sessionDate;
  final String sessionName;
  final List<WorkoutSet> sets;
  final double suggestedStartingWeight;
  final String summaryText;

  PreviousExerciseRecord({
    required this.exerciseName,
    required this.sessionDate,
    required this.sessionName,
    required this.sets,
    required this.suggestedStartingWeight,
    required this.summaryText,
  });

  String formatSummary(dynamic unitController) {
    if (sets.isEmpty) return summaryText;
    return sets.map((s) {
      final w = unitController.formatWeight(s.weight, includeUnit: true);
      return '$w × ${s.reps}';
    }).join(' • ');
  }
}
