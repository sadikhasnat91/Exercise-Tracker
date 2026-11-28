import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/controllers/unit_controller.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/fitness_hero_card.dart';
import '../../../core/widgets/exercise_thumbnail.dart';
import '../../../core/widgets/muscle_map_widget.dart';
import '../../../core/widgets/perspective_card.dart';
import '../../../core/widgets/exercise_anatomy_detail_sheet.dart';
import '../../../routes/app_routes.dart';
import '../../dashboard/controllers/dashboard_controller.dart';
import '../../profile/views/profile_view.dart';
import '../controllers/workout_controller.dart';
import '../../../data/models/workout_routine_model.dart';
import 'plan_management_view.dart';
import 'plan_builder_view.dart';

class WorkoutRoutinesView extends GetView<WorkoutController> {
  const WorkoutRoutinesView({super.key});

  @override
  Widget build(BuildContext context) {
    final hPadding = Responsive.horizontalPadding(context);
    final isWide = Responsive.isWide(context);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value && controller.routines.isEmpty) {
            return const Center(child: CircularProgressIndicator(color: AppColors.accent));
          }

          final activePlan = controller.activeRoutine;
          final todayStr = DateFormat('EEEE, MMM d').format(DateTime.now()).toUpperCase();

          return ResponsiveCenter(
            maxWidth: 1100,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // Minimalist Editorial Header
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(hPadding, 16, hPadding, 10),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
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
                                  letterSpacing: 1.4,
                                  color: AppColors.accent,
                                ),
                              ),
                              const SizedBox(height: 3),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: const Text(
                                  'DAILY TRAINING',
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.5,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Center(child: UnitSelectorPill()),
                            const SizedBox(width: 6),
                            IconButton(
                              tooltip: 'Workout Programs',
                              constraints: const BoxConstraints(),
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              onPressed: () => Get.to(() => const PlanManagementView()),
                              icon: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.cardSolidLight,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: const Icon(Icons.folder_outlined, color: AppColors.textSecondary, size: 18),
                              ),
                            ),
                            const SizedBox(width: 2),
                            IconButton(
                              tooltip: 'Workout History',
                              constraints: const BoxConstraints(),
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              onPressed: () => Get.toNamed(AppRoutes.workoutHistory),
                              icon: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.cardSolidLight,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: const Icon(Icons.history_rounded, color: AppColors.textSecondary, size: 18),
                              ),
                            ),
                            const SizedBox(width: 2),
                            IconButton(
                              tooltip: 'Athlete Profile & Body Metrics',
                              constraints: const BoxConstraints(),
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              onPressed: () {
                                if (Get.isRegistered<DashboardController>()) {
                                  Get.find<DashboardController>().changeTab(5);
                                } else {
                                  Get.to(() => const ProfileView());
                                }
                              },
                              icon: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.accent.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.accent.withValues(alpha: 0.5)),
                                ),
                                child: const Icon(Icons.person_rounded, color: AppColors.accent, size: 18),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // If No Active Plan -> Professional Empty State
                if (activePlan == null)
                  SliverPadding(
                    padding: EdgeInsets.all(hPadding),
                    sliver: SliverToBoxAdapter(
                      child: Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: AppColors.cardSolid,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.cardSolidLight,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.borderFocus),
                              ),
                              child: const Icon(Icons.fitness_center_rounded, size: 36, color: AppColors.accent),
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              'No Active Training Program',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Select a workout split (Push/Pull/Legs, Upper/Lower, or Custom Split) to load your structured daily routine and track progressive overload.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
                            ),
                            const SizedBox(height: 24),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 320),
                              child: CustomButton(
                                text: 'CREATE WORKOUT PLAN',
                                icon: Icons.add_rounded,
                                onPressed: () => Get.to(() => const PlanBuilderView()),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else ...[
                  // Active Program Breadcrumb & Day Switcher
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 8),
                    sliver: SliverToBoxAdapter(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppColors.green,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    activePlan.name.toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () => Get.to(() => const PlanManagementView()),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Change Plan', style: TextStyle(color: AppColors.cyan, fontSize: 12, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Split Days Segmented Pill Bar
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    sliver: SliverToBoxAdapter(
                      child: SizedBox(
                        height: 42,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: EdgeInsets.symmetric(horizontal: hPadding),
                          itemCount: activePlan.days.length,
                          itemBuilder: (context, index) {
                            final day = activePlan.days[index];
                            final isSelected = controller.selectedDayIndex.value == index;

                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () => controller.selectedDayIndex.value = index,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: isSelected ? AppColors.accent : AppColors.cardSolid,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: isSelected ? AppColors.accent : AppColors.border,
                                        width: 1.0,
                                      ),
                                    ),
                                    child: Center(
                                      child: Text(
                                        day.dayName,
                                        style: TextStyle(
                                          color: isSelected ? const Color(0xFF0C0D12) : AppColors.textSecondary,
                                          fontSize: 13,
                                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                          letterSpacing: 0.2,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),

                  // Today's Scheduled Workout Hero Card
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 12),
                    sliver: SliverToBoxAdapter(
                      child: _buildTodayWorkoutHero(context, activePlan),
                    ),
                  ),

                  // Planned Exercises Section Title
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(hPadding, 16, hPadding, 10),
                    sliver: SliverToBoxAdapter(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'PLANNED EXERCISES',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                              color: AppColors.textMuted,
                            ),
                          ),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () {
                              Get.to(() => PlanBuilderView(initialRoutine: activePlan));
                            },
                            icon: const Icon(Icons.edit_note_rounded, size: 16, color: AppColors.cyan),
                            label: const Text('Edit Routine', style: TextStyle(color: AppColors.cyan, fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Exercise Cards
                  _buildPlannedExercisesSliver(context, activePlan, hPadding, isWide),
                ],

                const SliverToBoxAdapter(child: SizedBox(height: 90)),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildTodayWorkoutHero(BuildContext context, WorkoutRoutine routine) {
    final day = controller.selectedRoutineDay;
    if (day == null) return const SizedBox.shrink();

    final int totalPlannedSets = day.exercises.fold(0, (sum, ex) => sum + ex.targetSets);
    final int estimatedMinutes = (day.exercises.length * 8) + (totalPlannedSets * 2);

    String heroAsset = 'assets/bench_press_chest.png';
    final dayNameLower = day.dayName.toLowerCase();
    if (dayNameLower.contains('pull') || dayNameLower.contains('back')) {
      heroAsset = 'assets/back_deadlift.png';
    } else if (dayNameLower.contains('leg') || dayNameLower.contains('lower')) {
      heroAsset = 'assets/squat_legs.png';
    } else if (dayNameLower.contains('shoulder') || dayNameLower.contains('arm')) {
      heroAsset = 'assets/shoulders_arms.png';
    }

    final targetMuscles = day.exercises.map((e) => e.targetMuscle).toSet().toList();

    return Column(
      children: [
        FitnessHeroCard(
          title: day.dayName.toUpperCase(),
          subtitle: '${routine.name} • ${day.exercises.length} Exercises • $totalPlannedSets Sets',
          tag: routine.splitType,
          assetPath: heroAsset,
          exerciseCount: day.exercises.length,
          totalSets: totalPlannedSets,
          estimatedMinutes: estimatedMinutes,
          muscleHighlights: targetMuscles,
          onStart: () => controller.startWorkoutFromRoutineDay(routine, day),
          onEdit: () => Get.to(() => PlanBuilderView(initialRoutine: routine)),
        ),
        if (targetMuscles.isNotEmpty) ...[
          const SizedBox(height: 12),
          _buildTodayMuscleBar(day, targetMuscles),
        ],
      ],
    );
  }

  Widget _buildTodayMuscleBar(RoutineDay day, List<String> targetMuscles) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.cardSolid,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          MuscleMapWidget(
            targetMuscle: targetMuscles.join(','),
            width: 70,
            height: 75,
            compact: true,
            showLabel: false,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'TARGET MUSCLE ACTIVATION',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: targetMuscles.map((m) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.cardSolidLight,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.borderFocus),
                      ),
                      child: Text(
                        m,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlannedExercisesSliver(BuildContext context, WorkoutRoutine routine, double hPadding, bool isWide) {
    final day = controller.selectedRoutineDay;
    if (day == null || day.exercises.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 12),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.cardSolid,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Center(
              child: Column(
                children: [
                  const Text('No exercises configured for this day yet.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.cyan,
                      side: const BorderSide(color: AppColors.borderFocus),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () => Get.to(() => PlanBuilderView(initialRoutine: routine)),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add Exercises', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (isWide) {
      return SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: hPadding),
        sliver: SliverToBoxAdapter(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final colWidth = (constraints.maxWidth - 12) / 2;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: day.exercises.map((ex) {
                  return SizedBox(
                    width: colWidth,
                    child: _buildExerciseCard(context, ex),
                  );
                }).toList(),
              );
            },
          ),
        ),
      );
    }

    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: hPadding),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final ex = day.exercises[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildExerciseCard(context, ex),
            );
          },
          childCount: day.exercises.length,
        ),
      ),
    );
  }

  Widget _buildExerciseCard(BuildContext context, RoutineDayExercise ex) {
    final prev = controller.previousRecords[ex.exerciseName];

    return PerspectiveCard(
      borderRadius: BorderRadius.circular(16),
      elevation: 6,
      glowColor: AppColors.cyan,
      maxTiltAngle: 0.03,
      onTap: () {
        ExerciseAnatomyDetailSheet.show(
          context,
          exerciseName: ex.exerciseName,
          targetMuscle: ex.targetMuscle,
        );
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cardSolid,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border, width: 1.0),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExerciseThumbnail(
              exerciseName: ex.exerciseName,
              targetMuscle: ex.targetMuscle,
              width: 70,
              height: 70,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          ex.exerciseName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: AppColors.cardSolidLight,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: Text(
                          ex.targetMuscle.toUpperCase(),
                          style: const TextStyle(fontSize: 9, color: AppColors.cyan, fontWeight: FontWeight.w800, letterSpacing: 0.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  // Planned Target Specs
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _buildSpecBadge(Icons.repeat_rounded, '${ex.targetSets} Sets × ${ex.repRangeText} Reps', AppColors.textSecondary),
                      _buildSpecBadge(Icons.timer_outlined, '${ex.restSeconds}s Rest', AppColors.amber),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Previous Performance Baseline
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.cardSolidLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.history_rounded, size: 13, color: AppColors.textMuted),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            prev != null
                                ? 'Last: ${prev.formatSummary(UnitController.to)}'
                                : 'First session baseline',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: prev != null ? FontWeight.w600 : FontWeight.w400,
                              color: prev != null ? AppColors.textPrimary : AppColors.textMuted,
                              fontStyle: prev == null ? FontStyle.italic : FontStyle.normal,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecBadge(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.cardSolidLight,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}
