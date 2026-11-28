import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/controllers/unit_controller.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/exercise_thumbnail.dart';
import '../../../core/widgets/muscle_map_widget.dart';
import '../../../core/widgets/animated_progress_ring.dart';
import '../../../core/widgets/rest_timer_sheet.dart';
import '../../../core/widgets/exercise_anatomy_detail_sheet.dart';
import '../controllers/workout_controller.dart';
import '../../../data/models/workout_session_model.dart';
import '../../../data/models/workout_routine_model.dart';
import 'dynamic_exercise_builder_sheet.dart';
import 'workout_summary_view.dart';

class ActiveWorkoutView extends GetView<WorkoutController> {
  const ActiveWorkoutView({super.key});

  UnitController get unitController => UnitController.to;

  @override
  Widget build(BuildContext context) {
    final hPadding = Responsive.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.panel,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => _confirmExit(context),
        ),
        title: Obx(() {
          final session = controller.activeSession.value;
          final durationSecs = controller.activeSessionDurationSeconds.value;
          final mins = (durationSecs ~/ 60).toString().padLeft(2, '0');
          final secs = (durationSecs % 60).toString().padLeft(2, '0');

          return Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                session?.name ?? 'Live Session',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 1),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$mins:$secs',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.accent,
                      letterSpacing: 0.5,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          );
        }),
        actions: [
          const Center(child: UnitSelectorPill()),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              style: TextButton.styleFrom(
                backgroundColor: AppColors.green.withValues(alpha: 0.15),
                foregroundColor: AppColors.green,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: const BorderSide(color: AppColors.green, width: 1.0),
                ),
              ),
              onPressed: () => _confirmFinish(context),
              child: const Text(
                'FINISH',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 0.6),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final session = controller.activeSession.value;
          if (session == null) {
            return const Center(
              child: Text('No active workout session.', style: TextStyle(color: AppColors.textMuted)),
            );
          }

          return ResponsiveCenter(
            maxWidth: 850,
            child: Column(
              children: [
                // Live Workout Progress Telemetry Bar
                Builder(builder: (context) {
                  final totalSets = session.exercises.fold<int>(0, (sum, e) => sum + e.sets.length);
                  final completedSets = session.exercises.fold<int>(0, (sum, e) => sum + e.sets.where((s) => s.isCompleted).length);
                  final progress = totalSets > 0 ? (completedSets / totalSets) : 0.0;
                  final totalVol = session.totalVolume;

                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: const BoxDecoration(
                      color: AppColors.cardSolid,
                      border: Border(bottom: BorderSide(color: AppColors.borderLight)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            AnimatedProgressRing(
                              progress: progress,
                              size: 34,
                              strokeWidth: 3.5,
                              centerWidget: Text(
                                '${(progress * 100).toInt()}%',
                                style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900, color: AppColors.accent),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$completedSets OF $totalSets SETS',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: AppColors.textPrimary, letterSpacing: 0.5),
                                ),
                                const Text(
                                  'PROGRESS',
                                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  unitController.formatWeight(totalVol),
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.cyan, letterSpacing: 0.3),
                                ),
                                const Text(
                                  'VOLUME',
                                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppColors.textMuted),
                                ),
                              ],
                            ),
                            const SizedBox(width: 12),
                            IconButton(
                              tooltip: 'Open Rest Timer',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              icon: Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: AppColors.cardSolidLight,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: const Icon(Icons.timer_outlined, size: 16, color: AppColors.amber),
                              ),
                              onPressed: () => RestTimerSheet.show(context),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),

                // Integrated Precision Rest Timer Bar
                Obx(() {
                  if (!controller.isRestTimerActive.value) return const SizedBox.shrink();
                  final remaining = controller.restSecondsRemaining.value;
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    decoration: const BoxDecoration(
                      color: AppColors.cardSolidLight,
                      border: Border(bottom: BorderSide(color: AppColors.amber, width: 1.5)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.timer_outlined, color: AppColors.amber, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'REST: ${remaining}s',
                          style: const TextStyle(
                            color: AppColors.amber,
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                            letterSpacing: 0.5,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const Spacer(),
                        InkWell(
                          onTap: () => controller.addRestSeconds(30),
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.cardSolid,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: const Text(
                              '+30s',
                              style: TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: controller.stopRestTimer,
                          borderRadius: BorderRadius.circular(6),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            child: Text(
                              'Skip',
                              style: TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),

                // Exercises List
                Expanded(
                  child: session.exercises.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: AppColors.cardSolidLight,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: const Icon(Icons.fitness_center_rounded, size: 40, color: AppColors.textMuted),
                              ),
                              const SizedBox(height: 16),
                              const Text('No exercises in this session', style: TextStyle(color: AppColors.textSecondary, fontSize: 16, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 16),
                              CustomButton(
                                text: 'Add First Exercise',
                                width: 200,
                                onPressed: () => _openExercisePicker(context),
                                icon: Icons.add,
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 12),
                          itemCount: session.exercises.length,
                          itemBuilder: (context, exIdx) {
                            final ex = session.exercises[exIdx];
                            return _buildExerciseCard(context, ex, exIdx);
                          },
                        ),
                ),

                // Bottom Action Dock
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: AppColors.panel,
                    border: Border(top: BorderSide(color: AppColors.borderLight)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            side: const BorderSide(color: AppColors.borderFocus),
                            backgroundColor: AppColors.cardSolid,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () => _openExercisePicker(context),
                          icon: const Icon(Icons.add, size: 18, color: AppColors.accent),
                          label: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Add Exercise', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: CustomButton(
                          text: 'COMPLETE',
                          icon: Icons.check_circle_rounded,
                          backgroundColor: AppColors.green,
                          textColor: const Color(0xFF0C0D12),
                          onPressed: () => _confirmFinish(context),
                          height: 48,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildExerciseCard(BuildContext context, WorkoutSessionExercise ex, int exIdx) {
    final prev = controller.previousRecords[ex.exerciseName];
    final isSmall = Responsive.isSmallMobile(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSolid,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Thumbnail + Name + Muscle Badge + Muscle Map + Options
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () {
                  ExerciseAnatomyDetailSheet.show(
                    context,
                    exerciseName: ex.exerciseName,
                    targetMuscle: ex.targetMuscle,
                  );
                },
                child: ExerciseThumbnail(
                  exerciseName: ex.exerciseName,
                  targetMuscle: ex.targetMuscle ?? 'General',
                  width: 52,
                  height: 52,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    ExerciseAnatomyDetailSheet.show(
                      context,
                      exerciseName: ex.exerciseName,
                      targetMuscle: ex.targetMuscle,
                    );
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ex.exerciseName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.cardSolidLight,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: AppColors.borderLight),
                              ),
                              child: Text(
                                ex.targetMuscle?.toUpperCase() ?? 'GENERAL',
                                style: const TextStyle(fontSize: 9, color: AppColors.cyan, fontWeight: FontWeight.w800, letterSpacing: 0.5),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Flexible(
                            child: Text(
                              '• 3D Anatomy',
                              style: TextStyle(fontSize: 10, color: AppColors.accent, fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  ExerciseAnatomyDetailSheet.show(
                    context,
                    exerciseName: ex.exerciseName,
                    targetMuscle: ex.targetMuscle,
                  );
                },
                child: MuscleMapWidget(
                  targetMuscle: ex.targetMuscle ?? 'General',
                  width: 36,
                  height: 48,
                  compact: true,
                  showLabel: false,
                ),
              ),
              const SizedBox(width: 4),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_horiz_rounded, color: AppColors.textMuted, size: 20),
                color: AppColors.cardSolidLight,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: const BorderSide(color: AppColors.border),
                ),
                onSelected: (val) {
                  if (val == 'delete') {
                    controller.removeExerciseFromActiveSession(exIdx);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline_rounded, color: AppColors.coral, size: 18),
                        SizedBox(width: 8),
                        Text('Remove Exercise', style: TextStyle(color: AppColors.coral, fontSize: 13, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Previous Performance Baseline
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.cardSolidLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.history_rounded, size: 14, color: AppColors.textMuted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    prev != null
                        ? 'Last Session: ${prev.summaryText}'
                        : 'First time recording this exercise (Baseline)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: prev != null ? FontWeight.w600 : FontWeight.w400,
                      color: prev != null ? AppColors.textPrimary : AppColors.textMuted,
                      fontStyle: prev == null ? FontStyle.italic : FontStyle.normal,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Dynamic Set Count Control Bar
          Container(
            margin: const EdgeInsets.only(top: 8, bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.cardSolidLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.layers_rounded, size: 16, color: AppColors.cyan),
                      const SizedBox(width: 8),
                      const Flexible(
                        child: Text(
                          'NUMBER OF SETS',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textSecondary,
                            letterSpacing: 0.5,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Stepper: Decrease
                    GestureDetector(
                      onTap: ex.sets.length > 1
                          ? () => controller.updateExerciseSetCount(exIdx, ex.sets.length - 1)
                          : null,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: ex.sets.length > 1 ? AppColors.cardSolid : AppColors.cardSolid.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: Icon(
                          Icons.remove,
                          size: 14,
                          color: ex.sets.length > 1 ? AppColors.textPrimary : AppColors.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Direct input box
                    Container(
                      width: 44,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.cardSolid,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.cyan.withValues(alpha: 0.6)),
                      ),
                      child: TextFormField(
                        key: ValueKey('set_cnt_${ex.id}_${ex.sets.length}'),
                        initialValue: '${ex.sets.length}',
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: AppColors.cyan,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                        onChanged: (val) {
                          final count = int.tryParse(val);
                          if (count != null && count >= 1 && count <= 30 && count != ex.sets.length) {
                            controller.updateExerciseSetCount(exIdx, count);
                          }
                        },
                        onFieldSubmitted: (val) {
                          final count = int.tryParse(val);
                          if (count != null && count >= 1 && count <= 30) {
                            controller.updateExerciseSetCount(exIdx, count);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Stepper: Increase
                    GestureDetector(
                      onTap: ex.sets.length < 30
                          ? () => controller.updateExerciseSetCount(exIdx, ex.sets.length + 1)
                          : null,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: AppColors.cardSolid,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: const Icon(
                          Icons.add,
                          size: 14,
                          color: AppColors.cyan,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Sets Table Header
          Row(
            children: [
              SizedBox(width: isSmall ? 22 : 28, child: const Text('SET', style: TextStyle(fontSize: 10, color: AppColors.textMuted, fontWeight: FontWeight.w800, letterSpacing: 0.5))),
              const SizedBox(width: 4),
              SizedBox(width: isSmall ? 44 : 54, child: const Text('PREV', style: TextStyle(fontSize: 10, color: AppColors.textMuted, fontWeight: FontWeight.w800, letterSpacing: 0.5))),
              const SizedBox(width: 6),
              Expanded(
                child: Center(
                  child: Obx(
                    () => Text(
                      'WEIGHT (${unitController.unitLabelUpper})',
                      style: const TextStyle(fontSize: 10, color: AppColors.textMuted, fontWeight: FontWeight.w800, letterSpacing: 0.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(child: Center(child: Text('REPS', style: TextStyle(fontSize: 10, color: AppColors.textMuted, fontWeight: FontWeight.w800, letterSpacing: 0.5)))),
              const SizedBox(width: 8),
              const SizedBox(width: 36, child: Center(child: Text('DONE', style: TextStyle(fontSize: 10, color: AppColors.textMuted, fontWeight: FontWeight.w800, letterSpacing: 0.5)))),
            ],
          ),
          const SizedBox(height: 6),
          const Divider(color: AppColors.borderLight, height: 1),
          const SizedBox(height: 6),

          // Sets Rows
          ...ex.sets.asMap().entries.map((entry) {
            final setIdx = entry.key;
            final s = entry.value;

            String prevText = '-';
            if (prev != null && setIdx < prev.sets.length) {
              final pSet = prev.sets[setIdx];
              final dispW = unitController.toDisplay(pSet.weight);
              final isW = dispW.truncateToDouble() == dispW;
              final wStr = isW ? dispW.toStringAsFixed(0) : dispW.toStringAsFixed(1);
              prevText = '$wStr×${pSet.reps}';
            }

            return _buildSetRow(context, exIdx, setIdx, s, prevText, isSmall);
          }),

          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '${ex.sets.where((s) => s.isCompleted).length} of ${ex.sets.length} sets completed',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: ex.sets.every((s) => s.isCompleted) ? AppColors.emerald : AppColors.textMuted,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  ex.sets.length == 1 ? '1 Set Target' : '${ex.sets.length} Sets Target',
                  style: const TextStyle(fontSize: 11, color: AppColors.cyan, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSetRow(BuildContext context, int exIdx, int setIdx, WorkoutSet s, String prevText, bool isSmall) {
    final isDone = s.isCompleted;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      decoration: BoxDecoration(
        color: isDone ? AppColors.setCompletedBg : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: isDone ? Border.all(color: AppColors.setCompletedBorder, width: 0.8) : null,
      ),
      child: Row(
        children: [
          // Set #
          SizedBox(
            width: isSmall ? 22 : 28,
            child: Text(
              '${s.setNumber}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: isDone ? AppColors.green : AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 4),

          // Prev Text
          SizedBox(
            width: isSmall ? 44 : 54,
            child: Text(
              prevText,
              style: TextStyle(
                fontSize: isSmall ? 10 : 11,
                color: isDone ? AppColors.green.withValues(alpha: 0.8) : AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 6),

          // Weight Input Box
          Expanded(
            child: Container(
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.cardSolidLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isDone ? AppColors.setCompletedBorder.withValues(alpha: 0.5) : AppColors.border,
                  width: 0.8,
                ),
              ),
              child: TextFormField(
                key: ValueKey('w_${s.id}_${unitController.currentUnit.value}'),
                initialValue: () {
                  final disp = unitController.toDisplay(s.weight);
                  return disp > 0 ? (disp.truncateToDouble() == disp ? disp.toStringAsFixed(0) : disp.toStringAsFixed(1)) : '';
                }(),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: isDone ? AppColors.green : AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                decoration: const InputDecoration(
                  hintText: '0',
                  hintStyle: TextStyle(color: AppColors.textMuted),
                  contentPadding: EdgeInsets.zero,
                  isDense: true,
                  border: InputBorder.none,
                ),
                onChanged: (val) {
                  final inputVal = double.tryParse(val) ?? 0.0;
                  final storageKg = unitController.toStorageKg(inputVal);
                  controller.updateSetWeight(exIdx, setIdx, storageKg);
                },
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Reps Input Box
          Expanded(
            child: Container(
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.cardSolidLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isDone ? AppColors.setCompletedBorder.withValues(alpha: 0.5) : AppColors.border,
                  width: 0.8,
                ),
              ),
              child: TextFormField(
                key: ValueKey('r_${s.id}'),
                initialValue: s.reps > 0 ? '${s.reps}' : '',
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: isDone ? AppColors.green : AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                decoration: const InputDecoration(
                  hintText: '0',
                  hintStyle: TextStyle(color: AppColors.textMuted),
                  contentPadding: EdgeInsets.zero,
                  isDense: true,
                  border: InputBorder.none,
                ),
                onChanged: (val) {
                  final r = int.tryParse(val) ?? 0;
                  controller.updateSetReps(exIdx, setIdx, r);
                },
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Done Check Button
          InkWell(
            onTap: () {
              final wasDone = s.isCompleted;
              controller.toggleSetCompletion(exIdx, setIdx);
              if (!wasDone) {
                controller.startRestTimer(s.restSeconds > 0 ? s.restSeconds : 90);
              }
            },
            borderRadius: BorderRadius.circular(8),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isDone ? AppColors.green : AppColors.cardSolidLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isDone ? AppColors.green : AppColors.border,
                  width: 1.0,
                ),
                boxShadow: isDone
                    ? [
                        BoxShadow(
                          color: AppColors.green.withValues(alpha: 0.35),
                          blurRadius: 6,
                          offset: const Offset(0, 1),
                        ),
                      ]
                    : null,
              ),
              child: Icon(
                Icons.check_rounded,
                size: 20,
                color: isDone ? const Color(0xFF0C0D12) : AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openExercisePicker(BuildContext context) {
    DynamicExerciseBuilderSheet.show(
      context,
      onSave: ({
        required String name,
        required String targetMuscle,
        required int targetSets,
        required int targetReps,
        required int restSeconds,
        required List<PlannedSetData> plannedSets,
        String? notes,
      }) {
        controller.addDirectExerciseToActiveSession(
          exerciseName: name,
          targetMuscle: targetMuscle,
          plannedSets: plannedSets,
          restSeconds: restSeconds,
        );
      },
    );
  }

  void _confirmFinish(BuildContext context) {
    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.cardSolid,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Finish Workout Session?', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w800)),
        content: const Text(
          'Your completed sets and progressive overload data will be permanently saved to your training history.',
          style: TextStyle(color: AppColors.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Resume Workout', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.green,
              foregroundColor: const Color(0xFF0C0D12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              Get.back();
              controller.finishWorkout();
              Get.to(() => const WorkoutSummaryView());
            },
            child: const Text('Complete & Save', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _confirmExit(BuildContext context) {
    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.cardSolid,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Exit Live Session?', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w800)),
        content: const Text(
          'Your workout is currently active. Any uncompleted sets will not be logged if you exit.',
          style: TextStyle(color: AppColors.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Stay In Session', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.coral,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              Get.back();
              Get.back();
            },
            child: const Text('Exit Workout', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
