import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/ai_service.dart';
import '../../../data/models/ai_chat_model.dart';
import '../../../data/models/user_profile_model.dart';
import '../../../data/models/fitness_goal_model.dart';

class DashboardController extends GetxController {
  final SupabaseService _supabase = SupabaseService();
  final AiService _ai = AiService();

  final currentIndex = 0.obs;
  final profile = Rxn<UserProfile>();
  final goal = Rxn<FitnessGoal>();
  final dailySummary = Rxn<DailyFitnessSummaryResult>();
  final isLoadingSummary = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadDashboardData();
  }

  Future<void> loadDashboardData() async {
    try {
      final results = await Future.wait<dynamic>([
        _supabase.getProfile(),
        _supabase.getGoal(),
      ]);
      profile.value = results[0] as UserProfile?;
      goal.value = results[1] as FitnessGoal?;
      await fetchDailySummary();
    } catch (e) {
      debugPrint('Error loading dashboard data: $e');
    }
  }

  Future<void> fetchDailySummary() async {
    try {
      isLoadingSummary.value = true;
      final summary = await _ai.generateDailySummary();
      dailySummary.value = summary;
    } catch (e) {
      debugPrint('Error fetching daily summary: $e');
    } finally {
      isLoadingSummary.value = false;
    }
  }

  void changeTab(int index) {
    currentIndex.value = index;
  }
}

