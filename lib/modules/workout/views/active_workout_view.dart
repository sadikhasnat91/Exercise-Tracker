import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/custom_button.dart';
import '../controllers/workout_controller.dart';
import '../../../data/models/workout_session_model.dart';
import '../../../data/models/workout_routine_model.dart';
import 'dynamic_exercise_builder_sheet.dart';
import 'workout_summary_view.dart';

class ActiveWorkoutView extends GetView<WorkoutController> {
  const ActiveWorkoutView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.cardSolid,
        elevation: 0,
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
            children: [
              Text(
                session?.name ?? 'Live Workout',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              Text(
                '$mins:$secs',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.accentLight),
              ),
            ],
          );
        }),
        actions: [
          TextButton(
            onPressed: () => _confirmFinish(context),
            child: const Text(
              'FINISH',
              style: TextStyle(color: AppColors.green, fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          // Content
          SafeArea(
            child: Obx(() {
              final session = controller.activeSession.value;
              if (session == null) {
                return const Center(
                  child: Text('No active workout session.', style: TextStyle(color: AppColors.textMuted)),
                );
              }

              return Column(
                children: [
                  // Floating Rest Timer Bar
                  Obx(() {
                    if (!controller.isRestTimerActive.value) return const SizedBox.shrink();
                    final remaining = controller.restSecondsRemaining.value;
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.cyan.withValues(alpha: 0.25),
                            AppColors.accent.withValues(alpha: 0.25),
                          ],
                        ),
                        border: const Border(bottom: BorderSide(color: AppColors.cyan, width: 1.5)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.timer_outlined, color: AppColors.cyan, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Rest: ${remaining}s',
                            style: const TextStyle(
                              color: AppColors.cyan,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10)),
                            onPressed: () => controller.addRestSeconds(30),
                            child: const Text('+30s', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10)),
                            onPressed: controller.stopRestTimer,
                            child: const Text('Skip', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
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
                                const Icon(Icons.fitness_center_rounded, size: 54, color: AppColors.textMuted),
                                const SizedBox(height: 12),
                                const Text('No exercises in this session', style: TextStyle(color: AppColors.textSecondary, fontSize: 16, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 16),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
                                  onPressed: () => _openExercisePicker(context),
                                  icon: const Icon(Icons.add),
                                  label: const Text('Add Exercise'),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                    decoration: BoxDecoration(
                      color: AppColors.cardSolid,
                      border: Border(top: BorderSide(color: AppColors.borderLight.withValues(alpha: 0.5))),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.cyan,
                              side: const BorderSide(color: AppColors.cyan),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () => _openExercisePicker(context),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Add Exercise', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: CustomButton(
                            text: 'COMPLETE',
                            icon: Icons.check_circle_rounded,
                            backgroundColor: AppColors.green,
                            onPressed: () => _confirmFinish(context),
                            height: 48,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildExerciseCard(BuildContext context, WorkoutSessionExercise ex, int exIdx) {
    final prev = controller.previousRecords[ex.exerciseName];

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      borderColor: AppColors.borderLight.withValues(alpha: 0.6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Name & Target Muscle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  ex.exerciseName,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded, color: AppColors.textMuted, size: 20),
                color: AppColors.cardSolid,
                onSelected: (val) {
                  if (val == 'delete') {
                    controller.removeExerciseFromActiveSession(exIdx);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Remove Exercise', style: TextStyle(color: AppColors.coral, fontSize: 13)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Previous Performance Callout Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.cardSolidLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderLight.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.history_rounded, size: 15, color: AppColors.accentLight),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    prev != null
                        ? 'Last Session: ${prev.summaryText}'
                        : 'First time recording this exercise (Baseline will be set)',
                    style: TextStyle(
                      fontSize: 12,
                      color: prev != null ? AppColors.textSecondary : AppColors.textMuted,
                      fontStyle: prev == null ? FontStyle.italic : FontStyle.normal,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Sets Table Header
          Row(
            children: const [
              SizedBox(width: 32, child: Text('SET', style: TextStyle(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.bold))),
              SizedBox(width: 64, child: Text('PREV', style: TextStyle(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.bold))),
              Expanded(child: Center(child: Text('WEIGHT (KG)', style: TextStyle(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.bold)))),
              Expanded(child: Center(child: Text('REPS', style: TextStyle(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.bold)))),
              SizedBox(width: 44, child: Center(child: Text('DONE', style: TextStyle(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.bold)))),
            ],
          ),
          const SizedBox(height: 6),
          const Divider(color: AppColors.borderLight, height: 1),
          const SizedBox(height: 8),

          // Sets Rows
          ...ex.sets.asMap().entries.map((entry) {
            final setIdx = entry.key;
            final s = entry.value;

            // Previous set text
            String prevText = '-';
            if (prev != null && setIdx < prev.sets.length) {
              final pSet = prev.sets[setIdx];
              prevText = '${pSet.weight.toStringAsFixed(pSet.weight.truncateToDouble() == pSet.weight ? 0 : 1)} × ${pSet.reps}';
            }

            return _buildSetRow(exIdx, setIdx, s, prevText);
          }),

          const SizedBox(height: 10),
          Center(
            child: TextButton.icon(
              onPressed: () => controller.addSetToExercise(exIdx),
              icon: const Icon(Icons.add, size: 16, color: AppColors.cyan),
              label: const Text(
                'Add Set',
                style: TextStyle(color: AppColors.cyan, fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSetRow(int exIdx, int setIdx, WorkoutSet s, String prevText) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          // Set #
          SizedBox(
            width: 32,
            child: Text(
              '${s.setNumber}',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
            ),
          ),

          // Prev Text
          SizedBox(
            width: 64,
            child: Text(
              prevText,
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ),

          // Weight Input with Quick +/-
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: () => controller.adjustWeight(exIdx, setIdx, -2.5),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.cardSolidLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.remove, size: 14, color: AppColors.textSecondary),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: SizedBox(
                      height: 36,
                      child: TextFormField(
                        key: ValueKey('w_${s.id}_${s.weight}'),
                        initialValue: s.weight > 0 ? s.weight.toStringAsFixed(s.weight.truncateToDouble() == s.weight ? 0 : 1) : '',
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, fontWeight: FontWeight.bold),
                        decoration: InputDecoration(
                          hintText: '0',
                          contentPadding: EdgeInsets.zero,
                          filled: true,
                          fillColor: AppColors.cardSolidLight,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                        ),
                        onChanged: (val) {
                          final w = double.tryParse(val) ?? 0.0;
                          controller.updateSetWeight(exIdx, setIdx, w);
                        },
                      ),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => controller.adjustWeight(exIdx, setIdx, 2.5),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.cardSolidLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.add, size: 14, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Reps Input with Quick +/-
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: () => controller.adjustReps(exIdx, setIdx, -1),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.cardSolidLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.remove, size: 14, color: AppColors.textSecondary),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: SizedBox(
                      height: 36,
                      child: TextFormField(
                        key: ValueKey('r_${s.id}_${s.reps}'),
                        initialValue: s.reps > 0 ? '${s.reps}' : '',
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, fontWeight: FontWeight.bold),
                        decoration: InputDecoration(
                          hintText: '0',
                          contentPadding: EdgeInsets.zero,
                          filled: true,
                          fillColor: AppColors.cardSolidLight,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                        ),
                        onChanged: (val) {
                          final r = int.tryParse(val) ?? 0;
                          controller.updateSetReps(exIdx, setIdx, r);
                        },
                      ),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => controller.adjustReps(exIdx, setIdx, 1),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.cardSolidLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.add, size: 14, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),

          // Completed Checkbox
          SizedBox(
            width: 44,
            child: IconButton(
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: s.isCompleted
                    ? const Icon(Icons.check_box_rounded, color: AppColors.green, size: 26, key: ValueKey('done'))
                    : const Icon(Icons.check_box_outline_blank_rounded, color: AppColors.textMuted, size: 26, key: ValueKey('pending')),
              ),
              onPressed: () => controller.toggleSetCompletion(exIdx, setIdx),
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
        title: const Text('Finish Workout Session?', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text(
          'Your performance and progressive overload achievements will be saved permanently to your history.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Resume Workout', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.green),
            onPressed: () {
              Get.back(); // close dialog
              controller.finishWorkout();
              Get.to(() => const WorkoutSummaryView());
            },
            child: const Text('Complete & Save'),
          ),
        ],
      ),
    );
  }

  void _confirmExit(BuildContext context) {
    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.cardSolid,
        title: const Text('Leave Workout?', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text('Your current live session is in progress. Are you sure you want to exit?', style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Stay', style: TextStyle(color: AppColors.accentLight)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.coral),
            onPressed: () {
              Get.back(); // close dialog
              Get.back(); // exit active workout screen
            },
            child: const Text('Exit Session'),
          ),
        ],
      ),
    );
  }
}
