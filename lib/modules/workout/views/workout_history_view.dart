import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/controllers/unit_controller.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/glass_card.dart';
import '../controllers/workout_controller.dart';
import '../../../data/models/workout_session_model.dart';

class WorkoutHistoryView extends StatefulWidget {
  const WorkoutHistoryView({super.key});

  @override
  State<WorkoutHistoryView> createState() => _WorkoutHistoryViewState();
}

class _WorkoutHistoryViewState extends State<WorkoutHistoryView> {
  late final WorkoutController controller = Get.isRegistered<WorkoutController>()
      ? Get.find<WorkoutController>()
      : Get.put(WorkoutController());
  String selectedFilterMuscle = 'All';
  String? selectedExerciseForChart;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text(
          'Workout History',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, letterSpacing: 0.5),
        ),
        backgroundColor: AppColors.panel,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => Get.back(),
        ),
        actions: const [
          Center(child: UnitSelectorPill()),
          SizedBox(width: 12),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(color: AppColors.borderLight, height: 1),
        ),
      ),
      body: Obx(() {
        final sessions = controller.workoutSessions;

        if (sessions.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.history_rounded, size: 64, color: AppColors.textMuted),
                SizedBox(height: 16),
                Text(
                  'No completed workouts yet',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 6),
                Text(
                  'Start and complete your scheduled workout to view session history and progressive overload trends.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
              ],
            ),
          );
        }

        // Collect all distinct exercises logged for progression charting
        final Set<String> distinctExercises = {};
        for (var s in sessions) {
          for (var ex in s.exercises) {
            distinctExercises.add(ex.exerciseName);
          }
        }

        if (selectedExerciseForChart == null && distinctExercises.isNotEmpty) {
          selectedExerciseForChart = distinctExercises.first;
        }

        final hPadding = Responsive.horizontalPadding(context);

        return ResponsiveCenter(
          maxWidth: 1050,
          child: ListView(
            padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 12),
            physics: const BouncingScrollPhysics(),
            children: [
            // Exercise Progression Chart Card
            if (distinctExercises.isNotEmpty && selectedExerciseForChart != null) ...[
              GlassCard(
                padding: const EdgeInsets.all(18),
                borderColor: AppColors.borderLight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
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
                              'STRENGTH PROGRESSION',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.1,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.cardSolidLight,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.borderLight),
                          ),
                          child: DropdownButton<String>(
                            value: selectedExerciseForChart,
                            dropdownColor: AppColors.panel,
                            style: const TextStyle(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.bold),
                            underline: const SizedBox.shrink(),
                            isDense: true,
                            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.accent),
                            items: distinctExercises.map((e) {
                              return DropdownMenuItem(value: e, child: Text(e));
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  selectedExerciseForChart = val;
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 180,
                      child: _buildExerciseTrendChart(sessions, selectedExerciseForChart!),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Section Title
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'PAST SESSIONS (${sessions.length})',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Sessions List
            ...sessions.map((session) => _buildHistorySessionCard(session)),
            const SizedBox(height: 40),
          ],
        ),
      );
      }),
    );
  }

  Widget _buildExerciseTrendChart(List<WorkoutSession> sessions, String exerciseName) {
    // Gather chronological data points for this exercise
    final sortedSessions = List<WorkoutSession>.from(sessions)
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));

    final spots = <FlSpot>[];
    final dateLabels = <String>[];

    int pointIndex = 0;
    double minW = 999;
    double maxW = 0;

    for (var s in sortedSessions) {
      for (var ex in s.exercises) {
        if (ex.exerciseName.toLowerCase() == exerciseName.toLowerCase()) {
          final completed = ex.sets.where((set) => set.isCompleted && set.weight > 0).toList();
          if (completed.isNotEmpty) {
            final maxWeight = completed.fold<double>(0, (prev, set) => set.weight > prev ? set.weight : prev);
            final dispMax = UnitController.to.toDisplay(maxWeight);
            spots.add(FlSpot(pointIndex.toDouble(), dispMax));
            dateLabels.add(DateFormat('M/d').format(s.startedAt));

            if (dispMax < minW) minW = dispMax;
            if (dispMax > maxW) maxW = dispMax;
            pointIndex++;
          }
        }
      }
    }

    if (spots.length < 2) {
      return Center(
        child: Text(
          'Log "$exerciseName" in at least 2 sessions to generate strength curve.',
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
        ),
      );
    }

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(color: AppColors.borderLight.withValues(alpha: 0.5), strokeWidth: 0.8),
        ),
        titlesData: FlTitlesData(
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 48,
              getTitlesWidget: (val, _) => Text('${val.toInt()} ${UnitController.to.unitLabel}', style: const TextStyle(color: AppColors.textMuted, fontSize: 10, fontFamily: 'monospace')),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (val, _) {
                final idx = val.toInt();
                if (idx >= 0 && idx < dateLabels.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(dateLabels[idx], style: const TextStyle(color: AppColors.textMuted, fontSize: 10)),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        minY: (minW - 5).clamp(0, 999),
        maxY: maxW + 5,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.accent,
            barWidth: 2.5,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                radius: 3.5,
                color: AppColors.accent,
                strokeWidth: 2,
                strokeColor: AppColors.bg,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.accent.withValues(alpha: 0.20),
                  AppColors.accent.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistorySessionCard(WorkoutSession session) {
    final dateFormat = DateFormat('EEE, MMM d, y • h:mm a');
    final formattedDate = dateFormat.format(session.startedAt);
    final durationMins = (session.durationSeconds / 60).round();
    final volume = session.totalVolume;

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      borderColor: AppColors.borderLight,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(top: 10),
          title: Text(
            session.name,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(formattedDate, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.cardSolidLight,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.timer_outlined, size: 12, color: AppColors.accent),
                const SizedBox(width: 4),
                Text(
                  '${durationMins}m',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
          children: [
            // Stat chips
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _buildStatChip(Icons.fitness_center_rounded, '${UnitController.to.formatWeight(volume)} Vol'),
                _buildStatChip(Icons.check_circle_outline_rounded, '${session.totalCompletedSets} Sets'),
                _buildStatChip(Icons.format_list_bulleted_rounded, '${session.exercises.length} Exercises'),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(color: AppColors.borderLight, height: 1),
            const SizedBox(height: 10),

            // Exercise breakdown with all sets
            ...session.exercises.map((ex) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ex.exerciseName,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: ex.sets.map((s) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: s.isCompleted ? const Color(0xFF0F261B) : AppColors.cardSolidLight,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: s.isCompleted ? AppColors.emerald.withValues(alpha: 0.5) : AppColors.borderLight,
                            ),
                          ),
                          child: Text(
                            'S${s.setNumber}: ${UnitController.to.formatWeight(s.weight)} × ${s.reps}',
                            style: TextStyle(
                              fontSize: 11,
                              fontFamily: 'monospace',
                              color: s.isCompleted ? AppColors.emerald : AppColors.textMuted,
                              fontWeight: s.isCompleted ? FontWeight.w700 : FontWeight.normal,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.coral,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                ),
                onPressed: () => controller.deleteWorkoutSession(session.id),
                icon: const Icon(Icons.delete_outline_rounded, size: 16),
                label: const Text('Delete Session', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.cardSolidLight,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.accent),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
