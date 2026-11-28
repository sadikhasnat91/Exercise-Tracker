import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/controllers/unit_controller.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/barbell_plate_calculator_card.dart';
import '../../../core/widgets/perspective_card.dart';
import '../../../core/widgets/animated_counter.dart';
import '../../../core/widgets/three_d_muscle_anatomy_viewer.dart';
import '../../../routes/app_routes.dart';
import '../controllers/progress_controller.dart';
import '../../../data/models/body_weight_model.dart';

class ProgressView extends GetView<ProgressController> {
  const ProgressView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value && controller.weightLogs.isEmpty) {
            return const Center(child: CircularProgressIndicator(color: AppColors.accent));
          }

          final profile = controller.profile.value;
          final goal = controller.goal.value;
          final currentWeight = profile?.currentWeight ?? 0.0;
          final targetWeight = profile?.targetWeight ?? 0.0;
          final hPadding = Responsive.horizontalPadding(context);
          final isWide = Responsive.isWide(context);

          return ResponsiveCenter(
            maxWidth: 1100,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // Header
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(hPadding, 16, hPadding, 10),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'TELEMETRY & ANALYTICS',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.4,
                                  color: AppColors.accent,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              SizedBox(height: 3),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'PROGRESS TRACKER',
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.5,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Center(child: UnitSelectorPill()),
                            const SizedBox(width: 6),
                            IconButton(
                              tooltip: 'Workout History',
                              constraints: const BoxConstraints(),
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              onPressed: () => Get.toNamed(AppRoutes.workoutHistory),
                              icon: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.cardSolidLight,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: const Icon(Icons.history_rounded, color: AppColors.textSecondary, size: 18),
                              ),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: 'Log Weight',
                              constraints: const BoxConstraints(),
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              onPressed: () => _showLogWeightDialog(context),
                              icon: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.accent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.add, color: Color(0xFF0C0D12), size: 18),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // KPI Performance Metric Tiles
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 8),
                  sliver: SliverToBoxAdapter(
                    child: isWide
                        ? Row(
                            children: [
                              Expanded(
                                child: _buildKpiCard(
                                  title: 'BODY WEIGHT',
                                  value: currentWeight > 0 ? UnitController.to.formatWeight(currentWeight) : '--',
                                  subtitle: targetWeight > 0 ? 'Target: ${UnitController.to.formatWeight(targetWeight)}' : 'Baseline active',
                                  valueColor: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildKpiCard(
                                  title: 'TOTAL VOLUME',
                                  value: '${(controller.totalLifetimeVolume / 1000).toStringAsFixed(1)}t',
                                  subtitle: '${controller.workoutSessions.length} sessions completed',
                                  valueColor: AppColors.accent,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildConsistencyCard(goal),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildKpiCard(
                                      title: 'BODY WEIGHT',
                                      value: currentWeight > 0 ? UnitController.to.formatWeight(currentWeight) : '--',
                                      subtitle: targetWeight > 0 ? 'Target: ${UnitController.to.formatWeight(targetWeight)}' : 'Baseline active',
                                      valueColor: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _buildKpiCard(
                                      title: 'TOTAL VOLUME',
                                      value: '${(controller.totalLifetimeVolume / 1000).toStringAsFixed(1)}t',
                                      subtitle: '${controller.workoutSessions.length} sessions completed',
                                      valueColor: AppColors.accent,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              _buildConsistencyCard(goal),
                            ],
                          ),
                  ),
                ),

                // PR Hall of Fame & Strength Milestones
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 6),
                  sliver: SliverToBoxAdapter(
                    child: _buildPrShowcase(context),
                  ),
                ),

                // Interactive Barbell Plate Calculator (Real Gym Utility)
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 6),
                  sliver: const SliverToBoxAdapter(
                    child: BarbellPlateCalculatorCard(),
                  ),
                ),

                // Weekly Muscle Activation Map
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 6),
                  sliver: SliverToBoxAdapter(
                    child: _buildMuscleFrequencyCard(),
                  ),
                ),

                // Weight Progression Line Chart
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 10),
                  sliver: SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.cardSolid,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'BODY WEIGHT TREND',
                                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.textPrimary, letterSpacing: 0.5),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Chronological body mass tracking',
                                      style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  backgroundColor: AppColors.cardSolidLight,
                                  foregroundColor: AppColors.textPrimary,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                ),
                                onPressed: () => _showLogWeightDialog(context),
                                icon: const Icon(Icons.add, size: 14, color: AppColors.accent),
                                label: const Text('Log Entry', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            height: 200,
                            child: controller.weightLogs.length < 2
                                ? Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: AppColors.cardSolidLight,
                                            shape: BoxShape.circle,
                                            border: Border.all(color: AppColors.border),
                                          ),
                                          child: const Icon(Icons.show_chart_rounded, size: 28, color: AppColors.textMuted),
                                        ),
                                        const SizedBox(height: 10),
                                        const Text('Log at least 2 weight records to display trend chart.', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                                      ],
                                    ),
                                  )
                                : _buildWeightLineChart(controller.weightLogs),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Weight Entries History Header
                if (controller.weightLogs.isNotEmpty)
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(hPadding, 14, hPadding, 8),
                    sliver: SliverToBoxAdapter(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'RECENT LOGS',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: AppColors.textMuted),
                          ),
                          Text(
                            '${controller.weightLogs.length} Records',
                            style: const TextStyle(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Recent Weight Entries Table
                if (controller.weightLogs.isNotEmpty)
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: hPadding),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final reversed = controller.weightLogs.reversed.toList();
                          final log = reversed[index];
                          final dateStr = DateFormat('EEE, MMM d').format(log.logDate);
                          
                          // Delta from previous entry
                          String deltaStr = '';
                          Color deltaColor = AppColors.textMuted;
                          if (index + 1 < reversed.length) {
                            final prev = reversed[index + 1];
                            final diff = UnitController.to.toDisplay(log.weight) - UnitController.to.toDisplay(prev.weight);
                            if (diff.abs() >= 0.05) {
                              deltaStr = diff > 0 ? '+${diff.toStringAsFixed(1)}' : diff.toStringAsFixed(1);
                              deltaColor = diff > 0 ? AppColors.amber : AppColors.cyan;
                            }
                          }

                          return Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: AppColors.cardSolid,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.scale_rounded, size: 16, color: AppColors.textMuted),
                                    const SizedBox(width: 10),
                                    Text(dateStr, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                                  ],
                                ),
                                Row(
                                  children: [
                                    if (deltaStr.isNotEmpty) ...[
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: deltaColor.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          deltaStr,
                                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: deltaColor),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                    ],
                                    Text(
                                      UnitController.to.formatWeight(log.weight),
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                        fontFeatures: [FontFeature.tabularFigures()],
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    IconButton(
                                      tooltip: 'Delete Entry',
                                      constraints: const BoxConstraints(),
                                      padding: const EdgeInsets.all(4),
                                      icon: const Icon(Icons.delete_outline_rounded, size: 16, color: AppColors.coral),
                                      onPressed: () => controller.deleteWeightLog(log.id),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                        childCount: controller.weightLogs.length.clamp(0, 8),
                      ),
                    ),
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 90)),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildPrShowcase(BuildContext context) {
    final unitCtrl = UnitController.to;
    final prs = controller.realExercisePrs;

    return PerspectiveCard(
      borderRadius: BorderRadius.circular(16),
      elevation: 10,
      glowColor: AppColors.accent,
      maxTiltAngle: 0.04,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.cardSolid,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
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
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.emoji_events_rounded, color: AppColors.accent, size: 18),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'STRENGTH MILESTONES (1RM)',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.textPrimary, letterSpacing: 0.8),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'Personal records tracked via progressive overload',
                              style: TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.cardSolidLight,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Text(
                    unitCtrl.unitLabelUpper,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.accent),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (prs.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.cardSolidLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Column(
                  children: const [
                    Icon(Icons.emoji_events_outlined, color: AppColors.textMuted, size: 28),
                    SizedBox(height: 8),
                    Text(
                      'No personal records logged yet',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Complete weighted sets in an active workout to record your real PRs automatically.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                  ],
                ),
              )
            else
              LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 500;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: prs.map((pr) {
                    final liftName = pr['lift'] as String;
                    final kgVal = pr['kg'] as double;
                    final dispVal = unitCtrl.toDisplay(kgVal);
                    final color = pr['color'] as Color;
                    final icon = pr['icon'] as IconData;

                    return Container(
                      width: isCompact ? (constraints.maxWidth - 10) / 2 : (constraints.maxWidth - 30) / 4,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.cardSolidLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Icon(icon, size: 16, color: color),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text('PR', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: color)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          AnimatedCounter(
                            value: dispVal,
                            fractionDigits: unitCtrl.isKg ? 1 : 0,
                            suffix: ' ${unitCtrl.unitLabel}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            liftName,
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textMuted),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMuscleFrequencyCard() {
    final splitSets = controller.weeklySplitCategorySets;
    final totalSets = controller.weeklyTotalCompletedSets;
    final heatmapMapping = controller.weeklyMuscleHeatmapMapping;

    final categoryColors = <String, Color>{
      'Push (Chest & Triceps)': AppColors.accent,
      'Pull (Back & Biceps)': AppColors.cyan,
      'Legs (Quads, Hams & Glutes)': AppColors.emerald,
      'Shoulders & Core': AppColors.amber,
    };

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardSolid,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'WEEKLY 3D MUSCLE ACTIVATION',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.textPrimary, letterSpacing: 0.8),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      totalSets > 0
                          ? 'Real-time 3D heatmap from your $totalSets completed sets (last 7 days)'
                          : 'Complete workouts this week to illuminate your 3D muscle heatmap',
                      style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.cardSolidLight,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
                ),
                child: Text(
                  '$totalSets SETS',
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: AppColors.accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 540;
              final viewer = ThreeDMuscleAnatomyViewer(
                mapping: heatmapMapping,
                height: 235,
              );
              final bars = Column(
                children: splitSets.entries.map((entry) {
                  final ratio = totalSets > 0 ? (entry.value / totalSets).clamp(0.0, 1.0) : 0.0;
                  final col = categoryColors[entry.key] ?? AppColors.accent;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildMuscleFrequencyBar(entry.key, entry.value, ratio, col),
                  );
                }).toList(),
              );

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(width: 240, child: viewer),
                    const SizedBox(width: 18),
                    Expanded(child: bars),
                  ],
                );
              }
              return Column(
                children: [
                  viewer,
                  const SizedBox(height: 16),
                  bars,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMuscleFrequencyBar(String name, int setCount, double percent, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                name,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$setCount sets (${(percent * 100).toInt()}%)',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: percent,
            backgroundColor: AppColors.cardSolidLight,
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 5,
          ),
        ),
      ],
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    String? subtitle,
    required Color valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSolid,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 0.8)),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: valueColor,
                letterSpacing: 0.3,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
          ],
        ],
      ),
    );
  }

  Widget _buildConsistencyCard(dynamic goal) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSolid,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'WEEKLY CONSISTENCY',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 0.8),
              ),
              Text(
                '${(controller.weeklyConsistencyRate * 100).round()}%',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.accent),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: controller.weeklyConsistencyRate,
              backgroundColor: AppColors.cardSolidLight,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accent),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Target: ${goal?.weeklyWorkoutDays ?? 4} sessions/week (${goal?.goalType ?? "fitness"})',
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildWeightLineChart(List<BodyWeightLog> logs) {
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
              reservedSize: 42,
              getTitlesWidget: (val, meta) => Text('${val.toInt()}', style: const TextStyle(color: AppColors.textMuted, fontSize: 10, fontWeight: FontWeight.bold)),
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
                    child: Text(DateFormat('M/d').format(logs[idx].logDate), style: const TextStyle(color: AppColors.textMuted, fontSize: 10)),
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
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.accent.withValues(alpha: 0.08),
            ),
          ),
        ],
      ),
    );
  }

  void _showLogWeightDialog(BuildContext context) {
    final weightCtrl = TextEditingController();
    Get.dialog(
      Dialog(
        backgroundColor: AppColors.cardSolid,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Log Body Weight', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                  const SizedBox(height: 6),
                  const Text('Track daily progress against your goal weight.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: weightCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    autofocus: true,
                    style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
                    decoration: InputDecoration(
                      labelText: 'Weight (${UnitController.to.unitLabelUpper})',
                      hintText: UnitController.to.isKg ? 'e.g. 74.5' : 'e.g. 165',
                      filled: true,
                      fillColor: AppColors.cardSolidLight,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Get.back(),
                        child: const Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          foregroundColor: const Color(0xFF0C0D12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () {
                          final val = double.tryParse(weightCtrl.text);
                          if (val == null || val <= 0) {
                            Get.snackbar(
                              'Invalid Weight',
                              'Please enter a valid positive number.',
                              snackPosition: SnackPosition.BOTTOM,
                              backgroundColor: Colors.redAccent.withValues(alpha: 0.85),
                              colorText: Colors.white,
                            );
                            return;
                          }
                          final storageKg = UnitController.to.toStorageKg(val);
                          controller.logWeight(storageKg, DateTime.now(), null);
                          Get.back();
                        },
                        child: const Text('Save Entry', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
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
