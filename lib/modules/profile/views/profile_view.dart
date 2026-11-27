import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/controllers/unit_controller.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/services/supabase_service.dart';
import '../../../data/models/body_weight_model.dart';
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

                  // Supabase Sync Status Card (Live Dual-Database Sync Indicator)
                  Obx(() {
                    final local = SupabaseService().localStorage;
                    final pending = local.pendingCount.value;
                    final syncing = local.isSyncing.value;
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () async {
                        final count = await SupabaseService().syncPendingOperations();
                        Get.snackbar(
                          'Cloud Sync',
                          count > 0
                              ? 'Synchronized $count pending changes to Supabase.'
                              : (isConnected ? 'All local & cloud records are up to date.' : 'Running in offline cache mode.'),
                          snackPosition: SnackPosition.BOTTOM,
                          backgroundColor: Colors.green.withValues(alpha: 0.85),
                          colorText: Colors.white,
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              syncing
                                  ? Icons.sync_rounded
                                  : isConnected
                                      ? Icons.cloud_done_rounded
                                      : Icons.cloud_off_rounded,
                              color: pending > 0
                                  ? AppColors.amber
                                  : (isConnected ? AppColors.emerald : AppColors.amber),
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    syncing
                                        ? 'Synchronizing with Supabase...'
                                        : isConnected
                                            ? (pending > 0 ? 'Supabase Connected ($pending pending)' : 'Supabase PostgreSQL Cloud Synced')
                                            : 'Offline / Local Persistence Mode',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: pending > 0 ? AppColors.amber : (isConnected ? AppColors.emerald : AppColors.amber),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    isConnected
                                        ? 'Tap to sync • Local cache + Cloud RLS active'
                                        : 'Data is saved permanently on device storage',
                                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.refresh_rounded, size: 18, color: AppColors.textMuted),
                          ],
                        ),
                      ),
                    );
                  }),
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
                        if (p?.height != null && p?.currentWeight != null && p!.height! > 0 && p.currentWeight! > 0) ...[
                          const SizedBox(height: 12),
                          const Divider(color: AppColors.borderLight, height: 1),
                          const SizedBox(height: 10),
                          Builder(builder: (context) {
                            final hM = p.height! / 100.0;
                            final bmi = p.currentWeight! / (hM * hM);
                            String cat = 'Normal Weight';
                            Color col = AppColors.emerald;
                            if (bmi < 18.5) {
                              cat = 'Lean';
                              col = AppColors.cyan;
                            } else if (bmi >= 25 && bmi < 30) {
                              cat = 'Overweight / Muscular';
                              col = AppColors.amber;
                            } else if (bmi >= 30) {
                              cat = 'High Mass';
                              col = AppColors.coral;
                            }
                            return Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      const Icon(Icons.analytics_outlined, size: 14, color: AppColors.textMuted),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          'BMI: ${bmi.toStringAsFixed(1)}',
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                                  decoration: BoxDecoration(
                                    color: col.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: col.withValues(alpha: 0.5)),
                                  ),
                                  child: Text(cat, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: col)),
                                ),
                              ],
                            );
                          }),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Body Weight Trend & History Graph Card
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
                            Expanded(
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
                                  const Flexible(
                                    child: Text(
                                      'WEIGHT PROGRESSION GRAPH',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.1,
                                        color: AppColors.textPrimary,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                backgroundColor: AppColors.cardSolidLight,
                                foregroundColor: AppColors.accent,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: () => _showQuickLogWeightDialog(context),
                              icon: const Icon(Icons.add, size: 14),
                              label: const Text('Log Weight', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Chronological body weight tracking and progressive curve',
                          style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 190,
                          child: controller.weightLogs.length < 2
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: AppColors.cardSolidLight,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: AppColors.border),
                                        ),
                                        child: const Icon(Icons.show_chart_rounded, size: 24, color: AppColors.textMuted),
                                      ),
                                      const SizedBox(height: 8),
                                      const Text(
                                        'Log at least 2 weight records to render trend graph.',
                                        style: TextStyle(color: AppColors.textMuted, fontSize: 11),
                                      ),
                                      const SizedBox(height: 10),
                                      ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.accent,
                                          foregroundColor: const Color(0xFF0C0D12),
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                        ),
                                        onPressed: () => _showQuickLogWeightDialog(context),
                                        icon: const Icon(Icons.add_rounded, size: 14),
                                        label: const Text('Add Weight Entry', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                                      ),
                                    ],
                                  ),
                                )
                              : _buildProfileWeightChart(controller.weightLogs),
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
                        Expanded(
                          child: Row(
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
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Weight Display Unit',
                                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      'Switch between Kilograms and Pounds',
                                      style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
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

  void _showQuickLogWeightDialog(BuildContext context) {
    final curW = controller.profile.value?.currentWeight;
    final displayDefault = curW != null
        ? UnitController.to.toDisplay(curW).toStringAsFixed(1)
        : (UnitController.to.isKg ? '75.0' : '165.0');
    final weightCtrl = TextEditingController(text: displayDefault);
    final notesCtrl = TextEditingController();
    DateTime selectedDate = DateTime.now();

    Get.dialog(
      StatefulBuilder(
        builder: (context, setDlgState) {
          return Dialog(
            backgroundColor: AppColors.panel,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.borderLight),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Log Body Weight',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                          ),
                          const Center(child: UnitSelectorPill()),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: weightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        decoration: InputDecoration(
                          labelText: 'Body Weight (${UnitController.to.unitLabelUpper})',
                          prefixIcon: const Icon(Icons.scale_rounded, color: AppColors.accent),
                          filled: true,
                          fillColor: AppColors.cardSolidLight,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.accent)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(2023),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            setDlgState(() => selectedDate = picked);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.cardSolidLight,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.borderLight),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Date: ${DateFormat('EEE, MMM d, yyyy').format(selectedDate)}',
                                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                              ),
                              const Icon(Icons.calendar_today_rounded, size: 16, color: AppColors.accent),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: notesCtrl,
                        style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
                        decoration: InputDecoration(
                          hintText: 'Notes (e.g. morning fasted weigh-in)',
                          hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                          prefixIcon: const Icon(Icons.notes_rounded, color: AppColors.textMuted, size: 18),
                          filled: true,
                          fillColor: AppColors.cardSolidLight,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.accent)),
                        ),
                      ),
                      const SizedBox(height: 20),
                      CustomButton(
                        text: 'RECORD WEIGHT ENTRY',
                        icon: Icons.check_circle_rounded,
                        onPressed: () {
                          final input = double.tryParse(weightCtrl.text);
                          if (input != null && input > 0) {
                            final storageKg = UnitController.to.toStorageKg(input);
                            controller.logNewWeight(
                              storageKg,
                              selectedDate,
                              notesCtrl.text.trim().isNotEmpty ? notesCtrl.text.trim() : null,
                            );
                            Get.back();
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProfileWeightChart(List<BodyWeightLog> logs) {
    final spots = <FlSpot>[];
    for (int i = 0; i < logs.length; i++) {
      spots.add(FlSpot(i.toDouble(), UnitController.to.toDisplay(logs[i].weight)));
    }

    double minWeight = UnitController.to.toDisplay(logs.first.weight);
    double maxWeight = UnitController.to.toDisplay(logs.first.weight);
    for (var l in logs) {
      final disp = UnitController.to.toDisplay(l.weight);
      if (disp < minWeight) minWeight = disp;
      if (disp > maxWeight) maxWeight = disp;
    }

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => const FlLine(color: AppColors.borderLight, strokeWidth: 0.8),
        ),
        titlesData: FlTitlesData(
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 38,
              getTitlesWidget: (val, meta) => Text(
                '${val.toInt()}',
                style: const TextStyle(color: AppColors.textMuted, fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (val, meta) {
                final idx = val.toInt();
                if (idx >= 0 && idx < logs.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      DateFormat('M/d').format(logs[idx].logDate),
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 9.5),
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        minY: (minWeight - 2).clamp(0, 999),
        maxY: maxWeight + 2,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.accent,
            barWidth: 2.5,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) {
                return FlDotCirclePainter(
                  radius: 3.5,
                  color: AppColors.accent,
                  strokeWidth: 1.5,
                  strokeColor: Colors.black,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  AppColors.accent.withValues(alpha: 0.25),
                  AppColors.accent.withValues(alpha: 0.0),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
