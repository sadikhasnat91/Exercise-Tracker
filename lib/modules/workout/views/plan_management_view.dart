import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/custom_button.dart';
import '../controllers/workout_controller.dart';
import '../../../data/models/workout_routine_model.dart';
import 'plan_builder_view.dart';
import 'plan_detail_view.dart';

class PlanManagementView extends GetView<WorkoutController> {
  const PlanManagementView({super.key});

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.canPop(context);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Workout Planner'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: canPop
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
                onPressed: () => Get.back(),
              )
            : null,
        actions: [
          IconButton(
            tooltip: 'Create New Plan',
            icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.cyan, size: 26),
            onPressed: () {
              Get.to(() => const PlanBuilderView());
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final routines = controller.routines;

          if (routines.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.accentLight.withValues(alpha: 0.4)),
                      ),
                      child: const Icon(Icons.assignment_add, size: 54, color: AppColors.cyan),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'No Workout Plans Yet',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Design and organize your training programs (Push/Pull/Legs, Upper/Lower, or Custom Split). Add exercises, target reps, sets, and personal notes.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppColors.textMuted, height: 1.4),
                    ),
                    const SizedBox(height: 24),
                    CustomButton(
                      text: 'CREATE NEW WORKOUT PLAN',
                      icon: Icons.add_rounded,
                      onPressed: () {
                        Get.to(() => const PlanBuilderView());
                      },
                    ),
                  ],
                ),
              ),
            );
          }

          final activeRoutine = controller.activeRoutine;

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            children: [
              // Header Overview Card
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.cardSolidLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderLight.withValues(alpha: 0.4)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.folder_copy_rounded, color: AppColors.cyan, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          '${routines.length} Saved ${routines.length == 1 ? 'Plan' : 'Plans'}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                        ),
                      ],
                    ),
                    if (activeRoutine != null)
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.check_circle_rounded, color: AppColors.green, size: 14),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'Active: ${activeRoutine.name}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: AppColors.green, fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),

              // Plans List
              ...routines.map((routine) => _buildPlanCard(context, routine)),
            ],
          );
        }),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.cyan,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add_rounded, color: Colors.black),
        label: const Text('New Plan', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.3)),
        onPressed: () {
          Get.to(() => const PlanBuilderView());
        },
      ),
    );
  }

  Widget _buildPlanCard(BuildContext context, WorkoutRoutine routine) {
    final int totalExercises = routine.days.fold(0, (sum, d) => sum + d.exercises.length);
    final dateStr = routine.createdAt != null
        ? DateFormat('MMM d, yyyy').format(routine.createdAt!)
        : 'Recently added';

    return GestureDetector(
      onTap: () {
        Get.to(() => PlanDetailView(initialRoutine: routine));
      },
      child: GlassCard(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(18),
        borderColor: routine.isActive ? AppColors.accentLight.withValues(alpha: 0.6) : AppColors.borderLight,
        glowColor: routine.isActive ? AppColors.accent : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Name & Active Badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        routine.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${routine.splitType} • ${routine.days.length} Days • $totalExercises Exercises',
                        style: const TextStyle(fontSize: 12, color: AppColors.cyan, fontWeight: FontWeight.w600),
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
                        Text('ACTIVE', style: TextStyle(color: AppColors.green, fontSize: 11, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  )
                else
                  Text(
                    dateStr,
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
              ],
            ),

            // Plan Notes / Description
            if (routine.description != null && routine.description!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.cardSolidLight,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.borderLight.withValues(alpha: 0.3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.sticky_note_2_outlined, size: 14, color: AppColors.cyan),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        routine.description!,
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            const Divider(color: AppColors.borderLight, height: 1),
            const SizedBox(height: 10),

            // Days Summary Chips
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: routine.days.map((d) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.cardSolidLight,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.borderLight.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${d.dayName} (${d.exercises.length})',
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                      if (d.notes != null && d.notes!.isNotEmpty) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.comment_outlined, size: 10, color: AppColors.amber),
                      ],
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // Actions Row
            Row(
              children: [
                if (!routine.isActive)
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.green,
                        side: const BorderSide(color: AppColors.green),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => controller.setActivePlan(routine.id),
                      icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                      label: const Text('Set as Active', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  )
                else
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.cyan,
                        side: const BorderSide(color: AppColors.cyan),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () {
                        Get.to(() => PlanDetailView(initialRoutine: routine));
                      },
                      icon: const Icon(Icons.visibility_rounded, size: 16),
                      label: const Text('View Routine', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'View Full Routine',
                  icon: const Icon(Icons.arrow_forward_ios_rounded, color: AppColors.textMuted, size: 16),
                  onPressed: () {
                    Get.to(() => PlanDetailView(initialRoutine: routine));
                  },
                ),
                IconButton(
                  tooltip: 'Edit Plan',
                  icon: const Icon(Icons.edit_note_rounded, color: AppColors.cyan, size: 22),
                  onPressed: () {
                    Get.to(() => PlanBuilderView(initialRoutine: routine));
                  },
                ),
                IconButton(
                  tooltip: 'Duplicate Plan',
                  icon: const Icon(Icons.copy_rounded, color: AppColors.accentLight, size: 18),
                  onPressed: () => controller.duplicatePlan(routine.id),
                ),
                IconButton(
                  tooltip: 'Delete Plan',
                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.coral, size: 20),
                  onPressed: () => _confirmDelete(context, routine),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, WorkoutRoutine routine) {
    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.cardSolid,
        title: const Text('Delete Workout Plan?', style: TextStyle(color: AppColors.textPrimary)),
        content: Text(
          'Are you sure you want to delete "${routine.name}"? This action cannot be undone.\n\nAll historical workout performance logs and progressive overload records will be safely preserved.',
          style: const TextStyle(color: AppColors.textSecondary, height: 1.4),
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
              Get.back();
            },
            child: const Text('Delete Plan'),
          ),
        ],
      ),
    );
  }
}
