import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/controllers/unit_controller.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/custom_button.dart';
import '../controllers/workout_controller.dart';

class WorkoutSummaryView extends GetView<WorkoutController> {
  const WorkoutSummaryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text(
          'Workout Summary',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, letterSpacing: 0.5),
        ),
        backgroundColor: AppColors.panel,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          const Center(child: UnitSelectorPill()),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.close_rounded, color: AppColors.textPrimary),
            onPressed: () => Get.back(),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(color: AppColors.borderLight, height: 1),
        ),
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

          final hPadding = Responsive.horizontalPadding(context);

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 16),
            physics: const BouncingScrollPhysics(),
            child: ResponsiveCenter(
              maxWidth: 720,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Celebration Hero Banner
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.emerald.withValues(alpha: 0.5), width: 1.2),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F261B),
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.emerald.withValues(alpha: 0.6)),
                          ),
                          child: const Icon(Icons.emoji_events_rounded, size: 36, color: AppColors.emerald),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'WORKOUT COMPLETED',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2.0,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          session.name,
                          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 20),
                        const Divider(color: AppColors.borderLight, height: 1),
                        const SizedBox(height: 18),

                        // Metrics Row
                        Row(
                          children: [
                            Expanded(child: _buildMetricColumn('DURATION', '${durationMins}m', AppColors.accent)),
                            Expanded(child: _buildMetricColumn('SETS', '${session.totalCompletedSets}', AppColors.emerald)),
                            Expanded(child: _buildMetricColumn('VOLUME', UnitController.to.formatWeight(totalVolume), AppColors.cyan)),
                            Expanded(child: _buildMetricColumn('EXERCISES', '${session.exercises.length}', AppColors.textPrimary)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Progressive Overload Highlights Title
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
                        'PROGRESSIVE OVERLOAD ANALYSIS',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // List of Exercise Overload Breakdowns
                  ...summary.exerciseAnalyses.map((analysis) {
                    final isPr = analysis.isPr;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isPr ? AppColors.emerald.withValues(alpha: 0.6) : AppColors.borderLight,
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  analysis.exerciseName,
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: isPr ? const Color(0xFF0F261B) : AppColors.cardSolidLight,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: isPr ? AppColors.emerald.withValues(alpha: 0.6) : AppColors.borderLight,
                                  ),
                                ),
                                child: Text(
                                  analysis.statusText,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                    color: isPr ? AppColors.emerald : AppColors.cyan,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Comparison stats
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Max Weight: ${UnitController.to.formatWeight(analysis.currentMaxWeight)}',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                                  ),
                                  if (analysis.previousMaxWeight > 0) ...[
                                    const Text(' (prev: ', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                                    Text(
                                      UnitController.to.formatWeight(analysis.previousMaxWeight),
                                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                                    ),
                                    const Text(')', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                                  ],
                                ],
                              ),
                              Text(
                                'Total Reps: ${analysis.currentTotalReps}',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                              ),
                            ],
                          ),

                          if (analysis.nextSessionAdvice.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.cardSolidLight,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.borderLight),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.tips_and_updates_rounded, color: AppColors.amber, size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      analysis.nextSessionAdvice,
                                      style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, height: 1.3),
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
            ),
          );
        }),
      ),
    );
  }

  Widget _buildMetricColumn(String label, String value, Color color) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              fontFamily: 'monospace',
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: AppColors.textMuted,
              letterSpacing: 0.8,
            ),
          ),
        ),
      ],
    );
  }
}

