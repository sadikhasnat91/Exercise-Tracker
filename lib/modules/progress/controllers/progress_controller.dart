import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/services/supabase_service.dart';
import '../../../data/models/body_weight_model.dart';
import '../../../data/models/user_profile_model.dart';
import '../../../data/models/fitness_goal_model.dart';
import '../../../data/models/workout_session_model.dart';
import '../../profile/controllers/profile_controller.dart';

class ProgressController extends GetxController {
  final SupabaseService _supabase = SupabaseService();

  final weightLogs = <BodyWeightLog>[].obs;
  final workoutSessions = <WorkoutSession>[].obs;
  final profile = Rxn<UserProfile>();
  final goal = Rxn<FitnessGoal>();
  final isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadProgressData();
  }

  Future<void> loadProgressData() async {
    try {
      isLoading.value = true;
      profile.value = await _supabase.getProfile();
      goal.value = await _supabase.getGoal();
      weightLogs.value = await _supabase.getBodyWeightLogs();
      workoutSessions.value = await _supabase.getWorkoutSessions();
    } catch (e) {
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
      'Weight Logged ⚖️',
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

  double get weeklyConsistencyRate {
    final g = goal.value;
    final targetDays = g?.weeklyWorkoutDays ?? 4;
    final past7Days = DateTime.now().subtract(const Duration(days: 7));
    final count = workoutSessions.where((s) => s.startedAt.isAfter(past7Days)).length;
    return targetDays > 0 ? (count / targetDays).clamp(0.0, 1.0) : 0.0;
  }

  double get totalLifetimeVolume {
    double vol = 0;
    for (var s in workoutSessions) {
      vol += s.totalVolume;
    }
    return vol;
  }
}

