import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../config/supabase_config.dart';
import '../utils/concurrency_utils.dart';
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
import '../../data/models/exercise_pr_model.dart';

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
  final AsyncLock _syncLock = AsyncLock();
  final RequestCoalescer<dynamic> _readCache = RequestCoalescer<dynamic>(ttl: const Duration(seconds: 8));
  StreamSubscription<AuthState>? _authSub;

  LocalStorageService get localStorage => _local;

  void invalidateReadCaches([String? entity]) {
    final uid = currentUserId ?? 'local-user-id';
    if (entity == null) {
      _readCache.clear();
    } else {
      _readCache.invalidate('$uid:$entity');
    }
  }

  bool get isConnected => _isInitialized && _client != null && SupabaseConfig.isConfigured;
  SupabaseClient get client {
    if (_client == null) {
      throw Exception("Supabase is not initialized. Check your Supabase configuration.");
    }
    return _client!;
  }

  String? get currentUserId {
    if (isConnected && _client?.auth.currentUser != null) {
      return _client!.auth.currentUser!.id;
    }
    return _local.getCachedUserIdSync() ?? 'local-user-id';
  }

  bool get isLoggedInSync {
    if (isConnected && _client?.auth.currentSession != null) {
      return true;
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
        await _authSub?.cancel();
        _authSub = _client!.auth.onAuthStateChange.listen((data) async {
          final event = data.event;
          final session = data.session;
          if (event == AuthChangeEvent.signedIn || event == AuthChangeEvent.tokenRefreshed) {
            if (session != null) {
              _readCache.clear();
              await _local.setLoggedIn(true, userId: session.user.id);
              await syncPendingOperations();
            }
          } else if (event == AuthChangeEvent.signedOut) {
            _readCache.clear();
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

  bool _isNetworkReachabilityError(Object e) {
    if (e is AuthException) return false;
    final msg = e.toString().toLowerCase();
    return msg.contains('failed to fetch') ||
        msg.contains('socketexception') ||
        msg.contains('failed host lookup') ||
        msg.contains('clientexception') ||
        msg.contains('connection refused') ||
        msg.contains('network is unreachable') ||
        msg.contains('timeout');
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
        if (!_isNetworkReachabilityError(e)) {
          rethrow;
        }
        debugPrint('Supabase unreachable during signUp, falling back to local offline auth.');
      }
    }

    // Local fallback: persist hashed credentials & profile (never plaintext password)
    final prefs = await SharedPreferences.getInstance();
    final localUid = 'local-user-${DateTime.now().millisecondsSinceEpoch}';
    final normalizedEmail = email.trim().toLowerCase();
    final salt = CredentialHasher.generateSalt();
    final passwordHash = CredentialHasher.hashPassword(password, salt);
    final profile = UserProfile(
      id: localUid,
      email: normalizedEmail,
      fullName: fullName.trim(),
    );
    await prefs.setString('local_auth_email', normalizedEmail);
    await prefs.setString('local_auth_password_hash', passwordHash);
    await prefs.remove('local_auth_password');
    await prefs.setString('local_user_profile_$localUid', jsonEncode(profile.toJson()));
    await prefs.setString('local_user_profile', jsonEncode(profile.toJson()));
    await _local.setLoggedIn(true, userId: localUid);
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
          _readCache.clear();
          await _local.setLoggedIn(true, userId: res.user!.id);
          await syncPendingOperations();
          return await getProfile();
        }
      } catch (e) {
        debugPrint('Supabase signIn error: $e');
        if (!_isNetworkReachabilityError(e)) {
          rethrow;
        }
        debugPrint('Supabase unreachable during signIn, falling back to local offline auth.');
      }
    }

    // Local fallback: verify salted SHA-256 credential hash
    final prefs = await SharedPreferences.getInstance();
    final storedEmail = prefs.getString('local_auth_email');
    final storedHash = prefs.getString('local_auth_password_hash');
    final legacyPlaintext = prefs.getString('local_auth_password');
    final normalizedEmail = email.trim().toLowerCase();

    final bool matchesHash = storedHash != null && CredentialHasher.verifyPassword(password, storedHash);
    final bool matchesLegacy = storedHash == null && legacyPlaintext != null && password == legacyPlaintext;
    final bool isRegisteredLocal = storedEmail != null && normalizedEmail == storedEmail && (matchesHash || matchesLegacy);

    if (storedEmail != null && !isRegisteredLocal) {
      throw Exception('Invalid email or password. Please check your credentials.');
    }

    if (storedEmail == null || matchesLegacy) {
      // First-time local login or seamless legacy upgrade: store salted SHA-256 hash
      final salt = CredentialHasher.generateSalt();
      await prefs.setString('local_auth_email', normalizedEmail);
      await prefs.setString('local_auth_password_hash', CredentialHasher.hashPassword(password, salt));
      await prefs.remove('local_auth_password');
    }

    final localUid = _local.getCachedUserIdSync() ?? 'local-user-id';
    await _local.setLoggedIn(true, userId: localUid);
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
    final prefs = await SharedPreferences.getInstance();
    final storedEmail = prefs.getString('local_auth_email');
    final normalized = email.trim().toLowerCase();
    if (storedEmail != null && storedEmail != normalized) {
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
    _readCache.clear();
    await _local.clearUserSessionCache();
  }

  Future<bool> isLoggedIn() async {
    if (isConnected && client.auth.currentUser != null) {
      return true;
    }
    return await _local.getLoggedIn();
  }

  // ==========================================
  // USER PROFILE
  // ==========================================
  Future<UserProfile?> getProfile() {
    final uid = currentUserId;
    if (uid == null) return Future.value(null);
    return _readCache.run<UserProfile?>('$uid:profile', () async {
      final prefs = await SharedPreferences.getInstance();
      final cacheKey = 'local_user_profile_$uid';

      if (isConnected) {
        try {
          final data = await RetryPolicy.execute(
            () => client.from('profiles').select().eq('id', uid).maybeSingle(),
          );
          if (data != null) {
            final prof = UserProfile.fromJson(data);
            await prefs.setString(cacheKey, jsonEncode(prof.toJson()));
            return prof;
          }
        } catch (e) {
          debugPrint('Error fetching profile from Supabase: $e');
        }
      }

      final raw = prefs.getString(cacheKey) ?? prefs.getString('local_user_profile');
      if (raw != null) {
        try {
          return UserProfile.fromJson(jsonDecode(raw));
        } catch (_) {}
      }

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
    }).then((v) => v as UserProfile?);
  }

  Future<void> updateProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('local_user_profile_${profile.id}', jsonEncode(profile.toJson()));
    await prefs.setString('local_user_profile', jsonEncode(profile.toJson()));
    invalidateReadCaches('profile');

    if (isConnected) {
      try {
        await RetryPolicy.execute(() => client.from('profiles').upsert(profile.toJson()));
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
  Future<FitnessGoal> getGoal() {
    final uid = currentUserId ?? 'local-user-id';
    return _readCache.run<FitnessGoal>('$uid:goal', () async {
      final prefs = await SharedPreferences.getInstance();
      final cacheKey = 'local_fitness_goal_$uid';

      if (isConnected) {
        try {
          final data = await RetryPolicy.execute(
            () => client.from('fitness_goals').select().eq('user_id', uid).maybeSingle(),
          );
          if (data != null) {
            final g = FitnessGoal.fromJson(data);
            await prefs.setString(cacheKey, jsonEncode(g.toJson()));
            return g;
          }
        } catch (e) {
          debugPrint('Error fetching goal from Supabase: $e');
        }
      }

      final raw = prefs.getString(cacheKey) ?? prefs.getString('local_fitness_goal');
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
    }).then((v) => v as FitnessGoal);
  }

  Future<void> updateGoal(FitnessGoal goal) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('local_fitness_goal_${goal.userId}', jsonEncode(goal.toJson()));
    await prefs.setString('local_fitness_goal', jsonEncode(goal.toJson()));
    invalidateReadCaches('goal');

    if (isConnected) {
      try {
        await RetryPolicy.execute(() => client.from('fitness_goals').upsert(goal.toJson()));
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
  Future<List<ExerciseModel>> getExercises() {
    final uid = currentUserId ?? 'local-user-id';
    return _readCache.run<List<ExerciseModel>>('$uid:exercises', () async {
      final prefs = await SharedPreferences.getInstance();
      if (isConnected) {
        try {
          final data = await RetryPolicy.execute(
            () => client.from('exercises').select().order('name').limit(300),
          );
          final list = (data as List<dynamic>).map((e) => ExerciseModel.fromJson(e)).toList();
          if (list.isNotEmpty) {
            await prefs.setString('local_exercises', jsonEncode(list.map((e) => e.toJson()).toList()));
            return list;
          }
        } catch (e) {
          debugPrint('Error fetching exercises from Supabase: $e');
        }
      }

      final raw = prefs.getString('local_exercises');
      if (raw != null) {
        try {
          final list = (jsonDecode(raw) as List<dynamic>).map((e) => ExerciseModel.fromJson(e)).toList();
          if (list.isNotEmpty) return list;
        } catch (_) {}
      }
      return await _seedDefaultExercises(prefs);
    }).then((v) => List<ExerciseModel>.from(v as List));
  }

  Future<List<ExerciseModel>> _seedDefaultExercises(SharedPreferences prefs) async {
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
    final uid = currentUserId ?? 'local-user-id';
    final prefs = await SharedPreferences.getInstance();
    final list = await getExercises();
    list.removeWhere((e) => e.id == exercise.id);
    list.add(exercise);
    await prefs.setString('local_exercises', jsonEncode(list.map((e) => e.toJson()).toList()));
    invalidateReadCaches('exercises');

    if (isConnected) {
      try {
        await RetryPolicy.execute(() => client.from('exercises').upsert(exercise.toJson()));
        await _local.markSyncedNow();
        return;
      } catch (e) {
        debugPrint('Error saving custom exercise to Supabase, queued for sync: $e');
      }
    }

    await _local.enqueuePendingSync(PendingSyncOp(
      id: exercise.id,
      userId: uid,
      entityType: 'exercise',
      action: 'upsert',
      payload: exercise.toJson(),
      createdAt: DateTime.now(),
    ));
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
  // WORKOUT PROGRAMS (DIGITAL NOTEBOOK PLANS)
  // ==========================================
  String get _programsCacheKey => 'local_workout_programs_${currentUserId ?? 'local-user-id'}';
  String get _sessionsCacheKey => 'local_workout_sessions_${currentUserId ?? 'local-user-id'}';
  String get _prsCacheKey => 'local_exercise_prs_${currentUserId ?? 'local-user-id'}';

  Future<List<WorkoutRoutine>> _readLocalPrograms() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_programsCacheKey) ?? prefs.getString('local_routines');
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List<dynamic>)
          .map((r) => WorkoutRoutine.fromJson(r as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _writeLocalPrograms(List<WorkoutRoutine> programs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_programsCacheKey, jsonEncode(programs.map((r) => r.toJson()).toList()));
  }

  Future<void> _syncProgramToCloud(WorkoutRoutine routine, String ownerUid) async {
    final normalized = routine.copyWith(userId: ownerUid);
    // Prefer single atomic DB transaction RPC when deployed
    final rpcPayload = {
      'id': normalized.id,
      'name': normalized.name,
      'duration_weeks': normalized.durationWeeks,
      'notes': normalized.description,
      'is_active': normalized.isActive,
      'days': normalized.days.asMap().entries.map((entry) {
        final dIdx = entry.key;
        final d = entry.value.copyWith(userId: ownerUid, orderIndex: dIdx);
        return {
          'id': d.id,
          'weekday': d.weekday,
          'day_title': d.dayTitle,
          'order_index': dIdx,
          'notes': d.notes,
          'exercises': d.exercises.asMap().entries.map((eEntry) {
            final eIdx = eEntry.key;
            final e = eEntry.value.copyWith(userId: ownerUid, orderIndex: eIdx);
            return e.toExerciseDbJson(ownerUid);
          }).toList(),
        };
      }).toList(),
    };

    try {
      await RetryPolicy.execute(
        () => client.rpc('save_workout_program_atomic', params: {'p_program': rpcPayload}),
      );
      return;
    } catch (e) {
      final msg = e.toString().toLowerCase();
      if (!msg.contains('pgrst202') && !msg.contains('404') && !msg.contains('function')) {
        rethrow;
      }
    }

    // Batched fallback when RPC migration has not yet been applied
    if (normalized.isActive) {
      await RetryPolicy.execute(() => client
          .from('workout_programs')
          .update({'is_active': false})
          .eq('user_id', ownerUid)
          .neq('id', normalized.id));
    }
    await RetryPolicy.execute(() => client.from('workout_programs').upsert(normalized.toProgramDbJson()));

    final existingDays = await RetryPolicy.execute(
      () => client.from('program_training_days').select('id').eq('program_id', normalized.id),
    );
    final keepDayIds = normalized.days.map((d) => d.id).toSet();
    final staleDayIds = (existingDays as List<dynamic>)
        .map((r) => r['id'] as String?)
        .whereType<String>()
        .where((id) => !keepDayIds.contains(id))
        .toList();
    if (staleDayIds.isNotEmpty) {
      await RetryPolicy.execute(
        () => client.from('program_training_days').delete().inFilter('id', staleDayIds),
      );
    }

    if (normalized.days.isNotEmpty) {
      final dayRows = normalized.days.asMap().entries.map((entry) {
        return entry.value.copyWith(userId: ownerUid, orderIndex: entry.key).toDayDbJson(ownerUid);
      }).toList();
      await RetryPolicy.execute(() => client.from('program_training_days').upsert(dayRows));

      final allExerciseRows = <Map<String, dynamic>>[];
      for (int dIdx = 0; dIdx < normalized.days.length; dIdx++) {
        final day = normalized.days[dIdx];
        final keepExIds = day.exercises.map((e) => e.id).toSet();
        final existingEx = await RetryPolicy.execute(
          () => client.from('program_exercises').select('id').eq('training_day_id', day.id),
        );
        final staleExIds = (existingEx as List<dynamic>)
            .map((r) => r['id'] as String?)
            .whereType<String>()
            .where((id) => !keepExIds.contains(id))
            .toList();
        if (staleExIds.isNotEmpty) {
          await RetryPolicy.execute(
            () => client.from('program_exercises').delete().inFilter('id', staleExIds),
          );
        }
        for (int eIdx = 0; eIdx < day.exercises.length; eIdx++) {
          allExerciseRows.add(day.exercises[eIdx].copyWith(userId: ownerUid, orderIndex: eIdx).toExerciseDbJson(ownerUid));
        }
      }
      if (allExerciseRows.isNotEmpty) {
        await RetryPolicy.execute(() => client.from('program_exercises').upsert(allExerciseRows));
      }
    }
  }

  Future<List<WorkoutRoutine>> getRoutines() {
    final uid = currentUserId ?? 'local-user-id';
    return _readCache.run<List<WorkoutRoutine>>('$uid:programs', () async {
      if (isConnected && _client?.auth.currentUser != null) {
        try {
          final data = await RetryPolicy.execute(
            () => client
                .from('workout_programs')
                .select('*, program_training_days(*, program_exercises(*))')
                .eq('user_id', uid)
                .order('created_at', ascending: true),
          );

          final cloudList = (data as List<dynamic>)
              .map((r) => WorkoutRoutine.fromJson(r as Map<String, dynamic>))
              .toList();

          final pendingOps = await _local.getPendingSyncOps();
          final pendingDeletes = pendingOps
              .where((op) => op.entityType == 'program' && op.action == 'delete')
              .map((op) => op.id)
              .toSet();
          final merged = cloudList.where((p) => !pendingDeletes.contains(p.id)).toList();

          for (final op in pendingOps.where((op) => op.entityType == 'program' && op.action == 'upsert')) {
            final pendingProg = WorkoutRoutine.fromJson(op.payload);
            merged.removeWhere((p) => p.id == pendingProg.id);
            merged.add(pendingProg);
          }

          await _writeLocalPrograms(merged);
          return merged;
        } catch (e) {
          debugPrint('Error fetching programs from Supabase: $e');
        }
      }

      return await _readLocalPrograms();
    }).then((v) => List<WorkoutRoutine>.from(v as List));
  }

  Future<void> saveRoutine(WorkoutRoutine routine) async {
    final uid = currentUserId ?? 'local-user-id';
    final normalized = routine.copyWith(userId: uid);

    final current = await _readLocalPrograms();
    final idx = current.indexWhere((r) => r.id == normalized.id);
    if (idx >= 0) {
      current[idx] = normalized;
    } else {
      current.add(normalized);
    }
    if (normalized.isActive) {
      for (int i = 0; i < current.length; i++) {
        if (current[i].id != normalized.id && current[i].isActive) {
          current[i] = current[i].copyWith(isActive: false);
        }
      }
    }
    await _writeLocalPrograms(current);
    invalidateReadCaches('programs');

    if (isConnected && _client?.auth.currentUser != null) {
      try {
        await _syncProgramToCloud(normalized, uid);
        await _local.markSyncedNow();
        debugPrint('[SUPABASE][Programs] save status=200 program=${normalized.id}');
        return;
      } catch (e) {
        debugPrint('Error saving program to Supabase, queued for sync: $e');
      }
    }

    await _local.enqueuePendingSync(PendingSyncOp(
      id: normalized.id,
      userId: uid,
      entityType: 'program',
      action: 'upsert',
      payload: normalized.toJson(),
      createdAt: DateTime.now(),
    ));
  }

  Future<void> deleteRoutine(String routineId) async {
    final uid = currentUserId ?? 'local-user-id';
    final current = await _readLocalPrograms();
    current.removeWhere((r) => r.id == routineId);
    await _writeLocalPrograms(current);
    invalidateReadCaches('programs');

    if (isConnected && _client?.auth.currentUser != null) {
      try {
        await client.from('workout_programs').delete().eq('id', routineId).eq('user_id', uid);
        await _local.markSyncedNow();
        debugPrint('[SUPABASE][Programs] delete status=200 program=$routineId');
        return;
      } catch (e) {
        debugPrint('Error deleting program from Supabase, queued for sync: $e');
      }
    }

    await _local.enqueuePendingSync(PendingSyncOp(
      id: routineId,
      userId: uid,
      entityType: 'program',
      action: 'delete',
      payload: {'id': routineId, 'user_id': uid},
      createdAt: DateTime.now(),
    ));
  }

  Future<void> setActiveRoutine(String routineId) async {
    final uid = currentUserId ?? 'local-user-id';
    final programs = await _readLocalPrograms();
    WorkoutRoutine? target;
    final updated = programs.map((r) {
      final next = r.copyWith(isActive: r.id == routineId);
      if (next.id == routineId) target = next;
      return next;
    }).toList();
    await _writeLocalPrograms(updated);
    invalidateReadCaches('programs');

    if (isConnected && _client?.auth.currentUser != null) {
      try {
        await RetryPolicy.execute(
          () => client.from('workout_programs').update({'is_active': false}).eq('user_id', uid),
        );
        await RetryPolicy.execute(
          () => client.from('workout_programs').update({'is_active': true}).eq('id', routineId).eq('user_id', uid),
        );
        await _local.markSyncedNow();
        return;
      } catch (e) {
        debugPrint('Error setting active program in Supabase: $e');
      }
    }

    if (target != null) {
      await _local.enqueuePendingSync(PendingSyncOp(
        id: target!.id,
        userId: uid,
        entityType: 'program',
        action: 'upsert',
        payload: target!.toJson(),
        createdAt: DateTime.now(),
      ));
    }
  }

  Future<WorkoutRoutine> duplicateRoutine(String routineId) async {
    final routines = await getRoutines();
    final source = routines.firstWhere((r) => r.id == routineId);
    final newRoutineId = _uuid.v4();
    final uid = currentUserId ?? 'local-user-id';

    final duplicatedDays = source.days.map((d) {
      final newDayId = _uuid.v4();
      final duplicatedExercises = d.exercises.map((e) {
        return RoutineDayExercise(
          id: _uuid.v4(),
          routineDayId: newDayId,
          userId: uid,
          exerciseName: e.exerciseName,
          targetMuscle: e.targetMuscle,
          equipmentType: e.equipmentType,
          orderIndex: e.orderIndex,
          targetSets: e.targetSets,
          targetReps: e.targetReps,
          targetWeight: e.targetWeight,
          restSeconds: e.restSeconds,
          notes: e.notes,
        );
      }).toList();

      return RoutineDay(
        id: newDayId,
        routineId: newRoutineId,
        userId: uid,
        weekday: d.weekday,
        dayName: d.dayTitle,
        dayTitle: d.dayTitle,
        orderIndex: d.orderIndex,
        notes: d.notes,
        exercises: duplicatedExercises,
      );
    }).toList();

    final newRoutine = WorkoutRoutine(
      id: newRoutineId,
      userId: uid,
      name: '${source.name} (Copy)',
      durationWeeks: source.durationWeeks,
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
    final key = exerciseName.trim().toLowerCase();
    for (final session in sessions) {
      for (final ex in session.exercises) {
        if (ex.exerciseName.trim().toLowerCase() == key) {
          final completedSets = ex.sets.where((s) => s.isCompleted && s.reps > 0).toList();
          if (completedSets.isNotEmpty) {
            final maxWeight = completedSets.fold(0.0, (max, s) => s.effectiveWeight > max ? s.effectiveWeight : max);
            final summary = completedSets
                .map((s) => '${s.effectiveWeight.toStringAsFixed(s.effectiveWeight.truncateToDouble() == s.effectiveWeight ? 0 : 1)}kg × ${s.reps}')
                .join(' • ');
            return PreviousExerciseRecord(
              exerciseName: ex.exerciseName,
              sessionDate: session.startedAt,
              sessionName: session.name,
              sets: completedSets,
              suggestedStartingWeight: maxWeight > 0 ? maxWeight : 0.0,
              summaryText: summary,
            );
          }
        }
      }
    }
    return null;
  }

  // ==========================================
  // WORKOUT SESSIONS (TRAINING LOGS & HISTORY)
  // ==========================================
  Future<List<WorkoutSession>> _readLocalSessions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionsCacheKey) ?? prefs.getString('local_workout_sessions');
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = (jsonDecode(raw) as List<dynamic>)
          .map((s) => WorkoutSession.fromJson(s as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
      return list;
    } catch (_) {
      return [];
    }
  }

  Future<void> _writeLocalSessions(List<WorkoutSession> sessions) async {
    // Deduplicate strictly by session id and keep sorted newest-first
    final Map<String, WorkoutSession> byId = {};
    for (final s in sessions) {
      byId[s.id] = s;
    }
    final deduped = byId.values.toList()..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionsCacheKey, jsonEncode(deduped.map((s) => s.toJson()).toList()));
  }

  Future<void> _syncSessionToCloud(WorkoutSession session, String ownerUid) async {
    final rpcPayload = {
      'id': session.id,
      'program_id': session.routineId,
      'training_day_id': session.routineDayId,
      'program_name': session.programName,
      'day_label': session.dayLabel,
      'name': session.name,
      'started_at': session.startedAt.toIso8601String(),
      'completed_at': session.completedAt?.toIso8601String(),
      'duration_seconds': session.durationSeconds,
      'status': session.status,
      'notes': session.notes,
      'total_volume': session.totalVolume,
      'total_sets': session.totalCompletedSets,
      'total_reps': session.totalCompletedReps,
      'exercises': session.exercises.asMap().entries.map((entry) {
        final ex = entry.value.copyWith(userId: ownerUid, orderIndex: entry.key);
        return {
          ...ex.toExerciseLogDbJson(ownerUid),
          'sets': ex.sets.map((s) => s.toSetLogDbJson(ownerUid)).toList(),
        };
      }).toList(),
    };

    try {
      await RetryPolicy.execute(
        () => client.rpc('save_workout_session_atomic', params: {'p_session': rpcPayload}),
      );
      return;
    } catch (e) {
      final msg = e.toString().toLowerCase();
      if (!msg.contains('pgrst202') && !msg.contains('404') && !msg.contains('function')) {
        rethrow;
      }
    }

    // Batched array fallback when RPC migration has not yet been applied (3 round-trips total vs N*M)
    final sessionPayload = WorkoutSession(
      id: session.id,
      userId: ownerUid,
      routineId: session.routineId,
      routineDayId: session.routineDayId,
      programName: session.programName,
      dayLabel: session.dayLabel,
      name: session.name,
      startedAt: session.startedAt,
      completedAt: session.completedAt,
      durationSeconds: session.durationSeconds,
      status: session.status,
      notes: session.notes,
      exercises: session.exercises,
    ).toSessionDbJson();

    await RetryPolicy.execute(() => client.from('workout_sessions').upsert(sessionPayload));

    final exerciseRows = <Map<String, dynamic>>[];
    final setRows = <Map<String, dynamic>>[];
    for (int eIdx = 0; eIdx < session.exercises.length; eIdx++) {
      final ex = session.exercises[eIdx].copyWith(userId: ownerUid, orderIndex: eIdx);
      exerciseRows.add(ex.toExerciseLogDbJson(ownerUid));
      for (final s in ex.sets) {
        setRows.add(s.toSetLogDbJson(ownerUid));
      }
    }

    if (exerciseRows.isNotEmpty) {
      await RetryPolicy.execute(() => client.from('workout_exercise_logs').upsert(exerciseRows));
    }
    if (setRows.isNotEmpty) {
      await RetryPolicy.execute(() => client.from('workout_set_logs').upsert(setRows));
    }
  }

  Future<List<WorkoutSession>> getWorkoutSessions({int limit = 150}) {
    final uid = currentUserId ?? 'local-user-id';
    return _readCache.run<List<WorkoutSession>>('$uid:sessions:$limit', () async {
      if (isConnected && _client?.auth.currentUser != null) {
        try {
          final data = await RetryPolicy.execute(
            () => client
                .from('workout_sessions')
                .select('*, workout_exercise_logs(*, workout_set_logs(*))')
                .eq('user_id', uid)
                .order('started_at', ascending: false)
                .limit(limit),
          );

          final cloudList = (data as List<dynamic>)
              .map((s) => WorkoutSession.fromJson(s as Map<String, dynamic>))
              .toList();

          final pendingOps = await _local.getPendingSyncOps();
          final pendingDeletes = pendingOps
              .where((op) => op.entityType == 'session' && op.action == 'delete')
              .map((op) => op.id)
              .toSet();
          final merged = cloudList.where((s) => !pendingDeletes.contains(s.id)).toList();

          for (final op in pendingOps.where((op) => op.entityType == 'session' && op.action == 'upsert')) {
            final pendingSession = WorkoutSession.fromJson(op.payload);
            merged.removeWhere((s) => s.id == pendingSession.id);
            merged.add(pendingSession);
          }

          merged.sort((a, b) => b.startedAt.compareTo(a.startedAt));
          await _writeLocalSessions(merged);
          return merged;
        } catch (e) {
          debugPrint('Error fetching sessions from Supabase: $e');
        }
      }

      return await _readLocalSessions();
    }).then((v) => List<WorkoutSession>.from(v as List));
  }

  Future<void> saveWorkoutSession(WorkoutSession session) async {
    final uid = currentUserId ?? 'local-user-id';
    final normalized = WorkoutSession(
      id: session.id,
      userId: uid,
      routineId: session.routineId,
      routineDayId: session.routineDayId,
      programName: session.programName,
      dayLabel: session.dayLabel,
      name: session.name,
      startedAt: session.startedAt,
      completedAt: session.completedAt,
      durationSeconds: session.durationSeconds,
      status: session.status,
      notes: session.notes,
      exercises: session.exercises,
    );

    final current = await _readLocalSessions();
    current.removeWhere((s) => s.id == normalized.id);
    current.insert(0, normalized);
    await _writeLocalSessions(current);
    _readCache.invalidatePrefix('$uid:sessions');
    invalidateReadCaches('prs');

    if (isConnected && _client?.auth.currentUser != null) {
      try {
        await _syncSessionToCloud(normalized, uid);
        await _local.markSyncedNow();
        debugPrint('[SUPABASE][Training] save session status=200 session=${normalized.id}');
        await rebuildAndSavePersonalRecordsFromHistory();
        return;
      } catch (e) {
        debugPrint('Error saving session to Supabase, queued for sync: $e');
      }
    }

    await _local.enqueuePendingSync(PendingSyncOp(
      id: normalized.id,
      userId: uid,
      entityType: 'session',
      action: 'upsert',
      payload: normalized.toJson(),
      createdAt: DateTime.now(),
    ));
    await rebuildAndSavePersonalRecordsFromHistory();
  }

  Future<void> deleteWorkoutSession(String sessionId) async {
    final uid = currentUserId ?? 'local-user-id';
    final current = await _readLocalSessions();
    current.removeWhere((s) => s.id == sessionId);
    await _writeLocalSessions(current);
    _readCache.invalidatePrefix('$uid:sessions');
    invalidateReadCaches('prs');

    if (isConnected && _client?.auth.currentUser != null) {
      try {
        await RetryPolicy.execute(
          () => client.from('workout_sessions').delete().eq('id', sessionId).eq('user_id', uid),
        );
        await _local.markSyncedNow();
        await rebuildAndSavePersonalRecordsFromHistory();
        return;
      } catch (e) {
        debugPrint('Error deleting workout session from Supabase, queued for sync: $e');
      }
    }

    await _local.enqueuePendingSync(PendingSyncOp(
      id: sessionId,
      userId: uid,
      entityType: 'session',
      action: 'delete',
      payload: {'id': sessionId, 'user_id': uid},
      createdAt: DateTime.now(),
    ));
    await rebuildAndSavePersonalRecordsFromHistory();
  }

  // ==========================================
  // EXERCISE PERSONAL RECORDS (ACTUAL HISTORY)
  // ==========================================
  Future<List<ExercisePersonalRecord>> getPersonalRecords() {
    final uid = currentUserId ?? 'local-user-id';
    return _readCache.run<List<ExercisePersonalRecord>>('$uid:prs', () async {
      if (isConnected && _client?.auth.currentUser != null) {
        try {
          final data = await RetryPolicy.execute(
            () => client
                .from('exercise_personal_records')
                .select()
                .eq('user_id', uid)
                .order('max_weight_kg', ascending: false),
          );
          final list = (data as List<dynamic>)
              .map((r) => ExercisePersonalRecord.fromJson(r as Map<String, dynamic>))
              .toList();
          if (list.isNotEmpty) {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString(_prsCacheKey, jsonEncode(list.map((e) => e.toJson()).toList()));
            return list;
          }
        } catch (e) {
          debugPrint('Error fetching PRs from Supabase: $e');
        }
      }

      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prsCacheKey);
      if (raw != null && raw.isNotEmpty) {
        try {
          return (jsonDecode(raw) as List<dynamic>)
              .map((e) => ExercisePersonalRecord.fromJson(e as Map<String, dynamic>))
              .toList();
        } catch (_) {}
      }

      return await rebuildAndSavePersonalRecordsFromHistory();
    }).then((v) => List<ExercisePersonalRecord>.from(v as List));
  }

  Future<List<ExercisePersonalRecord>> rebuildAndSavePersonalRecordsFromHistory() async {
    final uid = currentUserId ?? 'local-user-id';
    final sessions = await _readLocalSessions();
    // Chronological order (oldest -> newest) so previous PR vs current PR is exact
    final chronological = List<WorkoutSession>.from(sessions)
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));

    final Map<String, ExercisePersonalRecord> prMap = {};

    for (final session in chronological) {
      for (final ex in session.exercises) {
        final completedSets = ex.sets.where((s) => s.isCompleted && s.reps > 0).toList();
        if (completedSets.isEmpty) continue;

        final key = ex.exerciseName.trim().toLowerCase();
        final sessionMaxW = ex.maxWeight;
        final session1rm = ex.bestEstimated1rm;
        final sessionBestReps = ex.bestSetReps;
        final sessionBestRepWeight = ex.bestSetWeightForMaxReps;

        final prev = prMap[key];
        if (prev == null) {
          prMap[key] = ExercisePersonalRecord(
            id: _uuid.v4(),
            userId: uid,
            exerciseKey: key,
            exerciseName: ex.exerciseName.trim(),
            equipmentType: ex.equipmentType,
            maxWeightKg: sessionMaxW,
            bestEstimated1rmKg: session1rm,
            bestSetReps: sessionBestReps,
            bestSetWeightKg: sessionBestRepWeight,
            previousMaxWeightKg: 0.0,
            previousEstimated1rmKg: 0.0,
            previousBestReps: 0,
            achievedAt: session.startedAt,
            updatedAt: DateTime.now(),
          );
        } else {
          double nextMaxW = prev.maxWeightKg;
          double prevMaxW = prev.previousMaxWeightKg;
          if (sessionMaxW > prev.maxWeightKg) {
            prevMaxW = prev.maxWeightKg;
            nextMaxW = sessionMaxW;
          }

          double next1rm = prev.bestEstimated1rmKg;
          double prev1rm = prev.previousEstimated1rmKg;
          if (session1rm > prev.bestEstimated1rmKg) {
            prev1rm = prev.bestEstimated1rmKg;
            next1rm = session1rm;
          }

          int nextReps = prev.bestSetReps;
          double nextRepW = prev.bestSetWeightKg;
          int prevReps = prev.previousBestReps;
          if (sessionBestReps > prev.bestSetReps) {
            prevReps = prev.bestSetReps;
            nextReps = sessionBestReps;
            nextRepW = sessionBestRepWeight;
          }

          final improvedAny = nextMaxW > prev.maxWeightKg ||
              next1rm > prev.bestEstimated1rmKg ||
              nextReps > prev.bestSetReps;

          prMap[key] = ExercisePersonalRecord(
            id: prev.id,
            userId: uid,
            exerciseKey: key,
            exerciseName: ex.exerciseName.trim(),
            equipmentType: ex.equipmentType,
            maxWeightKg: nextMaxW,
            bestEstimated1rmKg: next1rm,
            bestSetReps: nextReps,
            bestSetWeightKg: nextRepW,
            previousMaxWeightKg: prevMaxW,
            previousEstimated1rmKg: prev1rm,
            previousBestReps: prevReps,
            achievedAt: improvedAny ? session.startedAt : prev.achievedAt,
            updatedAt: DateTime.now(),
          );
        }
      }
    }

    final records = prMap.values.toList()
      ..sort((a, b) => b.maxWeightKg.compareTo(a.maxWeightKg));

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prsCacheKey, jsonEncode(records.map((e) => e.toJson()).toList()));

    if (isConnected && _client?.auth.currentUser != null && records.isNotEmpty) {
      try {
        final payloads = records.map((r) => r.toJson()).toList();
        await RetryPolicy.execute(
          () => client.from('exercise_personal_records').upsert(payloads, onConflict: 'user_id,exercise_key'),
        );
      } catch (e) {
        debugPrint('Error syncing PRs to Supabase: $e');
      }
    }

    return records;
  }

  // ==========================================
  // BODY WEIGHT LOGS
  // ==========================================
  String get _weightLogsCacheKey => 'local_body_weight_logs_${currentUserId ?? 'local-user-id'}';
  String get _photosCacheKey => 'local_body_photos_${currentUserId ?? 'local-user-id'}';
  String get _remindersCacheKey => 'local_gym_reminders_${currentUserId ?? 'local-user-id'}';
  String get _chatCacheKey => 'local_ai_chat_${currentUserId ?? 'local-user-id'}';
  String _nutritionCacheKey(String dateStr) => 'local_nutrition_${currentUserId ?? 'local-user-id'}_$dateStr';

  Future<List<BodyWeightLog>> getBodyWeightLogs() {
    final uid = currentUserId ?? 'local-user-id';
    return _readCache.run<List<BodyWeightLog>>('$uid:weight_logs', () async {
      if (isConnected) {
        try {
          final data = await RetryPolicy.execute(
            () => client
                .from('body_weight_logs')
                .select()
                .eq('user_id', uid)
                .order('log_date', ascending: true)
                .limit(365),
          );
          final list = (data as List<dynamic>).map((w) => BodyWeightLog.fromJson(w)).toList();
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_weightLogsCacheKey, jsonEncode(list.map((l) => l.toJson()).toList()));
          return list;
        } catch (e) {
          debugPrint('Error fetching body weight logs from Supabase: $e');
        }
      }

      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_weightLogsCacheKey) ?? prefs.getString('local_body_weight_logs');
      if (raw != null) {
        try {
          return (jsonDecode(raw) as List<dynamic>).map((w) => BodyWeightLog.fromJson(w)).toList();
        } catch (_) {}
      }
      return <BodyWeightLog>[];
    }).then((v) => List<BodyWeightLog>.from(v as List));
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

    final prefs = await SharedPreferences.getInstance();
    final logs = await getBodyWeightLogs();
    logs.add(entry);
    logs.sort((a, b) => a.logDate.compareTo(b.logDate));
    await prefs.setString(_weightLogsCacheKey, jsonEncode(logs.map((l) => l.toJson()).toList()));
    invalidateReadCaches('weight_logs');

    bool synced = false;
    if (isConnected) {
      try {
        await RetryPolicy.execute(() => client.from('body_weight_logs').upsert(entry.toJson()));
        await _local.markSyncedNow();
        synced = true;
      } catch (e) {
        debugPrint('Error logging weight to Supabase, queued for sync: $e');
      }
    }
    if (!synced) {
      await _local.enqueuePendingSync(PendingSyncOp(
        id: entry.id,
        userId: uid,
        entityType: 'weight',
        action: 'upsert',
        payload: entry.toJson(),
        createdAt: DateTime.now(),
      ));
    }

    // Also update current_weight in profile
    final profile = await getProfile();
    if (profile != null) {
      await updateProfile(profile.copyWith(currentWeight: weight));
    }
  }

  Future<void> deleteBodyWeightLog(String logId) async {
    final uid = currentUserId ?? 'local-user-id';
    final prefs = await SharedPreferences.getInstance();
    final logs = await getBodyWeightLogs();
    logs.removeWhere((l) => l.id == logId);
    await prefs.setString(_weightLogsCacheKey, jsonEncode(logs.map((l) => l.toJson()).toList()));
    invalidateReadCaches('weight_logs');

    bool synced = false;
    if (isConnected) {
      try {
        await RetryPolicy.execute(
          () => client.from('body_weight_logs').delete().eq('id', logId).eq('user_id', uid),
        );
        await _local.markSyncedNow();
        synced = true;
      } catch (e) {
        debugPrint('Error deleting weight log from Supabase: $e');
      }
    }
    if (!synced) {
      await _local.enqueuePendingSync(PendingSyncOp(
        id: logId,
        userId: uid,
        entityType: 'weight',
        action: 'delete',
        payload: {'id': logId, 'user_id': uid},
        createdAt: DateTime.now(),
      ));
    }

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
  Future<List<BodyProgressPhoto>> getBodyPhotos() {
    final uid = currentUserId ?? 'local-user-id';
    return _readCache.run<List<BodyProgressPhoto>>('$uid:body_photos', () async {
      if (isConnected) {
        try {
          final data = await RetryPolicy.execute(
            () => client
                .from('body_progress_photos')
                .select()
                .eq('user_id', uid)
                .order('log_date', ascending: false)
                .limit(100),
          );
          final list = (data as List<dynamic>).map((p) => BodyProgressPhoto.fromJson(p)).toList();
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_photosCacheKey, jsonEncode(list.map((p) => p.toJson()).toList()));
          return list;
        } catch (e) {
          debugPrint('Error fetching photos from Supabase: $e');
        }
      }

      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_photosCacheKey) ?? prefs.getString('local_body_photos');
      if (raw != null) {
        try {
          return (jsonDecode(raw) as List<dynamic>).map((p) => BodyProgressPhoto.fromJson(p)).toList();
        } catch (_) {}
      }
      return <BodyProgressPhoto>[];
    }).then((v) => List<BodyProgressPhoto>.from(v as List));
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
          await RetryPolicy.execute(
            () => client.storage.from('body-photos').uploadBinary(storageName, bytes),
          );
          photoUrl = client.storage.from('body-photos').getPublicUrl(storageName);
        } else if (file != null && !kIsWeb) {
          await RetryPolicy.execute(
            () => client.storage.from('body-photos').upload(storageName, file),
          );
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

    final prefs = await SharedPreferences.getInstance();
    final current = await getBodyPhotos();
    current.insert(0, photo);
    await prefs.setString(_photosCacheKey, jsonEncode(current.map((p) => p.toJson()).toList()));
    invalidateReadCaches('body_photos');

    if (isConnected) {
      try {
        await RetryPolicy.execute(() => client.from('body_progress_photos').upsert(photo.toJson()));
      } catch (e) {
        debugPrint('Error saving photo record to Supabase: $e');
      }
    }

    return photo;
  }

  Future<void> updatePhotoAnalysis(String photoId, String analysis) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await getBodyPhotos();
    final index = current.indexWhere((p) => p.id == photoId);
    if (index >= 0) {
      current[index] = current[index].copyWith(aiAnalysis: analysis);
      await prefs.setString(_photosCacheKey, jsonEncode(current.map((p) => p.toJson()).toList()));
      invalidateReadCaches('body_photos');
    }

    if (isConnected) {
      try {
        await RetryPolicy.execute(
          () => client.from('body_progress_photos').update({'ai_analysis': analysis}).eq('id', photoId),
        );
      } catch (e) {
        debugPrint('Error updating photo analysis in Supabase: $e');
      }
    }
  }

  // ==========================================
  // NUTRITION & FOOD ENTRIES
  // ==========================================
  Future<NutritionLog> getNutritionLog(DateTime date) {
    final uid = currentUserId ?? 'local-user-id';
    final dateStr = date.toIso8601String().split('T').first;

    return _readCache.run<NutritionLog>('$uid:nutrition:$dateStr', () async {
      if (isConnected) {
        try {
          final data = await RetryPolicy.execute(
            () => client
                .from('nutrition_logs')
                .select('*, food_entries(*)')
                .eq('user_id', uid)
                .eq('log_date', dateStr)
                .maybeSingle(),
          );
          if (data != null) {
            final parsed = NutritionLog.fromJson(data);
            final prefs = await SharedPreferences.getInstance();
            final cacheMap = parsed.toJson();
            cacheMap['food_entries'] = parsed.entries.map((e) => e.toJson()).toList();
            await prefs.setString(_nutritionCacheKey(dateStr), jsonEncode(cacheMap));
            return parsed;
          }
        } catch (e) {
          debugPrint('Error fetching nutrition log from Supabase: $e');
        }
      }

      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_nutritionCacheKey(dateStr)) ?? prefs.getString('local_nutrition_$dateStr');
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
    });
  }

  Future<void> addFoodEntry(FoodEntry entry) async {
    final uid = currentUserId ?? 'local-user-id';
    final dateStr = entry.loggedAt.toIso8601String().split('T').first;
    final log = await getNutritionLog(entry.loggedAt);

    final updatedEntries = List<FoodEntry>.from(log.entries)..add(entry);
    final updatedLog = _rebuildNutritionLog(log, updatedEntries);

    final prefs = await SharedPreferences.getInstance();
    final logMap = updatedLog.toJson();
    logMap['food_entries'] = updatedEntries.map((e) => e.toJson()).toList();
    await prefs.setString(_nutritionCacheKey(dateStr), jsonEncode(logMap));
    invalidateReadCaches('nutrition:$dateStr');

    bool synced = false;
    if (isConnected) {
      try {
        await RetryPolicy.execute(() => client.from('nutrition_logs').upsert(updatedLog.toJson()));
        await RetryPolicy.execute(() => client.from('food_entries').upsert(entry.toJson()));
        await _local.markSyncedNow();
        synced = true;
      } catch (e) {
        debugPrint('Error saving food entry to Supabase: $e');
      }
    }
    if (!synced) {
      await _local.enqueuePendingSync(PendingSyncOp(
        id: updatedLog.id,
        userId: uid,
        entityType: 'nutrition',
        action: 'upsert',
        payload: updatedLog.toJson(),
        createdAt: DateTime.now(),
      ));
      await _local.enqueuePendingSync(PendingSyncOp(
        id: entry.id,
        userId: uid,
        entityType: 'food',
        action: 'upsert',
        payload: entry.toJson(),
        createdAt: DateTime.now(),
      ));
    }
  }

  Future<void> deleteFoodEntry(String entryId, DateTime date) async {
    final uid = currentUserId ?? 'local-user-id';
    final dateStr = date.toIso8601String().split('T').first;
    final log = await getNutritionLog(date);

    final updatedEntries = log.entries.where((e) => e.id != entryId).toList();
    final updatedLog = _rebuildNutritionLog(log, updatedEntries);

    final prefs = await SharedPreferences.getInstance();
    final logMap = updatedLog.toJson();
    logMap['food_entries'] = updatedEntries.map((e) => e.toJson()).toList();
    await prefs.setString(_nutritionCacheKey(dateStr), jsonEncode(logMap));
    invalidateReadCaches('nutrition:$dateStr');

    bool synced = false;
    if (isConnected) {
      try {
        await RetryPolicy.execute(() => client.from('food_entries').delete().eq('id', entryId));
        await RetryPolicy.execute(() => client.from('nutrition_logs').upsert(updatedLog.toJson()));
        await _local.markSyncedNow();
        synced = true;
      } catch (e) {
        debugPrint('Error deleting food entry in Supabase: $e');
      }
    }
    if (!synced) {
      await _local.enqueuePendingSync(PendingSyncOp(
        id: entryId,
        userId: uid,
        entityType: 'food',
        action: 'delete',
        payload: {'id': entryId, 'user_id': uid},
        createdAt: DateTime.now(),
      ));
      await _local.enqueuePendingSync(PendingSyncOp(
        id: updatedLog.id,
        userId: uid,
        entityType: 'nutrition',
        action: 'upsert',
        payload: updatedLog.toJson(),
        createdAt: DateTime.now(),
      ));
    }
  }

  NutritionLog _rebuildNutritionLog(NutritionLog log, List<FoodEntry> entries) {
    double totalCal = 0, totalP = 0, totalC = 0, totalF = 0;
    for (final e in entries) {
      totalCal += e.calories;
      totalP += e.protein;
      totalC += e.carbs;
      totalF += e.fat;
    }
    return NutritionLog(
      id: log.id,
      userId: log.userId,
      logDate: log.logDate,
      totalCalories: totalCal,
      totalProtein: totalP,
      totalCarbs: totalC,
      totalFat: totalF,
      targetCalories: log.targetCalories,
      targetProtein: log.targetProtein,
      entries: entries,
    );
  }

  // ==========================================
  // GYM REMINDERS
  // ==========================================
  Future<List<GymReminder>> getReminders() {
    final uid = currentUserId ?? 'local-user-id';
    return _readCache.run<List<GymReminder>>('$uid:reminders', () async {
      if (isConnected) {
        try {
          final data = await RetryPolicy.execute(
            () => client.from('gym_reminders').select().eq('user_id', uid).limit(50),
          );
          final list = (data as List<dynamic>).map((r) => GymReminder.fromJson(r)).toList();
          if (list.isNotEmpty) {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString(_remindersCacheKey, jsonEncode(list.map((r) => r.toJson()).toList()));
            return list;
          }
        } catch (e) {
          debugPrint('Error fetching reminders from Supabase: $e');
        }
      }

      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_remindersCacheKey) ?? prefs.getString('local_gym_reminders');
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
          await RetryPolicy.execute(() => client.from('gym_reminders').upsert(defaultReminder.toJson()));
        } catch (_) {}
      }
      await prefs.setString(_remindersCacheKey, jsonEncode([defaultReminder.toJson()]));
      return [defaultReminder];
    }).then((v) => List<GymReminder>.from(v as List));
  }

  Future<void> saveReminder(GymReminder reminder) async {
    final uid = currentUserId ?? 'local-user-id';
    final prefs = await SharedPreferences.getInstance();
    final current = await getReminders();
    final idx = current.indexWhere((r) => r.id == reminder.id);
    if (idx >= 0) {
      current[idx] = reminder;
    } else {
      current.add(reminder);
    }
    await prefs.setString(_remindersCacheKey, jsonEncode(current.map((r) => r.toJson()).toList()));
    invalidateReadCaches('reminders');

    bool synced = false;
    if (isConnected) {
      try {
        await RetryPolicy.execute(() => client.from('gym_reminders').upsert(reminder.toJson()));
        await _local.markSyncedNow();
        synced = true;
      } catch (e) {
        debugPrint('Error saving reminder in Supabase, queued for sync: $e');
      }
    }
    if (!synced) {
      await _local.enqueuePendingSync(PendingSyncOp(
        id: reminder.id,
        userId: reminder.userId.isEmpty ? uid : reminder.userId,
        entityType: 'reminder',
        action: 'upsert',
        payload: reminder.toJson(),
        createdAt: DateTime.now(),
      ));
    }
  }

  Future<void> deleteReminder(String reminderId) async {
    final uid = currentUserId ?? 'local-user-id';
    final prefs = await SharedPreferences.getInstance();
    final current = await getReminders();
    current.removeWhere((r) => r.id == reminderId);
    await prefs.setString(_remindersCacheKey, jsonEncode(current.map((r) => r.toJson()).toList()));
    invalidateReadCaches('reminders');

    bool synced = false;
    if (isConnected) {
      try {
        await RetryPolicy.execute(
          () => client.from('gym_reminders').delete().eq('id', reminderId).eq('user_id', uid),
        );
        await _local.markSyncedNow();
        synced = true;
      } catch (e) {
        debugPrint('Error deleting reminder in Supabase: $e');
      }
    }
    if (!synced) {
      await _local.enqueuePendingSync(PendingSyncOp(
        id: reminderId,
        userId: uid,
        entityType: 'reminder',
        action: 'delete',
        payload: {'id': reminderId, 'user_id': uid},
        createdAt: DateTime.now(),
      ));
    }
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
        final existing = await RetryPolicy.execute(
          () => client
              .from('ai_chat_sessions')
              .select('id')
              .eq('user_id', uid)
              .order('created_at', ascending: true)
              .limit(1)
              .maybeSingle(),
        );

        if (existing != null && existing['id'] != null) {
          sessionId = existing['id'] as String;
          await prefs.setString(cacheKey, sessionId);
          return sessionId;
        }

        final newId = (sessionId != null && _isValidUuid(sessionId)) ? sessionId : _uuid.v4();
        await RetryPolicy.execute(
          () => client.from('ai_chat_sessions').upsert({
            'id': newId,
            'user_id': uid,
            'title': 'Fitness Consultation',
          }),
        );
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

  Future<List<AiChatMessage>> getChatMessages() {
    final uid = currentUserId ?? 'local-user-id';
    return _readCache.run<List<AiChatMessage>>('$uid:chat_messages', () async {
      if (isConnected && _client?.auth.currentUser != null) {
        try {
          final sessionId = await _getOrCreateChatSessionId();
          final data = await RetryPolicy.execute(
            () => client
                .from('ai_chat_messages')
                .select()
                .eq('session_id', sessionId)
                .order('created_at', ascending: true)
                .limit(150),
          );
          final list = (data as List<dynamic>).map((m) => AiChatMessage.fromJson(m)).toList();
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_chatCacheKey, jsonEncode(list.map((m) => m.toJson()).toList()));
          return list;
        } catch (e) {
          debugPrint('Error fetching chat messages from Supabase: $e');
        }
      }

      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_chatCacheKey) ?? prefs.getString('local_ai_chat');
      if (raw != null) {
        try {
          return (jsonDecode(raw) as List<dynamic>).map((m) => AiChatMessage.fromJson(m)).toList();
        } catch (_) {}
      }
      return <AiChatMessage>[];
    }).then((v) => List<AiChatMessage>.from(v as List));
  }

  Future<void> saveChatMessage(AiChatMessage message) async {
    final uid = currentUserId ?? 'local-user-id';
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

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_chatCacheKey) ?? prefs.getString('local_ai_chat');
    List<AiChatMessage> list = [];
    if (raw != null) {
      try {
        list = (jsonDecode(raw) as List<dynamic>).map((m) => AiChatMessage.fromJson(m)).toList();
      } catch (_) {}
    }
    list.add(normalized);
    if (list.length > 200) {
      list = list.sublist(list.length - 200);
    }
    await prefs.setString(_chatCacheKey, jsonEncode(list.map((m) => m.toJson()).toList()));
    invalidateReadCaches('chat_messages');

    if (isConnected && _client?.auth.currentUser != null) {
      try {
        await RetryPolicy.execute(() => client.from('ai_chat_messages').upsert(normalized.toJson()));
        return;
      } catch (e) {
        debugPrint('Error saving chat message to Supabase, queued for sync: $e');
      }
    }
    await _local.enqueuePendingSync(PendingSyncOp(
      id: normalized.id,
      userId: uid,
      entityType: 'chat_message',
      action: 'upsert',
      payload: normalized.toJson(),
      createdAt: DateTime.now(),
    ));
  }

  Future<void> clearChatMessages() async {
    if (isConnected && _client?.auth.currentUser != null) {
      try {
        final sessionId = await _getOrCreateChatSessionId();
        await RetryPolicy.execute(
          () => client.from('ai_chat_messages').delete().eq('session_id', sessionId),
        );
      } catch (e) {
        debugPrint('Error clearing chat messages in Supabase: $e');
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_chatCacheKey);
    await prefs.remove('local_ai_chat');
    invalidateReadCaches('chat_messages');
  }

  // ==========================================
  // CLOUD <-> LOCAL SYNCHRONIZATION ENGINE
  // ==========================================
  Future<int> syncPendingOperations() {
    return _syncLock.synchronized(() async {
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
                await RetryPolicy.execute(() => client.from('profiles').upsert(payload));
                break;
              case 'goal':
                await RetryPolicy.execute(() => client.from('fitness_goals').upsert(payload));
                break;
              case 'exercise':
                await RetryPolicy.execute(() => client.from('exercises').upsert(payload));
                break;
              case 'weight':
                if (op.action == 'delete') {
                  await RetryPolicy.execute(
                    () => client.from('body_weight_logs').delete().eq('id', op.id).eq('user_id', activeUid),
                  );
                } else {
                  await RetryPolicy.execute(() => client.from('body_weight_logs').upsert(payload));
                }
                break;
              case 'reminder':
                if (op.action == 'delete') {
                  await RetryPolicy.execute(
                    () => client.from('gym_reminders').delete().eq('id', op.id).eq('user_id', activeUid),
                  );
                } else {
                  await RetryPolicy.execute(() => client.from('gym_reminders').upsert(payload));
                }
                break;
              case 'program':
              case 'routine':
                if (op.action == 'delete') {
                  await RetryPolicy.execute(
                    () => client.from('workout_programs').delete().eq('id', op.id).eq('user_id', activeUid),
                  );
                } else {
                  final prog = WorkoutRoutine.fromJson(payload).copyWith(userId: activeUid);
                  if (prog.isActive) {
                    await RetryPolicy.execute(
                      () => client
                          .from('workout_programs')
                          .update({'is_active': false})
                          .eq('user_id', activeUid)
                          .neq('id', prog.id),
                    );
                  }
                  await _syncProgramToCloud(prog, activeUid);
                }
                break;
              case 'session':
                if (op.action == 'delete') {
                  await RetryPolicy.execute(
                    () => client.from('workout_sessions').delete().eq('id', op.id).eq('user_id', activeUid),
                  );
                } else {
                  final sess = WorkoutSession.fromJson(payload);
                  await _syncSessionToCloud(sess, activeUid);
                  await rebuildAndSavePersonalRecordsFromHistory();
                }
                break;
              case 'nutrition':
                await RetryPolicy.execute(() => client.from('nutrition_logs').upsert(payload));
                break;
              case 'food':
                if (op.action == 'delete') {
                  await RetryPolicy.execute(() => client.from('food_entries').delete().eq('id', op.id));
                } else {
                  await RetryPolicy.execute(() => client.from('food_entries').upsert(payload));
                }
                break;
              case 'chat_message':
                final resolvedSession = await _getOrCreateChatSessionId();
                payload['session_id'] = resolvedSession;
                await RetryPolicy.execute(() => client.from('ai_chat_messages').upsert(payload));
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
        if (syncedCount > 0) {
          invalidateReadCaches();
        }
        debugPrint('[SUPABASE][Sync] status=${remaining.isEmpty ? 200 : 207} synced=$syncedCount remaining=${remaining.length}');
      } finally {
        _local.isSyncing.value = false;
      }

      return syncedCount;
    });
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
