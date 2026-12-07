import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../data/models/workout_routine_model.dart';
import '../controllers/workout_controller.dart';
import 'plan_builder_view.dart';
import 'plan_detail_view.dart';

class PlanManagementView extends GetView<WorkoutController> {
  const PlanManagementView({super.key});

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.canPop(context);
    final hPadding = Responsive.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text(
          'Workout Notebook (Plans)',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        backgroundColor: AppColors.panel,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: canPop
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
                onPressed: () => Get.back(),
              )
            : null,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              style: TextButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: const Color(0xFF0C0D12),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => Get.to(() => const PlanBuilderView()),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('NEW', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value && controller.routines.isEmpty) {
            return const Center(child: CircularProgressIndicator(color: AppColors.accent));
          }

          final programs = controller.routines;

          if (programs.isEmpty) {
            return Center(
              child: ResponsiveCenter(
                maxWidth: 480,
                heightFactor: 1.0,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: hPadding),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.cardSolidLight,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Icon(Icons.menu_book_rounded, size: 42, color: AppColors.accent),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Your Workout Notebook is Empty',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Create a program like "Powerlifting (12 Weeks)", organize training days by weekday, and set it active so Training follows it automatically.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
                      ),
                      const SizedBox(height: 22),
                      CustomButton(
                        text: 'CREATE FIRST PROGRAM',
                        icon: Icons.add_rounded,
                        onPressed: () => Get.to(() => const PlanBuilderView()),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          final activeProgram = controller.activeRoutine;

          return ResponsiveCenter(
            maxWidth: 960,
            child: RefreshIndicator(
              onRefresh: () => controller.loadWorkoutData(),
              color: AppColors.accent,
              child: ListView(
                padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 14),
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: AppColors.cardSolid,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${programs.length} ${programs.length == 1 ? 'PROGRAM' : 'PROGRAMS'}',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11, color: AppColors.textMuted, letterSpacing: 0.8),
                        ),
                        if (activeProgram != null)
                          Flexible(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(color: AppColors.emerald, shape: BoxShape.circle),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Active: ${activeProgram.name}',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: AppColors.emerald, fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  ...programs.map((program) => _buildNotebookCard(context, program)),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildNotebookCard(BuildContext context, WorkoutRoutine program) {
    final totalExercises = program.days.fold<int>(0, (sum, d) => sum + d.exercises.length);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.cardSolid,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: program.isActive ? AppColors.accent.withValues(alpha: 0.7) : AppColors.border,
          width: program.isActive ? 1.4 : 1.0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Program Name & Active Badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        program.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          _pill(Icons.schedule_rounded, '${program.durationWeeks} Weeks', AppColors.cyan),
                          _pill(Icons.calendar_today_rounded, '${program.days.length} Days', AppColors.textSecondary),
                          _pill(Icons.fitness_center_rounded, '$totalExercises Exercises', AppColors.textSecondary),
                        ],
                      ),
                    ],
                  ),
                ),
                if (program.isActive)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.emerald.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.emerald.withValues(alpha: 0.6)),
                    ),
                    child: const Text(
                      'ACTIVE',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: AppColors.emerald, letterSpacing: 0.6),
                    ),
                  ),
              ],
            ),

            if (program.description != null && program.description!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                program.description!,
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],

            if (program.days.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(color: AppColors.borderLight, height: 1),
              const SizedBox(height: 10),
              ...program.days.map((day) {
                final exPreview = day.exercises.isEmpty
                    ? 'No exercises yet'
                    : day.exercises.map((e) => '${e.exerciseName} (${e.targetSets}×${e.targetReps})').join(', ');
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• ', style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold)),
                      Expanded(
                        child: RichText(
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: '${day.dayName}: ',
                                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                              ),
                              TextSpan(
                                text: exPreview,
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],

            const SizedBox(height: 10),
            const Divider(color: AppColors.borderLight, height: 1),
            const SizedBox(height: 8),

            // Notebook Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: !program.isActive
                        ? TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.emerald,
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () => controller.setActivePlan(program.id),
                            icon: const Icon(Icons.check_circle_outline_rounded, size: 17),
                            label: const Text('Set Active', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800), overflow: TextOverflow.ellipsis),
                          )
                        : TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.cyan,
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () => Get.to(() => PlanDetailView(initialRoutine: program)),
                            icon: const Icon(Icons.menu_book_rounded, size: 17),
                            label: const Text('View Program', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800), overflow: TextOverflow.ellipsis),
                          ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Edit Program',
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(6),
                      icon: const Icon(Icons.edit_outlined, color: AppColors.cyan, size: 20),
                      onPressed: () => Get.to(() => PlanBuilderView(initialRoutine: program)),
                    ),
                    IconButton(
                      tooltip: 'Duplicate Program',
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(6),
                      icon: const Icon(Icons.copy_rounded, color: AppColors.textSecondary, size: 18),
                      onPressed: () => controller.duplicatePlan(program.id),
                    ),
                    IconButton(
                      tooltip: 'Delete Program',
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(6),
                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.coral, size: 19),
                      onPressed: () => _confirmDelete(program),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.cardSolidLight,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11.5, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }

  void _confirmDelete(WorkoutRoutine program) {
    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.cardSolid,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Program?', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w800)),
        content: Text(
          'Delete "${program.name}" from your notebook? Past completed workouts and PR history will remain safely preserved.',
          style: const TextStyle(color: AppColors.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.coral, foregroundColor: Colors.white),
            onPressed: () {
              Get.back();
              controller.deleteRoutine(program.id);
            },
            child: const Text('Delete', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
