import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Distinctive exercise thumbnail with athletic imagery,
/// pseudo-3D equipment iconography, and target muscle tag.
class ExerciseThumbnail extends StatelessWidget {
  final String exerciseName;
  final String targetMuscle;
  final double width;
  final double height;
  final BorderRadius? borderRadius;

  const ExerciseThumbnail({
    super.key,
    required this.exerciseName,
    required this.targetMuscle,
    this.width = 68,
    this.height = 68,
    this.borderRadius,
  });

  String _resolveAsset(String muscle) {
    final m = muscle.toLowerCase();
    if (m.contains('chest') || m.contains('push')) return 'assets/bench_press_chest.png';
    if (m.contains('back') || m.contains('pull') || m.contains('lat')) return 'assets/back_deadlift.png';
    if (m.contains('leg') || m.contains('quad') || m.contains('hamstring') || m.contains('squat')) return 'assets/squat_legs.png';
    if (m.contains('shoulder') || m.contains('delt') || m.contains('press') || m.contains('arm') || m.contains('bicep') || m.contains('tricep')) return 'assets/shoulders_arms.png';
    return 'assets/athlete_onboarding.png';
  }

  IconData _resolveEquipmentIcon(String name, String muscle) {
    final n = name.toLowerCase();
    final m = muscle.toLowerCase();

    if (n.contains('barbell') || n.contains('bench') || n.contains('deadlift') || n.contains('squat')) {
      return Icons.fitness_center_rounded;
    }
    if (n.contains('dumbbell') || n.contains('curl') || n.contains('lateral raise') || n.contains('fly')) {
      return Icons.sports_gymnastics_rounded;
    }
    if (n.contains('cable') || n.contains('pulldown') || n.contains('pushdown') || n.contains('row')) {
      return Icons.swap_vert_circle_rounded;
    }
    if (n.contains('machine') || n.contains('leg press') || n.contains('extension')) {
      return Icons.precision_manufacturing_rounded;
    }
    if (n.contains('pull up') || n.contains('chin') || n.contains('dip') || n.contains('push up')) {
      return Icons.accessibility_new_rounded;
    }
    if (m.contains('leg')) return Icons.directions_run_rounded;
    return Icons.fitness_center_rounded;
  }

  Color _resolveAccentColor(String muscle) {
    final m = muscle.toLowerCase();
    if (m.contains('chest')) return AppColors.cyan;
    if (m.contains('back')) return AppColors.accent;
    if (m.contains('leg')) return AppColors.orange;
    if (m.contains('shoulder')) return AppColors.amber;
    if (m.contains('arm')) return AppColors.emerald;
    return AppColors.cyan;
  }

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(12);
    final assetPath = _resolveAsset(targetMuscle);
    final iconData = _resolveEquipmentIcon(exerciseName, targetMuscle);
    final accent = _resolveAccentColor(targetMuscle);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.cardSolidLight,
        borderRadius: radius,
        border: Border.all(color: AppColors.borderLight, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 1. Gym Photography Background
            Image.asset(
              assetPath,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: const Color(0xFF1B1E2B),
                child: Center(
                  child: Icon(iconData, size: height * 0.45, color: accent.withValues(alpha: 0.4)),
                ),
              ),
            ),

            // 2. Athletic Dark Vignette Gradient
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.25),
                    Colors.black.withValues(alpha: 0.75),
                  ],
                ),
              ),
            ),

            // 3. Subtle Isometric Depth Bevel
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 1,
              child: Container(
                color: Colors.white.withValues(alpha: 0.15),
              ),
            ),

            // 4. Centered Equipment Silhouette
            Center(
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  shape: BoxShape.circle,
                  border: Border.all(color: accent.withValues(alpha: 0.6), width: 1.2),
                ),
                child: Icon(
                  iconData,
                  size: height * 0.35,
                  color: accent,
                ),
              ),
            ),

            // 5. Muscle Indicator Micro-tag at bottom
            Positioned(
              bottom: 4,
              left: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  targetMuscle.toUpperCase(),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                    color: accent,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

