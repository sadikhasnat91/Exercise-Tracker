import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// High-contrast, tactile athletic action button.
/// Built for real gym environments: high visibility, large touch targets,
/// zero muddy neon glow shadows.
class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? textColor;
  final Gradient? gradient;
  final double? width;
  final double height;
  final double borderRadius;
  final bool isOutlined;

  const CustomButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.backgroundColor,
    this.textColor,
    this.gradient,
    this.width,
    this.height = 50,
    this.borderRadius = 12,
    this.isOutlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool isAccent = backgroundColor == null && gradient == null;
    final Color effectiveBg = backgroundColor ?? (isAccent ? AppColors.accent : Colors.transparent);
    final Color effectiveText = textColor ?? (isAccent ? const Color(0xFF0C0D12) : AppColors.textPrimary);

    return SizedBox(
      width: width ?? double.infinity,
      height: height,
      child: Material(
        color: isOutlined ? Colors.transparent : effectiveBg,
        borderRadius: BorderRadius.circular(borderRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(borderRadius),
          onTap: isLoading ? null : onPressed,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              border: isOutlined ? Border.all(color: AppColors.borderFocus, width: 1.2) : null,
              gradient: isOutlined ? null : gradient,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Center(
              child: isLoading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: effectiveText,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, color: effectiveText, size: 19),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: Text(
                            text,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: effectiveText,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
