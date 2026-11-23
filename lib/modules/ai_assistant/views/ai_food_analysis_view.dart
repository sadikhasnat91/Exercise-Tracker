import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/responsive.dart';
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
        title: const Text(
          'AI Meal & Diet Evaluation',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, letterSpacing: 0.5),
        ),
        backgroundColor: AppColors.panel,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => Get.back(),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(color: AppColors.borderLight, height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: Responsive.horizontalPadding(context), vertical: 14),
        physics: const BouncingScrollPhysics(),
        child: ResponsiveCenter(
          maxWidth: 800,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Prompt Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.cardSolidLight,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.amber.withValues(alpha: 0.4)),
                          ),
                          child: const Icon(Icons.restaurant_menu_rounded, color: AppColors.amber, size: 18),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'Describe Your Meal',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                            ),
                            Text(
                              'State ingredients and approximate portions',
                              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: controller.foodInputController,
                      maxLines: 3,
                      style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'e.g. 200g grilled chicken breast, 1.5 cups white rice, 1 boiled egg, 1 tbsp olive oil',
                        hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                        filled: true,
                        fillColor: AppColors.cardSolidLight,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.accent)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Obx(
                      () => CustomButton(
                        text: 'EVALUATE MEAL & MACROS',
                        icon: Icons.auto_awesome_rounded,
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

                final isAligned = result.isGoalAligned;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Verdict Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isAligned ? AppColors.emerald.withValues(alpha: 0.6) : AppColors.amber.withValues(alpha: 0.6),
                          width: 1.2,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                isAligned ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                                color: isAligned ? AppColors.emerald : AppColors.amber,
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  result.goalVerdict,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: isAligned ? AppColors.emerald : AppColors.amber,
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
                              _buildMacroStat('CALORIES', '${result.estimatedCalories.round()} kcal', AppColors.accent),
                              _buildMacroStat('PROTEIN', '${result.estimatedProtein.round()}g', AppColors.cyan),
                              _buildMacroStat('CARBS', '${result.estimatedCarbs.round()}g', AppColors.amber),
                              _buildMacroStat('FATS', '${result.estimatedFat.round()}g', AppColors.coral),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Pros & Improvements
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (result.pros.isNotEmpty) ...[
                            const Text('Strengths:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.emerald)),
                            const SizedBox(height: 6),
                            ...result.pros.map((p) => Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('✓ ', style: TextStyle(color: AppColors.emerald, fontWeight: FontWeight.bold)),
                                      Expanded(child: Text(p, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
                                    ],
                                  ),
                                )),
                            const SizedBox(height: 12),
                          ],
                          if (result.improvements.isNotEmpty) ...[
                            const Text('Adjustments to Consider:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.amber)),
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
                    const SizedBox(height: 16),

                    // Save to Nutrition Tracker Card
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Save Meal to Tracker',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: selectedMealType,
                            dropdownColor: AppColors.panel,
                            style: const TextStyle(color: AppColors.textPrimary),
                            decoration: InputDecoration(
                              labelText: 'Meal Category',
                              filled: true,
                              fillColor: AppColors.cardSolidLight,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.accent)),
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
      ),
    );
  }

  Widget _buildMacroStat(String label, String value, Color color) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              fontFamily: 'monospace',
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            color: color,
          ),
        ),
      ],
    );
  }
}
