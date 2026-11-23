import 'package:flutter/material.dart';

/// Smooth animated number counter widget for fitness metrics
class AnimatedCounter extends StatelessWidget {
  final num value;
  final TextStyle? style;
  final String prefix;
  final String suffix;
  final int fractionDigits;
  final Duration duration;
  final Curve curve;

  const AnimatedCounter({
    super.key,
    required this.value,
    this.style,
    this.prefix = '',
    this.suffix = '',
    this.fractionDigits = 0,
    this.duration = const Duration(milliseconds: 900),
    this.curve = Curves.easeOutCubic,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: value.toDouble()),
      duration: duration,
      curve: curve,
      builder: (context, val, child) {
        final formattedVal = fractionDigits == 0
            ? val.toInt().toString()
            : val.toStringAsFixed(fractionDigits);
        return Text(
          '$prefix$formattedVal$suffix',
          style: style,
        );
      },
    );
  }
}

