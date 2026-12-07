import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/models/workout_routine_model.dart';
import '../controllers/workout_controller.dart';
import 'plan_builder_view.dart';

class PlanDetailView extends StatelessWidget {
  final WorkoutRoutine? initialRoutine;

  const PlanDetailView({super.key, this.initialRoutine});

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<WorkoutController>()
        ? Get.find<WorkoutController>()
        : Get.put(WorkoutController());
    final hPadding = Responsive.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Program Notebook', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        backgroundColor: AppColors.panel,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => Get.back(),
        ),
        actions: [
          if (initialRoutine != null)
            IconButton(
              tooltip: 'Edit Program',
              icon: const Icon(Icons.edit_outlined, color: AppColors.cyan),
              onPressed: () => Get.to(() => PlanBuilderView(initialRoutine: initialRoutine)),
            ),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final routine = controller.routines.firstWhereOrNull((r) => r.id == initialRoutine?.id) ??
              initialRoutine ??
              controller.activeRoutine;

          if (routine == null) {
            return const Center(
              child: Text('Program not found.', style: TextStyle(color: AppColors.textMuted)),
            );
          }

          return ResponsiveCenter(
            maxWidth: 880,
            child: ListView(
              padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 16),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.cardSolid,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              routine.name,
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                            ),
                          ),
                          if (routine.isActive)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.emerald.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text('ACTIVE', style: TextStyle(color: AppColors.emerald, fontSize: 10, fontWeight: FontWeight.w900)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Duration: ${routine.durationWeeks} Weeks • ${routine.days.length} Training Days',
                        style: const TextStyle(fontSize: 13, color: AppColors.cyan, fontWeight: FontWeight.w700),
                      ),
                      if (routine.description != null && routine.description!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(routine.description!, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ...routine.days.map((day) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.cardSolid,
                      borderRadius: BorderRadius.circular(14),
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
                                day.dayName,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.accent),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => controller.startWorkoutFromRoutineDay(routine, day),
                              icon: const Icon(Icons.play_arrow_rounded, size: 17, color: AppColors.emerald),
                              label: const Text('Train', style: TextStyle(color: AppColors.emerald, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                        const Divider(color: AppColors.borderLight, height: 16),
                        if (day.exercises.isEmpty)
                          const Text('No exercises added.', style: TextStyle(fontSize: 12.5, color: AppColors.textMuted))
                        else
                          ...day.exercises.map((ex) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('• ', style: TextStyle(color: AppColors.cyan, fontWeight: FontWeight.bold)),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          ex.exerciseName,
                                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${ex.targetSets} Sets × ${ex.targetReps} Reps • ${ex.equipmentType}',
                                          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                      ],
                    ),
                  );
                }),
              ],
            ),
          );
        }),
      ),
    );
  }
}
