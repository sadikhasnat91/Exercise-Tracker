import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../constants/app_colors.dart';
import '../controllers/unit_controller.dart';
import 'perspective_card.dart';

/// Interactive Barbell Plate Calculator & Visual Sleeve Loader.
/// Helps athletes calculate the exact weight plates per side for any target load
/// in KG or LB, respecting the app's global UnitController.
class BarbellPlateCalculatorCard extends StatefulWidget {
  const BarbellPlateCalculatorCard({super.key});

  @override
  State<BarbellPlateCalculatorCard> createState() => _BarbellPlateCalculatorCardState();
}

class _BarbellPlateCalculatorCardState extends State<BarbellPlateCalculatorCard> {
  final UnitController _unitCtrl = UnitController.to;
  final TextEditingController _weightCtrl = TextEditingController();
  double _targetDisplayWeight = 100.0;
  bool _useStandardBar = true; // 20kg/45lb vs 15kg/35lb
  bool? _lastIsKg;

  @override
  void initState() {
    super.initState();
    _syncDefaultsForUnit(_unitCtrl.isKg);
  }

  void _syncDefaultsForUnit(bool isKg) {
    _lastIsKg = isKg;
    _targetDisplayWeight = isKg ? 100.0 : 225.0;
    _weightCtrl.text = _targetDisplayWeight.toStringAsFixed(0);
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    super.dispose();
  }

  void _updateWeight(double next) {
    final minBar = _barWeight(_unitCtrl.isKg);
    final clamped = next.clamp(minBar, _unitCtrl.isKg ? 450.0 : 1000.0);
    setState(() {
      _targetDisplayWeight = clamped;
      _weightCtrl.text = clamped.truncateToDouble() == clamped
          ? clamped.toStringAsFixed(0)
          : clamped.toStringAsFixed(1);
    });
  }

  double _barWeight(bool isKg) {
    if (isKg) return _useStandardBar ? 20.0 : 15.0;
    return _useStandardBar ? 45.0 : 35.0;
  }

  List<_PlateSpec> _calculatePlatesPerSide(bool isKg) {
    final bar = _barWeight(isKg);
    double perSide = (_targetDisplayWeight - bar) / 2.0;
    if (perSide <= 0) return [];

    final available = isKg
        ? <double>[25, 20, 15, 10, 5, 2.5, 1.25]
        : <double>[45, 35, 25, 10, 5, 2.5];

    final result = <_PlateSpec>[];
    for (final plate in available) {
      while (perSide + 0.001 >= plate) {
        result.add(_PlateSpec(weight: plate, isKg: isKg));
        perSide -= plate;
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isKg = _unitCtrl.isKg;
      if (_lastIsKg != isKg) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _syncDefaultsForUnit(isKg);
        });
      }

      final barWeight = _barWeight(isKg);
      final plates = _calculatePlatesPerSide(isKg);
      final perSideTotal = plates.fold<double>(0, (sum, p) => sum + p.weight);
      final loadedTotal = barWeight + (perSideTotal * 2);
      final unitLabel = _unitCtrl.unitLabel;
      final step = isKg ? 2.5 : 5.0;
      final presets = isKg ? [60.0, 80.0, 100.0, 120.0, 140.0] : [135.0, 185.0, 225.0, 275.0, 315.0];

      // Group plate counts for summary text
      final Map<double, int> counts = {};
      for (final p in plates) {
        counts[p.weight] = (counts[p.weight] ?? 0) + 1;
      }

      return PerspectiveCard(
        borderRadius: BorderRadius.circular(16),
        elevation: 8,
        glowColor: AppColors.cyan,
        maxTiltAngle: 0.03,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.cardSolid,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.cyan.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.calculate_rounded, color: AppColors.cyan, size: 18),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'BARBELL PLATE CALCULATOR',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.textPrimary, letterSpacing: 0.8),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                'Exact plate breakdown per side for any target load',
                                style: TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Bar Weight Switcher
                  GestureDetector(
                    onTap: () => setState(() => _useStandardBar = !_useStandardBar),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.cardSolidLight,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.cyan.withValues(alpha: 0.4)),
                      ),
                      child: Text(
                        'Bar: ${barWeight.toStringAsFixed(0)}$unitLabel',
                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.cyan),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Weight Input & Steppers
              Row(
                children: [
                  _buildStepButton(Icons.remove, () => _updateWeight(_targetDisplayWeight - step)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.cardSolidLight,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 82,
                            child: TextField(
                              controller: _weightCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              textAlign: TextAlign.center,
                              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                              ),
                              onChanged: (val) {
                                final parsed = double.tryParse(val);
                                if (parsed != null && parsed >= barWeight) {
                                  setState(() => _targetDisplayWeight = parsed);
                                }
                              },
                            ),
                          ),
                          Text(
                            unitLabel.toUpperCase(),
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.accent),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _buildStepButton(Icons.add, () => _updateWeight(_targetDisplayWeight + step)),
                ],
              ),
              const SizedBox(height: 10),

              // Quick Presets
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: presets.map((w) {
                    final isSel = (_targetDisplayWeight - w).abs() < 0.1;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: GestureDetector(
                        onTap: () => _updateWeight(w),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: isSel ? AppColors.accent : AppColors.cardSolidLight,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: isSel ? AppColors.accent : AppColors.borderLight),
                          ),
                          child: Text(
                            '${w.toStringAsFixed(0)}$unitLabel',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: isSel ? const Color(0xFF0C0D12) : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),

              // Visual Barbell Sleeve Rendering
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF0C0D14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      height: 82,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Left Shaft
                          Container(
                            width: 44,
                            height: 10,
                            decoration: BoxDecoration(
                              color: const Color(0xFF6B7288),
                              borderRadius: const BorderRadius.horizontal(left: Radius.circular(4)),
                            ),
                          ),
                          // Collar
                          Container(
                            width: 8,
                            height: 22,
                            decoration: BoxDecoration(
                              color: const Color(0xFF9CA3AF),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          // Loaded Plates (Left-to-Right sleeve stack)
                          if (plates.isEmpty)
                            Container(
                              width: 72,
                              height: 14,
                              color: const Color(0xFF4B5563),
                              alignment: Alignment.center,
                              child: const Text('EMPTY BAR', style: TextStyle(fontSize: 8, color: Colors.white, fontWeight: FontWeight.bold)),
                            )
                          else
                            Flexible(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: plates.map((p) {
                                    return Container(
                                      width: p.thickness,
                                      height: p.visualHeight,
                                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                                      decoration: BoxDecoration(
                                        color: p.color,
                                        borderRadius: BorderRadius.circular(3),
                                        border: Border.all(color: Colors.black.withValues(alpha: 0.45), width: 1),
                                      ),
                                      alignment: Alignment.center,
                                      child: RotatedBox(
                                        quarterTurns: 3,
                                        child: Text(
                                          p.label,
                                          style: TextStyle(
                                            fontSize: 8,
                                            fontWeight: FontWeight.w900,
                                            color: p.textColor,
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                          // End Sleeve Cap
                          Container(
                            width: 18,
                            height: 12,
                            decoration: const BoxDecoration(
                              color: Color(0xFF4B5563),
                              borderRadius: BorderRadius.horizontal(right: Radius.circular(4)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Divider(color: AppColors.borderLight, height: 1),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            plates.isEmpty
                                ? 'Per Side: Empty Bar (${barWeight.toStringAsFixed(0)}$unitLabel)'
                                : 'Per Side (${perSideTotal.toStringAsFixed(perSideTotal.truncateToDouble() == perSideTotal ? 0 : 2)}$unitLabel): ${counts.entries.map((e) => '${e.value}×${e.key.truncateToDouble() == e.key ? e.key.toStringAsFixed(0) : e.key}$unitLabel').join(' + ')}',
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Loaded: ${loadedTotal.toStringAsFixed(loadedTotal.truncateToDouble() == loadedTotal ? 0 : 1)}$unitLabel',
                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: AppColors.accent),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildStepButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.cardSolidLight,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Icon(icon, color: AppColors.cyan, size: 20),
      ),
    );
  }
}

class _PlateSpec {
  final double weight;
  final bool isKg;

  _PlateSpec({required this.weight, required this.isKg});

  String get label => weight.truncateToDouble() == weight ? weight.toStringAsFixed(0) : weight.toStringAsFixed(1);

  double get visualHeight {
    if (isKg) {
      if (weight >= 20) return 76;
      if (weight >= 15) return 68;
      if (weight >= 10) return 58;
      if (weight >= 5) return 46;
      return 36;
    } else {
      if (weight >= 45) return 76;
      if (weight >= 35) return 68;
      if (weight >= 25) return 58;
      if (weight >= 10) return 46;
      return 36;
    }
  }

  double get thickness {
    if (isKg) {
      if (weight >= 25) return 18;
      if (weight >= 20) return 16;
      if (weight >= 10) return 14;
      return 12;
    } else {
      if (weight >= 45) return 18;
      if (weight >= 25) return 15;
      return 12;
    }
  }

  Color get color {
    if ((isKg && weight == 25) || (!isKg && weight == 45)) return const Color(0xFFEF4444); // Red / 45
    if ((isKg && weight == 20) || (!isKg && weight == 35)) return const Color(0xFF3B82F6); // Blue / 35
    if ((isKg && weight == 15) || (!isKg && weight == 25)) return const Color(0xFFFACC15); // Yellow / 25
    if (weight == 10) return const Color(0xFF10B981); // Green
    if (weight == 5) return const Color(0xFFE5E7EB); // White
    return const Color(0xFF6B7280); // Small change plates
  }

  Color get textColor {
    if (weight == 15 || weight == 25 && !isKg || weight == 5) return Colors.black;
    return Colors.white;
  }
}

