import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Clean, high-performance athletic surface card.
/// Replaces generic blurry glassmorphism with crisp matte surfaces,
/// precision hairline borders, and zero artificial neon glows.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadius? radius;
  final Color? borderColor;
  final Color? backgroundColor;
  final Color? glowColor; // Kept for API compatibility; rendered as subtle accent border
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.radius,
    this.borderColor,
    this.backgroundColor,
    this.glowColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final br = radius ?? BorderRadius.circular(14);
    final effectiveBorderColor = borderColor ?? 
        (glowColor != null ? glowColor!.withValues(alpha: 0.5) : AppColors.borderLight);

    Widget content = Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.cardSolid,
        borderRadius: br,
        border: Border.all(
          color: effectiveBorderColor,
          width: 1.0,
        ),
      ),
      child: child,
    );

    if (onTap != null) {
      content = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: br,
          splashColor: AppColors.accent.withValues(alpha: 0.08),
          highlightColor: AppColors.cardSolidLight,
          child: content,
        ),
      );
    }

    if (margin != null) {
      content = Padding(padding: margin!, child: content);
    }

    return content;
  }
}
