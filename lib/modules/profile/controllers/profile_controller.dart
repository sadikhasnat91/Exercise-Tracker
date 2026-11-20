import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/services/supabase_service.dart';
import '../../../data/models/user_profile_model.dart';
import '../../../data/models/fitness_goal_model.dart';
import '../../../routes/app_routes.dart';

class ProfileController extends GetxController {
  final SupabaseService _supabase = SupabaseService();

  final profile = Rxn<UserProfile>();
  final goal = Rxn<FitnessGoal>();
  final isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadProfileAndGoals();
  }

  Future<void> loadProfileAndGoals() async {
    try {
      isLoading.value = true;
      profile.value = await _supabase.getProfile();
      goal.value = await _supabase.getGoal();
    } catch (e) {
      debugPrint('Error loading profile: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateGoalType(String newGoal) async {
    final g = goal.value;
    if (g == null) return;

    int targetCal = 2200;
    double targetProt = 140;

    if (newGoal == 'Muscle Gain') {
      targetCal = 2600;
      targetProt = 160;
    } else if (newGoal == 'Fat Loss') {
      targetCal = 1900;
      targetProt = 150;
    } else if (newGoal == 'Body Recomposition') {
      targetCal = 2200;
      targetProt = 160;
    } else if (newGoal == 'Strength Improvement') {
      targetCal = 2500;
      targetProt = 150;
    }

    final updated = g.copyWith(
      goalType: newGoal,
      targetCalories: targetCal,
      targetProtein: targetProt,
    );

    await _supabase.updateGoal(updated);
    goal.value = updated;
    Get.snackbar(
      'Goal Updated 🎯',
      'Target updated to $newGoal ($targetCal kcal, ${targetProt.round()}g protein).',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green.withValues(alpha: 0.85),
      colorText: Colors.white,
    );
  }

  Future<void> updateStats({
    required double height,
    required double currentWeight,
    required double targetWeight,
    required int age,
  }) async {
    final p = profile.value;
    if (p == null) return;

    final updated = p.copyWith(
      height: height,
      currentWeight: currentWeight,
      targetWeight: targetWeight,
      age: age,
    );

    await _supabase.updateProfile(updated);
    profile.value = updated;
    Get.snackbar(
      'Profile Updated',
      'Your physical metrics have been updated.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green.withValues(alpha: 0.85),
      colorText: Colors.white,
    );
  }

  Future<void> logout() async {
    await _supabase.signOut();
    Get.offAllNamed(AppRoutes.login);
  }
}

