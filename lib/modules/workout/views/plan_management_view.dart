import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/responsive.dart';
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
    final hPadding = Responsive.horizontalPadding(context);
    final isWide = Responsive.isWide(context);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Workout Programs'),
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
          IconButton(
            tooltip: 'Create New Program',
            icon: const Icon(Icons.add_rounded, color: AppColors.accent, size: 26),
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
              child: ResponsiveCenter(
                maxWidth: 480,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: hPadding),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.cardSolidLight,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Icon(Icons.assignment_outlined, size: 44, color: AppColors.accent),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'No Workout Programs Yet',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Design and organize your training splits (Push/Pull/Legs, Upper/Lower, or Custom). Define target reps, sets, and rest times.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
                      ),
                      const SizedBox(height: 24),
                      CustomButton(
                        text: 'CREATE NEW PROGRAM',
                        icon: Icons.add_rounded,
                        onPressed: () {
                          Get.to(() => const PlanBuilderView());
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          final activeRoutine = controller.activeRoutine;

          return ResponsiveCenter(
            maxWidth: 1100,
            child: ListView(
              padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 14),
              children: [
                // Header Status Bar
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                        '${routines.length} SAVED ${routines.length == 1 ? 'PROGRAM' : 'PROGRAMS'}',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11, color: AppColors.textMuted, letterSpacing: 0.8),
                      ),
                      if (activeRoutine != null)
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(color: AppColors.green, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 6),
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

                // Plans Grid or List
                if (isWide)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 540,
                      mainAxisExtent: 290,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                    ),
                    itemCount: routines.length,
                    itemBuilder: (context, index) {
                      final routine = routines[index];
                      return _buildPlanCard(context, routine);
                    },
                  )
                else
                  ...routines.map((routine) => _buildPlanCard(context, routine)),

                const SizedBox(height: 80),
              ],
            ),
          );
        }),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.accent,
        foregroundColor: const Color(0xFF0C0D12),
        elevation: 2,
        icon: const Icon(Icons.add_rounded, color: Color(0xFF0C0D12)),
        label: const Text('New Program', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.4)),
        onPressed: () {
          Get.to(() => const PlanBuilderView());
        },
      ),
    );
  }

  String _resolveSplitAsset(String split) {
    final s = split.toLowerCase();
    if (s.contains('push') || s.contains('ppl')) return 'assets/bench_press_chest.png';
    if (s.contains('upper') || s.contains('back') || s.contains('pull')) return 'assets/back_deadlift.png';
    if (s.contains('full') || s.contains('leg') || s.contains('lower')) return 'assets/squat_legs.png';
    if (s.contains('bro') || s.contains('arm') || s.contains('shoulder')) return 'assets/shoulders_arms.png';
    return 'assets/athlete_onboarding.png';
  }

  Widget _buildPlanCard(BuildContext context, WorkoutRoutine routine) {
    final int totalExercises = routine.days.fold(0, (sum, d) => sum + d.exercises.length);
    final int totalSets = routine.days.fold(0, (sum, d) => sum + d.exercises.fold(0, (s2, e) => s2 + e.targetSets));
    final assetPath = _resolveSplitAsset(routine.splitType);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.cardSolid,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: routine.isActive ? AppColors.accent.withValues(alpha: 0.6) : AppColors.border,
          width: routine.isActive ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Visual Banner Header
            SizedBox(
              height: 100,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    assetPath,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(color: const Color(0xFF1B1E2B)),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.3),
                          AppColors.cardSolid,
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: AppColors.borderLight),
                              ),
                              child: Text(
                                routine.splitType.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.accent,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                            if (routine.isActive)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.green,
                                  borderRadius: BorderRadius.circular(6),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.green.withValues(alpha: 0.4),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Icon(Icons.check, color: Color(0xFF0C0D12), size: 12),
                                    SizedBox(width: 4),
                                    Text(
                                      'ACTIVE PROGRAM',
                                      style: TextStyle(
                                        color: Color(0xFF0C0D12),
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        Text(
                          routine.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                            letterSpacing: 0.3,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Card Body
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Program Specs Row
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _buildSpecPill(Icons.calendar_today_rounded, '${routine.days.length} Days'),
                      _buildSpecPill(Icons.fitness_center_rounded, '$totalExercises Exercises'),
                      _buildSpecPill(Icons.layers_rounded, '$totalSets Total Sets'),
                    ],
                  ),

                  if (routine.description != null && routine.description!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      routine.description!,
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.3),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],

                  const SizedBox(height: 12),

                  // Days List Preview
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: routine.days.map((d) {
                        return Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.cardSolidLight,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AppColors.borderLight),
                          ),
                          child: Text(
                            '${d.dayName} (${d.exercises.length})',
                            style: const TextStyle(fontSize: 11, color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: 14),
                  const Divider(color: AppColors.borderLight, height: 1),
                  const SizedBox(height: 10),

                  // Actions Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (!routine.isActive)
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.green,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          ),
                          onPressed: () => controller.setActivePlan(routine.id),
                          icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                          label: const Text('Set Active', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                        )
                      else
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.cyan,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          ),
                          onPressed: () {
                            Get.to(() => PlanDetailView(initialRoutine: routine));
                          },
                          icon: const Icon(Icons.visibility_outlined, size: 16),
                          label: const Text('View Routine', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                        ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Edit Plan',
                            icon: const Icon(Icons.edit_note_rounded, color: AppColors.cyan, size: 20),
                            onPressed: () {
                              Get.to(() => PlanBuilderView(initialRoutine: routine));
                            },
                          ),
                          IconButton(
                            tooltip: 'Duplicate Plan',
                            icon: const Icon(Icons.copy_rounded, color: AppColors.textSecondary, size: 17),
                            onPressed: () => controller.duplicatePlan(routine.id),
                          ),
                          IconButton(
                            tooltip: 'Delete Plan',
                            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.coral, size: 18),
                            onPressed: () => _confirmDelete(context, routine),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecPill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.cardSolidLight,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: AppColors.accent),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, WorkoutRoutine routine) {
    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.cardSolid,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Program?', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w800)),
        content: Text(
          'Are you sure you want to delete "${routine.name}"? Historical workout records will remain saved.',
          style: const TextStyle(color: AppColors.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.coral,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              controller.deleteRoutine(routine.id);
              Get.back();
            },
            child: const Text('Delete', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
