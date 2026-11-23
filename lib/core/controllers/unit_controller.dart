import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_colors.dart';
import '../services/supabase_service.dart';

enum WeightUnit { kg, lb }

class UnitController extends GetxController {
  static UnitController get to => Get.find<UnitController>();

  /// Precise international standard conversion factors
  static const double kgToLbRate = 2.20462262;
  static const double lbToKgRate = 0.45359237;

  final Rx<WeightUnit> currentUnit = WeightUnit.kg.obs;
  final SupabaseService _supabase = SupabaseService();

  bool get isKg => currentUnit.value == WeightUnit.kg;
  bool get isLb => currentUnit.value == WeightUnit.lb;
  String get unitLabel => isKg ? 'kg' : 'lb';
  String get unitLabelUpper => isKg ? 'KG' : 'LB';

  @override
  void onInit() {
    super.onInit();
    loadUnitPreference();
  }

  Future<void> loadUnitPreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('preferred_weight_unit');
      if (saved == 'lb') {
        currentUnit.value = WeightUnit.lb;
      } else if (saved == 'kg') {
        currentUnit.value = WeightUnit.kg;
      } else {
        // Check profile
        final p = await _supabase.getProfile();
        if (p != null && p.weightUnit.toLowerCase() == 'lb') {
          currentUnit.value = WeightUnit.lb;
        }
      }
    } catch (e) {
      debugPrint('Error loading unit preference: $e');
    }
  }

  Future<void> setUnit(WeightUnit unit) async {
    if (currentUnit.value == unit) return;
    currentUnit.value = unit;

    final unitStr = unit == WeightUnit.lb ? 'lb' : 'kg';

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('preferred_weight_unit', unitStr);

      final p = await _supabase.getProfile();
      if (p != null) {
        await _supabase.updateProfile(p.copyWith(weightUnit: unitStr));
      }
    } catch (e) {
      debugPrint('Error persisting weight unit preference: $e');
    }
  }

  void toggleUnit() {
    setUnit(isKg ? WeightUnit.lb : WeightUnit.kg);
  }

  /// Converts canonical KG (database storage) to the active unit for UI display
  double toDisplay(double weightInKg) {
    if (weightInKg <= 0) return 0.0;
    if (isKg) return weightInKg;
    return weightInKg * kgToLbRate;
  }

  /// Formats a weight in canonical KG for display, e.g. "70 kg" or "154.3 lb"
  String formatWeight(double weightInKg, {bool includeUnit = true, int decimals = 1}) {
    if (weightInKg <= 0) return includeUnit ? '0 $unitLabel' : '0';
    final val = toDisplay(weightInKg);
    final isWhole = val.truncateToDouble() == val;
    final formatted = isWhole ? val.toStringAsFixed(0) : val.toStringAsFixed(decimals);
    return includeUnit ? '$formatted $unitLabel' : formatted;
  }

  /// Converts user input (entered in current active unit) into canonical KG for database storage
  double toStorageKg(double inputWeight) {
    if (inputWeight <= 0) return 0.0;
    if (isKg) return inputWeight;
    return inputWeight * lbToKgRate;
  }

  /// Smallest practical increment in current unit (2.5 kg or 5 lb)
  double get stepIncrement => isKg ? 2.5 : 5.0;
}

/// A compact, tactile segmented switch [ KG | LB ] for selecting weight units
class UnitSelectorPill extends StatelessWidget {
  final double height;
  final bool showBorder;

  const UnitSelectorPill({
    super.key,
    this.height = 30,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    final unitController = Get.isRegistered<UnitController>()
        ? Get.find<UnitController>()
        : Get.put(UnitController(), permanent: true);

    return Obx(() {
      final isKg = unitController.isKg;

      return Container(
        height: height,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: AppColors.cardSolid,
          borderRadius: BorderRadius.circular(8),
          border: showBorder ? Border.all(color: AppColors.borderLight) : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: () => unitController.setUnit(WeightUnit.kg),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isKg ? AppColors.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'KG',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: isKg ? const Color(0xFF0C0D12) : AppColors.textMuted,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
            GestureDetector(
              onTap: () => unitController.setUnit(WeightUnit.lb),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: !isKg ? AppColors.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'LB',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: !isKg ? const Color(0xFF0C0D12) : AppColors.textMuted,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}

