import 'package:flutter/material.dart';

/// Interactive 3D Perspective Card that responds to touch and hover with
/// subtle 3D tilt (Matrix4) and dynamic ambient lighting for depth.
class PerspectiveCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius? borderRadius;
  final Color? glowColor;
  final double maxTiltAngle;
  final EdgeInsetsGeometry? margin;
  final double elevation;

  const PerspectiveCard({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius,
    this.glowColor,
    this.maxTiltAngle = 0.08,
    this.margin,
    this.elevation = 8.0,
  });

  @override
  State<PerspectiveCard> createState() => _PerspectiveCardState();
}

class _PerspectiveCardState extends State<PerspectiveCard> with SingleTickerProviderStateMixin {
  double _tiltX = 0.0;
  double _tiltY = 0.0;
  bool _isHoveredOrPressed = false;
  Offset _pointerOffset = const Offset(0.5, 0.5);

  @override
  Widget build(BuildContext context) {
    final radius = widget.borderRadius ?? BorderRadius.circular(16);
    final glow = widget.glowColor ?? const Color(0xFFCCFF00);

    return Container(
      margin: widget.margin,
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHoveredOrPressed = true),
        onExit: (_) {
          setState(() {
            _isHoveredOrPressed = false;
            _tiltX = 0.0;
            _tiltY = 0.0;
            _pointerOffset = const Offset(0.5, 0.5);
          });
        },
        onHover: (e) {
          final box = context.findRenderObject() as RenderBox?;
          if (box != null && box.hasSize) {
            final size = box.size;
            final local = e.localPosition;
            final px = (local.dx / size.width).clamp(0.0, 1.0);
            final py = (local.dy / size.height).clamp(0.0, 1.0);
            setState(() {
              _pointerOffset = Offset(px, py);
              // Tilt towards the cursor/touch
              _tiltY = (px - 0.5) * widget.maxTiltAngle;
              _tiltX = -(py - 0.5) * widget.maxTiltAngle;
            });
          }
        },
        child: GestureDetector(
          onTap: widget.onTap,
          onTapDown: (details) {
            final box = context.findRenderObject() as RenderBox?;
            if (box != null && box.hasSize) {
              final size = box.size;
              final local = details.localPosition;
              final px = (local.dx / size.width).clamp(0.0, 1.0);
              final py = (local.dy / size.height).clamp(0.0, 1.0);
              setState(() {
                _isHoveredOrPressed = true;
                _pointerOffset = Offset(px, py);
                _tiltY = (px - 0.5) * widget.maxTiltAngle;
                _tiltX = -(py - 0.5) * widget.maxTiltAngle;
              });
            }
          },
          onTapUp: (_) {
            setState(() {
              _isHoveredOrPressed = false;
              _tiltX = 0.0;
              _tiltY = 0.0;
            });
          },
          onTapCancel: () {
            setState(() {
              _isHoveredOrPressed = false;
              _tiltX = 0.0;
              _tiltY = 0.0;
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOutCubic,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0015) // Perspective factor
              ..rotateX(_tiltX)
              ..rotateY(_tiltY)
              ..scale(_isHoveredOrPressed ? 1.012 : 1.0),
            transformAlignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: _isHoveredOrPressed ? 0.65 : 0.45),
                  blurRadius: _isHoveredOrPressed ? widget.elevation * 2 : widget.elevation,
                  offset: Offset(0, _isHoveredOrPressed ? 8 : 4),
                ),
                if (_isHoveredOrPressed)
                  BoxShadow(
                    color: glow.withValues(alpha: 0.15),
                    blurRadius: 18,
                    spreadRadius: -2,
                    offset: Offset(_tiltY * 40, -_tiltX * 40),
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                children: [
                  widget.child,

                  // Dynamic specular reflection layer based on pointer position
                  if (_isHoveredOrPressed)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              center: Alignment(
                                (_pointerOffset.dx - 0.5) * 2.0,
                                (_pointerOffset.dy - 0.5) * 2.0,
                              ),
                              radius: 0.85,
                              colors: [
                                Colors.white.withValues(alpha: 0.06),
                                Colors.transparent,
                              ],
                              stops: const [0.0, 1.0],
                            ),
                          ),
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

