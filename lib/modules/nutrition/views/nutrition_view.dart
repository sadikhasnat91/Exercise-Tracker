import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../routes/app_routes.dart';
import '../controllers/nutrition_controller.dart';
import '../../../data/models/nutrition_model.dart';

class NutritionView extends GetView<NutritionController> {
  const NutritionView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value && controller.currentLog.value == null) {
            return const Center(child: CircularProgressIndicator(color: AppColors.accent));
          }

          final log = controller.currentLog.value;
          final dateStr = DateFormat('EEEE, MMM d').format(controller.selectedDate.value);

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // Header
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'NUTRITION',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Track daily macros & AI food evaluations',
                            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                      IconButton(
                        onPressed: () => Get.toNamed(AppRoutes.aiFoodAnalysis),
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.amber.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.amber.withValues(alpha: 0.4)),
                          ),
                          child: const Icon(Icons.auto_awesome_rounded, color: AppColors.amber, size: 22),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Date Navigator Bar
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left_rounded, color: AppColors.textSecondary),
                        onPressed: controller.previousDay,
                      ),
                      Text(
                        dateStr,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                        onPressed: controller.nextDay,
                      ),
                    ],
                  ),
                ),
              ),

              // Macros Summary Hero Card
              if (log != null)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  sliver: SliverToBoxAdapter(
                    child: _buildMacroSummaryCard(log),
                  ),
                ),

              // AI Meal Advisor Button Card
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                sliver: SliverToBoxAdapter(
                  child: GlassCard(
                    padding: const EdgeInsets.all(16),
                    borderColor: AppColors.amber.withValues(alpha: 0.3),
                    glowColor: AppColors.amber,
                    onTap: () => Get.toNamed(AppRoutes.aiFoodAnalysis),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.amber.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.restaurant_rounded, color: AppColors.amber, size: 24),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'AI Meal & Diet Evaluation',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                              ),
                              Text(
                                'Tell the AI what you ate to check goal alignment & auto-log',
                                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.textMuted),
                      ],
                    ),
                  ),
                ),
              ),

              // Meal Categories
              ...['Breakfast', 'Lunch', 'Dinner', 'Pre-Workout', 'Post-Workout', 'Snack'].map((category) {
                final categoryEntries = log?.entries.where((e) => e.mealType == category).toList() ?? [];
                return SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                  sliver: SliverToBoxAdapter(
                    child: _buildMealCategoryCard(context, category, categoryEntries),
                  ),
                );
              }),

              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildMacroSummaryCard(NutritionLog log) {
    final caloriesConsumed = log.totalCalories.round();
    final caloriesTarget = log.targetCalories.round();
    final remaining = (caloriesTarget - caloriesConsumed).clamp(0, 99999);

    return GlassCard(
      padding: const EdgeInsets.all(20),
      borderColor: AppColors.accent.withValues(alpha: 0.4),
      glowColor: AppColors.accent,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$caloriesConsumed',
                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                  ),
                  const Text('CALORIES CONSUMED', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textMuted, letterSpacing: 1.0)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$remaining',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.green),
                  ),
                  const Text('REMAINING KCAL', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textMuted, letterSpacing: 1.0)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: log.caloriesProgress,
              backgroundColor: AppColors.cardSolidLight,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accentLight),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 18),
          const Divider(color: AppColors.borderLight, height: 1),
          const SizedBox(height: 14),

          // Macro Breakdown
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMacroItem('PROTEIN', '${log.totalProtein.round()}g / ${log.targetProtein.round()}g', AppColors.cyan, log.proteinProgress),
              _buildMacroItem('CARBS', '${log.totalCarbs.round()}g', AppColors.amber, 0.7),
              _buildMacroItem('FATS', '${log.totalFat.round()}g', AppColors.coral, 0.5),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMacroItem(String label, String value, Color color, double progress) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color, letterSpacing: 0.8)),
      ],
    );
  }

  Widget _buildMealCategoryCard(BuildContext context, String category, List<FoodEntry> entries) {
    double catCal = 0, catP = 0;
    for (var e in entries) {
      catCal += e.calories;
      catP += e.protein;
    }

    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderColor: AppColors.borderLight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                category,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              Row(
                children: [
                  if (catCal > 0)
                    Text(
                      '${catCal.round()} kcal • ${catP.round()}g P',
                      style: const TextStyle(fontSize: 12, color: AppColors.accentLight, fontWeight: FontWeight.w600),
                    ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.cyan, size: 20),
                    onPressed: () => _showAddFoodModal(context, category),
                  ),
                ],
              ),
            ],
          ),
          if (entries.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Divider(color: AppColors.borderLight, height: 1),
            const SizedBox(height: 8),
            ...entries.map((entry) => _buildFoodItemRow(entry)),
          ],
        ],
      ),
    );
  }

  Widget _buildFoodItemRow(FoodEntry entry) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.foodName,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
                ),
                Text(
                  '${entry.servingSize} • ${entry.calories.round()} kcal • P: ${entry.protein.round()}g C: ${entry.carbs.round()}g F: ${entry.fat.round()}g',
                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 16, color: AppColors.textMuted),
            onPressed: () => controller.deleteFood(entry.id),
          ),
        ],
      ),
    );
  }

  void _showAddFoodModal(BuildContext context, String mealType) {
    final foodNameCtrl = TextEditingController();
    final servingCtrl = TextEditingController(text: '1 serving');
    final calCtrl = TextEditingController();
    final proteinCtrl = TextEditingController();
    final carbsCtrl = TextEditingController();
    final fatCtrl = TextEditingController();

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(22),
        decoration: const BoxDecoration(
          color: AppColors.cardSolid,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Log Food to $mealType',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: foodNameCtrl,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Food / Meal Name',
                  hintText: 'e.g. Grilled Chicken & White Rice',
                  filled: true,
                  fillColor: AppColors.cardSolidLight,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: servingCtrl,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Serving Size',
                  filled: true,
                  fillColor: AppColors.cardSolidLight,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: calCtrl,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        labelText: 'Calories (kcal)',
                        filled: true,
                        fillColor: AppColors.cardSolidLight,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: proteinCtrl,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        labelText: 'Protein (g)',
                        filled: true,
                        fillColor: AppColors.cardSolidLight,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: carbsCtrl,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        labelText: 'Carbs (g)',
                        filled: true,
                        fillColor: AppColors.cardSolidLight,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: fatCtrl,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        labelText: 'Fat (g)',
                        filled: true,
                        fillColor: AppColors.cardSolidLight,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              CustomButton(
                text: 'SAVE FOOD ENTRY',
                icon: Icons.check_circle_outline,
                onPressed: () {
                  final name = foodNameCtrl.text.trim();
                  if (name.isEmpty) return;
                  final cal = double.tryParse(calCtrl.text) ?? 0.0;
                  final p = double.tryParse(proteinCtrl.text) ?? 0.0;
                  final c = double.tryParse(carbsCtrl.text) ?? 0.0;
                  final f = double.tryParse(fatCtrl.text) ?? 0.0;

                  controller.addFood(
                    foodName: name,
                    mealType: mealType,
                    servingSize: servingCtrl.text.trim(),
                    calories: cal,
                    protein: p,
                    carbs: c,
                    fat: f,
                  );
                  Get.back();
                },
              ),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }
}

