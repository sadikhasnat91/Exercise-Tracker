import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../controllers/splash_controller.dart';

/// Premium Athletic Brand Splash Screen
class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _logoScale;
  late Animation<double> _logoFade;
  late Animation<double> _titleFade;
  late Animation<double> _taglineSlide;
  late Animation<double> _pulseGlow;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _logoScale = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOutBack),
      ),
    );

    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.0, 0.45, curve: Curves.easeIn),
      ),
    );

    _titleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.3, 0.75, curve: Curves.easeOut),
      ),
    );

    _taglineSlide = Tween<double>(begin: 20.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.45, 0.85, curve: Curves.easeOutCubic),
      ),
    );

    _pulseGlow = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.4, 1.0, curve: Curves.easeInOutSine),
      ),
    );

    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Get the controller to keep bootstrap running
    Get.find<SplashController>();

    return Scaffold(
      backgroundColor: const Color(0xFF08090C),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Subtle Dark Vignette with Background Image Blur
          Positioned.fill(
            child: Image.asset(
              'assets/splash_athlete.png',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.1),
                  radius: 1.1,
                  colors: [
                    const Color(0xFF0C0D14).withValues(alpha: 0.90),
                    const Color(0xFF07080B).withValues(alpha: 0.98),
                    const Color(0xFF050608),
                  ],
                  stops: const [0.0, 0.6, 1.0],
                ),
              ),
            ),
          ),

          // 2. Animated Athletic Energy Painter
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _animController,
              builder: (context, _) {
                return CustomPaint(
                  painter: _AthleticEnergyPainter(
                    progress: _animController.value,
                    glowScale: _pulseGlow.value,
                  ),
                );
              },
            ),
          ),

          // 3. Central Brand Composition
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Animated Insignia Shield with Refined Logo Presentation
                  AnimatedBuilder(
                    animation: _animController,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _logoScale.value,
                        child: Opacity(
                          opacity: _logoFade.value,
                          child: child,
                        ),
                      );
                    },
                    child: Container(
                      width: 148,
                      height: 148,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10131E),
                        borderRadius: BorderRadius.circular(36),
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.7),
                          width: 2.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accent.withValues(alpha: 0.4),
                            blurRadius: 44,
                            spreadRadius: 4,
                            offset: const Offset(0, 4),
                          ),
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.9),
                            blurRadius: 30,
                            offset: const Offset(0, 16),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(30),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Main Athletic Emblem
                            Positioned.fill(
                              child: Image.asset(
                                'assets/logo.png',
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Center(
                                  child: Icon(
                                    Icons.fitness_center_rounded,
                                    size: 64,
                                    color: AppColors.accent,
                                  ),
                                ),
                              ),
                            ),

                            // Subtle Polished Glass Vignette Inner Ring
                            Positioned.fill(
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(30),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.12),
                                    width: 1.0,
                                  ),
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Colors.white.withValues(alpha: 0.15),
                                      Colors.transparent,
                                      Colors.black.withValues(alpha: 0.35),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Brand Headline & Micro Telemetry
                  AnimatedBuilder(
                    animation: _animController,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _titleFade.value,
                        child: child,
                      );
                    },
                    child: Column(
                      children: [
                        const Text(
                          'FIT LOG AI',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 4.0,
                            color: Colors.white,
                            fontFamily: 'sans-serif',
                            shadows: [
                              Shadow(color: AppColors.accent, blurRadius: 18),
                              Shadow(color: Colors.black87, blurRadius: 12, offset: Offset(0, 3)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Transform.translate(
                          offset: Offset(0, _taglineSlide.value),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
                            ),
                            child: const Text(
                              'FORGED FOR PERFORMANCE • BUILT FOR STRENGTH',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.5,
                                color: AppColors.accent,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 56),

                  // Animated Athletic Telemetry Engine Loader
                  AnimatedBuilder(
                    animation: _animController,
                    builder: (context, _) {
                      final p = _animController.value;
                      final percent = (p * 100).toInt();

                      return Column(
                        children: [
                          SizedBox(
                            width: 200,
                            height: 4,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: LinearProgressIndicator(
                                value: p,
                                backgroundColor: const Color(0xFF1E2232),
                                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accent),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            p < 0.6
                                ? 'CALIBRATING ATHLETIC MATRIX... $percent%'
                                : 'SYNCHRONIZING REVOLUTIONARY ENGINE... $percent%',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF6B7288),
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AthleticEnergyPainter extends CustomPainter {
  final double progress;
  final double glowScale;

  _AthleticEnergyPainter({required this.progress, required this.glowScale});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 - 40;

    // Subtle energy orbital rings
    final ringPaint = Paint()
      ..color = AppColors.accent.withValues(alpha: (0.15 * progress * glowScale).clamp(0.0, 0.35))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawCircle(Offset(cx, cy), 105 * glowScale, ringPaint);
    canvas.drawCircle(Offset(cx, cy), 150 * glowScale, ringPaint..strokeWidth = 0.7);

    // Crosshairs for tactical athletic feel
    final crossPaint = Paint()
      ..color = AppColors.accent.withValues(alpha: 0.18 * progress)
      ..strokeWidth = 0.8;

    canvas.drawLine(Offset(cx - 175, cy), Offset(cx - 125, cy), crossPaint);
    canvas.drawLine(Offset(cx + 125, cy), Offset(cx + 175, cy), crossPaint);
    canvas.drawLine(Offset(cx, cy - 175), Offset(cx, cy - 125), crossPaint);
    canvas.drawLine(Offset(cx, cy + 125), Offset(cx, cy + 175), crossPaint);
  }

  @override
  bool shouldRepaint(covariant _AthleticEnergyPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.glowScale != glowScale;
}
