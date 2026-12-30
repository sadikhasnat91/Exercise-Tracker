import 'dart:math';
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../services/muscle_anatomy_service.dart';

/// Interactive 3D Muscle Anatomy Viewer
/// Renders a muscular human body in Front and Back views with 3D rotation,
/// primary and secondary muscle group highlighting, fiber glow, and touch feedback.
class ThreeDMuscleAnatomyViewer extends StatefulWidget {
  final ExerciseMuscleMapping mapping;
  final double height;
  final bool showControls;
  final bool compact;
  final Color primaryColor;
  final Color secondaryColor;
  final ValueChanged<MuscleInfo>? onMuscleTap;

  const ThreeDMuscleAnatomyViewer({
    super.key,
    required this.mapping,
    this.height = 320,
    this.showControls = true,
    this.compact = false,
    this.primaryColor = AppColors.accent,
    this.secondaryColor = AppColors.cyan,
    this.onMuscleTap,
  });

  @override
  State<ThreeDMuscleAnatomyViewer> createState() => _ThreeDMuscleAnatomyViewerState();
}

class _ThreeDMuscleAnatomyViewerState extends State<ThreeDMuscleAnatomyViewer>
    with TickerProviderStateMixin {
  late BodyOrientation _orientation;
  late AnimationController _flipController;
  late Animation<double> _flipAnimation;
  late AnimationController _pulseController;
  late TransformationController _zoomController;
  double _currentScale = 1.0;
  MuscleGroup? _selectedMuscle;
  double _dragStartX = 0.0;

  @override
  void initState() {
    super.initState();
    _orientation = widget.mapping.primaryOrientation;
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _flipAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOutCubic),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat(reverse: true);

    _zoomController = TransformationController();

    if (_orientation == BodyOrientation.back) {
      _flipController.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant ThreeDMuscleAnatomyViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mapping.exerciseName != widget.mapping.exerciseName ||
        oldWidget.mapping.primaryMuscles.length != widget.mapping.primaryMuscles.length ||
        oldWidget.mapping.secondaryMuscles.length != widget.mapping.secondaryMuscles.length) {
      final newOrientation = widget.mapping.primaryOrientation;
      if (newOrientation != _orientation) {
        _setOrientation(newOrientation);
      }
      _selectedMuscle = null;
    }
  }

  @override
  void dispose() {
    _flipController.dispose();
    _pulseController.dispose();
    _zoomController.dispose();
    super.dispose();
  }

  void _setZoom(double targetScale) {
    final clamped = targetScale.clamp(1.0, 2.6);
    setState(() {
      _currentScale = clamped;
      _zoomController.value = Matrix4.identity()..scale(clamped);
    });
  }

  void _setOrientation(BodyOrientation orientation) {
    setState(() {
      _orientation = orientation;
      _selectedMuscle = null;
      if (orientation == BodyOrientation.front) {
        _flipController.reverse();
      } else {
        _flipController.forward();
      }
    });
  }

  void _toggleOrientation() {
    _setOrientation(_orientation == BodyOrientation.front ? BodyOrientation.back : BodyOrientation.front);
  }

  @override
  Widget build(BuildContext context) {
    final primaryList = widget.mapping.primaryMuscles;
    final secondaryList = widget.mapping.secondaryMuscles;

    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        color: const Color(0xFF0F1118),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderLight, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.6),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            // 1. Subtle Studio Lighting & Radial Backdrop
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.2),
                    radius: 0.9,
                    colors: [
                      widget.primaryColor.withValues(alpha: 0.08),
                      const Color(0xFF0C0D12).withValues(alpha: 0.95),
                      const Color(0xFF08090C),
                    ],
                  ),
                ),
              ),
            ),

            // 2. 3D Body Canvas with Pinch-to-Zoom & Horizontal Drag to Flip
            Positioned.fill(
              child: GestureDetector(
                onHorizontalDragStart: (details) => _dragStartX = details.localPosition.dx,
                onHorizontalDragEnd: (details) {
                  if (_currentScale > 1.05) return;
                  final delta = details.primaryVelocity ?? 0;
                  if (delta > 200 && _orientation == BodyOrientation.back) {
                    _setOrientation(BodyOrientation.front);
                  } else if (delta < -200 && _orientation == BodyOrientation.front) {
                    _setOrientation(BodyOrientation.back);
                  }
                },
                child: InteractiveViewer(
                  transformationController: _zoomController,
                  minScale: 1.0,
                  maxScale: 2.6,
                  panEnabled: _currentScale > 1.05,
                  onInteractionEnd: (_) {
                    final s = _zoomController.value.getMaxScaleOnAxis();
                    if ((s - _currentScale).abs() > 0.02) {
                      setState(() => _currentScale = s);
                    }
                  },
                  child: Center(
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_flipAnimation, _pulseController]),
                      builder: (context, child) {
                        final angle = _flipAnimation.value * pi;
                        final isUnder = angle > (pi / 2);

                        return Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.0015)
                            ..rotateY(angle),
                          child: isUnder
                              // Back View (rotated back so it doesn't appear mirrored)
                              ? Transform(
                                  alignment: Alignment.center,
                                  transform: Matrix4.identity()..rotateY(pi),
                                  child: _buildBodyCanvas(
                                    BodyOrientation.back,
                                    primaryList,
                                    secondaryList,
                                  ),
                                )
                              // Front View
                              : _buildBodyCanvas(
                                  BodyOrientation.front,
                                  primaryList,
                                  secondaryList,
                                ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),

            // 3. Top Controls (Orientation Toggle Pill & Movement Tag)
            if (widget.showControls)
              Positioned(
                top: 12,
                left: 14,
                right: 14,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Front / Back 3D Segmented Toggle
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildOrientationButton('FRONT', BodyOrientation.front),
                          _buildOrientationButton('BACK', BodyOrientation.back),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),

                    // Exercise Movement Type Pill
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: widget.primaryColor.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.hub_rounded, size: 12, color: widget.primaryColor),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                '${widget.mapping.movementType.toUpperCase()} • ${widget.mapping.mechanics.toUpperCase()}',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                  color: widget.primaryColor,
                                  letterSpacing: 0.8,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // 4. Floating Muscle Telemetry Card (shown when tapping on a muscle)
            if (_selectedMuscle != null)
              Positioned(
                top: 56,
                left: 16,
                right: 16,
                child: _buildMuscleDetailBanner(_selectedMuscle!),
              ),

            // 5. Bottom Interactive Legend (wraps cleanly on compact cards)
            Positioned(
              bottom: 10,
              left: 12,
              right: 12,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildLegendPill('PRIMARY', widget.primaryColor, primaryList.isNotEmpty),
                        const SizedBox(width: 6),
                        _buildLegendPill('SECONDARY', widget.secondaryColor, secondaryList.isNotEmpty),
                      ],
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Zoom Controls
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AppColors.borderLight),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              GestureDetector(
                                onTap: () => _setZoom(_currentScale - 0.4),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 4),
                                  child: Icon(Icons.zoom_out_rounded, size: 13, color: AppColors.textSecondary),
                                ),
                              ),
                              GestureDetector(
                                onTap: () => _setZoom(1.0),
                                child: Text(
                                  '${_currentScale.toStringAsFixed(1)}x',
                                  style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppColors.textMuted),
                                ),
                              ),
                              GestureDetector(
                                onTap: () => _setZoom(_currentScale + 0.4),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 4),
                                  child: Icon(Icons.zoom_in_rounded, size: 13, color: AppColors.textSecondary),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: _toggleOrientation,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.borderLight),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.sync_rounded, size: 12, color: AppColors.textSecondary),
                                SizedBox(width: 4),
                                Text(
                                  '3D FLIP',
                                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppColors.textSecondary, letterSpacing: 0.8),
                                ),
                              ],
                            ),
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

  Widget _buildOrientationButton(String label, BodyOrientation target) {
    final isActive = _orientation == target;
    return GestureDetector(
      onTap: () => _setOrientation(target),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: isActive ? widget.primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.6,
            color: isActive ? const Color(0xFF0C0D12) : AppColors.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _buildLegendPill(String label, Color color, bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: active ? color.withValues(alpha: 0.5) : AppColors.borderLight),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: active ? color : AppColors.textMuted,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w900,
              color: active ? color : AppColors.textMuted,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMuscleDetailBanner(MuscleGroup group) {
    final info = MuscleAnatomyService.muscleRegistry[group];
    if (info == null) return const SizedBox.shrink();

    final isPrimary = widget.mapping.primaryMuscles.contains(group);
    final color = isPrimary ? widget.primaryColor : widget.secondaryColor;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF161924),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.6)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.15),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(Icons.flash_on_rounded, size: 16, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      info.commonName.toUpperCase(),
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: color, letterSpacing: 0.5),
                    ),
                    Text(
                      isPrimary ? 'PRIMARY (95% LOAD)' : 'SECONDARY ASSIST',
                      style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: color),
                    ),
                  ],
                ),
                Text(
                  info.latinName,
                  style: const TextStyle(fontSize: 10, color: AppColors.textMuted, fontStyle: FontStyle.italic),
                ),
                const SizedBox(height: 2),
                Text(
                  info.function,
                  style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 14, color: AppColors.textMuted),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onPressed: () => setState(() => _selectedMuscle = null),
          ),
        ],
      ),
    );
  }

  Widget _buildBodyCanvas(
    BodyOrientation orientation,
    List<MuscleGroup> primary,
    List<MuscleGroup> secondary,
  ) {
    return SizedBox(
      width: 170,
      height: 250,
      child: CustomPaint(
        painter: _AnatomicalMuscularPainter(
          orientation: orientation,
          primaryMuscles: primary,
          secondaryMuscles: secondary,
          selectedMuscle: _selectedMuscle,
          primaryColor: widget.primaryColor,
          secondaryColor: widget.secondaryColor,
          pulseValue: _pulseController.value,
          onTapMuscle: (group) {
            setState(() => _selectedMuscle = group);
            final info = MuscleAnatomyService.muscleRegistry[group];
            if (info != null && widget.onMuscleTap != null) {
              widget.onMuscleTap!(info);
            }
          },
        ),
      ),
    );
  }
}

/// High-Definition Anatomical Muscular Painter
/// Renders true athletic muscular silhouettes for Front & Back anatomy.
class _AnatomicalMuscularPainter extends CustomPainter {
  final BodyOrientation orientation;
  final List<MuscleGroup> primaryMuscles;
  final List<MuscleGroup> secondaryMuscles;
  final MuscleGroup? selectedMuscle;
  final Color primaryColor;
  final Color secondaryColor;
  final double pulseValue;
  final ValueChanged<MuscleGroup> onTapMuscle;

  _AnatomicalMuscularPainter({
    required this.orientation,
    required this.primaryMuscles,
    required this.secondaryMuscles,
    required this.selectedMuscle,
    required this.primaryColor,
    required this.secondaryColor,
    required this.pulseValue,
    required this.onTapMuscle,
  });

  Color _resolveColor(MuscleGroup group) {
    if (primaryMuscles.contains(group)) return primaryColor;
    if (secondaryMuscles.contains(group)) return secondaryColor;
    return const Color(0xFF222736); // Deep athletic studio graphite
  }

  bool _isLit(MuscleGroup group) {
    return primaryMuscles.contains(group) || secondaryMuscles.contains(group);
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Coordinate scale normalized to 100 x 200 grid
    final sx = size.width / 100.0;
    final sy = size.height / 200.0;
    canvas.save();
    canvas.scale(sx, sy);

    final bonePaint = Paint()
      ..color = const Color(0xFF141722)
      ..style = PaintingStyle.fill;

    final contourPaint = Paint()
      ..color = const Color(0xFF0A0C12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    void drawMuscle({
      required Path path,
      required MuscleGroup group,
      bool hasFibers = true,
    }) {
      final color = _resolveColor(group);
      final isHighlighted = _isLit(group);
      final isPrimary = primaryMuscles.contains(group);
      final isSelected = selectedMuscle == group;

      // Dynamic animated glow halo on active muscles (stronger emphasis on primary muscles)
      if (isHighlighted) {
        final double glowAlpha = isSelected
            ? 0.72
            : isPrimary
                ? (0.38 + 0.32 * pulseValue)
                : (0.16 + 0.14 * pulseValue);
        final double glowBlur = isPrimary ? (7.0 + 4.0 * pulseValue) : 4.5;
        final glowPaint = Paint()
          ..color = color.withValues(alpha: glowAlpha)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowBlur)
          ..style = PaintingStyle.fill;
        canvas.drawPath(path, glowPaint);
      }

      // Base muscle body
      final fillPaint = Paint()
        ..color = isSelected
            ? color.withValues(alpha: 0.96)
            : isPrimary
                ? color.withValues(alpha: 0.85 + 0.15 * pulseValue)
                : (isHighlighted ? color.withValues(alpha: 0.68 + 0.12 * pulseValue) : color)
        ..style = PaintingStyle.fill;

      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, contourPaint);

      // Subtle muscular fiber highlights
      if (isHighlighted && hasFibers) {
        final fiberPaint = Paint()
          ..color = Colors.white.withValues(alpha: isPrimary ? (0.35 + 0.25 * pulseValue) : 0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isPrimary ? 0.75 : 0.5;
        canvas.drawPath(path, fiberPaint);
      }
    }

    if (orientation == BodyOrientation.front) {
      // ==================== FRONT ANATOMY ====================
      // 1. Head & Jaw
      final head = Path()..addOval(const Rect.fromLTWH(42, 6, 16, 20));
      canvas.drawPath(head, bonePaint);

      // Neck
      final neck = Path()
        ..moveTo(45, 23)
        ..lineTo(55, 23)
        ..lineTo(58, 30)
        ..lineTo(42, 30)
        ..close();
      canvas.drawPath(neck, bonePaint);

      // 2. Traps (Front view)
      final lTrap = Path()
        ..moveTo(42, 26)
        ..lineTo(32, 32)
        ..lineTo(38, 33)
        ..lineTo(44, 30)
        ..close();
      final rTrap = Path()
        ..moveTo(58, 26)
        ..lineTo(68, 32)
        ..lineTo(62, 33)
        ..lineTo(56, 30)
        ..close();
      drawMuscle(path: lTrap, group: MuscleGroup.traps);
      drawMuscle(path: rTrap, group: MuscleGroup.traps);

      // 3. Deltoids (Shoulders)
      final lDelt = Path()
        ..moveTo(32, 32)
        ..quadraticBezierTo(20, 36, 19, 48)
        ..quadraticBezierTo(27, 51, 31, 46)
        ..close();
      final rDelt = Path()
        ..moveTo(68, 32)
        ..quadraticBezierTo(80, 36, 81, 48)
        ..quadraticBezierTo(73, 51, 69, 46)
        ..close();
      drawMuscle(path: lDelt, group: MuscleGroup.anteriorDeltoid);
      drawMuscle(path: rDelt, group: MuscleGroup.anteriorDeltoid);

      // 4. Pectorals (Chest)
      final lPec = Path()
        ..moveTo(34, 33)
        ..lineTo(49, 33)
        ..lineTo(49, 52)
        ..quadraticBezierTo(38, 54, 30, 48)
        ..close();
      final rPec = Path()
        ..moveTo(66, 33)
        ..lineTo(51, 33)
        ..lineTo(51, 52)
        ..quadraticBezierTo(62, 54, 70, 48)
        ..close();
      drawMuscle(path: lPec, group: MuscleGroup.chest);
      drawMuscle(path: rPec, group: MuscleGroup.chest);

      // 5. Biceps & Brachialis
      final lBicep = Path()
        ..moveTo(20, 48)
        ..lineTo(14, 68)
        ..lineTo(22, 68)
        ..lineTo(28, 50)
        ..close();
      final rBicep = Path()
        ..moveTo(80, 48)
        ..lineTo(86, 68)
        ..lineTo(78, 68)
        ..lineTo(72, 50)
        ..close();
      drawMuscle(path: lBicep, group: MuscleGroup.biceps);
      drawMuscle(path: rBicep, group: MuscleGroup.biceps);

      // 6. Forearms (Flexors)
      final lForearm = Path()
        ..moveTo(14, 69)
        ..lineTo(9, 90)
        ..lineTo(17, 90)
        ..lineTo(22, 69)
        ..close();
      final rForearm = Path()
        ..moveTo(86, 69)
        ..lineTo(91, 90)
        ..lineTo(83, 90)
        ..lineTo(78, 69)
        ..close();
      drawMuscle(path: lForearm, group: MuscleGroup.forearms);
      drawMuscle(path: rForearm, group: MuscleGroup.forearms);

      // Hands
      canvas.drawCircle(const Offset(13, 95), 4, bonePaint);
      canvas.drawCircle(const Offset(87, 95), 4, bonePaint);

      // 7. Core (Rectus Abdominis 6-Pack)
      final abs = Path()
        ..moveTo(40, 54)
        ..lineTo(60, 54)
        ..lineTo(57, 85)
        ..lineTo(43, 85)
        ..close();
      drawMuscle(path: abs, group: MuscleGroup.abs);

      // Obliques
      final lOblique = Path()
        ..moveTo(30, 52)
        ..lineTo(39, 54)
        ..lineTo(42, 85)
        ..lineTo(34, 82)
        ..close();
      final rOblique = Path()
        ..moveTo(70, 52)
        ..lineTo(61, 54)
        ..lineTo(58, 85)
        ..lineTo(66, 82)
        ..close();
      drawMuscle(path: lOblique, group: MuscleGroup.obliques);
      drawMuscle(path: rOblique, group: MuscleGroup.obliques);

      // Pelvis
      final pelvis = Path()
        ..moveTo(34, 83)
        ..lineTo(66, 83)
        ..lineTo(55, 96)
        ..lineTo(45, 96)
        ..close();
      canvas.drawPath(pelvis, bonePaint);

      // 8. Quadriceps (Quads)
      final lQuad = Path()
        ..moveTo(34, 96)
        ..lineTo(47, 96)
        ..quadraticBezierTo(48, 125, 43, 142)
        ..lineTo(32, 142)
        ..quadraticBezierTo(28, 120, 34, 96)
        ..close();
      final rQuad = Path()
        ..moveTo(66, 96)
        ..lineTo(53, 96)
        ..quadraticBezierTo(52, 125, 57, 142)
        ..lineTo(68, 142)
        ..quadraticBezierTo(72, 120, 66, 96)
        ..close();
      drawMuscle(path: lQuad, group: MuscleGroup.quads);
      drawMuscle(path: rQuad, group: MuscleGroup.quads);

      // Knees
      canvas.drawOval(const Rect.fromLTWH(33, 143, 9, 8), bonePaint);
      canvas.drawOval(const Rect.fromLTWH(58, 143, 9, 8), bonePaint);

      // 9. Calves & Tibialis Anterior (Shins)
      final lCalf = Path()
        ..moveTo(32, 152)
        ..quadraticBezierTo(27, 168, 33, 185)
        ..lineTo(40, 185)
        ..quadraticBezierTo(43, 168, 41, 152)
        ..close();
      final rCalf = Path()
        ..moveTo(68, 152)
        ..quadraticBezierTo(73, 168, 67, 185)
        ..lineTo(60, 185)
        ..quadraticBezierTo(57, 168, 59, 152)
        ..close();
      drawMuscle(path: lCalf, group: MuscleGroup.calves);
      drawMuscle(path: rCalf, group: MuscleGroup.calves);

      // Feet
      canvas.drawOval(const Rect.fromLTWH(30, 186, 12, 6), bonePaint);
      canvas.drawOval(const Rect.fromLTWH(58, 186, 12, 6), bonePaint);

    } else {
      // ==================== BACK ANATOMY ====================
      // 1. Back of Head & Neck
      final head = Path()..addOval(const Rect.fromLTWH(42, 6, 16, 20));
      canvas.drawPath(head, bonePaint);

      // 2. Trapezius (Diamond Traps)
      final traps = Path()
        ..moveTo(50, 24)
        ..lineTo(66, 33)
        ..lineTo(50, 56)
        ..lineTo(34, 33)
        ..close();
      drawMuscle(path: traps, group: MuscleGroup.traps);

      // 3. Posterior Deltoids (Rear Delts)
      final lRearDelt = Path()
        ..moveTo(34, 33)
        ..quadraticBezierTo(20, 36, 19, 47)
        ..quadraticBezierTo(27, 50, 32, 45)
        ..close();
      final rRearDelt = Path()
        ..moveTo(66, 33)
        ..quadraticBezierTo(80, 36, 81, 47)
        ..quadraticBezierTo(73, 50, 68, 45)
        ..close();
      drawMuscle(path: lRearDelt, group: MuscleGroup.posteriorDeltoid);
      drawMuscle(path: rRearDelt, group: MuscleGroup.posteriorDeltoid);

      // 4. Latissimus Dorsi (Lats V-Taper)
      final lLats = Path()
        ..moveTo(33, 44)
        ..lineTo(49, 56)
        ..lineTo(45, 82)
        ..lineTo(31, 74)
        ..close();
      final rLats = Path()
        ..moveTo(67, 44)
        ..lineTo(51, 56)
        ..lineTo(55, 82)
        ..lineTo(69, 74)
        ..close();
      drawMuscle(path: lLats, group: MuscleGroup.latissimusDorsi);
      drawMuscle(path: rLats, group: MuscleGroup.latissimusDorsi);

      // 5. Triceps (Long & Lateral Heads)
      final lTricep = Path()
        ..moveTo(19, 47)
        ..lineTo(14, 68)
        ..lineTo(22, 68)
        ..lineTo(29, 49)
        ..close();
      final rTricep = Path()
        ..moveTo(81, 47)
        ..lineTo(86, 68)
        ..lineTo(78, 68)
        ..lineTo(71, 49)
        ..close();
      drawMuscle(path: lTricep, group: MuscleGroup.triceps);
      drawMuscle(path: rTricep, group: MuscleGroup.triceps);

      // Forearms (Extensors)
      final lForearmB = Path()
        ..moveTo(14, 69)
        ..lineTo(9, 90)
        ..lineTo(17, 90)
        ..lineTo(22, 69)
        ..close();
      final rForearmB = Path()
        ..moveTo(86, 69)
        ..lineTo(91, 90)
        ..lineTo(83, 90)
        ..lineTo(78, 69)
        ..close();
      drawMuscle(path: lForearmB, group: MuscleGroup.forearms);
      drawMuscle(path: rForearmB, group: MuscleGroup.forearms);

      canvas.drawCircle(const Offset(13, 95), 4, bonePaint);
      canvas.drawCircle(const Offset(87, 95), 4, bonePaint);

      // 6. Lower Back (Erector Spinae)
      final erectors = Path()
        ..moveTo(45, 78)
        ..lineTo(55, 78)
        ..lineTo(54, 94)
        ..lineTo(46, 94)
        ..close();
      drawMuscle(path: erectors, group: MuscleGroup.lowerBack);

      // 7. Gluteus Maximus (Glutes)
      final lGlute = Path()
        ..moveTo(33, 85)
        ..lineTo(49, 93)
        ..lineTo(49, 114)
        ..quadraticBezierTo(32, 115, 30, 96)
        ..close();
      final rGlute = Path()
        ..moveTo(67, 85)
        ..lineTo(51, 93)
        ..lineTo(51, 114)
        ..quadraticBezierTo(68, 115, 70, 96)
        ..close();
      drawMuscle(path: lGlute, group: MuscleGroup.glutes);
      drawMuscle(path: rGlute, group: MuscleGroup.glutes);

      // 8. Hamstrings
      final lHam = Path()
        ..moveTo(31, 116)
        ..lineTo(48, 116)
        ..lineTo(45, 142)
        ..lineTo(32, 142)
        ..close();
      final rHam = Path()
        ..moveTo(69, 116)
        ..lineTo(52, 116)
        ..lineTo(55, 142)
        ..lineTo(68, 142)
        ..close();
      drawMuscle(path: lHam, group: MuscleGroup.hamstrings);
      drawMuscle(path: rHam, group: MuscleGroup.hamstrings);

      // Back of Knees
      canvas.drawOval(const Rect.fromLTWH(33, 143, 9, 8), bonePaint);
      canvas.drawOval(const Rect.fromLTWH(58, 143, 9, 8), bonePaint);

      // 9. Calves (Gastrocnemius Diamonds)
      final lCalfB = Path()
        ..moveTo(32, 152)
        ..quadraticBezierTo(26, 168, 33, 185)
        ..lineTo(40, 185)
        ..quadraticBezierTo(44, 168, 41, 152)
        ..close();
      final rCalfB = Path()
        ..moveTo(68, 152)
        ..quadraticBezierTo(74, 168, 67, 185)
        ..lineTo(60, 185)
        ..quadraticBezierTo(56, 168, 59, 152)
        ..close();
      drawMuscle(path: lCalfB, group: MuscleGroup.calves);
      drawMuscle(path: rCalfB, group: MuscleGroup.calves);

      // Heels
      canvas.drawOval(const Rect.fromLTWH(31, 186, 10, 6), bonePaint);
      canvas.drawOval(const Rect.fromLTWH(59, 186, 10, 6), bonePaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AnatomicalMuscularPainter oldDelegate) {
    return oldDelegate.orientation != orientation ||
        oldDelegate.primaryMuscles != primaryMuscles ||
        oldDelegate.secondaryMuscles != secondaryMuscles ||
        oldDelegate.selectedMuscle != selectedMuscle ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.pulseValue != pulseValue;
  }
}

