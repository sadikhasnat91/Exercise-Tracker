import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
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
        title: const Text('Workout History & Progress'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => Get.back(),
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

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          physics: const BouncingScrollPhysics(),
          children: [
            // Exercise Progression Chart Card
            if (distinctExercises.isNotEmpty && selectedExerciseForChart != null) ...[
              GlassCard(
                padding: const EdgeInsets.all(18),
                borderColor: AppColors.cyan.withValues(alpha: 0.4),
                glowColor: AppColors.cyan,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Exercise Strength Trend',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                        DropdownButton<String>(
                          value: selectedExerciseForChart,
                          dropdownColor: AppColors.cardSolid,
                          style: const TextStyle(color: AppColors.cyan, fontSize: 13, fontWeight: FontWeight.bold),
                          underline: const SizedBox.shrink(),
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
                      ],
                    ),
                    const SizedBox(height: 14),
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
            spots.add(FlSpot(pointIndex.toDouble(), maxWeight));
            dateLabels.add(DateFormat('M/d').format(s.startedAt));

            if (maxWeight < minW) minW = maxWeight;
            if (maxWeight > maxW) maxW = maxWeight;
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
          getDrawingHorizontalLine: (_) => FlLine(color: AppColors.borderLight.withValues(alpha: 0.2), strokeWidth: 0.8),
        ),
        titlesData: FlTitlesData(
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              getTitlesWidget: (val, _) => Text('${val.toInt()}kg', style: const TextStyle(color: AppColors.textMuted, fontSize: 10)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (val, _) {
                final idx = val.toInt();
                if (idx >= 0 && idx < dateLabels.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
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

  Widget _buildHistorySessionCard(WorkoutSession session) {
    final dateFormat = DateFormat('EEE, MMM d, y • h:mm a');
    final formattedDate = dateFormat.format(session.startedAt);
    final durationMins = (session.durationSeconds / 60).round();
    final volume = session.totalVolume;

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      borderColor: AppColors.borderLight,
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(top: 12),
        title: Text(
          session.name,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(formattedDate, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.green.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '${durationMins}m',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.green),
          ),
        ),
        children: [
          // Stat chips
          Row(
            children: [
              _buildStatChip(Icons.fitness_center_rounded, '${volume.toStringAsFixed(0)} kg Volume'),
              const SizedBox(width: 8),
              _buildStatChip(Icons.repeat_rounded, '${session.totalCompletedSets} Sets'),
              const SizedBox(width: 8),
              _buildStatChip(Icons.list_alt_rounded, '${session.exercises.length} Exercises'),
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
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.accentLight),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: ex.sets.map((s) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: s.isCompleted ? AppColors.cardSolidLight : AppColors.cardSolid,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: s.isCompleted ? AppColors.green.withValues(alpha: 0.4) : AppColors.borderLight,
                          ),
                        ),
                        child: Text(
                          'S${s.setNumber}: ${s.weight.toStringAsFixed(s.weight.truncateToDouble() == s.weight ? 0 : 1)}kg × ${s.reps}',
                          style: TextStyle(
                            fontSize: 11,
                            color: s.isCompleted ? AppColors.textPrimary : AppColors.textMuted,
                            fontWeight: s.isCompleted ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildStatChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.cardSolidLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.accentLight),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
