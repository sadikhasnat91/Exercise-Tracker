import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/controllers/unit_controller.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/three_d_muscle_anatomy_viewer.dart';
import '../../../data/models/body_weight_model.dart';
import '../../../routes/app_routes.dart';
import '../controllers/progress_controller.dart';

class ProgressView extends GetView<ProgressController> {
  const ProgressView({super.key});

  @override
  Widget build(BuildContext context) {
    final hPadding = Responsive.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value && controller.workoutSessions.isEmpty && controller.weightLogs.isEmpty) {
            return const Center(child: CircularProgressIndicator(color: AppColors.accent));
          }

          final unitCtrl = UnitController.to;
          final filter = controller.selectedAnalysisFilter.value;

          return ResponsiveCenter(
            maxWidth: 1020,
            child: RefreshIndicator(
              onRefresh: () => controller.loadProgressData(),
              color: AppColors.accent,
              child: ListView(
                padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 14),
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'WORKOUT STATISTICS & GRAPHS',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: AppColors.accent),
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 2),
                            Text(
                              'ANALYSIS',
                              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 0.5, color: AppColors.textPrimary),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Center(child: UnitSelectorPill()),
                          const SizedBox(width: 6),
                          IconButton(
                            tooltip: 'Workout History',
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(4),
                            onPressed: () => Get.toNamed(AppRoutes.workoutHistory),
                            icon: Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: AppColors.cardSolidLight,
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: const Icon(Icons.history_rounded, color: AppColors.textSecondary, size: 18),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Daily / Weekly / Monthly Filter Selector
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.cardSolid,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: ['Daily', 'Weekly', 'Monthly'].map((tab) {
                        final isSel = filter == tab;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => controller.selectedAnalysisFilter.value = tab,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              decoration: BoxDecoration(
                                color: isSel ? AppColors.accent : Colors.transparent,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Text(
                                tab,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: isSel ? FontWeight.w900 : FontWeight.w600,
                                  color: isSel ? const Color(0xFF0C0D12) : AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (controller.errorMessage.value != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.coral.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.coral.withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        controller.errorMessage.value!,
                        style: const TextStyle(color: AppColors.coral, fontSize: 12.5),
                      ),
                    ),

                  // Period-Specific Metrics + Volume Graph
                  if (filter == 'Daily') ...[
                    _buildDailySection(context, unitCtrl),
                  ] else if (filter == 'Weekly') ...[
                    _buildWeeklySection(context, unitCtrl),
                  ] else ...[
                    _buildMonthlySection(context, unitCtrl),
                  ],

                  const SizedBox(height: 14),

                  // 4. Individual Exercise Strength Progression Graph
                  _buildExerciseStrengthGraphCard(unitCtrl),
                  const SizedBox(height: 14),

                  // 5. Overall PR Progression Graph & PR Cards
                  _buildOverallPrSection(unitCtrl),
                  const SizedBox(height: 14),

                  // Weekly 3D Muscle Activation Heatmap
                  _buildMuscleFrequencyCard(),
                  const SizedBox(height: 14),

                  // Body Weight Trend
                  _buildWeightSection(context, unitCtrl),
                  const SizedBox(height: 36),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  // ==========================================
  // A. DAILY ANALYSIS + GRAPH #1
  // ==========================================
  Widget _buildDailySection(BuildContext context, UnitController unitCtrl) {
    final selDate = controller.selectedDailyDate.value;
    final dateLabel = DateFormat('EEE, MMM d, y').format(selDate);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Date Navigation Row
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.cardSolid,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded, color: AppColors.textPrimary),
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(6),
                onPressed: () => controller.selectedDailyDate.value = selDate.subtract(const Duration(days: 1)),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => controller.selectedDailyDate.value = DateTime.now(),
                  child: Text(
                    dateLabel,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded, color: AppColors.textPrimary),
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(6),
                onPressed: () => controller.selectedDailyDate.value = selDate.add(const Duration(days: 1)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 4 Daily KPI Cards
        _buildMetricGrid([
          _MetricItem('DAILY VOLUME', unitCtrl.formatWeight(controller.dailyTotalVolumeKg), AppColors.cyan),
          _MetricItem('EXERCISES DONE', '${controller.dailyExercisesCompleted}', AppColors.emerald),
          _MetricItem('SETS • REPS', '${controller.dailyTotalSets} • ${controller.dailyTotalReps}', AppColors.accent),
          _MetricItem('DURATION', '${controller.dailyDurationMinutes} min', AppColors.amber),
        ]),
        const SizedBox(height: 14),

        // Graph 1: Daily Training Volume (Last 7 Days)
        _buildVolumeBarChartCard(
          title: 'DAILY TRAINING VOLUME (LAST 7 DAYS)',
          subtitle: 'Total weighted tonnage = Sum(Weight × Reps)',
          points: controller.dailyVolumeChartPoints,
          barColor: AppColors.cyan,
          unitCtrl: unitCtrl,
        ),
      ],
    );
  }

  // ==========================================
  // B. WEEKLY ANALYSIS + GRAPH #2 + OVERLOAD HISTORY
  // ==========================================
  Widget _buildWeeklySection(BuildContext context, UnitController unitCtrl) {
    final delta = controller.weeklyVolumeDeltaPct;
    final compStr = controller.previousWeekVolumeKg > 0
        ? '${delta >= 0 ? "+" : ""}${delta.toStringAsFixed(1)}% vs last wk'
        : 'Baseline week';
    final compColor = delta >= 0 ? AppColors.emerald : AppColors.coral;
    final overloadEvents = controller.progressiveOverloadHistory;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildMetricGrid([
          _MetricItem('WEEKLY VOLUME', unitCtrl.formatWeight(controller.weeklyTotalVolumeKg), AppColors.accent),
          _MetricItem('VS LAST WEEK', compStr, compColor),
          _MetricItem('TOTAL SETS', '${controller.weeklyTotalSets}', AppColors.cyan),
          _MetricItem('TOTAL REPS', '${controller.weeklyTotalReps}', AppColors.emerald),
        ]),
        const SizedBox(height: 14),

        // Graph 2: Weekly Training Volume (Last 8 Weeks)
        _buildVolumeBarChartCard(
          title: 'WEEKLY TRAINING VOLUME (8 WEEKS)',
          subtitle: 'Date-aggregated weekly weighted tonnage',
          points: controller.weeklyVolumeChartPoints,
          barColor: AppColors.accent,
          unitCtrl: unitCtrl,
        ),
        const SizedBox(height: 14),

        // Progressive Overload History Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardSolid,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'PROGRESSIVE OVERLOAD HISTORY',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.textPrimary, letterSpacing: 0.6),
              ),
              const SizedBox(height: 2),
              const Text(
                'Actual session-to-session performance changes',
                style: TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
              const SizedBox(height: 12),
              if (overloadEvents.isEmpty)
                const Text(
                  'Complete at least 2 sessions of the same exercise to track progressive overload trends.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                )
              else
                ...overloadEvents.take(6).map((ev) {
                  final color = ev.isRegression ? AppColors.coral : AppColors.emerald;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: AppColors.cardSolidLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: color.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ev.exerciseName,
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                              ),
                              Text(
                                '${DateFormat('MMM d').format(ev.date)} • ${ev.detailText}',
                                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            ev.badgeText,
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: color),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================
  // C. MONTHLY ANALYSIS + GRAPH #3
  // ==========================================
  Widget _buildMonthlySection(BuildContext context, UnitController unitCtrl) {
    final delta = controller.monthlyVolumeDeltaPct;
    final trendStr = controller.previousMonthVolumeKg > 0
        ? '${delta >= 0 ? "+" : ""}${delta.toStringAsFixed(1)}% vs prev mo'
        : 'First active month';
    final trendColor = delta >= 0 ? AppColors.emerald : AppColors.coral;
    final consistencyPct = (controller.monthlyConsistencyRate * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildMetricGrid([
          _MetricItem('MONTHLY VOLUME', unitCtrl.formatWeight(controller.monthlyTotalVolumeKg), AppColors.emerald),
          _MetricItem('MONTHLY TREND', trendStr, trendColor),
          _MetricItem('CONSISTENCY', '$consistencyPct% (${controller.currentMonthSessions.length} sessions)', AppColors.accent),
          _MetricItem('SETS • REPS', '${controller.monthlyTotalSets} • ${controller.monthlyTotalReps}', AppColors.cyan),
        ]),
        const SizedBox(height: 14),

        // Graph 3: Monthly Training Volume (Last 6 Months)
        _buildVolumeBarChartCard(
          title: 'MONTHLY TRAINING VOLUME (6 MONTHS)',
          subtitle: 'Monthly aggregated weighted tonnage & trend',
          points: controller.monthlyVolumeChartPoints,
          barColor: AppColors.emerald,
          unitCtrl: unitCtrl,
        ),
      ],
    );
  }

  Widget _buildMetricGrid(List<_MetricItem> items) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: items.map((item) {
            return Container(
              width: itemWidth,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cardSolid,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.label,
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 0.7),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      item.value,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: item.color),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildVolumeBarChartCard({
    required String title,
    required String subtitle,
    required List<VolumeChartPoint> points,
    required Color barColor,
    required UnitController unitCtrl,
  }) {
    final hasData = points.any((p) => p.volumeKg > 0);
    double maxDisplay = 100;
    for (final p in points) {
      final d = unitCtrl.toDisplay(p.volumeKg);
      if (d > maxDisplay) maxDisplay = d;
    }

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
          Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
          const SizedBox(height: 2),
          Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: !hasData
                ? const Center(
                    child: Text(
                      'No weighted workouts logged in this period yet.',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
                    ),
                  )
                : BarChart(
                    BarChartData(
                      maxY: maxDisplay * 1.2,
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            final pt = points[group.x.toInt()];
                            return BarTooltipItem(
                              '${unitCtrl.formatWeight(pt.volumeKg)}\n${pt.sessionsCount} session(s) • ${pt.setsCount} sets',
                              const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                            );
                          },
                        ),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.borderLight, strokeWidth: 0.7),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 44,
                            getTitlesWidget: (val, _) => Text(
                              val >= 1000 ? '${(val / 1000).toStringAsFixed(1)}k' : '${val.toInt()}',
                              style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 32,
                            getTitlesWidget: (val, _) {
                              final idx = val.toInt();
                              if (idx < 0 || idx >= points.length) return const SizedBox.shrink();
                              return Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  points[idx].label,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 9.5, color: AppColors.textMuted),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: points.asMap().entries.map((e) {
                        final disp = unitCtrl.toDisplay(e.value.volumeKg);
                        return BarChartGroupData(
                          x: e.key,
                          barRods: [
                            BarChartRodData(
                              toY: disp,
                              width: 18,
                              color: barColor,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // GRAPH #4: INDIVIDUAL EXERCISE STRENGTH PROGRESSION
  // ==========================================
  Widget _buildExerciseStrengthGraphCard(UnitController unitCtrl) {
    final exercises = controller.distinctLoggedExercises;
    final selected = controller.selectedStrengthExercise.value;
    final series = controller.strengthSeriesForExercise(selected);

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
          const Text(
            'EXERCISE STRENGTH PROGRESSION',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          const Text(
            'Max weight (Volt) & Est. 1RM (Cyan) over sessions',
            style: TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
          if (exercises.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.cardSolidLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: DropdownButton<String>(
                isExpanded: true,
                value: exercises.contains(selected) ? selected : exercises.first,
                dropdownColor: AppColors.panel,
                underline: const SizedBox.shrink(),
                isDense: true,
                style: const TextStyle(color: AppColors.accent, fontSize: 12.5, fontWeight: FontWeight.bold),
                items: exercises
                    .map(
                      (e) => DropdownMenuItem(
                        value: e,
                        child: Text(e, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) controller.selectedStrengthExercise.value = val;
                },
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: series.isEmpty
                ? const Center(
                    child: Text(
                      'Save workouts in Training to plot exercise strength progression.',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
                      textAlign: TextAlign.center,
                    ),
                  )
                : _buildDualStrengthLineChart(series, unitCtrl),
          ),
        ],
      ),
    );
  }

  Widget _buildDualStrengthLineChart(List<ExerciseStrengthPoint> series, UnitController unitCtrl) {
    final maxSpots = <FlSpot>[];
    final ormSpots = <FlSpot>[];
    double minY = double.infinity;
    double maxY = 0;

    for (int i = 0; i < series.length; i++) {
      final mw = unitCtrl.toDisplay(series[i].maxWeightKg);
      final orm = unitCtrl.toDisplay(series[i].estimated1rmKg);
      maxSpots.add(FlSpot(i.toDouble(), mw));
      ormSpots.add(FlSpot(i.toDouble(), orm));
      if (mw < minY) minY = mw;
      if (orm > maxY) maxY = orm;
      if (mw > maxY) maxY = mw;
    }
    if (minY == double.infinity) minY = 0;

    return LineChart(
      LineChartData(
        minY: (minY - 5).clamp(0, 9999),
        maxY: (maxY + 10).clamp(10, 9999),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.borderLight, strokeWidth: 0.7),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 42,
              getTitlesWidget: (val, _) => Text('${val.toInt()}', style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (val, _) {
                final idx = val.toInt();
                if (idx < 0 || idx >= series.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(series[idx].label, style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: maxSpots,
            isCurved: series.length > 2,
            color: AppColors.accent,
            barWidth: 2.5,
            dotData: const FlDotData(show: true),
          ),
          LineChartBarData(
            spots: ormSpots,
            isCurved: series.length > 2,
            color: AppColors.cyan,
            barWidth: 2.0,
            dashArray: [5, 4],
            dotData: const FlDotData(show: true),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // GRAPH #5: OVERALL PR PROGRESSION & PR BREAKDOWN
  // ==========================================
  Widget _buildOverallPrSection(UnitController unitCtrl) {
    final prPoints = controller.overallPrProgressionPoints;
    final prs = controller.personalRecords;

    double minY = double.infinity;
    double maxY = 0;
    final spots = <FlSpot>[];
    for (int i = 0; i < prPoints.length; i++) {
      final y = unitCtrl.toDisplay(prPoints[i].estimated1rmKg);
      spots.add(FlSpot(i.toDouble(), y));
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
    }
    if (minY == double.infinity) minY = 0;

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
          const Row(
            children: [
              Icon(Icons.emoji_events_rounded, color: AppColors.amber, size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'OVERALL PR PROGRESSION & RECORDS',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          const Text(
            'Cumulative estimated 1RM total across exercises & best lifts',
            style: TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 170,
            child: spots.isEmpty
                ? const Center(
                    child: Text(
                      'No PR milestones recorded yet.',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
                    ),
                  )
                : LineChart(
                    LineChartData(
                      minY: (minY - 10).clamp(0, 99999),
                      maxY: (maxY + 15).clamp(20, 99999),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.borderLight, strokeWidth: 0.7),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 46,
                            getTitlesWidget: (val, _) => Text('${val.toInt()}', style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (val, _) {
                              final idx = val.toInt();
                              if (idx < 0 || idx >= prPoints.length) return const SizedBox.shrink();
                              return Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(prPoints[idx].label, style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
                              );
                            },
                          ),
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: spots.length > 2,
                          color: AppColors.amber,
                          barWidth: 2.5,
                          dotData: const FlDotData(show: true),
                          belowBarData: BarAreaData(
                            show: true,
                            color: AppColors.amber.withValues(alpha: 0.12),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          if (prs.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Divider(color: AppColors.borderLight, height: 1),
            const SizedBox(height: 10),
            ...prs.take(6).map((pr) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.cardSolidLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pr.exerciseName,
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                          ),
                          Text(
                            'Best Set: ${pr.bestSetReps} reps${pr.previousMaxWeightKg > 0 ? " • Prev Max ${unitCtrl.formatWeight(pr.previousMaxWeightKg)}" : ""}',
                            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          unitCtrl.formatWeight(pr.maxWeightKg),
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.amber),
                        ),
                        Text(
                          '1RM: ${unitCtrl.formatWeight(pr.bestEstimated1rmKg)}',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.cyan),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  // ==========================================
  // WEEKLY 3D MUSCLE ACTIVATION HEATMAP
  // ==========================================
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
              const Expanded(
                child: Text(
                  'WEEKLY 3D MUSCLE ACTIVATION',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '$totalSets SETS',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: AppColors.accent),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 540;
              final viewer = ThreeDMuscleAnatomyViewer(mapping: heatmapMapping, height: 220);
              final bars = Column(
                children: splitSets.entries.map((entry) {
                  final ratio = totalSets > 0 ? (entry.value / totalSets).clamp(0.0, 1.0) : 0.0;
                  final col = categoryColors[entry.key] ?? AppColors.accent;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                entry.key,
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text('${entry.value} sets (${(ratio * 100).toInt()}%)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: col)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: ratio,
                            backgroundColor: AppColors.cardSolidLight,
                            valueColor: AlwaysStoppedAnimation<Color>(col),
                            minHeight: 5,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );

              if (isWide) {
                return Row(
                  children: [
                    SizedBox(width: 220, child: viewer),
                    const SizedBox(width: 16),
                    Expanded(child: bars),
                  ],
                );
              }
              return Column(
                children: [
                  viewer,
                  const SizedBox(height: 14),
                  bars,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // ==========================================
  // BODY WEIGHT TREND
  // ==========================================
  Widget _buildWeightSection(BuildContext context, UnitController unitCtrl) {
    final logs = controller.weightLogs;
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
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('BODY WEIGHT TREND', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                    Text('Body mass log over time', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  ],
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  backgroundColor: AppColors.cardSolidLight,
                  foregroundColor: AppColors.textPrimary,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                ),
                onPressed: () => _showLogWeightDialog(context),
                icon: const Icon(Icons.add, size: 14, color: AppColors.accent),
                label: const Text('Log Weight', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 170,
            child: logs.length < 2
                ? const Center(
                    child: Text('Log at least 2 body weight records to view trend chart.', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  )
                : _buildWeightLineChart(logs, unitCtrl),
          ),
        ],
      ),
    );
  }

  Widget _buildWeightLineChart(List<BodyWeightLog> logs, UnitController unitCtrl) {
    final spots = <FlSpot>[];
    double minW = unitCtrl.toDisplay(logs.first.weight);
    double maxW = minW;

    for (int i = 0; i < logs.length; i++) {
      final d = unitCtrl.toDisplay(logs[i].weight);
      spots.add(FlSpot(i.toDouble(), d));
      if (d < minW) minW = d;
      if (d > maxW) maxW = d;
    }

    return LineChart(
      LineChartData(
        minY: (minW - 2).clamp(0, 999),
        maxY: maxW + 2,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.borderLight, strokeWidth: 0.7),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (val, _) => Text('${val.toInt()}', style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (val, _) {
                final idx = val.toInt();
                if (idx < 0 || idx >= logs.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(DateFormat('M/d').format(logs[idx].logDate), style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.accent,
            barWidth: 2.5,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(show: true, color: AppColors.accent.withValues(alpha: 0.08)),
          ),
        ],
      ),
    );
  }

  void _showLogWeightDialog(BuildContext context) {
    final weightCtrl = TextEditingController();
    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.cardSolid,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Log Body Weight', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w800)),
        content: TextField(
          controller: weightCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
          decoration: InputDecoration(
            labelText: 'Weight (${UnitController.to.unitLabelUpper})',
            filled: true,
            fillColor: AppColors.cardSolidLight,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel', style: TextStyle(color: AppColors.textMuted))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: Colors.black),
            onPressed: () {
              final val = double.tryParse(weightCtrl.text);
              if (val == null || val <= 0) return;
              controller.logWeight(UnitController.to.toStorageKg(val), DateTime.now(), null);
              Get.back();
            },
            child: const Text('Save', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

class _MetricItem {
  final String label;
  final String value;
  final Color color;

  const _MetricItem(this.label, this.value, this.color);
}
