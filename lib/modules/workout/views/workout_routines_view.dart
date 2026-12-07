import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/controllers/unit_controller.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/exercise_anatomy_detail_sheet.dart';
import '../../../data/models/workout_session_model.dart';
import '../../../routes/app_routes.dart';
import '../../dashboard/controllers/dashboard_controller.dart';
import '../controllers/workout_controller.dart';
import 'plan_builder_view.dart';
import 'plan_management_view.dart';

class WorkoutRoutinesView extends GetView<WorkoutController> {
  const WorkoutRoutinesView({super.key});

  @override
  Widget build(BuildContext context) {
    final hPadding = Responsive.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value && controller.routines.isEmpty) {
            return const Center(child: CircularProgressIndicator(color: AppColors.accent));
          }

          if (controller.errorMessage.value != null && controller.routines.isEmpty) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(hPadding),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline_rounded, size: 42, color: AppColors.coral),
                    const SizedBox(height: 10),
                    Text(
                      controller.errorMessage.value!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    CustomButton(
                      text: 'RETRY',
                      width: 160,
                      onPressed: () => controller.loadWorkoutData(),
                    ),
                  ],
                ),
              ),
            );
          }

          final activeProgram = controller.activeRoutine;
          final todayStr = DateFormat('EEEE, MMM d').format(DateTime.now()).toUpperCase();
          final session = controller.activeSession.value;

          return ResponsiveCenter(
            maxWidth: 960,
            child: Column(
              children: [
                // 1. Header Bar
                Padding(
                  padding: EdgeInsets.fromLTRB(hPadding, 14, hPadding, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              todayStr,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                                color: AppColors.accent,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'TRAINING',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                                color: AppColors.textPrimary,
                              ),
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
                            tooltip: 'Overall PRs',
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(4),
                            onPressed: () => _showOverallPrsSheet(context),
                            icon: Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: AppColors.cardSolidLight,
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(color: AppColors.amber.withValues(alpha: 0.45)),
                              ),
                              child: const Icon(Icons.emoji_events_outlined, color: AppColors.amber, size: 18),
                            ),
                          ),
                          const SizedBox(width: 4),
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
                ),

                // 2. Active Program Missing Empty State
                if (activeProgram == null)
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(hPadding),
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 460),
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppColors.cardSolid,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.menu_book_rounded, size: 44, color: AppColors.accent),
                              const SizedBox(height: 14),
                              const Text(
                                'No Active Program Selected',
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Create a workout program in Plans and mark it Active. Its scheduled exercises will appear here automatically.',
                                style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 20),
                              CustomButton(
                                text: 'OPEN PLANS NOTEBOOK',
                                icon: Icons.add_rounded,
                                onPressed: () {
                                  if (Get.isRegistered<DashboardController>()) {
                                    Get.find<DashboardController>().changeTab(1);
                                  } else {
                                    Get.to(() => const PlanManagementView());
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                else ...[
                  // 3. Active Program Banner + Day Tabs
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: hPadding),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: AppColors.cardSolid,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(color: AppColors.emerald, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${activeProgram.name} • ${activeProgram.durationWeeks} Weeks',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          TextButton(
                            onPressed: () => Get.to(() => const PlanManagementView()),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Switch', style: TextStyle(color: AppColors.cyan, fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Training Day Selector Tabs
                  if (activeProgram.days.isNotEmpty)
                    SizedBox(
                      height: 38,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsets.symmetric(horizontal: hPadding),
                        itemCount: activeProgram.days.length,
                        itemBuilder: (context, idx) {
                          final day = activeProgram.days[idx];
                          final isSel = controller.selectedDayIndex.value == idx;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
                              onTap: () => controller.selectTrainingDay(idx),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                decoration: BoxDecoration(
                                  color: isSel ? AppColors.accent : AppColors.cardSolid,
                                  borderRadius: BorderRadius.circular(9),
                                  border: Border.all(color: isSel ? AppColors.accent : AppColors.border),
                                ),
                                child: Text(
                                  day.dayName,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
                                    color: isSel ? const Color(0xFF0C0D12) : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                  const SizedBox(height: 8),

                  // Optional Rest Timer Strip
                  if (controller.isRestTimerActive.value)
                    Container(
                      margin: EdgeInsets.symmetric(horizontal: hPadding, vertical: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppColors.cardSolidLight,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.amber.withValues(alpha: 0.6)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.timer_outlined, color: AppColors.amber, size: 16),
                          const SizedBox(width: 8),
                          Text(
                            'REST: ${controller.restSecondsRemaining.value}s',
                            style: const TextStyle(color: AppColors.amber, fontWeight: FontWeight.w900, fontSize: 13),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () => controller.addRestSeconds(30),
                            style: TextButton.styleFrom(minimumSize: Size.zero, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2)),
                            child: const Text('+30s', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                          TextButton(
                            onPressed: controller.stopRestTimer,
                            style: TextButton.styleFrom(minimumSize: Size.zero, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2)),
                            child: const Text('Skip', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                          ),
                        ],
                      ),
                    ),

                  // 4. Scheduled Exercises Log List (Auto-populated from Active Program)
                  Expanded(
                    child: session == null || session.exercises.isEmpty
                        ? Center(
                            child: Padding(
                              padding: EdgeInsets.all(hPadding),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.playlist_add_rounded, size: 42, color: AppColors.textMuted),
                                  const SizedBox(height: 10),
                                  const Text(
                                    'No exercises scheduled for this day',
                                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Add exercises to this day inside Plans and they will load here automatically.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                                  ),
                                  const SizedBox(height: 14),
                                  OutlinedButton.icon(
                                    onPressed: () => Get.to(() => PlanBuilderView(initialRoutine: activeProgram)),
                                    icon: const Icon(Icons.edit_outlined, size: 16, color: AppColors.cyan),
                                    label: const Text('Edit Program in Plans', style: TextStyle(color: AppColors.cyan)),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: EdgeInsets.fromLTRB(hPadding, 6, hPadding, 16),
                            itemCount: session.exercises.length,
                            itemBuilder: (context, exIdx) {
                              return _buildExerciseLogCard(context, session.exercises[exIdx], exIdx);
                            },
                          ),
                  ),

                  // 5. Save Workout Footer Dock
                  if (session != null && session.exercises.isNotEmpty)
                    Container(
                      padding: EdgeInsets.fromLTRB(hPadding, 10, hPadding, 10),
                      decoration: const BoxDecoration(
                        color: AppColors.panel,
                        border: Border(top: BorderSide(color: AppColors.borderLight)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${session.totalCompletedSets} Sets • ${UnitController.to.formatWeight(session.totalVolume)} Vol',
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.cyan),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '${session.completedExercisesCount}/${session.exercises.length} exercises • ${_formatDuration(controller.activeSessionDurationSeconds.value)}',
                                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 165,
                            child: CustomButton(
                              text: controller.isSavingWorkout.value ? 'SAVING...' : 'SAVE WORKOUT',
                              icon: Icons.check_circle_rounded,
                              backgroundColor: AppColors.emerald,
                              textColor: const Color(0xFF0C0D12),
                              height: 44,
                              onPressed: controller.isSavingWorkout.value
                                  ? () {}
                                  : () => controller.finishWorkout(),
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
      ),
    );
  }

  String _formatDuration(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Widget _buildExerciseLogCard(BuildContext context, WorkoutSessionExercise ex, int exIdx) {
    final prev = controller.previousRecords[ex.exerciseName];
    final pr = controller.personalRecords.firstWhereOrNull(
      (p) => p.exerciseKey == ex.exerciseName.trim().toLowerCase(),
    );
    final completedSetsCount = ex.sets.where((s) => s.isCompleted).length;
    final unitCtrl = UnitController.to;
    final isBw = ex.equipmentType.toLowerCase() == 'bodyweight';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardSolid,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: ex.isCompleted ? AppColors.emerald.withValues(alpha: 0.65) : AppColors.border,
          width: ex.isCompleted ? 1.3 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Exercise Header + Mark Completed Toggle
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: InkWell(
                            onTap: () => ExerciseAnatomyDetailSheet.show(
                              context,
                              exerciseName: ex.exerciseName,
                              targetMuscle: ex.targetMuscle,
                            ),
                            child: Text(
                              ex.exerciseName,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.cardSolidLight,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(color: AppColors.borderLight),
                          ),
                          child: Text(
                            ex.equipmentType,
                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.amber),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Program target: ${ex.targetSets} Sets × ${ex.targetReps} Reps • Done: $completedSetsCount/${ex.sets.length}',
                      style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => controller.toggleExerciseCompletion(exIdx),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: ex.isCompleted ? AppColors.emerald.withValues(alpha: 0.18) : AppColors.cardSolidLight,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: ex.isCompleted ? AppColors.emerald : AppColors.borderLight,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        ex.isCompleted ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                        size: 15,
                        color: ex.isCompleted ? AppColors.emerald : AppColors.textMuted,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        ex.isCompleted ? 'Done' : 'Complete',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: ex.isCompleted ? AppColors.emerald : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Previous Performance & PR hint
          if (prev != null || pr != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.cardSolidLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  if (prev != null)
                    Text(
                      'Prev: ${prev.formatSummary(unitCtrl)}',
                      style: const TextStyle(fontSize: 11, color: AppColors.cyan, fontWeight: FontWeight.w600),
                    ),
                  if (pr != null && pr.maxWeightKg > 0)
                    Text(
                      'PR: ${unitCtrl.formatWeight(pr.maxWeightKg)} (Est. 1RM ${unitCtrl.formatWeight(pr.bestEstimated1rmKg)})',
                      style: const TextStyle(fontSize: 11, color: AppColors.amber, fontWeight: FontWeight.w700),
                    ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 10),

          // Table Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              children: [
                const SizedBox(
                  width: 34,
                  child: Text('SET', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted)),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    isBw ? '+WEIGHT (${unitCtrl.unitLabelUpper})' : 'WEIGHT (${unitCtrl.unitLabelUpper})',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted),
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  flex: 2,
                  child: Text(
                    'REPS',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted),
                  ),
                ),
                const SizedBox(width: 8),
                const SizedBox(
                  width: 68,
                  child: Text('DONE', textAlign: TextAlign.center, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted)),
                ),
              ],
            ),
          ),
          const Divider(color: AppColors.borderLight, height: 8),

          // Set Input Rows
          ...ex.sets.asMap().entries.map((entry) {
            final setIdx = entry.key;
            final s = entry.value;
            return _TrainingSetRow(
              key: ValueKey('${s.id}_${unitCtrl.unitLabel}'),
              setLog: s,
              canDelete: ex.sets.length > 1,
              onWeightChanged: (dispWeight) => controller.updateSetWeight(exIdx, setIdx, unitCtrl.toStorageKg(dispWeight)),
              onRepsChanged: (reps) => controller.updateSetReps(exIdx, setIdx, reps),
              onToggleComplete: () => controller.toggleSetCompletion(exIdx, setIdx),
              onDelete: () => controller.removeSet(exIdx, setIdx),
            );
          }),

          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => controller.addSetToExercise(exIdx),
              icon: const Icon(Icons.add_rounded, size: 15, color: AppColors.cyan),
              label: const Text('Add Set', style: TextStyle(fontSize: 12, color: AppColors.cyan, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  void _showOverallPrsSheet(BuildContext context) {
    final unitCtrl = UnitController.to;
    Get.bottomSheet(
      Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.78),
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: AppColors.cardSolid,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          border: Border(top: BorderSide(color: AppColors.borderLight)),
        ),
        child: Obx(() {
          final prs = controller.personalRecords;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.emoji_events_rounded, color: AppColors.amber, size: 22),
                      SizedBox(width: 8),
                      Text(
                        'OVERALL PERSONAL RECORDS',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                    onPressed: () => Get.back(),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Calculated strictly from your saved workout history',
                style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
              ),
              const SizedBox(height: 12),
              if (prs.isEmpty)
                const Expanded(
                  child: Center(
                    child: Text(
                      'No PRs recorded yet. Complete and save a workout first.',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    itemCount: prs.length,
                    itemBuilder: (context, idx) {
                      final pr = prs[idx];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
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
                                Expanded(
                                  child: Text(
                                    pr.exerciseName,
                                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                                  ),
                                ),
                                Text(
                                  pr.equipmentType,
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.amber),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 12,
                              runSpacing: 6,
                              children: [
                                _prChip(
                                  'Max Weight',
                                  unitCtrl.formatWeight(pr.maxWeightKg),
                                  pr.previousMaxWeightKg > 0 ? 'prev ${unitCtrl.formatWeight(pr.previousMaxWeightKg)}' : null,
                                  AppColors.accent,
                                ),
                                _prChip(
                                  'Est. 1RM',
                                  unitCtrl.formatWeight(pr.bestEstimated1rmKg),
                                  pr.previousEstimated1rmKg > 0 ? 'prev ${unitCtrl.formatWeight(pr.previousEstimated1rmKg)}' : null,
                                  AppColors.cyan,
                                ),
                                _prChip(
                                  'Best Set Reps',
                                  '${pr.bestSetReps} reps',
                                  pr.previousBestReps > 0 ? 'prev ${pr.previousBestReps}' : null,
                                  AppColors.emerald,
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          );
        }),
      ),
      isScrollControlled: true,
    );
  }

  Widget _prChip(String label, String current, String? prev, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.cardSolid,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
          const SizedBox(height: 2),
          Text(current, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: color)),
          if (prev != null)
            Text(prev, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _TrainingSetRow extends StatefulWidget {
  final WorkoutSet setLog;
  final bool canDelete;
  final ValueChanged<double> onWeightChanged;
  final ValueChanged<int> onRepsChanged;
  final VoidCallback onToggleComplete;
  final VoidCallback onDelete;

  const _TrainingSetRow({
    super.key,
    required this.setLog,
    required this.canDelete,
    required this.onWeightChanged,
    required this.onRepsChanged,
    required this.onToggleComplete,
    required this.onDelete,
  });

  @override
  State<_TrainingSetRow> createState() => _TrainingSetRowState();
}

class _TrainingSetRowState extends State<_TrainingSetRow> {
  late final TextEditingController _weightCtrl;
  late final TextEditingController _repsCtrl;

  @override
  void initState() {
    super.initState();
    final dispW = UnitController.to.toDisplay(widget.setLog.weight);
    _weightCtrl = TextEditingController(
      text: dispW == 0
          ? '0'
          : (dispW.truncateToDouble() == dispW ? dispW.toStringAsFixed(0) : dispW.toStringAsFixed(1)),
    );
    _repsCtrl = TextEditingController(text: '${widget.setLog.reps}');
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    _repsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.setLog;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      decoration: BoxDecoration(
        color: s.isCompleted ? AppColors.emerald.withValues(alpha: 0.08) : AppColors.cardSolidLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: s.isCompleted ? AppColors.emerald.withValues(alpha: 0.4) : Colors.transparent),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              '#${s.setNumber}',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: s.isCompleted ? AppColors.emerald : AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: SizedBox(
              height: 36,
              child: TextField(
                controller: _weightCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textAlign: TextAlign.center,
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.cardSolid,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: const BorderSide(color: AppColors.border)),
                ),
                onChanged: (val) {
                  final parsed = double.tryParse(val);
                  if (parsed != null) widget.onWeightChanged(parsed);
                },
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 36,
              child: TextField(
                controller: _repsCtrl,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.cardSolid,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: const BorderSide(color: AppColors.border)),
                ),
                onChanged: (val) {
                  final parsed = int.tryParse(val);
                  if (parsed != null) widget.onRepsChanged(parsed);
                },
              ),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 68,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                InkWell(
                  onTap: widget.onToggleComplete,
                  borderRadius: BorderRadius.circular(7),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: s.isCompleted ? AppColors.emerald : AppColors.cardSolid,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: s.isCompleted ? AppColors.emerald : AppColors.borderFocus),
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: s.isCompleted ? Colors.black : AppColors.textMuted,
                    ),
                  ),
                ),
                if (widget.canDelete) ...[
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: widget.onDelete,
                    child: const Icon(Icons.close_rounded, size: 16, color: AppColors.coral),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
