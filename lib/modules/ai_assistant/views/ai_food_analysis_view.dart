import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/custom_button.dart';
import '../controllers/ai_assistant_controller.dart';

class AiFoodAnalysisView extends GetView<AiAssistantController> {
  const AiFoodAnalysisView({super.key});

  @override
  Widget build(BuildContext context) {
    String selectedMealType = 'Lunch';

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('AI Meal & Diet Evaluation'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => Get.back(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Prompt Card
            GlassCard(
              padding: const EdgeInsets.all(18),
              borderColor: AppColors.amber.withValues(alpha: 0.4),
              glowColor: AppColors.amber,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'What did you eat?',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Describe your meal with ingredients or approximate portions.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: controller.foodInputController,
                    maxLines: 3,
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'e.g. 200g grilled chicken breast, 1.5 cups white rice, 1 boiled egg, and a tablespoon of olive oil.',
                      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                      filled: true,
                      fillColor: AppColors.cardSolidLight,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Obx(
                    () => CustomButton(
                      text: 'EVALUATE MEAL & MACROS',
                      icon: Icons.auto_awesome_rounded,
                      backgroundColor: AppColors.amber,
                      isLoading: controller.isFoodAnalyzing.value,
                      onPressed: controller.analyzeMeal,
                      height: 48,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Analysis Result Section
            Obx(() {
              final result = controller.foodAnalysisResult.value;
              if (result == null) return const SizedBox.shrink();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Verdict Card
                  GlassCard(
                    padding: const EdgeInsets.all(20),
                    borderColor: result.isGoalAligned ? AppColors.green.withValues(alpha: 0.5) : AppColors.amber.withValues(alpha: 0.5),
                    glowColor: result.isGoalAligned ? AppColors.green : AppColors.amber,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              result.isGoalAligned ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                              color: result.isGoalAligned ? AppColors.green : AppColors.amber,
                              size: 24,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                result.goalVerdict,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: result.isGoalAligned ? AppColors.green : AppColors.amber,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Divider(color: AppColors.borderLight, height: 1),
                        const SizedBox(height: 14),

                        // Macros Grid
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildMacroStat('CALORIES', '${result.estimatedCalories.round()} kcal', AppColors.accentLight),
                            _buildMacroStat('PROTEIN', '${result.estimatedProtein.round()}g', AppColors.cyan),
                            _buildMacroStat('CARBS', '${result.estimatedCarbs.round()}g', AppColors.amber),
                            _buildMacroStat('FATS', '${result.estimatedFat.round()}g', AppColors.coral),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Pros & Improvements
                  GlassCard(
                    padding: const EdgeInsets.all(18),
                    borderColor: AppColors.borderLight,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (result.pros.isNotEmpty) ...[
                          const Text('Strengths:', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.green)),
                          const SizedBox(height: 6),
                          ...result.pros.map((p) => Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('✓ ', style: TextStyle(color: AppColors.green, fontWeight: FontWeight.bold)),
                                    Expanded(child: Text(p, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
                                  ],
                                ),
                              )),
                          const SizedBox(height: 12),
                        ],
                        if (result.improvements.isNotEmpty) ...[
                          const Text('Adjustments to Consider:', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.amber)),
                          const SizedBox(height: 6),
                          ...result.improvements.map((i) => Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('• ', style: TextStyle(color: AppColors.amber, fontWeight: FontWeight.bold)),
                                    Expanded(child: Text(i, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
                                  ],
                                ),
                              )),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Save to Nutrition Tracker Card
                  GlassCard(
                    padding: const EdgeInsets.all(18),
                    borderColor: AppColors.cyan.withValues(alpha: 0.4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Save this meal to your tracker',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: selectedMealType,
                          dropdownColor: AppColors.cardSolid,
                          style: const TextStyle(color: AppColors.textPrimary),
                          decoration: InputDecoration(
                            labelText: 'Meal Category',
                            filled: true,
                            fillColor: AppColors.cardSolidLight,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'Breakfast', child: Text('Breakfast')),
                            DropdownMenuItem(value: 'Lunch', child: Text('Lunch')),
                            DropdownMenuItem(value: 'Dinner', child: Text('Dinner')),
                            DropdownMenuItem(value: 'Pre-Workout', child: Text('Pre-Workout')),
                            DropdownMenuItem(value: 'Post-Workout', child: Text('Post-Workout')),
                            DropdownMenuItem(value: 'Snack', child: Text('Snack')),
                          ],
                          onChanged: (val) {
                            if (val != null) selectedMealType = val;
                          },
                        ),
                        const SizedBox(height: 16),
                        CustomButton(
                          text: 'SAVE TO TODAY\'S NUTRITION LOG',
                          icon: Icons.save_alt_rounded,
                          backgroundColor: AppColors.cyan,
                          onPressed: () => controller.saveAnalyzedMealToTracker(selectedMealType),
                          height: 48,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildMacroStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }
}
