import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/services/supabase_service.dart';
import '../../../routes/app_routes.dart';
import '../controllers/profile_controller.dart';

class ProfileView extends GetView<ProfileController> {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final isConnected = SupabaseService().isConnected;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value && controller.profile.value == null) {
            return const Center(child: CircularProgressIndicator(color: AppColors.accent));
          }

          final p = controller.profile.value;
          final g = controller.goal.value;

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                const Text(
                  'PROFILE & GOALS',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Manage your transformation metrics & settings',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 18),

                // User Identity Card
                GlassCard(
                  padding: const EdgeInsets.all(20),
                  borderColor: AppColors.accent.withValues(alpha: 0.4),
                  glowColor: AppColors.accent,
                  child: Row(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: const BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            (p?.fullName ?? 'A')[0].toUpperCase(),
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p?.fullName ?? 'Athlete',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                            ),
                            Text(
                              p?.email ?? 'athlete@fitlog.app',
                              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.accent.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${p?.experienceLevel ?? "Intermediate"} Level',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.accentLight),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Supabase Sync Status Card
                GlassCard(
                  padding: const EdgeInsets.all(14),
                  borderColor: AppColors.borderLight,
                  child: Row(
                    children: [
                      Icon(
                        isConnected ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                        color: isConnected ? AppColors.green : AppColors.amber,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isConnected ? 'Supabase PostgreSQL Cloud Synced' : 'Offline / Local Persistence Mode',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: isConnected ? AppColors.green : AppColors.amber,
                              ),
                            ),
                            Text(
                              isConnected ? 'All workouts, nutrition & AI data backed up to cloud' : 'Data is saved permanently on device storage',
                              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Primary Goal Selection Card
                GlassCard(
                  padding: const EdgeInsets.all(18),
                  borderColor: AppColors.cyan.withValues(alpha: 0.3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Primary Fitness Goal',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          'Muscle Gain',
                          'Fat Loss',
                          'Body Recomposition',
                          'Strength Improvement',
                          'General Fitness',
                        ].map((goalOption) {
                          final isSelected = g?.goalType == goalOption;
                          return ChoiceChip(
                            label: Text(goalOption),
                            selected: isSelected,
                            selectedColor: AppColors.cyan,
                            backgroundColor: AppColors.cardSolidLight,
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.white : AppColors.textSecondary,
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                            onSelected: (val) {
                              if (val) controller.updateGoalType(goalOption);
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildGoalMetric('Target Calories', '${g?.targetCalories ?? 2200} kcal'),
                          _buildGoalMetric('Target Protein', '${g?.targetProtein.round() ?? 140}g'),
                          _buildGoalMetric('Weekly Target', '${g?.weeklyWorkoutDays ?? 4} Days'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Body Metrics Card
                GlassCard(
                  padding: const EdgeInsets.all(18),
                  borderColor: AppColors.borderLight,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Physical Metrics',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                          ),
                          TextButton(
                            onPressed: () => _showEditMetricsDialog(context),
                            child: const Text('Edit', style: TextStyle(color: AppColors.cyan, fontSize: 13)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildMetricItem('HEIGHT', '${p?.height?.toStringAsFixed(0) ?? "--"} cm'),
                          _buildMetricItem('WEIGHT', '${p?.currentWeight?.toStringAsFixed(1) ?? "--"} kg'),
                          _buildMetricItem('TARGET', '${p?.targetWeight?.toStringAsFixed(1) ?? "--"} kg'),
                          _buildMetricItem('AGE', '${p?.age ?? "--"} yrs'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Shortcuts: Gym Reminders
                GlassCard(
                  padding: const EdgeInsets.all(16),
                  borderColor: AppColors.borderLight,
                  onTap: () => Get.toNamed(AppRoutes.reminders),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.orange.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.alarm_rounded, color: AppColors.orange, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'Gym Time Reminders',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                            ),
                            Text(
                              'Set scheduled local push notifications for training days',
                              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.textMuted),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Logout Button
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.coral,
                    side: const BorderSide(color: AppColors.coral),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: controller.logout,
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('SIGN OUT', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                ),
                const SizedBox(height: 100),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildGoalMetric(String label, String value) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.accentLight)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
      ],
    );
  }

  Widget _buildMetricItem(String label, String value) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textMuted, letterSpacing: 0.8)),
      ],
    );
  }

  void _showEditMetricsDialog(BuildContext context) {
    final p = controller.profile.value;
    final heightCtrl = TextEditingController(text: p?.height != null ? p!.height!.toStringAsFixed(0) : '178');
    final weightCtrl = TextEditingController(text: p?.currentWeight != null ? p!.currentWeight!.toStringAsFixed(1) : '75');
    final targetWeightCtrl = TextEditingController(text: p?.targetWeight != null ? p!.targetWeight!.toStringAsFixed(1) : '80');
    final ageCtrl = TextEditingController(text: p?.age != null ? '${p!.age}' : '24');

    Get.dialog(
      Dialog(
        backgroundColor: AppColors.cardSolid,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Update Physical Metrics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: heightCtrl,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        labelText: 'Height (cm)',
                        filled: true,
                        fillColor: AppColors.cardSolidLight,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: ageCtrl,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        labelText: 'Age',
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
                      controller: weightCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        labelText: 'Weight (kg)',
                        filled: true,
                        fillColor: AppColors.cardSolidLight,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: targetWeightCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        labelText: 'Target (kg)',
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
                text: 'SAVE METRICS',
                onPressed: () {
                  final h = double.tryParse(heightCtrl.text) ?? 175;
                  final w = double.tryParse(weightCtrl.text) ?? 70;
                  final tw = double.tryParse(targetWeightCtrl.text) ?? 75;
                  final a = int.tryParse(ageCtrl.text) ?? 25;

                  controller.updateStats(
                    height: h,
                    currentWeight: w,
                    targetWeight: tw,
                    age: a,
                  );
                  Get.back();
                },
                height: 46,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

