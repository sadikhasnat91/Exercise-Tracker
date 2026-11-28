import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/perspective_card.dart';
import '../../../core/widgets/animated_counter.dart';
import '../../../routes/app_routes.dart';
import '../controllers/nutrition_controller.dart';
import '../../../data/models/nutrition_model.dart';

class NutritionView extends GetView<NutritionController> {
  const NutritionView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value && controller.currentLog.value == null) {
            return const Center(child: CircularProgressIndicator(color: AppColors.accent));
          }

          final log = controller.currentLog.value;
          final dateStr = DateFormat('EEEE, MMM d').format(controller.selectedDate.value);
          final hPadding = Responsive.horizontalPadding(context);
          final isWide = Responsive.isWide(context);
          final categories = const ['Breakfast', 'Lunch', 'Dinner', 'Pre-Workout', 'Post-Workout', 'Snack'];

          return ResponsiveCenter(
            maxWidth: 1100,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // Header
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 14),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'NUTRITION',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2.0,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Track daily macros & meal adherence',
                                style: TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => Get.toNamed(AppRoutes.aiFoodAnalysis),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.cardSolidLight,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.amber.withValues(alpha: 0.5)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(Icons.auto_awesome_rounded, color: AppColors.amber, size: 16),
                                SizedBox(width: 6),
                                Text(
                                  'AI FOOD EVAL',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8, color: AppColors.amber),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Date Navigator Bar
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 4),
                  sliver: SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.chevron_left_rounded, color: AppColors.textSecondary),
                            onPressed: controller.previousDay,
                          ),
                          Row(
                            children: [
                              const Icon(Icons.calendar_today_rounded, size: 14, color: AppColors.accent),
                              const SizedBox(width: 8),
                              Text(
                                dateStr,
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                            onPressed: controller.nextDay,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Macros Summary Hero Card
                if (log != null)
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 10),
                    sliver: SliverToBoxAdapter(
                      child: _buildMacroSummaryCard(log),
                    ),
                  ),

                // AI Meal Advisor Quick Card
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 6),
                  sliver: SliverToBoxAdapter(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => Get.toNamed(AppRoutes.aiFoodAnalysis),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.cardSolidLight,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.amber.withValues(alpha: 0.4)),
                              ),
                              child: const Icon(Icons.restaurant_rounded, color: AppColors.amber, size: 20),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    'AI Meal & Diet Evaluation',
                                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Describe your plate to verify goal alignment & auto-log macros',
                                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios_rounded, size: 13, color: AppColors.textMuted),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Meal Categories Header
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 10),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'DAILY MEAL TIMELINE',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Meal Categories
                if (isWide)
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 4),
                    sliver: SliverToBoxAdapter(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final colWidth = (constraints.maxWidth - 12) / 2;
                          return Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: categories.map((category) {
                              final categoryEntries = log?.entries.where((e) => e.mealType == category).toList() ?? [];
                              return SizedBox(
                                width: colWidth,
                                child: _buildMealCategoryCard(context, category, categoryEntries),
                              );
                            }).toList(),
                          );
                        },
                      ),
                    ),
                  )
                else
                  ...categories.map((category) {
                    final categoryEntries = log?.entries.where((e) => e.mealType == category).toList() ?? [];
                    return SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 5),
                      sliver: SliverToBoxAdapter(
                        child: _buildMealCategoryCard(context, category, categoryEntries),
                      ),
                    );
                  }),

                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildMacroSummaryCard(NutritionLog log) {
    final caloriesConsumed = log.totalCalories.round();
    final caloriesTarget = log.targetCalories.round();
    final remaining = (caloriesTarget - caloriesConsumed).clamp(0, 99999);

    return PerspectiveCard(
      borderRadius: BorderRadius.circular(16),
      elevation: 8,
      glowColor: AppColors.amber,
      maxTiltAngle: 0.04,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedCounter(
                      value: caloriesConsumed,
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'monospace',
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Text('CALORIES CONSUMED', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 1.0)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    AnimatedCounter(
                      value: remaining,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'monospace',
                        color: AppColors.emerald,
                      ),
                    ),
                    const Text('REMAINING KCAL', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 1.0)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: log.caloriesProgress,
                backgroundColor: AppColors.cardSolidLight,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accent),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 18),
            const Divider(color: AppColors.borderLight, height: 1),
            const SizedBox(height: 14),

            // Macro Breakdown
            Row(
              children: [
                Expanded(child: _buildMacroItem('PROTEIN', '${log.totalProtein.round()}g / ${log.targetProtein.round()}g', AppColors.cyan, log.proteinProgress)),
                Expanded(child: _buildMacroItem('CARBS', '${log.totalCarbs.round()}g', AppColors.amber, 0.7)),
                Expanded(child: _buildMacroItem('FATS', '${log.totalFat.round()}g', AppColors.coral, 0.5)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMacroItem(String label, String value, Color color, double progress) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        ),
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

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  category,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (catCal > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.cardSolidLight,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Text(
                        '${catCal.round()} kcal • ${catP.round()}g P',
                        style: const TextStyle(fontSize: 11, color: AppColors.accent, fontWeight: FontWeight.w700, fontFamily: 'monospace'),
                      ),
                    ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.textPrimary, size: 20),
                    visualDensity: VisualDensity.compact,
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
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                ),
                Text(
                  '${entry.servingSize} • ${entry.calories.round()} kcal • P: ${entry.protein.round()}g C: ${entry.carbs.round()}g F: ${entry.fat.round()}g',
                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted, fontFamily: 'monospace'),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 16, color: AppColors.textMuted),
            visualDensity: VisualDensity.compact,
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
      Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 560),
          padding: EdgeInsets.fromLTRB(22, 22, 22, MediaQuery.of(context).viewInsets.bottom + 22),
          decoration: const BoxDecoration(
            color: AppColors.panel,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            border: Border(top: BorderSide(color: AppColors.borderLight)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Log Food • $mealType',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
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
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.accent)),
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
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.accent)),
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
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.accent)),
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
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.accent)),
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
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.accent)),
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
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.accent)),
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
                  if (name.isEmpty) {
                    Get.snackbar(
                      'Required Field',
                      'Please enter the food or meal name.',
                      snackPosition: SnackPosition.BOTTOM,
                      backgroundColor: Colors.redAccent.withValues(alpha: 0.85),
                      colorText: Colors.white,
                    );
                    return;
                  }
                  final cal = double.tryParse(calCtrl.text);
                  if (cal == null || cal < 0) {
                    Get.snackbar(
                      'Invalid Calories',
                      'Please enter a valid calorie amount.',
                      snackPosition: SnackPosition.BOTTOM,
                      backgroundColor: Colors.redAccent.withValues(alpha: 0.85),
                      colorText: Colors.white,
                    );
                    return;
                  }
                  final p = double.tryParse(proteinCtrl.text) ?? 0.0;
                  final c = double.tryParse(carbsCtrl.text) ?? 0.0;
                  final f = double.tryParse(fatCtrl.text) ?? 0.0;

                  controller.addFood(
                    foodName: name,
                    mealType: mealType,
                    servingSize: servingCtrl.text.trim().isEmpty ? '1 serving' : servingCtrl.text.trim(),
                    calories: cal,
                    protein: p < 0 ? 0 : p,
                    carbs: c < 0 ? 0 : c,
                    fat: f < 0 ? 0 : f,
                  );
                  Get.back();
                },
              ),
            ],
          ),
        ),
      ),
    ),
    isScrollControlled: true,
  );
}
}

