import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/controllers/unit_controller.dart';
import '../../../core/services/muscle_anatomy_service.dart';
import '../../../data/models/workout_routine_model.dart';
import '../../../data/models/exercise_model.dart';
import '../../../core/widgets/exercise_anatomy_detail_sheet.dart';
import '../../../core/widgets/three_d_muscle_anatomy_viewer.dart';
import '../controllers/workout_controller.dart';

class DynamicExerciseBuilderSheet extends StatefulWidget {
  final RoutineDayExercise? initialExercise;
  final Function({
    required String name,
    required String targetMuscle,
    required int targetSets,
    required int targetReps,
    required int restSeconds,
    required List<PlannedSetData> plannedSets,
    String? notes,
  }) onSave;

  const DynamicExerciseBuilderSheet({
    super.key,
    this.initialExercise,
    required this.onSave,
  });

  static Future<void> show(
    BuildContext context, {
    RoutineDayExercise? initialExercise,
    required Function({
      required String name,
      required String targetMuscle,
      required int targetSets,
      required int targetReps,
      required int restSeconds,
      required List<PlannedSetData> plannedSets,
      String? notes,
    }) onSave,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DynamicExerciseBuilderSheet(
        initialExercise: initialExercise,
        onSave: onSave,
      ),
    );
  }

  @override
  State<DynamicExerciseBuilderSheet> createState() => _DynamicExerciseBuilderSheetState();
}

class _DynamicExerciseBuilderSheetState extends State<DynamicExerciseBuilderSheet> {
  late final WorkoutController controller = Get.isRegistered<WorkoutController>()
      ? Get.find<WorkoutController>()
      : Get.put(WorkoutController());
  final UnitController unitController = UnitController.to;

  late final TextEditingController nameController;
  late final TextEditingController setsCountController;
  late final TextEditingController defaultRepsController;
  late final TextEditingController notesController;

  String selectedMuscle = 'Chest';
  int restSeconds = 90;
  List<PlannedSetData> dynamicSets = [];
  List<ExerciseModel> filteredSuggestions = [];
  bool showSuggestions = false;

  final List<String> muscleOptions = [
    'Chest',
    'Back',
    'Shoulders',
    'Legs',
    'Biceps',
    'Triceps',
    'Abs',
    'Cardio',
    'General',
  ];

  final List<int> restOptions = [30, 60, 90, 120, 180];

  @override
  void initState() {
    super.initState();
    final init = widget.initialExercise;

    nameController = TextEditingController(text: init?.exerciseName ?? '');
    final initialSetCount = init != null
        ? (init.plannedSets.isNotEmpty ? init.plannedSets.length : init.targetSets)
        : 4;

    setsCountController = TextEditingController(text: initialSetCount.toString());
    defaultRepsController = TextEditingController(text: (init?.targetReps ?? 10).toString());
    notesController = TextEditingController(text: init?.notes ?? '');
    selectedMuscle = init?.targetMuscle ?? 'Chest';
    restSeconds = init?.restSeconds ?? 90;

    if (init != null && init.plannedSets.isNotEmpty) {
      dynamicSets = init.plannedSets
          .map((s) => PlannedSetData(
                setNumber: s.setNumber,
                targetWeight: s.targetWeight,
                targetReps: s.targetReps,
              ))
          .toList();
    } else {
      final initialWeight = init?.targetWeight ?? 0.0;
      final initialReps = init?.targetReps ?? 10;
      dynamicSets = List.generate(
        initialSetCount,
        (i) => PlannedSetData(
          setNumber: i + 1,
          targetWeight: initialWeight,
          targetReps: initialReps,
        ),
      );
    }

    nameController.addListener(_onNameChanged);
  }

  @override
  void dispose() {
    nameController.removeListener(_onNameChanged);
    nameController.dispose();
    setsCountController.dispose();
    defaultRepsController.dispose();
    notesController.dispose();
    super.dispose();
  }

  void _onNameChanged() {
    final query = nameController.text.trim().toLowerCase();
    if (query.isEmpty) {
      setState(() {
        filteredSuggestions = [];
        showSuggestions = false;
      });
      return;
    }

    final allExercises = controller.exercises;
    final matches = allExercises
        .where((e) => e.name.toLowerCase().contains(query))
        .take(5)
        .toList();

    // Auto-detect muscle if user typed key words
    String detected = selectedMuscle;
    if (query.contains('bench') || query.contains('chest') || query.contains('push-up') || query.contains('dip')) {
      detected = 'Chest';
    } else if (query.contains('pull') || query.contains('lat') || query.contains('row') || query.contains('deadlift')) {
      detected = 'Back';
    } else if (query.contains('shoulder') || query.contains('press') || query.contains('lateral') || query.contains('ohp')) {
      detected = 'Shoulders';
    } else if (query.contains('squat') || query.contains('leg') || query.contains('lunge') || query.contains('calf') || query.contains('rdl')) {
      detected = 'Legs';
    } else if (query.contains('curl') || query.contains('bicep')) {
      detected = 'Biceps';
    } else if (query.contains('tricep') || query.contains('extension') || query.contains('skull')) {
      detected = 'Triceps';
    } else if (query.contains('crunch') || query.contains('plank') || query.contains('ab')) {
      detected = 'Abs';
    }

    setState(() {
      filteredSuggestions = matches;
      showSuggestions = matches.isNotEmpty && query != matches.first.name.toLowerCase();
      selectedMuscle = detected;
    });
  }

  void _selectSuggestion(ExerciseModel ex) {
    setState(() {
      nameController.text = ex.name;
      selectedMuscle = ex.targetMuscle;
      showSuggestions = false;
    });
  }

  /// CRITICAL: Automatic set box generation based on set count
  void _updateSetCount(int newCount) {
    if (newCount < 1) newCount = 1;
    if (newCount > 30) newCount = 30;

    final currentLength = dynamicSets.length;
    final defaultReps = int.tryParse(defaultRepsController.text) ?? 10;
    final lastWeight = dynamicSets.isNotEmpty ? dynamicSets.last.targetWeight : 0.0;

    setState(() {
      if (newCount > currentLength) {
        // Expand: add new set boxes while preserving existing entered data
        for (int i = currentLength; i < newCount; i++) {
          dynamicSets.add(
            PlannedSetData(
              setNumber: i + 1,
              targetWeight: lastWeight,
              targetReps: defaultReps > 0 ? defaultReps : 10,
            ),
          );
        }
      } else if (newCount < currentLength) {
        // Contract: remove extra boxes while keeping earlier sets intact
        dynamicSets = dynamicSets.sublist(0, newCount);
      }
      setsCountController.text = newCount.toString();
    });
  }

  void _addSingleSet() {
    _updateSetCount(dynamicSets.length + 1);
  }

  void _removeSingleSet(int index) {
    if (dynamicSets.length <= 1) return;
    setState(() {
      dynamicSets.removeAt(index);
      for (int i = 0; i < dynamicSets.length; i++) {
        dynamicSets[i] = dynamicSets[i].copyWith(setNumber: i + 1);
      }
      setsCountController.text = dynamicSets.length.toString();
    });
  }

  void _submit() {
    final name = nameController.text.trim();
    if (name.isEmpty) {
      Get.snackbar(
        'Exercise Name Required',
        'Please enter an exercise name (e.g. Bench Press)',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent.withValues(alpha: 0.85),
        colorText: Colors.white,
      );
      return;
    }

    final targetSets = dynamicSets.length;
    final targetReps = dynamicSets.isNotEmpty ? dynamicSets.first.targetReps : 10;
    final notesText = notesController.text.trim();

    widget.onSave(
      name: name,
      targetMuscle: selectedMuscle,
      targetSets: targetSets,
      targetReps: targetReps,
      restSeconds: restSeconds,
      plannedSets: dynamicSets,
      notes: notesText.isNotEmpty ? notesText : null,
    );

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialExercise != null;
    final mediaQuery = MediaQuery.of(context);

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: 680,
          maxHeight: mediaQuery.size.height * 0.92,
        ),
        padding: EdgeInsets.only(bottom: mediaQuery.viewInsets.bottom),
        decoration: const BoxDecoration(
          color: AppColors.cardSolid,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: AppColors.cyan, width: 2)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          // Drag handle & Header
          Padding(
            padding: const EdgeInsets.only(top: 12, left: 20, right: 16, bottom: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.fitness_center_rounded, color: AppColors.cyan, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          isEditing ? 'Edit Planned Exercise' : 'Add Exercise to Plan',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const UnitSelectorPill(),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(color: AppColors.borderLight, height: 1),

          // Scrollable Form Content
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              children: [
                // 1. SIMPLE TEXT-BASED EXERCISE INPUT
                const Text(
                  'EXERCISE NAME',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.cyan, letterSpacing: 0.5),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: nameController,
                  autofocus: !isEditing,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'e.g. Bench Press, Squat, Cable Lateral Raise',
                    hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
                    filled: true,
                    fillColor: AppColors.cardSolidLight,
                    prefixIcon: const Icon(Icons.edit_note_rounded, color: AppColors.cyan, size: 22),
                    suffixIcon: nameController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18, color: AppColors.textMuted),
                            onPressed: () {
                              nameController.clear();
                              setState(() {
                                showSuggestions = false;
                              });
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.borderLight),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.cyan, width: 1.8),
                    ),
                  ),
                ),

                // Suggestions List (optional autocomplete)
                if (showSuggestions && filteredSuggestions.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.cardSolidLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borderLight),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: filteredSuggestions.map((ex) {
                        return ListTile(
                          dense: true,
                          visualDensity: VisualDensity.compact,
                          title: Text(ex.name, style: const TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
                          subtitle: Text(ex.targetMuscle, style: const TextStyle(color: AppColors.cyan, fontSize: 11)),
                          trailing: const Icon(Icons.north_west_rounded, size: 14, color: AppColors.textMuted),
                          onTap: () => _selectSuggestion(ex),
                        );
                      }).toList(),
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Target Muscle Chips
                const Text(
                  'MUSCLE GROUP',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondary, letterSpacing: 0.5),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: muscleOptions.map((muscle) {
                      final isSelected = selectedMuscle.toLowerCase() == muscle.toLowerCase();
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(muscle),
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
                                selectedMuscle = muscle;
                              });
                            }
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 10),

                // Live 3D Muscle Anatomy Preview (auto-updates as exercise or muscle changes)
                Builder(
                  builder: (context) {
                    final currentName = nameController.text.trim().isNotEmpty
                        ? nameController.text.trim()
                        : selectedMuscle;
                    final liveMapping = MuscleAnatomyService.resolveExercise(
                      currentName,
                      targetMuscleFallback: selectedMuscle,
                    );

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            ExerciseAnatomyDetailSheet.show(
                              context,
                              exerciseName: currentName,
                              targetMuscle: selectedMuscle,
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF161926),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              children: const [
                                Icon(Icons.view_in_ar_rounded, size: 16, color: AppColors.accent),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Live 3D Muscle Activation (Tap for Full Matrix)',
                                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.accent),
                                  ),
                                ),
                                Icon(Icons.open_in_full_rounded, size: 13, color: AppColors.accent),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        ThreeDMuscleAnatomyViewer(
                          mapping: liveMapping,
                          height: 215,
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),

                // SETTINGS ROW: Number of Sets & Default Reps & Rest Time
                Row(
                  children: [
                    // Number of Sets with Stepper
                    Expanded(
                      flex: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.cardSolidLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'NUMBER OF SETS',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.cyan),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _buildStepperButton(
                                  icon: Icons.remove,
                                  onTap: () {
                                    final cur = dynamicSets.length;
                                    if (cur > 1) _updateSetCount(cur - 1);
                                  },
                                ),
                                Expanded(
                                  child: TextField(
                                    controller: setsCountController,
                                    keyboardType: TextInputType.number,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      contentPadding: EdgeInsets.zero,
                                      border: InputBorder.none,
                                    ),
                                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                    onChanged: (val) {
                                      final parsed = int.tryParse(val);
                                      if (parsed != null && parsed > 0 && parsed <= 30) {
                                        _updateSetCount(parsed);
                                      }
                                    },
                                  ),
                                ),
                                _buildStepperButton(
                                  icon: Icons.add,
                                  onTap: () {
                                    _updateSetCount(dynamicSets.length + 1);
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Rest Time Selector
                    Expanded(
                      flex: 3,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.cardSolidLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'REST TIME',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.amber),
                            ),
                            const SizedBox(height: 8),
                            DropdownButtonHideUnderline(
                              child: DropdownButton<int>(
                                value: restSeconds,
                                isDense: true,
                                isExpanded: true,
                                dropdownColor: AppColors.cardSolid,
                                icon: const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                items: restOptions.map((sec) {
                                  return DropdownMenuItem<int>(
                                    value: sec,
                                    child: Text('${sec}s'),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() {
                                      restSeconds = val;
                                    });
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Exercise Notes Field
                const Text(
                  'EXERCISE NOTES (OPTIONAL)',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.cyan, letterSpacing: 0.5),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: notesController,
                  style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'e.g. Pause briefly at bottom. Maintain proper form.',
                    hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                    filled: true,
                    fillColor: AppColors.cardSolidLight,
                    prefixIcon: const Icon(Icons.sticky_note_2_outlined, color: AppColors.cyan, size: 18),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.borderLight)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.cyan, width: 1.5)),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 20),

                // 2. AUTOMATIC SET BOX GENERATION HEADER
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(Icons.layers_rounded, size: 18, color: AppColors.cyan),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'DYNAMIC SETS (${dynamicSets.length} GENERATED)',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary, letterSpacing: 0.5),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.cyan.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.cyan.withValues(alpha: 0.4)),
                      ),
                      child: const Text(
                        'AUTO-GENERATED',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AppColors.cyan,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Set weight and target reps independently for each set. Automatically generated based on set count.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
                const SizedBox(height: 12),

                // Table Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 46,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text('SET', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textMuted)),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Obx(() => Text('WEIGHT (${unitController.unitLabelUpper})', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textMuted))),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('TARGET REPS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textMuted)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 32),
                    ],
                  ),
                ),
                const Divider(color: AppColors.borderLight, height: 1),
                const SizedBox(height: 8),

                // 3. INDIVIDUAL SET INPUT BOXES (EACH SET HAS ITS OWN INDEPENDENT INPUTS)
                ...dynamicSets.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final set = entry.value;
                  return _buildDynamicSetBox(idx, set);
                }),

                const SizedBox(height: 16),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.cyan,
                    side: const BorderSide(color: AppColors.cyan, width: 1.2),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _addSingleSet,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add Another Set Box', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),

          // Bottom Action Button
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.cardSolidLight,
              border: Border(top: BorderSide(color: AppColors.borderLight.withValues(alpha: 0.5))),
            ),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.cyan,
                  foregroundColor: Colors.black,
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _submit,
                icon: const Icon(Icons.check_circle_rounded, size: 20, color: Colors.black),
                label: Text(
                  isEditing ? 'UPDATE EXERCISE' : 'ADD EXERCISE TO WORKOUT',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

  Widget _buildStepperButton({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.cardSolid,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Icon(icon, size: 16, color: AppColors.textPrimary),
      ),
    );
  }

  Widget _buildDynamicSetBox(int index, PlannedSetData set) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.cardSolidLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          // Set # Badge
          Container(
            width: 44,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'SET ${set.setNumber}',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.accentLight),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Weight Input Box
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.cardSolid,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        final curDisplay = unitController.toDisplay(set.targetWeight);
                        final newDisplay = (curDisplay - unitController.stepIncrement).clamp(0.0, 999.0);
                        set.targetWeight = unitController.toStorageKg(newDisplay);
                      });
                    },
                    child: const Icon(Icons.remove, size: 14, color: AppColors.textMuted),
                  ),
                  Expanded(
                    child: TextFormField(
                      key: ValueKey('dyn_weight_${index}_${unitController.currentUnit.value}'),
                      initialValue: () {
                        final dVal = unitController.toDisplay(set.targetWeight);
                        return dVal > 0
                            ? (dVal.truncateToDouble() == dVal ? dVal.toStringAsFixed(0) : dVal.toStringAsFixed(1))
                            : '0';
                      }(),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                      ),
                      onChanged: (val) {
                        final parsed = double.tryParse(val);
                        if (parsed != null && parsed >= 0) {
                          set.targetWeight = unitController.toStorageKg(parsed);
                        }
                      },
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        final curDisplay = unitController.toDisplay(set.targetWeight);
                        final newDisplay = curDisplay + unitController.stepIncrement;
                        set.targetWeight = unitController.toStorageKg(newDisplay);
                      });
                    },
                    child: const Icon(Icons.add, size: 14, color: AppColors.cyan),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),

          // Reps Input Box
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.cardSolid,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        if (set.targetReps > 1) set.targetReps--;
                      });
                    },
                    child: const Icon(Icons.remove, size: 14, color: AppColors.textMuted),
                  ),
                  Expanded(
                    child: TextFormField(
                      key: ValueKey('dyn_reps_$index'),
                      initialValue: set.targetReps.toString(),
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                      ),
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onChanged: (val) {
                        final parsed = int.tryParse(val);
                        if (parsed != null && parsed > 0) {
                          set.targetReps = parsed;
                        }
                      },
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        set.targetReps++;
                      });
                    },
                    child: const Icon(Icons.add, size: 14, color: AppColors.cyan),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),

          // Delete Single Set Button
          if (dynamicSets.length > 1)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.coral),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              onPressed: () => _removeSingleSet(index),
            )
          else
            const SizedBox(width: 28),
        ],
      ),
    );
  }
}

