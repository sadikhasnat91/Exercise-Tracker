import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/custom_button.dart';
import '../controllers/workout_controller.dart';

class WorkoutSummaryView extends GetView<WorkoutController> {
  const WorkoutSummaryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Workout Summary'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.close_rounded, color: AppColors.textPrimary),
            onPressed: () => Get.back(),
          ),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final summary = controller.lastSummary.value;

          if (summary == null) {
            return const Center(
              child: Text('No workout summary available.', style: TextStyle(color: AppColors.textMuted)),
            );
          }

          final session = summary.session;
          final durationMins = (session.durationSeconds / 60).round();
          final totalVolume = session.totalVolume;

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Celebration Hero Card
                GlassCard(
                  padding: const EdgeInsets.all(22),
                  borderColor: AppColors.green.withValues(alpha: 0.5),
                  glowColor: AppColors.green,
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.green.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.emoji_events_rounded, size: 48, color: AppColors.green),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'WORKOUT COMPLETED! 🎉',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        session.name,
                        style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 20),
                      const Divider(color: AppColors.borderLight, height: 1),
                      const SizedBox(height: 16),

                      // Metrics Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildMetricColumn('DURATION', '${durationMins}m', AppColors.cyan),
                          _buildMetricColumn('SETS', '${session.totalCompletedSets}', AppColors.accentLight),
                          _buildMetricColumn('VOLUME', '${totalVolume.toStringAsFixed(0)} kg', AppColors.amber),
                          _buildMetricColumn('EXERCISES', '${session.exercises.length}', AppColors.green),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Progressive Overload Highlights Title
                const Text(
                  'PROGRESSIVE OVERLOAD ANALYSIS',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),

                // List of Exercise Overload Breakdowns
                ...summary.exerciseAnalyses.map((analysis) {
                  return GlassCard(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    borderColor: analysis.isPr ? AppColors.green.withValues(alpha: 0.5) : AppColors.borderLight,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              analysis.exerciseName,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: analysis.isPr
                                    ? AppColors.green.withValues(alpha: 0.15)
                                    : AppColors.cardSolidLight,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                analysis.statusText,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: analysis.isPr ? AppColors.green : AppColors.cyan,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Comparison stats
                        Row(
                          children: [
                            Text(
                              'Max Weight: ${analysis.currentMaxWeight.toStringAsFixed(1)} kg',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                            if (analysis.previousMaxWeight > 0) ...[
                              const Text(' (prev: ', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                              Text(
                                '${analysis.previousMaxWeight.toStringAsFixed(1)} kg',
                                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                              ),
                              const Text(')', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                            ],
                            const Spacer(),
                            Text(
                              'Total Reps: ${analysis.currentTotalReps}',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ],
                        ),

                        if (analysis.nextSessionAdvice.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.cardSolidLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.tips_and_updates_rounded, color: AppColors.amber, size: 16),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    analysis.nextSessionAdvice,
                                    style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 20),

                // Bottom Done Button
                CustomButton(
                  text: 'DONE & RETURN TO WORKOUTS',
                  icon: Icons.check_rounded,
                  onPressed: () => Get.back(),
                ),
                const SizedBox(height: 30),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildMetricColumn(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textMuted, letterSpacing: 0.8)),
      ],
    );
  }
}

