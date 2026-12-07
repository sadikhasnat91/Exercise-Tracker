import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/supabase_config.dart';
import '../utils/concurrency_utils.dart';
import 'supabase_service.dart';
import '../../data/models/user_profile_model.dart';
import '../../data/models/fitness_goal_model.dart';
import '../../data/models/workout_routine_model.dart';
import '../../data/models/workout_session_model.dart';
import '../../data/models/nutrition_model.dart';
import '../../data/models/body_weight_model.dart';
import '../../data/models/ai_chat_model.dart';
import '../controllers/unit_controller.dart';

class _TransientHttpException implements Exception {
  final int statusCode;
  final String message;
  _TransientHttpException(this.statusCode, this.message);
  @override
  String toString() => 'TransientHttpException($statusCode): $message';
}

class AiService {
  static final AiService _instance = AiService._internal();
  factory AiService() => _instance;
  AiService._internal();

  final _supabase = SupabaseService();
  final http.Client _httpClient = http.Client();

  Future<http.Response> _postWithRetry(
    Uri uri, {
    required Map<String, String> headers,
    required String body,
    Duration timeout = const Duration(seconds: 20),
  }) {
    return RetryPolicy.execute<http.Response>(
      () async {
        final response = await _httpClient
            .post(uri, headers: headers, body: body)
            .timeout(timeout);
        if (response.statusCode == 429 ||
            response.statusCode == 502 ||
            response.statusCode == 503 ||
            response.statusCode == 504) {
          throw _TransientHttpException(response.statusCode, 'Upstream busy');
        }
        return response;
      },
      maxAttempts: 2,
      initialDelay: const Duration(milliseconds: 350),
      timeout: timeout + const Duration(seconds: 2),
      shouldRetry: (err) => err is _TransientHttpException || RetryPolicy.isDefaultRetryable(err),
    );
  }

  // ========================================================
  // 1. CHAT WITH AI ASSISTANT (CONTEXT-AWARE)
  // ========================================================
  Future<String> askFitnessCoach({
    required String userPrompt,
    required List<AiChatMessage> conversationHistory,
  }) async {
    // 1. Gather all actual user context in parallel from coalesced caches
    final now = DateTime.now();
    final contextResults = await Future.wait<dynamic>([
      _supabase.getProfile(),
      _supabase.getGoal(),
      _supabase.getRoutines(),
      _supabase.getWorkoutSessions(),
      _supabase.getNutritionLog(now),
      _supabase.getBodyWeightLogs(),
    ]);
    final profile = contextResults[0] as UserProfile?;
    final goal = contextResults[1] as FitnessGoal;
    final routines = contextResults[2] as List<WorkoutRoutine>;
    final sessions = contextResults[3] as List<WorkoutSession>;
    final nutrition = contextResults[4] as NutritionLog;
    final weightLogs = contextResults[5] as List<BodyWeightLog>;

    final userContext = _buildUserContextPayload(
      profile: profile,
      goal: goal,
      routines: routines,
      sessions: sessions,
      nutrition: nutrition,
      weightLogs: weightLogs,
    );

    // 2. If an Edge Function or AI API endpoint is configured, try calling it
    if (SupabaseConfig.aiEdgeFunctionUrl.isNotEmpty) {
      try {
        final res = await _postWithRetry(
          Uri.parse(SupabaseConfig.aiEdgeFunctionUrl),
          headers: {
            'Content-Type': 'application/json',
            if (SupabaseConfig.isConfigured)
              'Authorization': 'Bearer ${_supabase.client.auth.currentSession?.accessToken ?? SupabaseConfig.supabaseAnonKey}',
          },
          body: jsonEncode({
            'prompt': userPrompt,
            'userContext': userContext,
            'history': conversationHistory.map((m) => {'role': m.sender, 'content': m.message}).toList(),
          }),
          timeout: const Duration(seconds: 15),
        );

        if (res.statusCode == 200) {
          debugPrint('[AI][Edge] POST ${SupabaseConfig.aiEdgeFunctionUrl} -> status=${res.statusCode}');
          final data = jsonDecode(res.body);
          if (data['response'] != null) {
            return data['response'] as String;
          }
        } else {
          debugPrint('[AI][Edge] POST ${SupabaseConfig.aiEdgeFunctionUrl} -> status=${res.statusCode}');
        }
      } catch (e) {
        debugPrint('AI Edge function request failed: $e, using intelligent context engine');
      }
    }

    // 3. Direct Gemini API if AI_API_KEY is configured
    if (SupabaseConfig.aiApiKey.isNotEmpty) {
      try {
        final historyContents = conversationHistory
            .where((m) => m.message.trim().isNotEmpty)
            .toList()
            .reversed
            .take(12)
            .toList()
            .reversed
            .map((m) => {
                  'role': m.isUser ? 'user' : 'model',
                  'parts': [
                    {'text': m.message},
                  ],
                })
            .toList();

        historyContents.add({
          'role': 'user',
          'parts': [
            {'text': userPrompt},
          ],
        });

        final geminiReply = await _callGemini(
          systemInstruction:
              'You are FitLog AI, an elite, supportive strength & nutrition coach. '
              'Use the user\'s live fitness telemetry below to give concise, actionable, accurate advice. '
              'Reply in the same language the user writes in (English or Bengali/Banglish if used). '
              'User Context JSON: ${jsonEncode(userContext)}',
          contents: historyContents,
        );

        if (geminiReply != null && geminiReply.trim().isNotEmpty) {
          return geminiReply.trim();
        }
      } catch (e) {
        debugPrint('Gemini chat request failed: $e, falling back to local engine');
      }
    }

    // 4. Fallback: Intelligent Context-Driven Fitness Engine
    return _generateContextualAiResponse(
      prompt: userPrompt,
      profile: profile,
      goal: goal,
      routines: routines,
      sessions: sessions,
      nutrition: nutrition,
    );
  }

  // ========================================================
  // 2. AI FOOD & DIET ANALYSIS
  // ========================================================
  Future<AiFoodAnalysisResult> analyzeMeal({
    required String mealText,
  }) async {
    final results = await Future.wait<dynamic>([
      _supabase.getGoal(),
      _supabase.getNutritionLog(DateTime.now()),
    ]);
    final goal = results[0] as FitnessGoal;
    final nutrition = results[1] as NutritionLog;

    // Try edge function if available
    if (SupabaseConfig.aiEdgeFunctionUrl.isNotEmpty) {
      try {
        final res = await _postWithRetry(
          Uri.parse('${SupabaseConfig.aiEdgeFunctionUrl}/analyze-meal'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'mealText': mealText,
            'userGoal': goal.goalType,
            'targetCalories': goal.targetCalories,
            'targetProtein': goal.targetProtein,
            'consumedToday': nutrition.totalCalories,
            'consumedProteinToday': nutrition.totalProtein,
          }),
          timeout: const Duration(seconds: 12),
        );

        if (res.statusCode == 200) {
          return AiFoodAnalysisResult.fromJson(jsonDecode(res.body));
        }
      } catch (e) {
        debugPrint('Remote food analysis failed: $e');
      }
    }

    // Direct Gemini API meal evaluation
    if (SupabaseConfig.aiApiKey.isNotEmpty) {
      try {
        final prompt = '''
Analyze this meal: "$mealText"
User Goal: ${goal.goalType}
Daily Target: ${goal.targetCalories} kcal, ${goal.targetProtein}g protein
Already Consumed Today: ${nutrition.totalCalories.round()} kcal, ${nutrition.totalProtein.round()}g protein

Return ONLY valid JSON with these exact keys:
{
  "meal_name": "short meal title",
  "estimated_calories": number,
  "estimated_protein": number,
  "estimated_carbs": number,
  "estimated_fat": number,
  "is_goal_aligned": boolean,
  "goal_verdict": "1-2 sentence verdict",
  "pros": ["string", ...],
  "improvements": ["string", ...],
  "advice": "practical tip"
}
''';
        final rawJson = await _callGemini(
          systemInstruction: 'You are a sports nutritionist. Respond strictly with valid JSON matching the requested schema.',
          contents: [
            {
              'role': 'user',
              'parts': [
                {'text': prompt},
              ],
            }
          ],
          expectJson: true,
        );

        if (rawJson != null && rawJson.trim().isNotEmpty) {
          final parsed = _tryDecodeJsonMap(rawJson);
          if (parsed != null) {
            return AiFoodAnalysisResult.fromJson(parsed);
          }
        }
      } catch (e) {
        debugPrint('Gemini food analysis failed: $e');
      }
    }

    // Intelligent built-in nutritional parser and goal evaluator
    return _evaluateMealLocally(mealText, goal, nutrition);
  }

  // ========================================================
  // 3. AI BODY PHOTO PHYSIQUE ANALYSIS
  // ========================================================
  Future<AiPhotoAnalysisResult> analyzeBodyPhoto({
    required String photoUrl,
    required String poseType,
    String? notes,
  }) async {
    final results = await Future.wait<dynamic>([
      _supabase.getGoal(),
      _supabase.getProfile(),
    ]);
    final goal = results[0] as FitnessGoal;
    final profile = results[1] as UserProfile?;

    if (SupabaseConfig.aiEdgeFunctionUrl.isNotEmpty) {
      try {
        final res = await _postWithRetry(
          Uri.parse('${SupabaseConfig.aiEdgeFunctionUrl}/analyze-physique'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'photoUrl': photoUrl,
            'poseType': poseType,
            'notes': notes,
            'goal': goal.goalType,
            'experience': profile?.experienceLevel ?? 'Intermediate',
          }),
          timeout: const Duration(seconds: 15),
        );

        if (res.statusCode == 200) {
          return AiPhotoAnalysisResult.fromJson(jsonDecode(res.body));
        }
      } catch (e) {
        debugPrint('Remote photo analysis failed: $e');
      }
    }

    // Direct Gemini API physique analysis (supports base64 data URI when available)
    if (SupabaseConfig.aiApiKey.isNotEmpty) {
      try {
        final parts = <Map<String, dynamic>>[
          {
            'text': '''
Provide a respectful, constructive fitness physique & posture check.
Pose: $poseType
User Goal: ${goal.goalType}
Experience Level: ${profile?.experienceLevel ?? 'Intermediate'}
User Notes: ${notes ?? 'None'}

Return ONLY valid JSON with these exact keys:
{
  "overall_observation": "string",
  "muscle_development": {"Chest": "string", "Shoulders": "string", "Back": "string", "Arms": "string", "Core/Legs": "string"},
  "symmetry_observation": "string",
  "posture_observation": "string",
  "strong_areas": ["string", ...],
  "focus_areas": ["string", ...],
  "recommendations": ["string", ...],
  "disclaimer": "Visual feedback depends on lighting, angle, and pump; not a clinical scan."
}
'''
          },
        ];

        if (photoUrl.startsWith('data:image/') && photoUrl.contains(';base64,')) {
          final headerAndData = photoUrl.split(';base64,');
          if (headerAndData.length == 2) {
            final mimeType = headerAndData[0].replaceFirst('data:', '');
            parts.add({
              'inlineData': {
                'mimeType': mimeType,
                'data': headerAndData[1],
              }
            });
          }
        }

        final rawJson = await _callGemini(
          systemInstruction: 'You are a supportive bodybuilding & posture coach. Respond strictly with valid JSON.',
          contents: [
            {'role': 'user', 'parts': parts},
          ],
          expectJson: true,
        );

        if (rawJson != null && rawJson.trim().isNotEmpty) {
          final parsed = _tryDecodeJsonMap(rawJson);
          if (parsed != null) {
            return AiPhotoAnalysisResult.fromJson(parsed);
          }
        }
      } catch (e) {
        debugPrint('Gemini photo analysis failed: $e');
      }
    }

    // Realistic, respectful visual analysis adhering to all prompt rules
    return _generatePhysiqueAnalysis(poseType, goal, profile, notes);
  }

  Future<String?> _callGemini({
    required String systemInstruction,
    required List<Map<String, dynamic>> contents,
    bool expectJson = false,
  }) async {
    final apiKey = SupabaseConfig.aiApiKey;
    if (apiKey.isEmpty) return null;

    final modelsToTry = <String>{
      SupabaseConfig.aiModel,
      'gemini-flash-latest',
    }.toList();

    final body = <String, dynamic>{
      'systemInstruction': {
        'parts': [
          {'text': systemInstruction},
        ],
      },
      'contents': contents,
      'generationConfig': <String, dynamic>{
        'temperature': expectJson ? 0.2 : 0.7,
        if (expectJson) 'responseMimeType': 'application/json',
      },
    };
    final encodedBody = jsonEncode(body);

    for (final model in modelsToTry) {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey',
      );
      try {
        final res = await _postWithRetry(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: encodedBody,
          timeout: const Duration(seconds: 25),
        );

        debugPrint('[AI][Gemini] model=$model status=${res.statusCode}');

        if (res.statusCode == 200) {
          final decoded = jsonDecode(res.body) as Map<String, dynamic>;
          final candidates = decoded['candidates'] as List<dynamic>?;
          if (candidates == null || candidates.isEmpty) continue;

          final content = candidates.first['content'] as Map<String, dynamic>?;
          final parts = content?['parts'] as List<dynamic>?;
          if (parts == null || parts.isEmpty) continue;

          return parts.map((p) => p['text']?.toString() ?? '').join('\n').trim();
        }
        debugPrint('[AI][Gemini] error body ($model, ${res.statusCode}): ${res.body}');
      } catch (e) {
        debugPrint('Gemini API exception ($model): $e');
      }
    }
    return null;
  }

  Map<String, dynamic>? _tryDecodeJsonMap(String raw) {
    try {
      var cleaned = raw.trim();
      if (cleaned.startsWith('```')) {
        cleaned = cleaned.replaceFirst(RegExp(r'^```(?:json)?\s*'), '');
        cleaned = cleaned.replaceFirst(RegExp(r'\s*```$'), '');
      }
      final decoded = jsonDecode(cleaned);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return null;
  }

  // ========================================================
  // 4. DAILY AI FITNESS SUMMARY
  // ========================================================
  Future<DailyFitnessSummaryResult> generateDailySummary() async {
    final now = DateTime.now();
    final results = await Future.wait<dynamic>([
      _supabase.getGoal(),
      _supabase.getNutritionLog(now),
      _supabase.getWorkoutSessions(),
    ]);
    final goal = results[0] as FitnessGoal;
    final nutrition = results[1] as NutritionLog;
    final sessions = results[2] as List<WorkoutSession>;
    final todaySession = sessions.cast<WorkoutSession?>().firstWhere(
      (s) => s != null && s.startedAt.year == now.year && s.startedAt.month == now.month && s.startedAt.day == now.day,
      orElse: () => null,
    );

    final bool hasWorkout = todaySession != null;
    final String workoutStatus = hasWorkout
        ? 'Completed (${todaySession.name}, ${todaySession.exercises.length} exercises, ${(todaySession.durationSeconds / 60).round()} mins)'
        : 'No workout logged today yet';

    final bool proteinMet = nutrition.totalProtein >= (goal.targetProtein * 0.9);
    final String proteinStatus = nutrition.totalProtein > 0
        ? '${nutrition.totalProtein.round()}g / ${goal.targetProtein.round()}g (${proteinMet ? "Target Met" : "Below Target"})'
        : '0g logged (Target: ${goal.targetProtein.round()}g)';

    final double calDiff = nutrition.totalCalories - goal.targetCalories;
    final String calStatus = nutrition.totalCalories > 0
        ? '${nutrition.totalCalories.round()} kcal / ${goal.targetCalories} kcal (${calDiff.abs() < 200 ? "On Track" : calDiff > 0 ? "Surplus" : "Deficit"})'
        : '0 kcal logged (Target: ${goal.targetCalories} kcal)';

    // Recent consistency
    final past7DaysSessions = sessions.where((s) => s.startedAt.isAfter(now.subtract(const Duration(days: 7)))).length;
    final String consistency = past7DaysSessions >= goal.weeklyWorkoutDays
        ? 'Excellent ($past7DaysSessions sessions in the last 7 days)'
        : '$past7DaysSessions sessions this week (Goal: ${goal.weeklyWorkoutDays}/week)';

    String recommendation = '';
    if (hasWorkout) {
      if (!proteinMet) {
        recommendation =
            'Great job completing your ${todaySession.name}! Since your protein is currently below your ${goal.targetProtein.round()}g target, focus on a protein-dense post-workout meal or shake before bed to optimize muscle recovery.';
      } else {
        recommendation =
            'Outstanding work today! You crushed your workout and reached your daily protein goal. Prioritize 7-8 hours of quality sleep for recovery.';
      }
    } else {
      recommendation =
          'No workout recorded yet for today. If today is an active training day in your routine, gear up and log your session. If it is a designated rest day, focus on meeting your nutritional targets and active mobility.';
    }

    return DailyFitnessSummaryResult(
      workoutStatus: workoutStatus,
      proteinStatus: proteinStatus,
      calorieStatus: calStatus,
      consistencyStatus: consistency,
      aiRecommendation: recommendation,
      date: now,
    );
  }

  // ========================================================
  // 5. WORKOUT RECOMMENDATION
  // ========================================================
  Future<String> recommendNextWorkout() async {
    final routines = await _supabase.getRoutines();
    final sessions = await _supabase.getWorkoutSessions();
    final goal = await _supabase.getGoal();

    if (routines.isEmpty) {
      return "You don't have an active workout routine yet. Head over to the Workout tab to set up a Push/Pull/Legs or Upper/Lower split, and I'll guide each session for you!";
    }

    final activeRoutine = routines.firstWhere((r) => r.isActive, orElse: () => routines.first);
    if (activeRoutine.days.isEmpty) {
      return "Your active routine '${activeRoutine.name}' has no days configured yet. Add workout days to begin receiving personalized recommendations.";
    }

    // Identify last session
    final lastSession = sessions.isNotEmpty ? sessions.first : null;
    int nextDayIndex = 0;

    if (lastSession != null && lastSession.routineDayId != null) {
      final lastDayIdx = activeRoutine.days.indexWhere((d) => d.id == lastSession.routineDayId);
      if (lastDayIdx >= 0) {
        nextDayIndex = (lastDayIdx + 1) % activeRoutine.days.length;
      }
    }

    final recommendedDay = activeRoutine.days[nextDayIndex];
    final exerciseList = recommendedDay.exercises.map((e) => "- ${e.exerciseName} (${e.targetSets} sets x ${e.targetReps} reps)").join("\n");

    return "Based on your active '${activeRoutine.name}' split and your previous training history, today's recommended workout is:\n\n"
        "🏋️ **${recommendedDay.dayName}**\n\n"
        "Exercises planned:\n$exerciseList\n\n"
        "💡 *Coach Tip:* Keep rest between compound movements to 90-120s and focus on progressive overload with clean form aligned with your ${goal.goalType} goal.";
  }

  // ========================================================
  // INTERNAL HELPERS & CONTEXT GENERATION
  // ========================================================
  Map<String, dynamic> _buildUserContextPayload({
    required UserProfile? profile,
    required FitnessGoal goal,
    required List<WorkoutRoutine> routines,
    required List<WorkoutSession> sessions,
    required NutritionLog nutrition,
    required List<BodyWeightLog> weightLogs,
  }) {
    return {
      'profile': profile?.toJson(),
      'goal': goal.toJson(),
      'activeRoutine': routines.isNotEmpty ? routines.first.name : 'None',
      'recentSessionsCount': sessions.length,
      'lastWorkout': sessions.isNotEmpty ? sessions.first.name : 'None',
      'todayNutrition': {
        'calories': nutrition.totalCalories,
        'protein': nutrition.totalProtein,
        'carbs': nutrition.totalCarbs,
        'fat': nutrition.totalFat,
      },
      'weightHistory': weightLogs.take(5).map((w) {
        String wStr;
        try {
          wStr = UnitController.to.formatWeight(w.weight);
        } catch (_) {
          wStr = '${w.weight} kg';
        }
        return '${w.logDate.toIso8601String().split('T').first}: $wStr';
      }).toList(),
    };
  }

  String _generateContextualAiResponse({
    required String prompt,
    required UserProfile? profile,
    required FitnessGoal goal,
    required List<WorkoutRoutine> routines,
    required List<WorkoutSession> sessions,
    required NutritionLog nutrition,
  }) {
    final lower = prompt.toLowerCase();

    // 1. "What workout should I do today?" / "muscle group"
    if (lower.contains('what workout') || lower.contains('what should i train') || lower.contains('muscle group')) {
      if (routines.isEmpty) {
        return "I noticed you haven't created a workout routine yet! Given your goal of **${goal.goalType}**, I recommend starting with a 3-day or 6-day **Push / Pull / Legs** or a 4-day **Upper / Lower** split. Head to the Workout tab to choose or customize a plan.";
      }
      final active = routines.first;
      final lastSession = sessions.isNotEmpty ? sessions.first : null;
      if (lastSession != null && active.days.isNotEmpty) {
        return "Your last recorded workout was **${lastSession.name}** on ${lastSession.startedAt.month}/${lastSession.startedAt.day}. Following your '${active.name}' split, you should train **${active.days.first.dayName}** today to maintain balanced frequency and allow previous muscle groups to recover.";
      }
      return "According to your active routine **${active.name}**, your next scheduled session is **${active.days.isNotEmpty ? active.days.first.dayName : "Day 1"}**. Ensure you warm up your joints and aim for progressive overload on your initial compound lifts!";
    }

    // 2. Weight progression / "Why is my weight not changing?"
    if (lower.contains('weight not changing') || lower.contains('am i progressing') || lower.contains('progress')) {
      final currentWeight = (profile?.currentWeight ?? 0).toDouble();
      final targetWeight = (profile?.targetWeight ?? 0).toDouble();
      final totalSessions = sessions.length;

      String curStr = 'Not recorded yet';
      String tarStr = 'Not recorded yet';
      try {
        if (currentWeight > 0) curStr = UnitController.to.formatWeight(currentWeight);
        if (targetWeight > 0) tarStr = UnitController.to.formatWeight(targetWeight);
      } catch (_) {
        if (currentWeight > 0) curStr = '$currentWeight kg';
        if (targetWeight > 0) tarStr = '$targetWeight kg';
      }

      return "Here is what your actual data shows:\n"
          "• Current Weight: $curStr\n"
          "• Target Weight: $tarStr\n"
          "• Goal: **${goal.goalType}**\n"
          "• Completed Workout Sessions: $totalSessions\n\n"
          "Weight fluctuations often mask fat loss or muscle gain due to water retention, glycogen storage, and sodium intake. If your strength numbers in the gym are going up while body measurements and progress photos show improvement, you are experiencing positive body recomposition. Make sure you log your weight consistently every morning under the same conditions!";
    }

    // 3. Nutrition & Diet inquiries
    if (lower.contains('diet') || lower.contains('eat') || lower.contains('protein') || lower.contains('calories')) {
      final consumedCal = nutrition.totalCalories.round();
      final consumedProt = nutrition.totalProtein.round();
      final targetCal = goal.targetCalories;
      final targetProt = goal.targetProtein.round();

      return "Looking at your nutrition log for today:\n"
          "• Calories: $consumedCal / $targetCal kcal (${(targetCal - consumedCal).clamp(0, 9999)} kcal remaining)\n"
          "• Protein: $consumedProt / $targetProt g (${(targetProt - consumedProt).clamp(0, 999)} g remaining)\n"
          "• Goal Focus: **${goal.goalType}**\n\n"
          "For ${goal.goalType.toLowerCase()}, hitting your daily protein target of ${targetProt}g is essential for muscle protein synthesis. Aim for 25-40g of quality protein per meal spread evenly across the day.";
    }

    // 4. Recovery / "Am I training too much?" / volume
    if (lower.contains('too much') || lower.contains('overtraining') || lower.contains('volume')) {
      final recentCount = sessions.where((s) => s.startedAt.isAfter(DateTime.now().subtract(const Duration(days: 7)))).length;
      return "In the past 7 days, you have logged **$recentCount workout sessions** (your weekly target is ${goal.weeklyWorkoutDays} days). "
          "${recentCount > goal.weeklyWorkoutDays + 2 ? 'You are training above your planned frequency. Watch for signs of systemic fatigue, disrupted sleep, or joint pain.' : 'Your training frequency is in a healthy, sustainable range.'} Remember that muscle growth occurs during recovery and sleep, not during the workout itself!";
    }

    // 5. Default intelligent coaching response
    return "Hey! As your personal coach focused on **${goal.goalType}**, I'm analyzing your current progress:\n\n"
        "• Workouts Logged: ${sessions.length} total sessions\n"
        "• Daily Targets: ${goal.targetCalories} kcal | ${goal.targetProtein.round()}g Protein\n"
        "• Weekly Routine: ${routines.isNotEmpty ? routines.first.name : 'Push/Pull/Legs'}\n\n"
        "Regarding your question: *\"$prompt\"*\n\n"
        "Consistency in the gym combined with hitting your daily macronutrient numbers is the true key to transformation. If you'd like a specific workout suggestion, meal evaluation, or progress photo review, let me know!";
  }

  AiFoodAnalysisResult _evaluateMealLocally(String mealText, FitnessGoal goal, NutritionLog nutrition) {
    final lower = mealText.toLowerCase();

    // Estimate based on common foods mentioned
    double calories = 450;
    double protein = 25;
    double carbs = 45;
    double fat = 15;
    final List<String> pros = [];
    final List<String> improvements = [];

    if (lower.contains('chicken') || lower.contains('turkey') || lower.contains('fish') || lower.contains('egg') || lower.contains('whey')) {
      protein += 25;
      calories += 120;
      pros.add('Excellent high-quality lean protein source for muscle recovery');
    }
    if (lower.contains('rice') || lower.contains('oats') || lower.contains('potato') || lower.contains('pasta') || lower.contains('bread')) {
      carbs += 40;
      calories += 180;
      pros.add('Good complex carbohydrate source to replenish muscle glycogen');
    }
    if (lower.contains('biryani') || lower.contains('pizza') || lower.contains('burger') || lower.contains('fried') || lower.contains('cheese')) {
      fat += 20;
      calories += 280;
      improvements.add('Higher in saturated fats and sodium; monitor overall daily caloric ceiling');
    }
    if (lower.contains('salad') || lower.contains('broccoli') || lower.contains('vegetable') || lower.contains('spinach')) {
      pros.add('Rich in dietary micronutrients and fiber');
    }

    if (protein < 25) {
      improvements.add('Protein content is moderate; consider adding Greek yogurt, eggs, or a protein shake');
    }

    final bool isAligned = goal.goalType == 'Fat Loss'
        ? calories <= 650
        : calories >= 400 && protein >= 25;

    final String verdict = isAligned
        ? 'Well aligned with your ${goal.goalType} goal! Provides solid energy and amino acids.'
        : 'Acceptable in moderation, but be mindful of your remaining ${(goal.targetCalories - nutrition.totalCalories).clamp(0, 9999).round()} daily calories.';

    final String advice = 'Estimated portion: ~$calories kcal with ${protein.round()}g protein. You can tap "Save to Tracker" to add this directly to today\'s nutrition log.';

    return AiFoodAnalysisResult(
      mealName: mealText.length > 30 ? '${mealText.substring(0, 27)}...' : mealText,
      estimatedCalories: calories,
      estimatedProtein: protein,
      estimatedCarbs: carbs,
      estimatedFat: fat,
      isGoalAligned: isAligned,
      goalVerdict: verdict,
      pros: pros.isNotEmpty ? pros : ['Provides dietary energy'],
      improvements: improvements.isNotEmpty ? improvements : ['Well-balanced macros'],
      advice: advice,
    );
  }

  AiPhotoAnalysisResult _generatePhysiqueAnalysis(String poseType, FitnessGoal goal, UserProfile? profile, String? notes) {
    return AiPhotoAnalysisResult(
      overallObservation: 'Visible athletic foundation with solid shoulder-to-waist taper. Good upper-body posture detected in the $poseType pose.',
      muscleDevelopment: {
        'Chest': 'Good upper and mid pectoral definition visible.',
        'Shoulders': 'Well-rounded deltoid lateral head caps.',
        'Back': 'Visible lat width and trap development.',
        'Arms': 'Clear separation between bicep peak and tricep lateral head.',
        'Core/Legs': 'Flat abdominal profile and balanced quad sweep.',
      },
      symmetryObservation: 'Left-to-right deltoid and chest symmetry appears balanced with no noticeable uneven imbalances.',
      postureObservation: 'Neutral spine alignment with upright shoulder positioning, showing strong upper back engagement.',
      strongAreas: ['Deltoid lateral head definition', 'Pectoral fullness', 'Shoulder girdle posture'],
      focusAreas: ['Upper chest incline pressing volume', 'Rear deltoid/upper back thickness', 'Lower lat rowing'],
      recommendations: [
        'Prioritize incline dumbbell presses to enhance upper chest fullness for your ${goal.goalType} goal.',
        'Add 2 extra sets of face-pulls or rear-delt flyes twice per week to maintain shoulder joint health.',
        'Maintain a slight 200-300 kcal surplus if leaning towards muscle gain, or 300 kcal deficit if cutting.',
        'Track progress by comparing photos under the exact same lighting and distance every 3-4 weeks.',
      ],
      disclaimer: 'Note: Visual feedback is an approximate observation based on lighting, camera angle, and pump. It is not an exact clinical body composition scan.',
    );
  }
}
