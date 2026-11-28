import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/controllers/unit_controller.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../data/models/workout_routine_model.dart';
import '../controllers/workout_controller.dart';
import 'dynamic_exercise_builder_sheet.dart';

class PlanBuilderView extends StatefulWidget {
  final WorkoutRoutine? initialRoutine;

  const PlanBuilderView({super.key, this.initialRoutine});

  @override
  State<PlanBuilderView> createState() => _PlanBuilderViewState();
}

class _PlanBuilderViewState extends State<PlanBuilderView> {
  late WorkoutController controller;
  late UnitController unitController;
  Worker? _unitWorker;
  final _uuid = const Uuid();

  late final TextEditingController nameController;
  late final TextEditingController descriptionController;
  late String selectedSplit;
  late List<RoutineDay> days;
  int currentDayIndex = 0;

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<WorkoutController>()
        ? Get.find<WorkoutController>()
        : Get.put(WorkoutController());
    unitController = Get.isRegistered<UnitController>()
        ? Get.find<UnitController>()
        : Get.put(UnitController(), permanent: true);

    _unitWorker = ever(unitController.currentUnit, (_) {
      if (mounted) setState(() {});
    });

    final r = widget.initialRoutine;
    nameController = TextEditingController(text: r?.name ?? 'My Workout Plan');
    descriptionController = TextEditingController(text: r?.description ?? '');

    const validSplits = ['Push/Pull/Legs', 'Upper/Lower', 'Full Body', 'Bro Split', 'Custom'];
    final candidateSplit = r?.splitType ?? 'Push/Pull/Legs';
    selectedSplit = validSplits.contains(candidateSplit) ? candidateSplit : 'Push/Pull/Legs';

    if (r != null && r.days.isNotEmpty) {
      days = r.days.map((d) {
        return d.copyWith(
          exercises: d.exercises.map((e) {
            return e.copyWith(
              id: (e.id.isNotEmpty && e.id != 'null') ? e.id : _uuid.v4(),
            );
          }).toList(),
        );
      }).toList();
    } else {
      // Default Push/Pull/Legs starter
      days = _generateDefaultDays(selectedSplit);
    }
  }

  List<RoutineDay> _generateDefaultDays(String split) {
    if (split == 'Push/Pull/Legs') {
      return [
        RoutineDay(
          id: _uuid.v4(),
          routineId: 'temp',
          dayName: 'Push Day',
          orderIndex: 0,
          exercises: [],
        ),
        RoutineDay(
          id: _uuid.v4(),
          routineId: 'temp',
          dayName: 'Pull Day',
          orderIndex: 1,
          exercises: [],
        ),
        RoutineDay(
          id: _uuid.v4(),
          routineId: 'temp',
          dayName: 'Leg Day',
          orderIndex: 2,
          exercises: [],
        ),
      ];
    } else if (split == 'Upper/Lower') {
      return [
        RoutineDay(
          id: _uuid.v4(),
          routineId: 'temp',
          dayName: 'Upper Body',
          orderIndex: 0,
          exercises: [],
        ),
        RoutineDay(
          id: _uuid.v4(),
          routineId: 'temp',
          dayName: 'Lower Body',
          orderIndex: 1,
          exercises: [],
        ),
      ];
    } else {
      return [
        RoutineDay(
          id: _uuid.v4(),
          routineId: 'temp',
          dayName: 'Day 1',
          orderIndex: 0,
          exercises: [],
        ),
      ];
    }
  }

  @override
  void dispose() {
    _unitWorker?.dispose();
    nameController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeDay = days.isNotEmpty ? days[currentDayIndex.clamp(0, days.length - 1)] : null;

    return Scaffold(
      backgroundColor: AppColors.bg,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text(widget.initialRoutine == null ? 'Create Workout Plan' : 'Edit Workout Plan'),
        backgroundColor: AppColors.panel,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => Get.back(),
        ),
        actions: [
          const Center(child: UnitSelectorPill()),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              style: TextButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: const Color(0xFF0C0D12),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: _savePlan,
              child: const Text('SAVE', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 0.5)),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 950,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // Plan Meta Header (Name & Split type)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: GlassCard(
                    padding: const EdgeInsets.all(16),
                    borderColor: AppColors.borderLight,
                    child: Column(
                      children: [
                        TextField(
                          controller: nameController,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                          decoration: const InputDecoration(
                            labelText: 'Plan Name',
                            hintText: 'e.g. 4-Day Strength & Hypertrophy',
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: selectedSplit,
                          dropdownColor: AppColors.cardSolid,
                          style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
                          decoration: const InputDecoration(
                            labelText: 'Split Style',
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'Push/Pull/Legs', child: Text('Push / Pull / Legs (PPL)')),
                            DropdownMenuItem(value: 'Upper/Lower', child: Text('Upper / Lower')),
                            DropdownMenuItem(value: 'Full Body', child: Text('Full Body')),
                            DropdownMenuItem(value: 'Bro Split', child: Text('Bro Split (One muscle/day)')),
                            DropdownMenuItem(value: 'Custom', child: Text('Custom Workout Split')),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                selectedSplit = val;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: descriptionController,
                          style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Plan Notes / Instructions',
                            hintText: 'e.g. Focus on muscle growth. Keep two reps in reserve on working sets.',
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Training Days Horizontal Tabs Bar
              SliverToBoxAdapter(
                child: Container(
                  height: 50,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: [
                      ...days.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final day = entry.value;
                        final isSelected = currentDayIndex == idx;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                currentDayIndex = idx;
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: isSelected ? AppColors.accent : AppColors.cardSolid,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isSelected ? AppColors.accent : AppColors.border,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    day.dayName,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                      color: isSelected ? const Color(0xFF0C0D12) : AppColors.textSecondary,
                                    ),
                                  ),
                                  if (isSelected && days.length > 1) ...[
                                    const SizedBox(width: 6),
                                    GestureDetector(
                                      onTap: () => _confirmDeleteDay(idx),
                                      child: const Icon(Icons.close_rounded, size: 14, color: Color(0xFF0C0D12)),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                      // Add Day button
                      ActionChip(
                        backgroundColor: AppColors.cardSolid,
                        side: const BorderSide(color: AppColors.borderFocus),
                        avatar: const Icon(Icons.add, size: 16, color: AppColors.accent),
                        label: const Text('Add Day', style: TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.bold)),
                        onPressed: _showAddDayDialog,
                      ),
                    ],
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 8)),

              // Active Day Notes Banner
              if (activeDay != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    child: GestureDetector(
                      onTap: () => _editDayNotes(activeDay),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.cardSolidLight,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.borderLight.withValues(alpha: 0.5)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.sticky_note_2_outlined, size: 16, color: AppColors.cyan),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                (activeDay.notes != null && activeDay.notes!.isNotEmpty)
                                    ? '${activeDay.dayName} Notes: "${activeDay.notes}"'
                                    : 'Add notes for ${activeDay.dayName} (e.g. Warm up rules, tempo...)',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: (activeDay.notes != null && activeDay.notes!.isNotEmpty)
                                      ? AppColors.textSecondary
                                      : AppColors.textMuted,
                                  fontStyle: (activeDay.notes != null && activeDay.notes!.isNotEmpty)
                                      ? FontStyle.normal
                                      : FontStyle.italic,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const Icon(Icons.edit_outlined, size: 14, color: AppColors.textMuted),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

              // Active Day Exercises List Header
              if (activeDay != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${activeDay.exercises.length} Planned Exercises',
                            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _openDynamicExerciseBuilder(activeDay),
                          icon: const Icon(Icons.add_circle_outline_rounded, size: 16, color: AppColors.cyan),
                          label: const Text('Add Exercise', style: TextStyle(color: AppColors.cyan, fontSize: 13, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                ),

              // Exercises List
              if (activeDay == null || activeDay.exercises.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.playlist_add_rounded, size: 54, color: AppColors.textMuted),
                          const SizedBox(height: 12),
                          const Text(
                            'No exercises added for this day yet',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 15, fontWeight: FontWeight.bold),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Tap "+ Add Exercise" to type exercise name and generate sets.',
                            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.cyan,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () => _openDynamicExerciseBuilder(activeDay!),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Add Exercise', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, exIdx) {
                        final ex = activeDay.exercises[exIdx];
                        final cardKey = 'card_${activeDay.id}_${exIdx}_${ex.id}';
                        return _buildPlannedExerciseCard(activeDay, ex, exIdx, ValueKey(cardKey));
                      },
                      childCount: activeDay.exercises.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: ResponsiveCenter(
          maxWidth: 950,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.cardSolid,
              border: Border(top: BorderSide(color: AppColors.borderLight.withValues(alpha: 0.4))),
            ),
            child: CustomButton(
              text: 'SAVE WORKOUT PLAN',
              icon: Icons.check_circle_outline_rounded,
              onPressed: _savePlan,
              height: 48,
            ),
          ),
        ),
      ),
    );
}

  Widget _buildPlannedExerciseCard(RoutineDay day, RoutineDayExercise ex, int exIdx, Key key) {
    final setsList = ex.plannedSets.isNotEmpty
        ? ex.plannedSets
        : List.generate(
            ex.targetSets,
            (i) => PlannedSetData(
              setNumber: i + 1,
              targetWeight: ex.targetWeight,
              targetReps: ex.targetReps,
            ),
          );

    return Container(
      key: key,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.cardSolidLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            contentPadding: const EdgeInsets.only(left: 14, right: 8, top: 4),
            leading: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.cardSolid,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.cyan.withValues(alpha: 0.5)),
              ),
              child: Text(
                '${exIdx + 1}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.cyan),
              ),
            ),
            title: Text(
              ex.exerciseName,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(ex.targetMuscle, style: const TextStyle(fontSize: 11, color: AppColors.accentLight, fontWeight: FontWeight.w600)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.cardSolid,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text('${setsList.length} Sets', style: const TextStyle(fontSize: 11, color: AppColors.cyan, fontWeight: FontWeight.w600)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.cardSolid,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text('${ex.restSeconds}s Rest', style: const TextStyle(fontSize: 11, color: AppColors.amber, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Inline Set Count Stepper
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.cardSolid,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: setsList.length > 1
                            ? () => _updateExerciseSetCountInPlan(day, exIdx, setsList.length - 1)
                            : null,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: setsList.length > 1 ? AppColors.cardSolidLight : AppColors.cardSolidLight.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Icon(Icons.remove, size: 12, color: setsList.length > 1 ? AppColors.textPrimary : AppColors.textMuted),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          '${setsList.length}S',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.cyan),
                        ),
                      ),
                      GestureDetector(
                        onTap: setsList.length < 30
                            ? () => _updateExerciseSetCountInPlan(day, exIdx, setsList.length + 1)
                            : null,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: AppColors.cardSolidLight,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Icon(Icons.add, size: 12, color: AppColors.cyan),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 2),
                IconButton(
                  icon: const Icon(Icons.edit_note_rounded, color: AppColors.cyan, size: 20),
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.all(4),
                  constraints: const BoxConstraints(),
                  onPressed: () => _openDynamicExerciseBuilder(day, existingEx: ex, exIdx: exIdx),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.coral, size: 18),
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.all(4),
                  constraints: const BoxConstraints(),
                  onPressed: () {
                    setState(() {
                      day.exercises.removeAt(exIdx);
                    });
                  },
                ),
                if (day.exercises.length > 1) ...[
                  IconButton(
                    icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                    color: exIdx > 0 ? AppColors.textSecondary : AppColors.textMuted.withValues(alpha: 0.25),
                    onPressed: exIdx > 0 ? () => _moveExercise(day, exIdx, -1) : null,
                    tooltip: 'Move Up',
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                  ),
                  IconButton(
                    icon: const Icon(Icons.arrow_downward_rounded, size: 18),
                    color: exIdx < day.exercises.length - 1 ? AppColors.textSecondary : AppColors.textMuted.withValues(alpha: 0.25),
                    onPressed: exIdx < day.exercises.length - 1 ? () => _moveExercise(day, exIdx, 1) : null,
                    tooltip: 'Move Down',
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                  ),
                ],
              ],
            ),
            onTap: () => _openDynamicExerciseBuilder(day, existingEx: ex, exIdx: exIdx),
          ),

          // Exercise Notes Pill
          if (ex.notes != null && ex.notes!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 14, right: 14, bottom: 8),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 13, color: AppColors.cyan),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      ex.notes!,
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted, fontStyle: FontStyle.italic),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

          // Generated sets preview boxes
          Padding(
            padding: const EdgeInsets.only(left: 14, right: 14, bottom: 12),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: setsList.map((s) {
                final wStr = s.targetWeight > 0
                    ? unitController.formatWeight(s.targetWeight)
                    : 'BW';
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.cardSolid,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.borderLight.withValues(alpha: 0.5)),
                  ),
                  child: Text(
                    'Set ${s.setNumber}: $wStr × ${s.targetReps}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  void _updateExerciseSetCountInPlan(RoutineDay day, int exIdx, int newCount) {
    if (exIdx >= day.exercises.length || newCount < 1 || newCount > 30) return;
    final ex = day.exercises[exIdx];
    final currentSets = List<PlannedSetData>.from(
      ex.plannedSets.isNotEmpty
          ? ex.plannedSets
          : List.generate(
              ex.targetSets,
              (i) => PlannedSetData(
                setNumber: i + 1,
                targetWeight: ex.targetWeight,
                targetReps: ex.targetReps,
              ),
            ),
    );

    if (newCount == currentSets.length) return;

    if (newCount > currentSets.length) {
      final lastSet = currentSets.isNotEmpty ? currentSets.last : null;
      final defaultWeight = lastSet?.targetWeight ?? ex.targetWeight;
      final defaultReps = (lastSet != null && lastSet.targetReps > 0) ? lastSet.targetReps : ex.targetReps;

      for (int i = currentSets.length; i < newCount; i++) {
        currentSets.add(
          PlannedSetData(
            setNumber: i + 1,
            targetWeight: defaultWeight,
            targetReps: defaultReps,
          ),
        );
      }
    } else {
      currentSets.removeRange(newCount, currentSets.length);
    }

    setState(() {
      day.exercises[exIdx] = ex.copyWith(
        targetSets: newCount,
        plannedSets: currentSets,
      );
    });
  }

  void _moveExercise(RoutineDay day, int fromIndex, int delta) {
    final toIndex = fromIndex + delta;
    if (toIndex < 0 || toIndex >= day.exercises.length) return;
    setState(() {
      final item = day.exercises.removeAt(fromIndex);
      day.exercises.insert(toIndex, item);
    });
  }

  void _openDynamicExerciseBuilder(RoutineDay day, {RoutineDayExercise? existingEx, int? exIdx}) {
    DynamicExerciseBuilderSheet.show(
      context,
      initialExercise: existingEx,
      onSave: ({
        required String name,
        required String targetMuscle,
        required int targetSets,
        required int targetReps,
        required int restSeconds,
        required List<PlannedSetData> plannedSets,
        String? notes,
      }) async {
        final exerciseObj = await controller.getOrCreateExercise(name, targetMuscle: targetMuscle);

        if (exIdx != null && exIdx < day.exercises.length) {
          setState(() {
            day.exercises[exIdx] = day.exercises[exIdx].copyWith(
              exerciseId: exerciseObj.id,
              exerciseName: name,
              targetMuscle: targetMuscle,
              targetSets: targetSets,
              targetReps: targetReps,
              restSeconds: restSeconds,
              targetWeight: plannedSets.isNotEmpty ? plannedSets.first.targetWeight : 0.0,
              plannedSets: plannedSets,
              notes: notes,
            );
          });
        } else {
          final newEntry = RoutineDayExercise(
            id: _uuid.v4(),
            routineDayId: day.id,
            exerciseId: exerciseObj.id,
            exerciseName: name,
            targetMuscle: targetMuscle,
            orderIndex: day.exercises.length,
            targetSets: targetSets,
            targetReps: targetReps,
            targetRepMin: targetReps > 2 ? targetReps - 2 : targetReps,
            targetRepMax: targetReps + 2,
            targetWeight: plannedSets.isNotEmpty ? plannedSets.first.targetWeight : 0.0,
            restSeconds: restSeconds,
            notes: notes,
            plannedSets: plannedSets,
          );
          setState(() {
            day.exercises.add(newEntry);
          });
        }
      },
    );
  }

  void _editDayNotes(RoutineDay day) {
    final notesCtrl = TextEditingController(text: day.notes ?? '');
    Get.dialog(
      Dialog(
        backgroundColor: AppColors.cardSolid,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${day.dayName} Notes',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesCtrl,
                autofocus: true,
                maxLines: 3,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
                decoration: InputDecoration(
                  labelText: 'Day Notes / Rules',
                  hintText: 'e.g. Warm up properly before bench press. Avoid increasing weight too quickly.',
                  filled: true,
                  fillColor: AppColors.cardSolidLight,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Get.back(),
                    child: const Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.cyan, foregroundColor: Colors.black),
                    onPressed: () {
                      final n = notesCtrl.text.trim();
                      setState(() {
                        final idx = days.indexWhere((d) => d.id == day.id);
                        if (idx >= 0) {
                          days[idx] = days[idx].copyWith(notes: n.isNotEmpty ? n : null);
                        }
                      });
                      Get.back();
                    },
                    child: const Text('Save Notes', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddDayDialog() {
    final dayCtrl = TextEditingController(text: 'Day ${days.length + 1}');
    final notesCtrl = TextEditingController();
    Get.dialog(
      Dialog(
        backgroundColor: AppColors.cardSolid,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Add Training Day', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              const SizedBox(height: 14),
              TextField(
                controller: dayCtrl,
                autofocus: true,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Day Title',
                  hintText: 'e.g. Chest & Triceps, Leg Day, Shoulder Focus',
                  filled: true,
                  fillColor: AppColors.cardSolidLight,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesCtrl,
                maxLines: 2,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                decoration: InputDecoration(
                  labelText: 'Day Notes (optional)',
                  hintText: 'e.g. Warm up shoulders before pressing',
                  filled: true,
                  fillColor: AppColors.cardSolidLight,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Get.back(),
                    child: const Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
                    onPressed: () {
                      final name = dayCtrl.text.trim();
                      final dNotes = notesCtrl.text.trim();
                      if (name.isNotEmpty) {
                        setState(() {
                          days.add(
                            RoutineDay(
                              id: _uuid.v4(),
                              routineId: widget.initialRoutine?.id ?? 'temp',
                              dayName: name,
                              orderIndex: days.length,
                              notes: dNotes.isNotEmpty ? dNotes : null,
                              exercises: [],
                            ),
                          );
                          currentDayIndex = days.length - 1;
                        });
                        Get.back();
                      }
                    },
                    child: const Text('Add Day'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDeleteDay(int index) {
    if (days.length <= 1) return;
    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.cardSolid,
        title: Text('Delete ${days[index].dayName}?', style: const TextStyle(color: AppColors.textPrimary)),
        content: const Text('Are you sure you want to remove this day and all its planned exercises?', style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.coral),
            onPressed: () {
              setState(() {
                days.removeAt(index);
                if (currentDayIndex >= days.length) {
                  currentDayIndex = days.length - 1;
                }
              });
              Get.back();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _savePlan() async {
    final name = nameController.text.trim();
    if (name.isEmpty) {
      Get.snackbar(
        'Plan Name Required',
        'Please enter a title for your workout plan.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent.withValues(alpha: 0.85),
        colorText: Colors.white,
      );
      return;
    }

    if (days.isEmpty) {
      Get.snackbar(
        'Training Days Required',
        'Your workout plan must have at least one day.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    final routineId = widget.initialRoutine?.id ?? _uuid.v4();

    // Re-link days with routineId
    final finalDays = days.asMap().entries.map((entry) {
      final dIdx = entry.key;
      final d = entry.value;
      final dayId = d.id;

      final finalExercises = d.exercises.asMap().entries.map((exEntry) {
        final eIdx = exEntry.key;
        final e = exEntry.value;
        return e.copyWith(
          orderIndex: eIdx,
        );
      }).toList();

      return RoutineDay(
        id: dayId,
        routineId: routineId,
        dayName: d.dayName,
        orderIndex: dIdx,
        notes: d.notes,
        exercises: finalExercises,
      );
    }).toList();

    final routine = WorkoutRoutine(
      id: routineId,
      userId: widget.initialRoutine?.userId ?? 'local-user-id',
      name: name,
      splitType: selectedSplit,
      description: descriptionController.text.trim(),
      isActive: widget.initialRoutine?.isActive ?? (controller.routines.isEmpty),
      days: finalDays,
      createdAt: widget.initialRoutine?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await controller.saveRoutine(routine);
    Get.back(); // Return to Plan Management or Daily view
  }
}
