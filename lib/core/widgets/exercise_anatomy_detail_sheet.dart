import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../constants/app_colors.dart';
import '../services/muscle_anatomy_service.dart';
import 'three_d_muscle_anatomy_viewer.dart';
import 'custom_button.dart';

/// Comprehensive Exercise Detail & 3D Muscle Anatomy Modal Sheet
class ExerciseAnatomyDetailSheet extends StatelessWidget {
  final String exerciseName;
  final String? targetMuscle;
  final VoidCallback? onStartExercise;

  const ExerciseAnatomyDetailSheet({
    super.key,
    required this.exerciseName,
    this.targetMuscle,
    this.onStartExercise,
  });

  static Future<void> show(
    BuildContext context, {
    required String exerciseName,
    String? targetMuscle,
    VoidCallback? onStartExercise,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ExerciseAnatomyDetailSheet(
            exerciseName: exerciseName,
            targetMuscle: targetMuscle,
            onStartExercise: onStartExercise,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mapping = MuscleAnatomyService.resolveExercise(
      exerciseName,
      targetMuscleFallback: targetMuscle,
    );

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.96,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF0F1118),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: Color(0xFF282D3F), width: 1.2),
            ),
          ),
          child: Column(
            children: [
              // 1. Drag Handle
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 6),
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderFocus,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // 2. Top Title Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 12, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                decoration: BoxDecoration(
                                  color: AppColors.accent.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
                                ),
                                child: Text(
                                  (targetMuscle ?? 'STRENGTH').toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.8,
                                    color: AppColors.accent,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                mapping.movementType.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textMuted,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            exerciseName,
                            style: const TextStyle(
                              fontSize: 22,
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
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),

              const Divider(color: AppColors.borderLight, height: 1),

              // 3. Scrollable Content Body
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20),
                  children: [
                    // 3D Muscle Anatomy Viewer
                    ThreeDMuscleAnatomyViewer(
                      mapping: mapping,
                      height: 340,
                    ),

                    const SizedBox(height: 20),

                    // Target Muscle Breakdown Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.cardSolid,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: const [
                              Text(
                                'ANATOMICAL TARGET MATRIX',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.0,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Icon(Icons.query_stats_rounded, size: 16, color: AppColors.accent),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Primary Muscles
                          _buildTargetRow(
                            'PRIMARY MOVER',
                            mapping.primaryMuscles.map((m) {
                              final info = MuscleAnatomyService.muscleRegistry[m];
                              return info?.commonName ?? m.name;
                            }).toList(),
                            AppColors.accent,
                          ),

                          if (mapping.secondaryMuscles.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            const Divider(color: AppColors.borderLight, height: 1),
                            const SizedBox(height: 12),
                            _buildTargetRow(
                              'SECONDARY ASSIST',
                              mapping.secondaryMuscles.map((m) {
                                final info = MuscleAnatomyService.muscleRegistry[m];
                                return info?.commonName ?? m.name;
                              }).toList(),
                              AppColors.cyan,
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Biomechanical Coaching Cues
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.cardSolid,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: const [
                              Icon(Icons.fitness_center_rounded, size: 16, color: AppColors.cyan),
                              SizedBox(width: 8),
                              Text(
                                'EXECUTION & BIOMECHANICAL CUES',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.0,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          ...mapping.coachingCues.asMap().entries.map((entry) {
                            final idx = entry.key + 1;
                            final cue = entry.value;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 20,
                                    height: 20,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: AppColors.cardSolidLight,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: AppColors.borderFocus),
                                    ),
                                    child: Text(
                                      '$idx',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.accent,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      cue,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textSecondary,
                                        height: 1.4,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Bottom Action Button
                    CustomButton(
                      text: onStartExercise != null ? 'START EXERCISE NOW' : 'DONE INSPECTING',
                      icon: onStartExercise != null ? Icons.play_arrow_rounded : Icons.check_rounded,
                      height: 50,
                      onPressed: () {
                        Navigator.of(context).pop();
                        if (onStartExercise != null) {
                          onStartExercise!();
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTargetRow(String title, List<String> muscles, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color, letterSpacing: 0.8),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: muscles.map((m) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.cardSolidLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: color.withValues(alpha: 0.3)),
              ),
              child: Text(
                m,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

