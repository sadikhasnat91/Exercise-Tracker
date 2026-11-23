import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import 'custom_button.dart';
import 'perspective_card.dart';

/// High-impact athletic hero section featuring gym photography,
/// dark contrast vignette, training readiness badge, and workout CTA.
class FitnessHeroCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String tag;
  final String assetPath;
  final int exerciseCount;
  final int totalSets;
  final int estimatedMinutes;
  final VoidCallback onStart;
  final VoidCallback? onEdit;
  final List<String> muscleHighlights;

  const FitnessHeroCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.tag,
    this.assetPath = 'assets/bench_press_chest.png',
    required this.exerciseCount,
    required this.totalSets,
    required this.estimatedMinutes,
    required this.onStart,
    this.onEdit,
    this.muscleHighlights = const [],
  });

  @override
  Widget build(BuildContext context) {
    return PerspectiveCard(
      borderRadius: BorderRadius.circular(20),
      elevation: 16,
      glowColor: AppColors.accent,
      maxTiltAngle: 0.10,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardSolid,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.borderLight, width: 1.2),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
            // 1. Athletic Gym Imagery
            Positioned.fill(
              child: Image.asset(
                assetPath,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: const Color(0xFF13151F),
                ),
              ),
            ),

            // 2. Multi-stop Deep Obsidian Fade
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.35, 0.75, 1.0],
                    colors: [
                      Colors.black.withValues(alpha: 0.35),
                      Colors.black.withValues(alpha: 0.65),
                      const Color(0xFF0C0D12).withValues(alpha: 0.92),
                      const Color(0xFF0C0D12),
                    ],
                  ),
                ),
              ),
            ),

            // 3. Subtle Bevel Line
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 1.5,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      AppColors.accent,
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

            // 4. Hero Content
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Top Tags Bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(6),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.accent.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          tag.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF0C0D12),
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.borderLight),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.timer_outlined, size: 13, color: AppColors.accent),
                                const SizedBox(width: 4),
                                Text(
                                  '~$estimatedMinutes min',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (onEdit != null) ...[
                            const SizedBox(width: 6),
                            IconButton(
                              onPressed: onEdit,
                              icon: const Icon(Icons.edit_note_rounded, size: 20, color: AppColors.cyan),
                              tooltip: 'Edit Routine',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // Session Title
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                      letterSpacing: 0.4,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Telemetry Strip
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _buildStatPill(Icons.fitness_center_rounded, '$exerciseCount Exercises', AppColors.cyan),
                      _buildStatPill(Icons.layers_rounded, '$totalSets Sets', AppColors.emerald),
                      if (muscleHighlights.isNotEmpty)
                        ...muscleHighlights.take(3).map((m) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.borderLight),
                            ),
                            child: Text(
                              m,
                              style: const TextStyle(fontSize: 10, color: AppColors.textMuted, fontWeight: FontWeight.w700),
                            ),
                          );
                        }),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // High-Contrast Athletic CTA
                  CustomButton(
                    text: 'START WORKOUT',
                    icon: Icons.play_arrow_rounded,
                    height: 50,
                    onPressed: onStart,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildStatPill(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}

