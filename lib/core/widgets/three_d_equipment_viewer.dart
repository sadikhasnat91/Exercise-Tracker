import 'dart:math';
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Real interactive 3D Hex-Dumbbell viewer rendered via 3D matrix mathematics,
/// perspective projection, depth sorting, face shading, and touch interaction.
class ThreeDEquipmentViewer extends StatefulWidget {
  final double size;
  final bool autoRotate;
  final Color primaryColor;
  final String label;

  const ThreeDEquipmentViewer({
    super.key,
    this.size = 200,
    this.autoRotate = true,
    this.primaryColor = AppColors.accent,
    this.label = '3D ATHLETIC EQUIPMENT',
  });

  @override
  State<ThreeDEquipmentViewer> createState() => _ThreeDEquipmentViewerState();
}

class _ThreeDEquipmentViewerState extends State<ThreeDEquipmentViewer>
    with SingleTickerProviderStateMixin {
  late AnimationController _autoRotCtrl;
  double _yaw = 0.5;   // Rotation around Y
  double _pitch = 0.2; // Rotation around X
  double _roll = 0.0;  // Rotation around Z
  bool _isDragging = false;
  bool _hologramMode = false;

  @override
  void initState() {
    super.initState();
    _autoRotCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..addListener(() {
        if (widget.autoRotate && !_isDragging) {
          setState(() {
            _yaw += 0.015;
            if (_yaw > 2 * pi) _yaw -= 2 * pi;
          });
        }
      });
    _autoRotCtrl.repeat();
  }

  @override
  void dispose() {
    _autoRotCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (_) => setState(() => _isDragging = true),
      onPanUpdate: (details) {
        setState(() {
          _yaw += details.delta.dx * 0.012;
          _pitch -= details.delta.dy * 0.012;
          _pitch = _pitch.clamp(-pi / 2.2, pi / 2.2);
        });
      },
      onPanEnd: (_) => setState(() => _isDragging = false),
      onDoubleTap: () => setState(() => _hologramMode = !_hologramMode),
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: const Color(0xFF0F1118),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _hologramMode
                ? widget.primaryColor.withValues(alpha: 0.6)
                : AppColors.borderLight,
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.5),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
            if (_hologramMode)
              BoxShadow(
                color: widget.primaryColor.withValues(alpha: 0.2),
                blurRadius: 24,
                spreadRadius: 2,
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              // 1. Subtle 3D Grid floor
              Positioned.fill(
                child: CustomPaint(
                  painter: _GridPainter(
                    pitch: _pitch,
                    yaw: _yaw,
                    color: widget.primaryColor.withValues(alpha: 0.08),
                  ),
                ),
              ),

              // 2. Real 3D Dumbbell CustomPainter
              Positioned.fill(
                child: CustomPaint(
                  painter: _Dumbbell3DPainter(
                    yaw: _yaw,
                    pitch: _pitch,
                    roll: _roll,
                    color: widget.primaryColor,
                    hologramMode: _hologramMode,
                  ),
                ),
              ),

              // 3. Top telemetry overlay
              Positioned(
                top: 10,
                left: 12,
                right: 12,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: widget.primaryColor.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.view_in_ar_rounded, size: 10, color: widget.primaryColor),
                          const SizedBox(width: 4),
                          Text(
                            _hologramMode ? '3D HOLO' : '3D MESH',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: widget.primaryColor,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '360° INTERACTIVE',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),

              // 4. Bottom hint
              Positioned(
                bottom: 8,
                left: 0,
                right: 0,
                child: Center(
                  child: Text(
                    'Drag to rotate 3D • Double-tap mode',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted.withValues(alpha: 0.8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Point3D {
  final double x, y, z;
  const _Point3D(this.x, this.y, this.z);

  _Point3D rotateY(double angle) {
    final cosA = cos(angle);
    final sinA = sin(angle);
    return _Point3D(
      x * cosA + z * sinA,
      y,
      -x * sinA + z * cosA,
    );
  }

  _Point3D rotateX(double angle) {
    final cosA = cos(angle);
    final sinA = sin(angle);
    return _Point3D(
      x,
      y * cosA - z * sinA,
      y * sinA + z * cosA,
    );
  }

  Offset project(double width, double height, double perspective) {
    final scale = perspective / (perspective + z);
    return Offset(
      width / 2 + x * scale,
      height / 2 + y * scale,
    );
  }
}

class _Polygon3D {
  final List<_Point3D> vertices;
  final Color color;
  final bool isOutline;

  _Polygon3D(this.vertices, this.color, {this.isOutline = false});

  double get avgZ {
    return vertices.fold<double>(0.0, (sum, v) => sum + v.z) / vertices.length;
  }
}

class _Dumbbell3DPainter extends CustomPainter {
  final double yaw;
  final double pitch;
  final double roll;
  final Color color;
  final bool hologramMode;

  _Dumbbell3DPainter({
    required this.yaw,
    required this.pitch,
    required this.roll,
    required this.color,
    required this.hologramMode,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const perspective = 300.0;
    final w = size.width;
    final h = size.height;

    // Build Dumbbell 3D Model Vertices
    // Length along X-axis: Handle is in middle (-35 to +35), Left Hex head (-70 to -35), Right Hex head (+35 to +70)
    final polygons = <_Polygon3D>[];

    // 1. Hexagonal Heads Generator
    void addHexHead(double xStart, double xEnd, double radius) {
      const sides = 6;
      final frontFace = <_Point3D>[];
      final backFace = <_Point3D>[];

      for (int i = 0; i < sides; i++) {
        final angle = (i * 2 * pi) / sides;
        final dy = radius * sin(angle);
        final dz = radius * cos(angle);
        frontFace.add(_Point3D(xStart, dy, dz));
        backFace.add(_Point3D(xEnd, dy, dz));
      }

      // Outer Cap
      polygons.add(_Polygon3D(frontFace, const Color(0xFF1E2230)));
      // Inner Cap
      polygons.add(_Polygon3D(backFace.reversed.toList(), const Color(0xFF161924)));

      // Side Hex Facets
      for (int i = 0; i < sides; i++) {
        final next = (i + 1) % sides;
        final facet = [
          frontFace[i],
          frontFace[next],
          backFace[next],
          backFace[i],
        ];
        final facetShade = i % 2 == 0 ? const Color(0xFF232738) : const Color(0xFF2A3045);
        polygons.add(_Polygon3D(facet, facetShade));
      }
    }

    // Left and Right Hex Heads
    addHexHead(-65, -35, 34);
    addHexHead(35, 65, 34);

    // 2. Handle Bar (Cylinder represented with 8 facets)
    const handleSides = 8;
    const handleRadius = 7.0;
    final hFront = <_Point3D>[];
    final hBack = <_Point3D>[];
    for (int i = 0; i < handleSides; i++) {
      final angle = (i * 2 * pi) / handleSides;
      final dy = handleRadius * sin(angle);
      final dz = handleRadius * cos(angle);
      hFront.add(_Point3D(-35, dy, dz));
      hBack.add(_Point3D(35, dy, dz));
    }

    for (int i = 0; i < handleSides; i++) {
      final next = (i + 1) % handleSides;
      final facet = [
        hFront[i],
        hFront[next],
        hBack[next],
        hBack[i],
      ];
      final shade = (i % 2 == 0) ? const Color(0xFF3B435C) : const Color(0xFF2B3142);
      polygons.add(_Polygon3D(facet, shade));
    }

    // 3. Knurling Grip Accents (Kinetic Volt Rings in 3D)
    void addRing(double xPos) {
      final ringPoints = <_Point3D>[];
      for (int i = 0; i <= handleSides; i++) {
        final angle = (i * 2 * pi) / handleSides;
        ringPoints.add(_Point3D(xPos, (handleRadius + 1.0) * sin(angle), (handleRadius + 1.0) * cos(angle)));
      }
      polygons.add(_Polygon3D(ringPoints, color, isOutline: true));
    }

    addRing(-18);
    addRing(0);
    addRing(18);

    // Transform All Vertices by Pitch and Yaw
    final transformedPolys = polygons.map((poly) {
      final rotVertices = poly.vertices.map((v) {
        return v.rotateY(yaw).rotateX(pitch);
      }).toList();
      return _Polygon3D(rotVertices, poly.color, isOutline: poly.isOutline);
    }).toList();

    // Depth Sorting (Painters Algorithm: draw furthest Z first)
    transformedPolys.sort((a, b) => b.avgZ.compareTo(a.avgZ));

    // Render Each Polygon
    final lightDir = _Point3D(0.5, -0.8, -0.6); // Light source from top-front-right

    for (final poly in transformedPolys) {
      final projected = poly.vertices.map((v) => v.project(w, h, perspective)).toList();
      if (projected.isEmpty) continue;

      if (poly.isOutline || hologramMode) {
        // Holographic Wireframe Rendering
        final wirePaint = Paint()
          ..color = hologramMode ? color.withValues(alpha: 0.8) : poly.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = hologramMode ? 1.4 : 1.8
          ..strokeCap = StrokeCap.round;

        final path = Path()..moveTo(projected.first.dx, projected.first.dy);
        for (int i = 1; i < projected.length; i++) {
          path.lineTo(projected[i].dx, projected[i].dy);
        }
        if (!poly.isOutline) path.close();
        canvas.drawPath(path, wirePaint);
      } else {
        // Shaded Solid Face Rendering
        // Calculate normal vector for dynamic lighting calculation
        double intensity = 0.5;
        if (poly.vertices.length >= 3) {
          final v0 = poly.vertices[0];
          final v1 = poly.vertices[1];
          final v2 = poly.vertices[2];
          final ax = v1.x - v0.x;
          final ay = v1.y - v0.y;
          final az = v1.z - v0.z;
          final bx = v2.x - v0.x;
          final by = v2.y - v0.y;
          final bz = v2.z - v0.z;

          // Cross product
          final nx = ay * bz - az * by;
          final ny = az * bx - ax * bz;
          final nz = ax * by - ay * bx;
          final len = sqrt(nx * nx + ny * ny + nz * nz);
          if (len > 0) {
            final dot = (nx * lightDir.x + ny * lightDir.y + nz * lightDir.z) / len;
            intensity = (dot * 0.45 + 0.55).clamp(0.15, 1.0);
          }
        }

        final fillPaint = Paint()
          ..color = Color.lerp(Colors.black, poly.color, intensity)!
          ..style = PaintingStyle.fill;

        final strokePaint = Paint()
          ..color = color.withValues(alpha: 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8;

        final path = Path()..moveTo(projected.first.dx, projected.first.dy);
        for (int i = 1; i < projected.length; i++) {
          path.lineTo(projected[i].dx, projected[i].dy);
        }
        path.close();

        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, strokePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Dumbbell3DPainter oldDelegate) {
    return oldDelegate.yaw != yaw ||
        oldDelegate.pitch != pitch ||
        oldDelegate.hologramMode != hologramMode ||
        oldDelegate.color != color;
  }
}

class _GridPainter extends CustomPainter {
  final double pitch;
  final double yaw;
  final Color color;

  _GridPainter({required this.pitch, required this.yaw, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 0.8;

    const gridSize = 6;
    const spacing = 18.0;
    final cx = size.width / 2;
    final cy = size.height / 2 + 50;

    for (int i = -gridSize; i <= gridSize; i++) {
      final yOffset = cy + i * 6 * cos(pitch);
      canvas.drawLine(
        Offset(cx - 70 + (i * yaw * 3), yOffset),
        Offset(cx + 70 + (i * yaw * 3), yOffset),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) =>
      oldDelegate.pitch != pitch || oldDelegate.yaw != yaw;
}

