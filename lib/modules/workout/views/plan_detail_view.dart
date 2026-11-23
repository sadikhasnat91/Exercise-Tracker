import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/controllers/unit_controller.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/muscle_map_widget.dart';
import '../../../core/widgets/exercise_thumbnail.dart';
import '../../../core/widgets/exercise_anatomy_detail_sheet.dart';
import '../../../data/models/workout_routine_model.dart';
import '../controllers/workout_controller.dart';
import 'plan_builder_view.dart';
import 'active_workout_view.dart';

class PlanDetailView extends StatelessWidget {
  final WorkoutRoutine? initialRoutine;

  const PlanDetailView({super.key, this.initialRoutine});

  @override
  Widget build(BuildContext context) {
    final WorkoutController controller = Get.isRegistered<WorkoutController>()
        ? Get.find<WorkoutController>()
        : Get.put(WorkoutController());

    return Obx(() {
      // Keep view updated if user edits or changes active status
      final routine = controller.routines.firstWhereOrNull(
            (r) => r.id == (initialRoutine?.id ?? controller.activeRoutine?.id),
          ) ??
          initialRoutine ??
          (controller.routines.isNotEmpty
              ? controller.routines.first
              : WorkoutRoutine(
                  id: 'fallback',
                  userId: 'local-user-id',
                  name: 'My Training Plan',
                  splitType: 'Custom',
                  days: [],
                ));

      final int totalExercises = routine.days.fold(0, (sum, d) => sum + d.exercises.length);
      final createdDateStr = routine.createdAt != null
          ? DateFormat('MMM d, yyyy').format(routine.createdAt!)
          : 'Recent';

      return Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppBar(
          title: Text(routine.name),
          backgroundColor: AppColors.panel,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
            onPressed: () => Get.back(),
          ),
          actions: [
            const Center(child: UnitSelectorPill()),
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Edit Plan',
              icon: const Icon(Icons.edit_note_rounded, color: AppColors.cyan, size: 24),
              onPressed: () {
                Get.to(() => PlanBuilderView(initialRoutine: routine));
              },
            ),
            IconButton(
              tooltip: 'Duplicate Plan',
              icon: const Icon(Icons.copy_rounded, color: AppColors.accentLight, size: 20),
              onPressed: () {
                controller.duplicatePlan(routine.id);
                Get.back();
              },
            ),
            IconButton(
              tooltip: 'Delete Plan',
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.coral, size: 22),
              onPressed: () => _confirmDelete(context, controller, routine),
            ),
          ],
        ),
        body: SafeArea(
          child: ResponsiveCenter(
            maxWidth: 1000,
            child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  children: [
                    // Plan Summary Meta Card
                    GlassCard(
                      padding: const EdgeInsets.all(18),
                      borderColor: routine.isActive ? AppColors.accentLight.withValues(alpha: 0.6) : AppColors.borderLight,
                      glowColor: routine.isActive ? AppColors.accent : null,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      routine.name,
                                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                    ),
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: AppColors.cardSolidLight,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: AppColors.borderLight),
                                      ),
                                      child: Text(
                                        routine.splitType,
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.accentLight),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (routine.isActive)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.green.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: AppColors.green.withValues(alpha: 0.6)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: const [
                                      Icon(Icons.check_circle_rounded, color: AppColors.green, size: 14),
                                      SizedBox(width: 4),
                                      Text('ACTIVE PLAN', style: TextStyle(color: AppColors.green, fontSize: 11, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Stats Row
                          Row(
                            children: [
                              _buildMetaStat(
                                icon: Icons.calendar_today_rounded,
                                label: 'Training Days',
                                value: '${routine.days.length} Days',
                                color: AppColors.cyan,
                              ),
                              const SizedBox(width: 12),
                              _buildMetaStat(
                                icon: Icons.fitness_center_rounded,
                                label: 'Total Exercises',
                                value: '$totalExercises Moves',
                                color: AppColors.accentLight,
                              ),
                              const SizedBox(width: 12),
                              _buildMetaStat(
                                icon: Icons.schedule_rounded,
                                label: 'Created',
                                value: createdDateStr,
                                color: AppColors.amber,
                              ),
                            ],
                          ),

                          // Plan Notes
                          if (routine.description != null && routine.description!.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.cardSolidLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.cyan.withValues(alpha: 0.3)),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.sticky_note_2_rounded, size: 18, color: AppColors.cyan),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text('PLAN NOTES', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.cyan, letterSpacing: 0.5)),
                                        const SizedBox(height: 4),
                                        Text(
                                          routine.description!,
                                          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Section Heading
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'TRAINING DAYS (${routine.days.length})',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textSecondary, letterSpacing: 0.5),
                        ),
                        Text(
                          '$totalExercises Total Exercises',
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Training Days List
                    if (routine.days.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('No training days configured for this plan.', style: TextStyle(color: AppColors.textMuted)),
                        ),
                      )
                    else
                      ...routine.days.asMap().entries.map((entry) {
                        final dIdx = entry.key;
                        final day = entry.value;
                        return _buildDayCard(context, controller, routine, day, dIdx);
                      }),
                  ],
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
                    if (!routine.isActive)
                      Expanded(
                        child: CustomButton(
                          text: 'SET AS ACTIVE PLAN',
                          icon: Icons.check_circle_rounded,
                          backgroundColor: AppColors.green,
                          textColor: const Color(0xFF0C0D12),
                          onPressed: () => controller.setActivePlan(routine.id),
                          height: 48,
                        ),
                      )
                    else
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.green,
                            side: const BorderSide(color: AppColors.green, width: 1.2),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: null,
                          icon: const Icon(Icons.check_circle_rounded, color: AppColors.green, size: 18),
                          label: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('CURRENTLY ACTIVE', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.green, fontSize: 12)),
                          ),
                        ),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          backgroundColor: AppColors.cardSolidLight,
                          side: const BorderSide(color: AppColors.borderFocus),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          Get.to(() => PlanBuilderView(initialRoutine: routine));
                        },
                        icon: const Icon(Icons.edit_note_rounded, size: 18, color: AppColors.accent),
                        label: const Text('EDIT PLAN', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    });
  }

  Widget _buildMetaStat({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.cardSolidLight,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.borderLight.withValues(alpha: 0.4)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayCard(BuildContext context, WorkoutController controller, WorkoutRoutine routine, RoutineDay day, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.cardSolidLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight.withValues(alpha: 0.6)),
      ),
      child: Material(
        color: Colors.transparent,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: index == 0,
            tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            leading: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.2),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.accentLight.withValues(alpha: 0.5)),
              ),
              child: Text(
                '${index + 1}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.accentLight),
              ),
            ),
            title: Text(
              day.dayName,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            subtitle: Text(
              '${day.exercises.length} Exercises planned',
              style: const TextStyle(fontSize: 12, color: AppColors.cyan),
            ),
            children: [
              const Divider(color: AppColors.borderLight, height: 1),
              // Day Notes (if any)
              if (day.notes != null && day.notes!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.cardSolid,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.amber.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.sticky_note_2_outlined, size: 16, color: AppColors.amber),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            day.notes!,
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontStyle: FontStyle.italic),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Exercises inside this day
              if (day.exercises.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No exercises added to this day yet.', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
                )
              else ...[
                // Muscle activation telemetry banner
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.cardSolid,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borderLight.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      children: [
                        MuscleMapWidget(
                          targetMuscle: day.exercises.isNotEmpty
                              ? day.exercises.first.targetMuscle
                              : 'General',
                          width: 54,
                          height: 72,
                          showLabel: false,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'ACTIVATED MUSCLES',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8,
                                  color: AppColors.cyan,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: day.exercises.map((e) => e.targetMuscle).toSet().map((m) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.accent.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
                                    ),
                                    child: Text(
                                      m,
                                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.accentLight),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: Column(
                    children: day.exercises.asMap().entries.map((exEntry) {
                      final eIdx = exEntry.key;
                      final ex = exEntry.value;
                      return _buildExerciseDetailRow(context, eIdx, ex);
                    }).toList(),
                  ),
                ),
              ],

              // Quick Start Workout button for this day
              Padding(
                padding: const EdgeInsets.only(left: 14, right: 14, bottom: 12, top: 4),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.cyan,
                      side: const BorderSide(color: AppColors.cyan, width: 1.2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () {
                      controller.startWorkoutFromRoutineDay(routine, day);
                      Get.to(() => const ActiveWorkoutView());
                    },
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: Text('Start ${day.dayName} Now', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExerciseDetailRow(BuildContext context, int index, RoutineDayExercise ex) {
    final setsList = ex.plannedSets.isNotEmpty
        ? ex.plannedSets
        : List.generate(
            ex.targetSets,
            (i) => PlannedSetData(
              setNumber: i + 1,
              targetWeight: ex.targetWeight,
              targetReps: ex.targetReps,
            ),
          );

    return GestureDetector(
      onTap: () {
        ExerciseAnatomyDetailSheet.show(
          context,
          exerciseName: ex.exerciseName,
          targetMuscle: ex.targetMuscle,
        );
      },
      child: Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardSolid,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ExerciseThumbnail(
                exerciseName: ex.exerciseName,
                targetMuscle: ex.targetMuscle,
                width: 48,
                height: 48,
                borderRadius: BorderRadius.circular(10),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ex.exerciseName,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            ex.targetMuscle,
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.accentLight),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${setsList.length} Sets • ${ex.repRangeText} Reps',
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.cardSolidLight,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Text(
                  '${ex.restSeconds}s Rest',
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.amber),
                ),
              ),
            ],
          ),

          // Exercise Note
          if (ex.notes != null && ex.notes!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.info_outline_rounded, size: 13, color: AppColors.cyan),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    ex.notes!,
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted, fontStyle: FontStyle.italic),
                  ),
                ),
              ],
            ),
          ],

          // Sets preview wrap
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: setsList.map((s) {
              final wStr = s.targetWeight > 0
                  ? '${s.targetWeight.toStringAsFixed(s.targetWeight.truncateToDouble() == s.targetWeight ? 0 : 1)}kg'
                  : 'BW';
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.cardSolidLight,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.borderLight.withValues(alpha: 0.4)),
                ),
                child: Text(
                  'S${s.setNumber}: $wStr × ${s.targetReps}',
                  style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    ),
  );
}

  void _confirmDelete(BuildContext context, WorkoutController controller, WorkoutRoutine routine) {
    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.cardSolid,
        title: const Text('Delete Workout Plan?', style: TextStyle(color: AppColors.textPrimary)),
        content: Text(
          'Are you sure you want to delete "${routine.name}"? This action cannot be undone. Historical workout logs will be safely preserved.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.coral),
            onPressed: () {
              controller.deleteRoutine(routine.id);
              Get.back(); // close dialog
              Get.back(); // exit detail view
            },
            child: const Text('Delete Plan'),
          ),
        ],
      ),
    );
  }
}
