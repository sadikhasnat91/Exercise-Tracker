import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/muscle_anatomy_service.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/exercise_anatomy_detail_sheet.dart';
import '../../../core/widgets/three_d_muscle_anatomy_viewer.dart';
import '../../../data/models/exercise_model.dart';
import '../controllers/workout_controller.dart';

class ExercisePickerSheet extends StatefulWidget {
  final void Function(ExerciseModel exercise) onExerciseSelected;

  const ExercisePickerSheet({
    super.key,
    required this.onExerciseSelected,
  });

  @override
  State<ExercisePickerSheet> createState() => _ExercisePickerSheetState();
}

class _ExercisePickerSheetState extends State<ExercisePickerSheet> {
  final WorkoutController controller = Get.find<WorkoutController>();
  final TextEditingController searchController = TextEditingController();
  String selectedCategory = 'All';

  final List<String> categories = const [
    'All',
    'Chest',
    'Back',
    'Shoulders',
    'Biceps',
    'Triceps',
    'Legs',
    'Abs',
    'Cardio',
  ];

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 680),
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: AppColors.cardSolid,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: AppColors.borderLight,
              borderRadius: BorderRadius.circular(10),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Select Exercise',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _showCreateCustomExerciseDialog(context),
                  icon: const Icon(Icons.add_rounded, size: 18, color: AppColors.cyan),
                  label: const Text(
                    'Custom',
                    style: TextStyle(color: AppColors.cyan, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),

          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: TextField(
              controller: searchController,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search by exercise name or equipment...',
                hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.accentLight, size: 20),
                suffixIcon: searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, color: AppColors.textMuted, size: 18),
                        onPressed: () {
                          searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColors.cardSolidLight,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ),

          // Muscle Category Filter Chips
          SizedBox(
            height: 44,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final cat = categories[index];
                final isSelected = selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    selectedColor: AppColors.accent,
                    backgroundColor: AppColors.cardSolidLight,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: (val) {
                      if (val) {
                        setState(() {
                          selectedCategory = cat;
                        });
                      }
                    },
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),

          // Exercise List
          Expanded(
            child: Obx(() {
              final query = searchController.text.trim().toLowerCase();
              final allExercises = controller.exercises;

              final filtered = allExercises.where((ex) {
                final matchesCategory = selectedCategory == 'All' ||
                    ex.targetMuscle.toLowerCase() == selectedCategory.toLowerCase();
                final matchesQuery = query.isEmpty ||
                    ex.name.toLowerCase().contains(query) ||
                    ex.equipment.toLowerCase().contains(query);
                return matchesCategory && matchesQuery;
              }).toList();

              if (filtered.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.search_off_rounded, size: 48, color: AppColors.textMuted),
                      const SizedBox(height: 12),
                      Text(
                        'No exercises found for "$query"',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.cyan,
                          side: const BorderSide(color: AppColors.cyan),
                        ),
                        onPressed: () => _showCreateCustomExerciseDialog(context, initialName: query),
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Create this custom exercise'),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final ex = filtered[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: AppColors.cardSolidLight.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borderLight.withValues(alpha: 0.3)),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _getMuscleColor(ex.targetMuscle).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          _getMuscleIcon(ex.targetMuscle),
                          color: _getMuscleColor(ex.targetMuscle),
                          size: 20,
                        ),
                      ),
                      title: Text(
                        ex.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      subtitle: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            ex.targetMuscle,
                            style: TextStyle(
                              fontSize: 12,
                              color: _getMuscleColor(ex.targetMuscle),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Text(' • ', style: TextStyle(color: AppColors.textMuted)),
                          Text(
                            ex.equipment,
                            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Inspect 3D Muscle Activation',
                            icon: const Icon(Icons.accessibility_new_rounded, color: AppColors.cyan, size: 20),
                            onPressed: () {
                              ExerciseAnatomyDetailSheet.show(
                                context,
                                exerciseName: ex.name,
                                targetMuscle: ex.targetMuscle,
                              );
                            },
                          ),
                          const Icon(Icons.add_circle_outline_rounded, color: AppColors.accentLight, size: 22),
                        ],
                      ),
                      onTap: () {
                        widget.onExerciseSelected(ex);
                        Get.back();
                      },
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
    ),
  );
}

  Color _getMuscleColor(String muscle) {
    switch (muscle.toLowerCase()) {
      case 'chest':
        return AppColors.coral;
      case 'back':
        return AppColors.cyan;
      case 'shoulders':
        return AppColors.amber;
      case 'biceps':
      case 'triceps':
        return AppColors.accentLight;
      case 'legs':
        return AppColors.green;
      case 'abs':
        return AppColors.orange;
      case 'cardio':
        return Colors.pinkAccent;
      default:
        return AppColors.accentLight;
    }
  }

  IconData _getMuscleIcon(String muscle) {
    switch (muscle.toLowerCase()) {
      case 'cardio':
        return Icons.directions_run_rounded;
      case 'abs':
        return Icons.sports_gymnastics_rounded;
      default:
        return Icons.fitness_center_rounded;
    }
  }

  void _showCreateCustomExerciseDialog(BuildContext context, {String? initialName}) {
    final nameCtrl = TextEditingController(text: initialName ?? '');
    String selectedMuscle = 'Chest';
    final List<String> selectedSecondary = [];
    String selectedEquip = 'Barbell';

    final secondaryOptions = [
      'Front Delts',
      'Side Delts',
      'Triceps',
      'Biceps',
      'Forearms',
      'Upper Back',
      'Lats',
      'Traps',
      'Lower Back',
      'Abs',
      'Quads',
      'Hamstrings',
      'Glutes',
      'Calves',
    ];

    Get.dialog(
      StatefulBuilder(
        builder: (context, setDlgState) {
          final liveName = nameCtrl.text.trim().isNotEmpty ? nameCtrl.text.trim() : selectedMuscle;
          final liveMapping = MuscleAnatomyService.registerCustomExercise(
            exerciseName: liveName,
            primaryMuscleLabel: selectedMuscle,
            secondaryMuscleLabels: selectedSecondary,
          );

          return Dialog(
            backgroundColor: AppColors.cardSolid,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Create Custom Exercise',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: nameCtrl,
                        autofocus: true,
                        onChanged: (_) => setDlgState(() {}),
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: InputDecoration(
                          labelText: 'Exercise Name',
                          hintText: 'e.g. Incline Smith Machine Press',
                          filled: true,
                          fillColor: AppColors.cardSolidLight,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: selectedMuscle,
                              dropdownColor: AppColors.cardSolid,
                              style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                              decoration: InputDecoration(
                                labelText: 'Primary Muscle',
                                filled: true,
                                fillColor: AppColors.cardSolidLight,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              items: ['Chest', 'Back', 'Shoulders', 'Biceps', 'Triceps', 'Legs', 'Abs', 'Glutes', 'Calves'].map((m) {
                                return DropdownMenuItem(value: m, child: Text(m));
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) setDlgState(() => selectedMuscle = val);
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: selectedEquip,
                              dropdownColor: AppColors.cardSolid,
                              style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                              decoration: InputDecoration(
                                labelText: 'Equipment',
                                filled: true,
                                fillColor: AppColors.cardSolidLight,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              items: ['Barbell', 'Dumbbell', 'Cable', 'Machine', 'Bodyweight'].map((eq) {
                                return DropdownMenuItem(value: eq, child: Text(eq));
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) setDlgState(() => selectedEquip = val);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Secondary Muscles (Optional)',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.cyan, letterSpacing: 0.5),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: secondaryOptions.map((sec) {
                          final isSel = selectedSecondary.contains(sec);
                          return FilterChip(
                            label: Text(sec, style: TextStyle(fontSize: 10.5, color: isSel ? Colors.black : AppColors.textSecondary, fontWeight: isSel ? FontWeight.bold : FontWeight.normal)),
                            selected: isSel,
                            selectedColor: AppColors.cyan,
                            backgroundColor: AppColors.cardSolidLight,
                            checkmarkColor: Colors.black,
                            visualDensity: VisualDensity.compact,
                            onSelected: (val) {
                              setDlgState(() {
                                if (val) {
                                  selectedSecondary.add(sec);
                                } else {
                                  selectedSecondary.remove(sec);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Live 3D Muscle Activation Preview',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.accent, letterSpacing: 0.5),
                      ),
                      const SizedBox(height: 6),
                      ThreeDMuscleAnatomyViewer(
                        mapping: liveMapping,
                        height: 210,
                      ),
                      const SizedBox(height: 16),
                      CustomButton(
                        text: 'ADD CUSTOM EXERCISE',
                        onPressed: () {
                          final name = nameCtrl.text.trim();
                          if (name.isEmpty) {
                            Get.snackbar(
                              'Required',
                              'Please enter an exercise name.',
                              snackPosition: SnackPosition.BOTTOM,
                              backgroundColor: Colors.redAccent.withValues(alpha: 0.85),
                              colorText: Colors.white,
                            );
                            return;
                          }

                          MuscleAnatomyService.registerCustomExercise(
                            exerciseName: name,
                            primaryMuscleLabel: selectedMuscle,
                            secondaryMuscleLabels: selectedSecondary,
                          );

                          final newEx = ExerciseModel(
                            id: const Uuid().v4(),
                            name: name,
                            targetMuscle: selectedMuscle,
                            secondaryMuscles: List<String>.from(selectedSecondary),
                            equipment: selectedEquip,
                            isCustom: true,
                          );

                          controller.addCustomExercise(newEx);
                          Get.back(); // close dialog
                          widget.onExerciseSelected(newEx);
                          Get.back(); // close sheet
                        },
                        height: 46,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
