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
    final hPadding = Responsive.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Workout Saved • Overload & PRs', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5)),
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
          final durationMins = (session.durationSeconds / 60).round().clamp(1, 999);
          final unitCtrl = UnitController.to;

          return ResponsiveCenter(
            maxWidth: 760,
            child: ListView(
              padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 16),
              children: [
                // Top Session Summary Banner
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.cardSolid,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.emerald.withValues(alpha: 0.6)),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.check_circle_rounded, color: AppColors.emerald, size: 40),
                      const SizedBox(height: 8),
                      const Text(
                        'WORKOUT SAVED',
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, letterSpacing: 1.4, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        session.name,
                        style: const TextStyle(fontSize: 13.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                        textAlign: TextAlign.center,
                      ),
                      if (summary.prCount > 0) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.amber.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.amber.withValues(alpha: 0.6)),
                          ),
                          child: Text(
                            '🏆 ${summary.prCount} NEW PERSONAL RECORD${summary.prCount > 1 ? 'S' : ''} ACHIEVED',
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: AppColors.amber),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      const Divider(color: AppColors.borderLight, height: 1),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(child: _metricCol('VOLUME', unitCtrl.formatWeight(session.totalVolume), AppColors.cyan)),
                          Expanded(child: _metricCol('SETS', '${session.totalCompletedSets}', AppColors.emerald)),
                          Expanded(child: _metricCol('REPS', '${session.totalCompletedReps}', AppColors.accent)),
                          Expanded(child: _metricCol('DURATION', '${durationMins}m', AppColors.textPrimary)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                const Text(
                  'PROGRESSIVE OVERLOAD & PR CHECK',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.1, color: AppColors.textMuted),
                ),
                const SizedBox(height: 10),

                ...summary.exerciseAnalyses.map((a) {
                  Color accentColor;
                  switch (a.direction) {
                    case OverloadDirection.improved:
                      accentColor = AppColors.emerald;
                      break;
                    case OverloadDirection.regressed:
                      accentColor = AppColors.coral;
                      break;
                    case OverloadDirection.maintained:
                      accentColor = AppColors.cyan;
                      break;
                    case OverloadDirection.baseline:
                      accentColor = AppColors.accent;
                      break;
                  }

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: AppColors.cardSolid,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: a.isPr ? AppColors.amber.withValues(alpha: 0.7) : accentColor.withValues(alpha: 0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                a.exerciseName,
                                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                              ),
                            ),
                            Text(
                              a.equipmentType,
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Main Overload Indicator Banner
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: accentColor.withValues(alpha: 0.4)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                a.headlineIndicator,
                                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: accentColor),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                a.statusText,
                                style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),

                        // New PR Badges
                        if (a.isPr) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              if (a.isWeightPr) _prBadge('NEW WEIGHT PR: ${unitCtrl.formatWeight(a.currentMaxWeight)}'),
                              if (a.is1rmPr) _prBadge('NEW EST. 1RM PR: ${unitCtrl.formatWeight(a.currentEstimated1rm)}'),
                              if (a.isRepPr) _prBadge('NEW REP PR: ${a.currentBestSetReps} reps (prev ${a.previousBestSetReps})'),
                            ],
                          ),
                        ],

                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 14,
                          runSpacing: 6,
                          children: [
                            Text(
                              'Max: ${unitCtrl.formatWeight(a.currentMaxWeight)}${a.previousMaxWeight > 0 ? " (prev ${unitCtrl.formatWeight(a.previousMaxWeight)})" : ""}',
                              style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                            ),
                            Text(
                              'Volume: ${unitCtrl.formatWeight(a.currentVolume)}${a.previousVolume > 0 ? " (prev ${unitCtrl.formatWeight(a.previousVolume)})" : ""}',
                              style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                            ),
                            Text(
                              'Est. 1RM: ${unitCtrl.formatWeight(a.currentEstimated1rm)}',
                              style: const TextStyle(fontSize: 11.5, color: AppColors.cyan, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),

                const SizedBox(height: 10),
                CustomButton(
                  text: 'DONE & CONTINUE',
                  icon: Icons.check_rounded,
                  onPressed: () => Get.back(),
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _prBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.amber.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.amber.withValues(alpha: 0.5)),
      ),
      child: Text(
        '🏆 $text',
        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: AppColors.amber),
      ),
    );
  }

  Widget _metricCol(String label, String value, Color color) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color)),
        ),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
      ],
    );
  }
}
