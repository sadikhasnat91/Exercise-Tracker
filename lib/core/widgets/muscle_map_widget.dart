import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Interactive & visual anatomical muscle group map.
/// Highlights specific muscles (Chest, Back, Shoulders, Arms, Legs, Core)
/// on an athletic human silhouette.
class MuscleMapWidget extends StatelessWidget {
  final String targetMuscle;
  final double width;
  final double height;
  final bool showLabel;
  final bool compact;
  final Color? activeColor;

  const MuscleMapWidget({
    super.key,
    required this.targetMuscle,
    this.width = 110,
    this.height = 140,
    this.showLabel = true,
    this.compact = false,
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = targetMuscle.toLowerCase().trim();
    final isBackFocus = normalized.contains('back') || normalized.contains('lat') || normalized.contains('glute') || normalized.contains('hamstring');
    final color = activeColor ?? AppColors.accent;

    return Container(
      width: width,
      height: height,
      padding: EdgeInsets.all(compact ? 4 : 8),
      decoration: BoxDecoration(
        color: AppColors.cardSolidLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: 90,
                height: 120,
                child: CustomPaint(
                  painter: _AthleticBodyPainter(
                    target: normalized,
                    isBack: isBackFocus,
                    highlightColor: color,
                    baseColor: const Color(0xFF272B3C),
                  ),
                ),
              ),
            ),
          ),
          if (showLabel && !compact) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                targetMuscle.toUpperCase(),
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                  color: color,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AthleticBodyPainter extends CustomPainter {
  final String target;
  final bool isBack;
  final Color highlightColor;
  final Color baseColor;

  _AthleticBodyPainter({
    required this.target,
    required this.isBack,
    required this.highlightColor,
    required this.baseColor,
  });

  bool _isHighlighted(List<String> keywords) {
    for (final kw in keywords) {
      if (target.contains(kw)) return true;
    }
    return false;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final basePaint = Paint()
      ..color = baseColor
      ..style = PaintingStyle.fill;

    final glowPaint = Paint()
      ..color = highlightColor.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5)
      ..style = PaintingStyle.fill;

    final activePaint = Paint()
      ..color = highlightColor
      ..style = PaintingStyle.fill;

    // Scaling helper to 90x120 canvas
    final sx = size.width / 90.0;
    final sy = size.height / 120.0;
    canvas.save();
    canvas.scale(sx, sy);

    // 1. Head & Neck
    final headPath = Path()
      ..addOval(const Rect.fromLTWH(39, 4, 12, 16));
    canvas.drawPath(headPath, basePaint);

    final neckPath = Path()
      ..moveTo(42, 19)
      ..lineTo(48, 19)
      ..lineTo(51, 25)
      ..lineTo(39, 25)
      ..close();
    canvas.drawPath(neckPath, basePaint);

    // Muscle Matching
    final isChest = _isHighlighted(['chest', 'bench', 'pectoral', 'push']);
    final isBack = _isHighlighted(['back', 'pull', 'lat', 'row', 'deadlift']);
    final isShoulders = _isHighlighted(['shoulder', 'delt', 'press', 'overhead', 'lateral']);
    final isArms = _isHighlighted(['arm', 'bicep', 'tricep', 'curl', 'extension']);
    final isCore = _isHighlighted(['core', 'ab', 'plank', 'crunch']);
    final isLegs = _isHighlighted(['leg', 'squat', 'quad', 'hamstring', 'calf', 'calves', 'lunge']);

    // 2. Shoulders (Deltoids)
    final leftShoulder = Path()
      ..moveTo(37, 25)
      ..quadraticBezierTo(25, 27, 24, 38)
      ..quadraticBezierTo(30, 41, 35, 36)
      ..close();

    final rightShoulder = Path()
      ..moveTo(53, 25)
      ..quadraticBezierTo(65, 27, 66, 38)
      ..quadraticBezierTo(60, 41, 55, 36)
      ..close();

    if (isShoulders) {
      canvas.drawPath(leftShoulder, glowPaint);
      canvas.drawPath(rightShoulder, glowPaint);
      canvas.drawPath(leftShoulder, activePaint);
      canvas.drawPath(rightShoulder, activePaint);
    } else {
      canvas.drawPath(leftShoulder, basePaint);
      canvas.drawPath(rightShoulder, basePaint);
    }

    // 3. Arms (Biceps/Triceps/Forearms)
    final leftArm = Path()
      ..moveTo(24, 38)
      ..lineTo(18, 54)
      ..lineTo(15, 70)
      ..lineTo(21, 70)
      ..lineTo(26, 54)
      ..lineTo(34, 39)
      ..close();

    final rightArm = Path()
      ..moveTo(66, 38)
      ..lineTo(72, 54)
      ..lineTo(75, 70)
      ..lineTo(69, 70)
      ..lineTo(64, 54)
      ..lineTo(56, 39)
      ..close();

    if (isArms) {
      canvas.drawPath(leftArm, glowPaint);
      canvas.drawPath(rightArm, glowPaint);
      canvas.drawPath(leftArm, activePaint);
      canvas.drawPath(rightArm, activePaint);
    } else {
      canvas.drawPath(leftArm, basePaint);
      canvas.drawPath(rightArm, basePaint);
    }

    // 4. Upper Torso (Chest / Upper Back)
    final leftChest = Path()
      ..moveTo(37, 26)
      ..lineTo(44, 26)
      ..lineTo(44, 42)
      ..lineTo(34, 40)
      ..close();

    final rightChest = Path()
      ..moveTo(53, 26)
      ..lineTo(46, 26)
      ..lineTo(46, 42)
      ..lineTo(56, 40)
      ..close();

    if (isChest || (this.isBack && isBack)) {
      canvas.drawPath(leftChest, glowPaint);
      canvas.drawPath(rightChest, glowPaint);
      canvas.drawPath(leftChest, activePaint);
      canvas.drawPath(rightChest, activePaint);
    } else {
      canvas.drawPath(leftChest, basePaint);
      canvas.drawPath(rightChest, basePaint);
    }

    // 5. Core / Lats
    final corePath = Path()
      ..moveTo(35, 41)
      ..lineTo(55, 41)
      ..lineTo(52, 60)
      ..lineTo(38, 60)
      ..close();

    if (isCore || (!this.isBack && isBack)) {
      canvas.drawPath(corePath, glowPaint);
      canvas.drawPath(corePath, activePaint);
    } else {
      canvas.drawPath(corePath, basePaint);
    }

    // 6. Pelvis / Glutes
    final pelvisPath = Path()
      ..moveTo(37, 60)
      ..lineTo(53, 60)
      ..lineTo(56, 70)
      ..lineTo(34, 70)
      ..close();
    canvas.drawPath(pelvisPath, basePaint);

    // 7. Upper Legs (Quads / Hamstrings)
    final leftThigh = Path()
      ..moveTo(35, 71)
      ..lineTo(44, 71)
      ..lineTo(42, 94)
      ..lineTo(31, 94)
      ..close();

    final rightThigh = Path()
      ..moveTo(55, 71)
      ..lineTo(46, 71)
      ..lineTo(48, 94)
      ..lineTo(59, 94)
      ..close();

    // 8. Lower Legs (Calves)
    final leftCalf = Path()
      ..moveTo(32, 95)
      ..lineTo(41, 95)
      ..lineTo(39, 115)
      ..lineTo(32, 115)
      ..close();

    final rightCalf = Path()
      ..moveTo(58, 95)
      ..lineTo(49, 95)
      ..lineTo(51, 115)
      ..lineTo(58, 115)
      ..close();

    if (isLegs) {
      canvas.drawPath(leftThigh, glowPaint);
      canvas.drawPath(rightThigh, glowPaint);
      canvas.drawPath(leftThigh, activePaint);
      canvas.drawPath(rightThigh, activePaint);
      canvas.drawPath(leftCalf, glowPaint);
      canvas.drawPath(rightCalf, glowPaint);
      canvas.drawPath(leftCalf, activePaint);
      canvas.drawPath(rightCalf, activePaint);
    } else {
      canvas.drawPath(leftThigh, basePaint);
      canvas.drawPath(rightThigh, basePaint);
      canvas.drawPath(leftCalf, basePaint);
      canvas.drawPath(rightCalf, basePaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AthleticBodyPainter oldDelegate) {
    return oldDelegate.target != target ||
        oldDelegate.isBack != isBack ||
        oldDelegate.highlightColor != highlightColor;
  }
}

