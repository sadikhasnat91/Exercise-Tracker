import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../routes/app_routes.dart';
import '../controllers/workout_controller.dart';
import '../../../data/models/workout_routine_model.dart';
import 'plan_management_view.dart';
import 'plan_builder_view.dart';

class WorkoutRoutinesView extends GetView<WorkoutController> {
  const WorkoutRoutinesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value && controller.routines.isEmpty) {
            return const Center(child: CircularProgressIndicator(color: AppColors.accent));
          }

          final activePlan = controller.activeRoutine;

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // Header
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'TRAINING',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Follow your saved plan & track progressive overload',
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Saved Workout Plans',
                            onPressed: () => Get.to(() => const PlanManagementView()),
                            icon: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.cardSolidLight,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.borderLight),
                              ),
                              child: const Icon(Icons.bookmark_outline_rounded, color: AppColors.cyan, size: 20),
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            tooltip: 'Workout History',
                            onPressed: () => Get.toNamed(AppRoutes.workoutHistory),
                            icon: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.cardSolidLight,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.borderLight),
                              ),
                              child: const Icon(Icons.history_rounded, color: AppColors.accentLight, size: 20),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // If No Plan is Saved -> Show Prominent Empty State
              if (activePlan == null)
                SliverPadding(
                  padding: const EdgeInsets.all(24),
                  sliver: SliverToBoxAdapter(
                    child: GlassCard(
                      padding: const EdgeInsets.all(24),
                      borderColor: AppColors.accentLight.withValues(alpha: 0.4),
                      child: Column(
                        children: [
                          const Icon(Icons.fitness_center_rounded, size: 54, color: AppColors.accentLight),
                          const SizedBox(height: 16),
                          const Text(
                            'No Active Workout Plan',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Create your customized split (Push/Pull/Legs, Upper/Lower, or Custom) once, and all your exercises will be ready every gym day.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: AppColors.textMuted, height: 1.4),
                          ),
                          const SizedBox(height: 24),
                          CustomButton(
                            text: 'CREATE MY WORKOUT PLAN',
                            icon: Icons.add_rounded,
                            onPressed: () => Get.to(() => const PlanBuilderView()),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else ...[
                // Active Plan Header Banner
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.verified_rounded, size: 16, color: AppColors.green),
                            const SizedBox(width: 6),
                            Text(
                              activePlan.name.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        TextButton(
                          onPressed: () => Get.to(() => const PlanManagementView()),
                          child: const Text('Change Plan', style: TextStyle(color: AppColors.cyan, fontSize: 12)),
                        ),
                      ],
                    ),
                  ),
                ),

                // Day Selection Tabs Carousel
                SliverPadding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  sliver: SliverToBoxAdapter(
                    child: SizedBox(
                      height: 48,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: activePlan.days.length,
                        itemBuilder: (context, index) {
                          final day = activePlan.days[index];
                          final isSelected = controller.selectedDayIndex.value == index;

                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(day.dayName),
                              selected: isSelected,
                              selectedColor: AppColors.accent,
                              backgroundColor: AppColors.cardSolidLight,
                              labelStyle: TextStyle(
                                color: isSelected ? Colors.white : AppColors.textSecondary,
                                fontSize: 13,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                              onSelected: (val) {
                                if (val) controller.selectedDayIndex.value = index;
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),

                // Today's Scheduled Workout Overview Hero Card
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  sliver: SliverToBoxAdapter(
                    child: _buildTodayWorkoutHero(context, activePlan),
                  ),
                ),

                // Planned Exercises List for Today
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'PLANNED EXERCISES',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Get.to(() => PlanBuilderView(initialRoutine: activePlan));
                          },
                          icon: const Icon(Icons.edit_outlined, size: 14, color: AppColors.cyan),
                          label: const Text('Edit Routine', style: TextStyle(color: AppColors.cyan, fontSize: 12)),
                        ),
                      ],
                    ),
                  ),
                ),

                // Exercise Cards with Target & Previous Performance
                _buildPlannedExercisesSliver(context, activePlan),
              ],

              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildTodayWorkoutHero(BuildContext context, WorkoutRoutine routine) {
    final day = controller.selectedRoutineDay;
    if (day == null) return const SizedBox.shrink();

    final int totalPlannedSets = day.exercises.fold(0, (sum, ex) => sum + ex.targetSets);
    final int estimatedMinutes = (day.exercises.length * 9) + (totalPlannedSets * 2);

    return GlassCard(
      padding: const EdgeInsets.all(20),
      borderColor: AppColors.accentLight.withValues(alpha: 0.4),
      glowColor: AppColors.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'TODAY\'S WORKOUT',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.accentLight, letterSpacing: 1.0),
                ),
              ),
              Text(
                '~$estimatedMinutes mins',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Text(
            day.dayName,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${day.exercises.length} Exercises Planned • $totalPlannedSets Working Sets',
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),

          // Big Start Workout CTA Button
          CustomButton(
            text: 'START TODAY\'S WORKOUT',
            icon: Icons.play_arrow_rounded,
            height: 52,
            onPressed: () {
              controller.startWorkoutFromRoutineDay(routine, day);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPlannedExercisesSliver(BuildContext context, WorkoutRoutine routine) {
    final day = controller.selectedRoutineDay;
    if (day == null || day.exercises.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.cardSolidLight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Column(
                children: [
                  const Text('No exercises configured for this day yet.', style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.cyan,
                      side: const BorderSide(color: AppColors.cyan),
                    ),
                    onPressed: () => Get.to(() => PlanBuilderView(initialRoutine: routine)),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add Exercises Now'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final ex = day.exercises[index];
            final prev = controller.previousRecords[ex.exerciseName];

            return GlassCard(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              borderColor: AppColors.borderLight.withValues(alpha: 0.5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title & Muscle Badge
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          ex.exerciseName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.cardSolidLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          ex.targetMuscle,
                          style: const TextStyle(fontSize: 11, color: AppColors.cyan, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Planned Target Specs
                  Row(
                    children: [
                      _buildSpecBadge(Icons.repeat_rounded, '${ex.targetSets} Sets × ${ex.repRangeText} Reps', AppColors.accentLight),
                      const SizedBox(width: 8),
                      _buildSpecBadge(Icons.timer_outlined, '${ex.restSeconds}s Rest', AppColors.amber),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Previous Performance Banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.cardSolidLight.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borderLight.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.history_rounded, size: 15, color: AppColors.textMuted),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            prev != null
                                ? 'Last Session: ${prev.summaryText}'
                                : 'No previous log recorded yet. Baseline will be set today.',
                            style: TextStyle(
                              fontSize: 12,
                              color: prev != null ? AppColors.textPrimary : AppColors.textMuted,
                              fontStyle: prev == null ? FontStyle.italic : FontStyle.normal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
          childCount: day.exercises.length,
        ),
      ),
    );
  }

  Widget _buildSpecBadge(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
}
