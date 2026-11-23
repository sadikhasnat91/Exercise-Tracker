import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/controllers/unit_controller.dart';
import '../../../core/utils/responsive.dart';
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
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value && controller.profile.value == null) {
            return const Center(child: CircularProgressIndicator(color: AppColors.accent));
          }

          final p = controller.profile.value;
          final g = controller.goal.value;
          final hPadding = Responsive.horizontalPadding(context);

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 14),
            physics: const BouncingScrollPhysics(),
            child: ResponsiveCenter(
              maxWidth: 950,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  const Text(
                    'PROFILE & GOALS',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.0,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Athlete identity, metrics & cloud synchronization',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 18),

                  // User Identity Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.borderLight),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: AppColors.cardSolidLight,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.accent, width: 2),
                          ),
                          child: Center(
                            child: Text(
                              (p?.fullName ?? 'A')[0].toUpperCase(),
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.accent),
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
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                              ),
                              Text(
                                p?.email ?? 'athlete@fitlog.app',
                                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.cardSolidLight,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: AppColors.borderLight),
                                ),
                                child: Text(
                                  '${p?.experienceLevel ?? "Intermediate"} Level',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.accent),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Supabase Sync Status Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.borderLight),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isConnected ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                          color: isConnected ? AppColors.emerald : AppColors.amber,
                          size: 22,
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
                                  color: isConnected ? AppColors.emerald : AppColors.amber,
                                ),
                              ),
                              Text(
                                isConnected ? 'Workouts, nutrition & AI logs backed up in real time' : 'Data is saved permanently on device storage',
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
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'PRIMARY FITNESS GOAL',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.1, color: AppColors.textPrimary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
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
                              selectedColor: AppColors.accent,
                              backgroundColor: AppColors.cardSolidLight,
                              labelStyle: TextStyle(
                                color: isSelected ? AppColors.bg : AppColors.textSecondary,
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                              ),
                              onSelected: (val) {
                                if (val) controller.updateGoalType(goalOption);
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),
                        const Divider(color: AppColors.borderLight, height: 1),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(child: _buildGoalMetric('TARGET CALORIES', '${g?.targetCalories ?? 2200} kcal', AppColors.accent)),
                            Expanded(child: _buildGoalMetric('TARGET PROTEIN', '${g?.targetProtein.round() ?? 140}g', AppColors.cyan)),
                            Expanded(child: _buildGoalMetric('WEEKLY DAYS', '${g?.weeklyWorkoutDays ?? 4} Days', AppColors.emerald)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Body Metrics Card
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
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppColors.cyan,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'PHYSICAL METRICS',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.1, color: AppColors.textPrimary),
                                ),
                              ],
                            ),
                            TextButton(
                              onPressed: () => _showEditMetricsDialog(context),
                              child: const Text('EDIT', style: TextStyle(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.8)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(child: _buildMetricItem('HEIGHT', '${p?.height?.toStringAsFixed(0) ?? "--"} cm')),
                            Expanded(child: _buildMetricItem('WEIGHT', p?.currentWeight != null ? UnitController.to.formatWeight(p!.currentWeight!) : '--')),
                            Expanded(child: _buildMetricItem('TARGET', p?.targetWeight != null ? UnitController.to.formatWeight(p!.targetWeight!) : '--')),
                            Expanded(child: _buildMetricItem('AGE', '${p?.age ?? "--"} yrs')),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Weight Unit Selector Preference
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.cardSolid,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.accent.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.fitness_center_rounded, size: 18, color: AppColors.accent),
                            ),
                            const SizedBox(width: 12),
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Weight Display Unit', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                                Text('Switch between Kilograms and Pounds', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                              ],
                            ),
                          ],
                        ),
                        const UnitSelectorPill(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Shortcuts: Gym Reminders
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => Get.toNamed(AppRoutes.reminders),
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
                            child: const Icon(Icons.alarm_rounded, color: AppColors.amber, size: 20),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Gym Time Reminders',
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                ),
                                Text(
                                  'Scheduled device notifications for workout days',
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
                  const SizedBox(height: 24),

                  // Logout Button
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.coral,
                      side: BorderSide(color: AppColors.coral.withValues(alpha: 0.6)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: controller.logout,
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('SIGN OUT', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.0)),
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildGoalMetric(String label, String value, Color color) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              fontFamily: 'monospace',
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 0.8),
          ),
        ),
      ],
    );
  }

  Widget _buildMetricItem(String label, String value) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              fontFamily: 'monospace',
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 0.8),
          ),
        ),
      ],
    );
  }

  void _showEditMetricsDialog(BuildContext context) {
    final p = controller.profile.value;
    final heightCtrl = TextEditingController(text: p?.height != null ? p!.height!.toStringAsFixed(0) : '178');
    final weightCtrl = TextEditingController(
      text: p?.currentWeight != null
          ? UnitController.to.toDisplay(p!.currentWeight!).toStringAsFixed(1)
          : (UnitController.to.isKg ? '75.0' : '165.0'),
    );
    final targetWeightCtrl = TextEditingController(
      text: p?.targetWeight != null
          ? UnitController.to.toDisplay(p!.targetWeight!).toStringAsFixed(1)
          : (UnitController.to.isKg ? '80.0' : '176.0'),
    );
    final ageCtrl = TextEditingController(text: p?.age != null ? '${p!.age}' : '24');

    Get.dialog(
      Dialog(
        backgroundColor: AppColors.panel,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AppColors.borderLight)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Update Physical Metrics', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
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
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.accent)),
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
                          controller: weightCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: const TextStyle(color: AppColors.textPrimary),
                          decoration: InputDecoration(
                            labelText: 'Weight (${UnitController.to.unitLabelUpper})',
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
                          controller: targetWeightCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: const TextStyle(color: AppColors.textPrimary),
                          decoration: InputDecoration(
                            labelText: 'Target (${UnitController.to.unitLabelUpper})',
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
                    text: 'SAVE METRICS',
                    onPressed: () {
                      final h = double.tryParse(heightCtrl.text) ?? 175;
                      final inputW = double.tryParse(weightCtrl.text) ?? 70;
                      final inputTw = double.tryParse(targetWeightCtrl.text) ?? 75;
                      final a = int.tryParse(ageCtrl.text) ?? 25;

                      final storageW = UnitController.to.toStorageKg(inputW);
                      final storageTw = UnitController.to.toStorageKg(inputTw);

                      controller.updateStats(
                        height: h,
                        currentWeight: storageW,
                        targetWeight: storageTw,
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
        ),
      ),
    );
  }
}
