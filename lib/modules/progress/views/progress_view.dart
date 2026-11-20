import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../controllers/progress_controller.dart';
import '../../../data/models/body_weight_model.dart';

class ProgressView extends GetView<ProgressController> {
  const ProgressView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value && controller.weightLogs.isEmpty) {
            return const Center(child: CircularProgressIndicator(color: AppColors.accent));
          }

          final profile = controller.profile.value;
          final goal = controller.goal.value;
          final currentWeight = profile?.currentWeight ?? 0.0;
          final targetWeight = profile?.targetWeight ?? 0.0;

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
                            'ANALYTICS & PROGRESS',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Track body weight, volume & consistency',
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                      IconButton(
                        onPressed: () => _showLogWeightDialog(context),
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.green.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.green.withValues(alpha: 0.4)),
                          ),
                          child: const Icon(Icons.add_rounded, color: AppColors.green, size: 22),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // KPI Stats Grid
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: GlassCard(
                          padding: const EdgeInsets.all(16),
                          borderColor: AppColors.borderLight,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('CURRENT WEIGHT', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textMuted, letterSpacing: 0.8)),
                              const SizedBox(height: 4),
                              Text('${currentWeight > 0 ? currentWeight.toStringAsFixed(1) : "--"} kg', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                              if (targetWeight > 0)
                                Text('Target: ${targetWeight.toStringAsFixed(1)} kg', style: const TextStyle(fontSize: 11, color: AppColors.cyan)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GlassCard(
                          padding: const EdgeInsets.all(16),
                          borderColor: AppColors.borderLight,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('WORKOUT VOLUME', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textMuted, letterSpacing: 0.8)),
                              const SizedBox(height: 4),
                              Text('${(controller.totalLifetimeVolume / 1000).toStringAsFixed(1)}t', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.green)),
                              Text('${controller.workoutSessions.length} sessions logged', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Weekly Consistency Card
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                sliver: SliverToBoxAdapter(
                  child: GlassCard(
                    padding: const EdgeInsets.all(18),
                    borderColor: AppColors.accent.withValues(alpha: 0.3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Weekly Workout Consistency',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                            ),
                            Text(
                              '${(controller.weeklyConsistencyRate * 100).round()}%',
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.accentLight),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: controller.weeklyConsistencyRate,
                            backgroundColor: AppColors.cardSolidLight,
                            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accentLight),
                            minHeight: 8,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Goal: ${goal?.weeklyWorkoutDays ?? 4} training sessions per week for ${goal?.goalType ?? "fitness"}',
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Weight Trend Chart Card
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                sliver: SliverToBoxAdapter(
                  child: GlassCard(
                    padding: const EdgeInsets.all(18),
                    borderColor: AppColors.borderLight,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Body Weight Progression',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                            ),
                            TextButton.icon(
                              onPressed: () => _showLogWeightDialog(context),
                              icon: const Icon(Icons.add, size: 14, color: AppColors.cyan),
                              label: const Text('Log Weight', style: TextStyle(color: AppColors.cyan, fontSize: 12)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 200,
                          child: controller.weightLogs.length < 2
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: const [
                                      Icon(Icons.show_chart_rounded, size: 36, color: AppColors.textMuted),
                                      SizedBox(height: 8),
                                      Text('Log at least 2 weight records to display chart.', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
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

              // Weight History Logs List
              if (controller.weightLogs.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  sliver: SliverToBoxAdapter(
                    child: const Text(
                      'RECENT WEIGHT ENTRIES',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: AppColors.textSecondary),
                    ),
                  ),
                ),

              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final reversed = controller.weightLogs.reversed.toList();
                      final log = reversed[index];
                      final dateStr = DateFormat('MMM d, y').format(log.logDate);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.cardSolidLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.borderLight.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(dateStr, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                            Text('${log.weight.toStringAsFixed(1)} kg', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                          ],
                        ),
                      );
                    },
                    childCount: controller.weightLogs.length.clamp(0, 5),
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildWeightLineChart(List<BodyWeightLog> logs) {
    final spots = <FlSpot>[];
    for (int i = 0; i < logs.length; i++) {
      spots.add(FlSpot(i.toDouble(), logs[i].weight));
    }

    double minWeight = logs.first.weight;
    double maxWeight = logs.first.weight;
    for (var l in logs) {
      if (l.weight < minWeight) minWeight = l.weight;
      if (l.weight > maxWeight) maxWeight = l.weight;
    }

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => FlLine(color: AppColors.borderLight.withValues(alpha: 0.3), strokeWidth: 0.8),
        ),
        titlesData: FlTitlesData(
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              getTitlesWidget: (val, meta) => Text('${val.toInt()}', style: const TextStyle(color: AppColors.textMuted, fontSize: 10)),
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
            color: AppColors.cyan,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.cyan.withValues(alpha: 0.15),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Log Body Weight', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              const SizedBox(height: 16),
              TextField(
                controller: weightCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Weight (kg)',
                  hintText: 'e.g. 74.5',
                  filled: true,
                  fillColor: AppColors.cardSolidLight,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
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
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.green),
                    onPressed: () {
                      final val = double.tryParse(weightCtrl.text);
                      if (val != null && val > 20) {
                        controller.logWeight(val, DateTime.now(), null);
                        Get.back();
                      }
                    },
                    child: const Text('Save'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
