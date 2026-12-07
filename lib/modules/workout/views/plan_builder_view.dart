import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../data/models/workout_routine_model.dart';
import '../../../routes/app_routes.dart';
import '../controllers/workout_controller.dart';

class PlanBuilderView extends StatefulWidget {
  final WorkoutRoutine? initialRoutine;

  const PlanBuilderView({super.key, this.initialRoutine});

  @override
  State<PlanBuilderView> createState() => _PlanBuilderViewState();
}

class _PlanBuilderViewState extends State<PlanBuilderView> {
  late final WorkoutController controller = Get.isRegistered<WorkoutController>()
      ? Get.find<WorkoutController>()
      : Get.put(WorkoutController());
  final _uuid = const Uuid();

  late final TextEditingController nameController;
  late final TextEditingController durationController;
  late final TextEditingController notesController;
  late String programId;
  late bool setAsActive;
  late List<RoutineDay> days;
  int currentDayIndex = 0;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    final r = widget.initialRoutine;
    programId = r?.id ?? _uuid.v4();
    nameController = TextEditingController(text: r?.name ?? '');
    durationController = TextEditingController(text: '${r?.durationWeeks ?? 12}');
    notesController = TextEditingController(text: r?.description ?? '');
    setAsActive = r?.isActive ?? controller.routines.isEmpty;

    if (r != null && r.days.isNotEmpty) {
      days = r.days.map((d) => d.copyWith(exercises: List<RoutineDayExercise>.from(d.exercises))).toList();
    } else {
      days = [
        RoutineDay(
          id: _uuid.v4(),
          routineId: programId,
          weekday: 'Saturday',
          dayName: 'Chest & Triceps',
          dayTitle: 'Chest & Triceps',
          orderIndex: 0,
          exercises: [],
        ),
        RoutineDay(
          id: _uuid.v4(),
          routineId: programId,
          weekday: 'Monday',
          dayName: 'Back & Biceps',
          dayTitle: 'Back & Biceps',
          orderIndex: 1,
          exercises: [],
        ),
      ];
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    durationController.dispose();
    notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeDay = days.isNotEmpty ? days[currentDayIndex.clamp(0, days.length - 1)] : null;
    final hPadding = Responsive.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(
          widget.initialRoutine == null ? 'New Workout Program' : 'Edit Program',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        backgroundColor: AppColors.panel,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Get.back();
            } else {
              Get.offAllNamed(AppRoutes.dashboard);
            }
          },
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              style: TextButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: const Color(0xFF0C0D12),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: isSaving ? null : _saveProgram,
              child: const Text('SAVE', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5)),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 880,
          child: ListView(
            padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 14),
            children: [
              // 1. Program Notebook Header Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.cardSolid,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: nameController,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                            decoration: InputDecoration(
                              labelText: 'Program Name',
                              hintText: 'e.g. Powerlifting',
                              filled: true,
                              fillColor: AppColors.cardSolidLight,
                              isDense: true,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: durationController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.cyan),
                            decoration: InputDecoration(
                              labelText: 'Duration (Weeks)',
                              hintText: '12',
                              filled: true,
                              fillColor: AppColors.cardSolidLight,
                              isDense: true,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesController,
                      style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Program Notes (Optional)',
                        hintText: 'e.g. Focus on progressive overload on main compound lifts',
                        filled: true,
                        fillColor: AppColors.cardSolidLight,
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Set as Active Program',
                                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Training tab automatically loads exercises from your Active Program',
                                style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Switch.adaptive(
                          value: setAsActive,
                          activeTrackColor: AppColors.emerald.withValues(alpha: 0.45),
                          activeThumbColor: AppColors.emerald,
                          onChanged: (val) => setState(() => setAsActive = val),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 2. Training Days Tabs + Add Day
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'TRAINING DAYS',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 1.0),
                  ),
                  TextButton.icon(
                    onPressed: () => _showDayDialog(),
                    icon: const Icon(Icons.add_rounded, size: 17, color: AppColors.accent),
                    label: const Text('Add Day', style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold, fontSize: 12.5)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 44,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: days.length,
                  itemBuilder: (context, idx) {
                    final d = days[idx];
                    final isSel = idx == currentDayIndex;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => setState(() => currentDayIndex = idx),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSel ? AppColors.accent : AppColors.cardSolid,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: isSel ? AppColors.accent : AppColors.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                d.dayName,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
                                  color: isSel ? const Color(0xFF0C0D12) : AppColors.textSecondary,
                                ),
                              ),
                              if (isSel) ...[
                                const SizedBox(width: 6),
                                GestureDetector(
                                  onTap: () => _showDayDialog(existing: d, index: idx),
                                  child: const Icon(Icons.edit, size: 13, color: Color(0xFF0C0D12)),
                                ),
                                if (days.length > 1) ...[
                                  const SizedBox(width: 6),
                                  GestureDetector(
                                    onTap: () => _deleteDay(idx),
                                    child: const Icon(Icons.close_rounded, size: 14, color: Color(0xFF0C0D12)),
                                  ),
                                ],
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              // 3. Selected Training Day Exercises Notebook Section
              if (activeDay != null) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${activeDay.dayName} (${activeDay.exercises.length} exercises)',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.cyan,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => _showExerciseDialog(activeDay),
                      icon: const Icon(Icons.add_rounded, size: 17),
                      label: const Text('Add Exercise', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (activeDay.exercises.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.cardSolid,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.edit_note_rounded, size: 36, color: AppColors.textMuted),
                        const SizedBox(height: 8),
                        Text(
                          'No exercises listed for ${activeDay.dayName}',
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Tap "Add Exercise" to enter name, equipment type, sets, and reps.',
                          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                else
                  ...activeDay.exercises.asMap().entries.map((entry) {
                    final exIdx = entry.key;
                    final ex = entry.value;
                    return _buildNotebookExerciseRow(activeDay, ex, exIdx);
                  }),
              ],
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: ResponsiveCenter(
          maxWidth: 880,
          heightFactor: 1.0,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.cardSolid,
              border: Border(top: BorderSide(color: AppColors.borderLight.withValues(alpha: 0.4))),
            ),
            child: CustomButton(
              text: isSaving ? 'SAVING PROGRAM...' : 'SAVE WORKOUT PROGRAM',
              icon: Icons.check_circle_outline_rounded,
              onPressed: isSaving ? () {} : _saveProgram,
              height: 48,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNotebookExerciseRow(RoutineDay day, RoutineDayExercise ex, int exIdx) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.cardSolid,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.cardSolidLight,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.accent.withValues(alpha: 0.5)),
            ),
            child: Text(
              '${exIdx + 1}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.accent),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ex.exerciseName,
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _badge('${ex.targetSets} Sets × ${ex.targetReps} Reps', AppColors.cyan),
                    _badge(ex.equipmentType, AppColors.amber),
                    _badge(ex.targetMuscle, AppColors.textSecondary),
                  ],
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Edit Exercise',
                icon: const Icon(Icons.edit_outlined, color: AppColors.cyan, size: 19),
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(6),
                onPressed: () => _showExerciseDialog(day, existing: ex, exIdx: exIdx),
              ),
              IconButton(
                tooltip: 'Delete Exercise',
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.coral, size: 19),
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(6),
                onPressed: () {
                  setState(() {
                    day.exercises.removeAt(exIdx);
                  });
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.cardSolidLight,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
    );
  }

  void _showDayDialog({RoutineDay? existing, int? index}) {
    String selectedWeekday = existing?.weekday ?? 'Saturday';
    if (!kProgramWeekdays.contains(selectedWeekday)) selectedWeekday = 'Flexible';
    final titleCtrl = TextEditingController(text: existing?.dayTitle ?? '');

    Get.dialog(
      StatefulBuilder(
        builder: (context, setDlg) {
          return AlertDialog(
            backgroundColor: AppColors.cardSolid,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(
              existing == null ? 'Add Training Day' : 'Edit Training Day',
              style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w800, fontSize: 17),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: selectedWeekday,
                    dropdownColor: AppColors.cardSolid,
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      labelText: 'Weekday',
                      filled: true,
                      fillColor: AppColors.cardSolidLight,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    items: kProgramWeekdays
                        .map((w) => DropdownMenuItem(value: w, child: Text(w)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setDlg(() => selectedWeekday = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    autofocus: true,
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      labelText: 'Session Focus / Title',
                      hintText: 'e.g. Chest & Triceps',
                      filled: true,
                      fillColor: AppColors.cardSolidLight,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Get.back(),
                child: const Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: Colors.black),
                onPressed: () {
                  final title = titleCtrl.text.trim().isNotEmpty ? titleCtrl.text.trim() : 'Workout Day';
                  setState(() {
                    if (existing != null && index != null) {
                      days[index] = existing.copyWith(weekday: selectedWeekday, dayTitle: title, dayName: title);
                    } else {
                      days.add(
                        RoutineDay(
                          id: _uuid.v4(),
                          routineId: programId,
                          weekday: selectedWeekday,
                          dayName: title,
                          dayTitle: title,
                          orderIndex: days.length,
                          exercises: [],
                        ),
                      );
                      currentDayIndex = days.length - 1;
                    }
                  });
                  Get.back();
                },
                child: Text(existing == null ? 'Add Day' : 'Save Day', style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          );
        },
      ),
    );
  }

  void _deleteDay(int idx) {
    if (days.length <= 1) return;
    setState(() {
      days.removeAt(idx);
      if (currentDayIndex >= days.length) {
        currentDayIndex = days.length - 1;
      }
    });
  }

  void _showExerciseDialog(RoutineDay day, {RoutineDayExercise? existing, int? exIdx}) {
    final nameCtrl = TextEditingController(text: existing?.exerciseName ?? '');
    final setsCtrl = TextEditingController(text: '${existing?.targetSets ?? 3}');
    final repsCtrl = TextEditingController(text: '${existing?.targetReps ?? 10}');
    String selectedEquip = existing?.equipmentType ?? 'Barbell';
    if (!kEquipmentTypes.contains(selectedEquip)) selectedEquip = 'Barbell';
    String selectedMuscle = existing?.targetMuscle ?? 'Chest';
    const muscles = ['Chest', 'Back', 'Shoulders', 'Biceps', 'Triceps', 'Legs', 'Core', 'Cardio', 'General'];
    if (!muscles.contains(selectedMuscle)) selectedMuscle = 'General';

    Get.dialog(
      StatefulBuilder(
        builder: (context, setDlg) {
          return AlertDialog(
            backgroundColor: AppColors.cardSolid,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(
              existing == null ? 'Add Exercise' : 'Edit Exercise',
              style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w800, fontSize: 17),
            ),
            content: SingleChildScrollView(
              child: SizedBox(
                width: 380,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      autofocus: true,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        labelText: 'Exercise Name',
                        hintText: 'e.g. Bench Press',
                        filled: true,
                        fillColor: AppColors.cardSolidLight,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onChanged: (val) {
                        final lower = val.toLowerCase();
                        String? detected;
                        if (lower.contains('bench') || lower.contains('chest') || lower.contains('fly') || lower.contains('dip')) {
                          detected = 'Chest';
                        } else if (lower.contains('row') || lower.contains('pull') || lower.contains('lat') || lower.contains('deadlift')) {
                          detected = 'Back';
                        } else if (lower.contains('shoulder') || lower.contains('press') || lower.contains('lateral')) {
                          detected = 'Shoulders';
                        } else if (lower.contains('squat') || lower.contains('leg') || lower.contains('calf') || lower.contains('rdl')) {
                          detected = 'Legs';
                        } else if (lower.contains('curl') || lower.contains('bicep')) {
                          detected = 'Biceps';
                        } else if (lower.contains('tricep') || lower.contains('pushdown') || lower.contains('skull')) {
                          detected = 'Triceps';
                        }
                        if (detected != null && detected != selectedMuscle) {
                          setDlg(() => selectedMuscle = detected!);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: selectedEquip,
                            dropdownColor: AppColors.cardSolid,
                            style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                            decoration: InputDecoration(
                              labelText: 'Equipment',
                              filled: true,
                              fillColor: AppColors.cardSolidLight,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            items: kEquipmentTypes.map((eq) => DropdownMenuItem(value: eq, child: Text(eq))).toList(),
                            onChanged: (val) {
                              if (val != null) setDlg(() => selectedEquip = val);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: selectedMuscle,
                            dropdownColor: AppColors.cardSolid,
                            style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                            decoration: InputDecoration(
                              labelText: 'Muscle Group',
                              filled: true,
                              fillColor: AppColors.cardSolidLight,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            items: muscles.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                            onChanged: (val) {
                              if (val != null) setDlg(() => selectedMuscle = val);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: setsCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
                            decoration: InputDecoration(
                              labelText: 'Target Sets',
                              filled: true,
                              fillColor: AppColors.cardSolidLight,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: repsCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
                            decoration: InputDecoration(
                              labelText: 'Target Reps',
                              filled: true,
                              fillColor: AppColors.cardSolidLight,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Get.back(),
                child: const Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: Colors.black),
                onPressed: () {
                  final name = nameCtrl.text.trim();
                  if (name.isEmpty) {
                    Get.snackbar('Required', 'Please enter an exercise name.', snackPosition: SnackPosition.BOTTOM);
                    return;
                  }
                  final sets = (int.tryParse(setsCtrl.text.trim()) ?? 3).clamp(1, 30);
                  final reps = (int.tryParse(repsCtrl.text.trim()) ?? 10).clamp(1, 100);

                  setState(() {
                    if (existing != null && exIdx != null) {
                      day.exercises[exIdx] = existing.copyWith(
                        exerciseName: name,
                        equipmentType: selectedEquip,
                        targetMuscle: selectedMuscle,
                        targetSets: sets,
                        targetReps: reps,
                      );
                    } else {
                      day.exercises.add(
                        RoutineDayExercise(
                          id: _uuid.v4(),
                          routineDayId: day.id,
                          exerciseName: name,
                          equipmentType: selectedEquip,
                          targetMuscle: selectedMuscle,
                          targetSets: sets,
                          targetReps: reps,
                          orderIndex: day.exercises.length,
                        ),
                      );
                    }
                  });
                  Get.back();
                },
                child: Text(existing == null ? 'Add' : 'Save', style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _saveProgram() async {
    final name = nameController.text.trim();
    if (name.isEmpty) {
      Get.snackbar(
        'Program Name Required',
        'Please enter a name for your workout program (e.g. Powerlifting).',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent.withValues(alpha: 0.9),
        colorText: Colors.white,
      );
      return;
    }

    final durationWeeks = (int.tryParse(durationController.text.trim()) ?? 12).clamp(1, 104);

    setState(() => isSaving = true);
    try {
      final indexedDays = days.asMap().entries.map((entry) {
        final dIdx = entry.key;
        final day = entry.value;
        final indexedExercises = day.exercises.asMap().entries.map((eEntry) {
          return eEntry.value.copyWith(orderIndex: eEntry.key);
        }).toList();
        return day.copyWith(orderIndex: dIdx, exercises: indexedExercises);
      }).toList();

      final program = WorkoutRoutine(
        id: programId,
        userId: widget.initialRoutine?.userId ?? 'local-user-id',
        name: name,
        durationWeeks: durationWeeks,
        splitType: '${indexedDays.length}-Day Program',
        description: notesController.text.trim().isNotEmpty ? notesController.text.trim() : null,
        isActive: setAsActive,
        days: indexedDays,
        createdAt: widget.initialRoutine?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await controller.saveRoutine(program);

      if (!mounted) return;
      if (Navigator.of(context).canPop()) {
        Get.back();
      } else {
        Get.offAllNamed(AppRoutes.dashboard);
      }
      Get.snackbar(
        'Program Saved',
        '"$name" (${durationWeeks}w) saved to your notebook.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.withValues(alpha: 0.85),
        colorText: Colors.white,
      );
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }
}
