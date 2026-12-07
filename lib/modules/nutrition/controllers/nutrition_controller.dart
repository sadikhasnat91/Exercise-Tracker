import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import '../../../core/services/supabase_service.dart';
import '../../../data/models/nutrition_model.dart';
import '../../../data/models/fitness_goal_model.dart';

class NutritionController extends GetxController {
  final SupabaseService _supabase = SupabaseService();
  final _uuid = const Uuid();

  final selectedDate = DateTime.now().obs;
  final currentLog = Rxn<NutritionLog>();
  final goal = Rxn<FitnessGoal>();
  final isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadNutritionForDate(selectedDate.value);
  }

  Future<void> loadNutritionForDate(DateTime date) async {
    try {
      isLoading.value = true;
      selectedDate.value = date;
      final results = await Future.wait<dynamic>([
        _supabase.getGoal(),
        _supabase.getNutritionLog(date),
      ]);
      goal.value = results[0] as FitnessGoal?;
      currentLog.value = results[1] as NutritionLog?;
    } catch (e) {
      debugPrint('Error loading nutrition: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void previousDay() {
    loadNutritionForDate(selectedDate.value.subtract(const Duration(days: 1)));
  }

  void nextDay() {
    loadNutritionForDate(selectedDate.value.add(const Duration(days: 1)));
  }

  Future<void> addFood({
    required String foodName,
    required String mealType,
    required String servingSize,
    required double calories,
    required double protein,
    required double carbs,
    required double fat,
  }) async {
    final log = currentLog.value;
    if (log == null) return;

    final entry = FoodEntry(
      id: _uuid.v4(),
      nutritionLogId: log.id,
      userId: _supabase.currentUserId ?? 'local-user-id',
      foodName: foodName,
      mealType: mealType,
      servingSize: servingSize,
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      loggedAt: selectedDate.value,
    );

    await _supabase.addFoodEntry(entry);
    await loadNutritionForDate(selectedDate.value);

    Get.snackbar(
      'Meal Logged',
      '$foodName (${calories.round()} kcal, ${protein.round()}g P) added to $mealType.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green.withValues(alpha: 0.85),
      colorText: Colors.white,
    );
  }

  Future<void> deleteFood(String entryId) async {
    await _supabase.deleteFoodEntry(entryId, selectedDate.value);
    await loadNutritionForDate(selectedDate.value);
  }
}

