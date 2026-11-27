enum MuscleGroup {
  // Front
  chest,
  upperChest,
  anteriorDeltoid,
  lateralDeltoid,
  biceps,
  forearms,
  abs,
  obliques,
  quads,
  adductors,
  tibialis,

  // Back
  traps,
  upperBack,
  latissimusDorsi,
  posteriorDeltoid,
  triceps,
  lowerBack,
  glutes,
  hamstrings,
  calves,
}

enum BodyOrientation {
  front,
  back,
}

class MuscleInfo {
  final MuscleGroup group;
  final String commonName;
  final String latinName;
  final String function;
  final BodyOrientation orientation;

  const MuscleInfo({
    required this.group,
    required this.commonName,
    required this.latinName,
    required this.function,
    required this.orientation,
  });
}

class ExerciseMuscleMapping {
  final String exerciseName;
  final BodyOrientation primaryOrientation;
  final List<MuscleGroup> primaryMuscles;
  final List<MuscleGroup> secondaryMuscles;
  final String movementType; // Compound / Isolation
  final String mechanics; // Push / Pull / Squat / Hinge
  final List<String> coachingCues;

  const ExerciseMuscleMapping({
    required this.exerciseName,
    required this.primaryOrientation,
    required this.primaryMuscles,
    required this.secondaryMuscles,
    required this.movementType,
    required this.mechanics,
    required this.coachingCues,
  });
}

class MuscleAnatomyService {
  static const Map<MuscleGroup, MuscleInfo> muscleRegistry = {
    MuscleGroup.chest: MuscleInfo(
      group: MuscleGroup.chest,
      commonName: 'Pectorals (Chest)',
      latinName: 'Pectoralis Major & Minor',
      function: 'Horizontal shoulder adduction, pushing forward',
      orientation: BodyOrientation.front,
    ),
    MuscleGroup.upperChest: MuscleInfo(
      group: MuscleGroup.upperChest,
      commonName: 'Upper Chest (Clavicular Head)',
      latinName: 'Pectoralis Major (Pars Clavicularis)',
      function: 'Incline pressing and shoulder flexion',
      orientation: BodyOrientation.front,
    ),
    MuscleGroup.anteriorDeltoid: MuscleInfo(
      group: MuscleGroup.anteriorDeltoid,
      commonName: 'Front Shoulders',
      latinName: 'Deltoideus Anterior',
      function: 'Shoulder flexion and pressing movements',
      orientation: BodyOrientation.front,
    ),
    MuscleGroup.lateralDeltoid: MuscleInfo(
      group: MuscleGroup.lateralDeltoid,
      commonName: 'Side Shoulders',
      latinName: 'Deltoideus Lateralis',
      function: 'Shoulder abduction, creating broad V-taper',
      orientation: BodyOrientation.front,
    ),
    MuscleGroup.biceps: MuscleInfo(
      group: MuscleGroup.biceps,
      commonName: 'Biceps',
      latinName: 'Biceps Brachii & Brachialis',
      function: 'Elbow flexion and forearm supination',
      orientation: BodyOrientation.front,
    ),
    MuscleGroup.forearms: MuscleInfo(
      group: MuscleGroup.forearms,
      commonName: 'Forearms & Grip',
      latinName: 'Brachioradialis & Flexor Carpi',
      function: 'Wrist flexion, extension, and grip strength',
      orientation: BodyOrientation.front,
    ),
    MuscleGroup.abs: MuscleInfo(
      group: MuscleGroup.abs,
      commonName: 'Abs / Core',
      latinName: 'Rectus Abdominis',
      function: 'Spinal flexion and pelvic stability',
      orientation: BodyOrientation.front,
    ),
    MuscleGroup.obliques: MuscleInfo(
      group: MuscleGroup.obliques,
      commonName: 'Obliques',
      latinName: 'Obliquus Externus Abdominis',
      function: 'Torso rotation and lateral spinal flexion',
      orientation: BodyOrientation.front,
    ),
    MuscleGroup.quads: MuscleInfo(
      group: MuscleGroup.quads,
      commonName: 'Quadriceps',
      latinName: 'Quadriceps Femoris',
      function: 'Knee extension and hip flexion',
      orientation: BodyOrientation.front,
    ),
    MuscleGroup.adductors: MuscleInfo(
      group: MuscleGroup.adductors,
      commonName: 'Inner Thighs',
      latinName: 'Adductor Magnus & Longus',
      function: 'Hip adduction and pelvic stabilization',
      orientation: BodyOrientation.front,
    ),
    MuscleGroup.tibialis: MuscleInfo(
      group: MuscleGroup.tibialis,
      commonName: 'Shins',
      latinName: 'Tibialis Anterior',
      function: 'Ankle dorsiflexion and deceleration',
      orientation: BodyOrientation.front,
    ),
    MuscleGroup.traps: MuscleInfo(
      group: MuscleGroup.traps,
      commonName: 'Trapezius',
      latinName: 'Trapezius Superior & Medius',
      function: 'Scapular elevation, retraction, and neck stability',
      orientation: BodyOrientation.back,
    ),
    MuscleGroup.upperBack: MuscleInfo(
      group: MuscleGroup.upperBack,
      commonName: 'Upper Back / Rhomboids',
      latinName: 'Rhomboid Major & Minor, Infraspinatus',
      function: 'Scapular retraction and postural hold',
      orientation: BodyOrientation.back,
    ),
    MuscleGroup.latissimusDorsi: MuscleInfo(
      group: MuscleGroup.latissimusDorsi,
      commonName: 'Lats (V-Taper)',
      latinName: 'Latissimus Dorsi',
      function: 'Shoulder adduction, extension, and internal rotation',
      orientation: BodyOrientation.back,
    ),
    MuscleGroup.posteriorDeltoid: MuscleInfo(
      group: MuscleGroup.posteriorDeltoid,
      commonName: 'Rear Delts',
      latinName: 'Deltoideus Posterior',
      function: 'Horizontal shoulder abduction and external rotation',
      orientation: BodyOrientation.back,
    ),
    MuscleGroup.triceps: MuscleInfo(
      group: MuscleGroup.triceps,
      commonName: 'Triceps',
      latinName: 'Triceps Brachii (Long, Lateral, Medial Heads)',
      function: 'Elbow extension and lockout power',
      orientation: BodyOrientation.back,
    ),
    MuscleGroup.lowerBack: MuscleInfo(
      group: MuscleGroup.lowerBack,
      commonName: 'Lower Back',
      latinName: 'Erector Spinae',
      function: 'Spinal extension and posterior chain bracing',
      orientation: BodyOrientation.back,
    ),
    MuscleGroup.glutes: MuscleInfo(
      group: MuscleGroup.glutes,
      commonName: 'Glutes',
      latinName: 'Gluteus Maximus & Medius',
      function: 'Hip extension, external rotation, and pelvic drive',
      orientation: BodyOrientation.back,
    ),
    MuscleGroup.hamstrings: MuscleInfo(
      group: MuscleGroup.hamstrings,
      commonName: 'Hamstrings',
      latinName: 'Biceps Femoris & Semitendinosus',
      function: 'Knee flexion and hip extension',
      orientation: BodyOrientation.back,
    ),
    MuscleGroup.calves: MuscleInfo(
      group: MuscleGroup.calves,
      commonName: 'Calves',
      latinName: 'Gastrocnemius & Soleus',
      function: 'Plantarflexion and ankle stability',
      orientation: BodyOrientation.back,
    ),
  };

  /// High-accuracy exercise library mapping
  static final List<ExerciseMuscleMapping> _library = [
    // --- CHEST & PUSH ---
    const ExerciseMuscleMapping(
      exerciseName: 'Bench Press',
      primaryOrientation: BodyOrientation.front,
      primaryMuscles: [MuscleGroup.chest],
      secondaryMuscles: [MuscleGroup.triceps, MuscleGroup.anteriorDeltoid],
      movementType: 'Compound',
      mechanics: 'Horizontal Push',
      coachingCues: [
        'Retract scapulae and pin shoulder blades back into the bench',
        'Lower bar with control to lower chest line',
        'Drive through feet and press explosively without flaring elbows',
      ],
    ),
    const ExerciseMuscleMapping(
      exerciseName: 'Incline Dumbbell Press',
      primaryOrientation: BodyOrientation.front,
      primaryMuscles: [MuscleGroup.upperChest],
      secondaryMuscles: [MuscleGroup.anteriorDeltoid, MuscleGroup.triceps],
      movementType: 'Compound',
      mechanics: 'Incline Push',
      coachingCues: [
        'Set bench to 30° angle for optimal clavicular head recruitment',
        'Lower dumbbells deep to stretch the upper pecs',
        'Press upward in a slight converging arc',
      ],
    ),
    const ExerciseMuscleMapping(
      exerciseName: 'Dips',
      primaryOrientation: BodyOrientation.front,
      primaryMuscles: [MuscleGroup.chest, MuscleGroup.triceps],
      secondaryMuscles: [MuscleGroup.anteriorDeltoid],
      movementType: 'Compound',
      mechanics: 'Vertical Push',
      coachingCues: [
        'Lean torso 15° forward to maximize chest recruitment',
        'Lower until elbows reach 90 degrees',
        'Lock out strong with triceps at top',
      ],
    ),
    const ExerciseMuscleMapping(
      exerciseName: 'Cable Flyes',
      primaryOrientation: BodyOrientation.front,
      primaryMuscles: [MuscleGroup.chest],
      secondaryMuscles: [MuscleGroup.anteriorDeltoid],
      movementType: 'Isolation',
      mechanics: 'Shoulder Adduction',
      coachingCues: [
        'Maintain a slight bend in elbows throughout',
        'Squeeze pecs hard together at peak contraction for 1 second',
        'Control the negative for maximum muscle stretch',
      ],
    ),

    // --- BACK & PULL ---
    const ExerciseMuscleMapping(
      exerciseName: 'Deadlift',
      primaryOrientation: BodyOrientation.back,
      primaryMuscles: [MuscleGroup.lowerBack, MuscleGroup.glutes, MuscleGroup.hamstrings],
      secondaryMuscles: [MuscleGroup.traps, MuscleGroup.latissimusDorsi, MuscleGroup.forearms, MuscleGroup.quads],
      movementType: 'Compound',
      mechanics: 'Hip Hinge',
      coachingCues: [
        'Brace core and pack lats tight before breaking off floor',
        'Push the floor away through mid-foot and heels',
        'Lock out hips fully without hyperextending lumbar spine',
      ],
    ),
    const ExerciseMuscleMapping(
      exerciseName: 'Pull-ups',
      primaryOrientation: BodyOrientation.back,
      primaryMuscles: [MuscleGroup.latissimusDorsi],
      secondaryMuscles: [MuscleGroup.biceps, MuscleGroup.upperBack, MuscleGroup.forearms],
      movementType: 'Compound',
      mechanics: 'Vertical Pull',
      coachingCues: [
        'Initiate the pull by depressing scapulae downward',
        'Drive elbows down towards hips to flare lats',
        'Clear chin over bar with zero kipping',
      ],
    ),
    const ExerciseMuscleMapping(
      exerciseName: 'Lat Pulldown',
      primaryOrientation: BodyOrientation.back,
      primaryMuscles: [MuscleGroup.latissimusDorsi],
      secondaryMuscles: [MuscleGroup.biceps, MuscleGroup.upperBack],
      movementType: 'Compound',
      mechanics: 'Vertical Pull',
      coachingCues: [
        'Grip slightly wider than shoulder width',
        'Pull bar smoothly to upper clavicle while arching chest up',
        'Control the eccentric return to full stretch',
      ],
    ),
    const ExerciseMuscleMapping(
      exerciseName: 'Barbell Row',
      primaryOrientation: BodyOrientation.back,
      primaryMuscles: [MuscleGroup.latissimusDorsi, MuscleGroup.upperBack],
      secondaryMuscles: [MuscleGroup.biceps, MuscleGroup.traps, MuscleGroup.lowerBack],
      movementType: 'Compound',
      mechanics: 'Horizontal Pull',
      coachingCues: [
        'Hinge hips back with flat spine at roughly 45° angle',
        'Pull bar into belly button leading with elbows',
        'Do not use excessive hip momentum',
      ],
    ),

    // --- LEGS & LOWER BODY ---
    const ExerciseMuscleMapping(
      exerciseName: 'Barbell Squat',
      primaryOrientation: BodyOrientation.front,
      primaryMuscles: [MuscleGroup.quads, MuscleGroup.glutes],
      secondaryMuscles: [MuscleGroup.hamstrings, MuscleGroup.adductors, MuscleGroup.lowerBack, MuscleGroup.abs],
      movementType: 'Compound',
      mechanics: 'Squat',
      coachingCues: [
        'Create strong upper back shelf and brace core 360°',
        'Break at hips and knees simultaneously',
        'Hit parallel or below, keeping knees tracking over toes',
      ],
    ),
    const ExerciseMuscleMapping(
      exerciseName: 'Romanian Deadlift',
      primaryOrientation: BodyOrientation.back,
      primaryMuscles: [MuscleGroup.hamstrings, MuscleGroup.glutes],
      secondaryMuscles: [MuscleGroup.lowerBack, MuscleGroup.forearms],
      movementType: 'Compound',
      mechanics: 'Hip Hinge',
      coachingCues: [
        'Push hips straight backward with soft knees',
        'Keep bar skimming closely against thighs and shins',
        'Feel the deep stretch in hamstrings before snapping hips forward',
      ],
    ),
    const ExerciseMuscleMapping(
      exerciseName: 'Leg Press',
      primaryOrientation: BodyOrientation.front,
      primaryMuscles: [MuscleGroup.quads],
      secondaryMuscles: [MuscleGroup.glutes, MuscleGroup.hamstrings],
      movementType: 'Compound',
      mechanics: 'Machine Push',
      coachingCues: [
        'Place feet shoulder-width on platform center',
        'Lower weight deep without rounding lower back off pad',
        'Press through mid-foot and do not aggressively lock knees',
      ],
    ),
    const ExerciseMuscleMapping(
      exerciseName: 'Standing Calf Raise',
      primaryOrientation: BodyOrientation.back,
      primaryMuscles: [MuscleGroup.calves],
      secondaryMuscles: [],
      movementType: 'Isolation',
      mechanics: 'Plantarflexion',
      coachingCues: [
        'Lower heels below platform for a 2-second deep stretch',
        'Explode onto balls of feet and hold peak contraction',
      ],
    ),

    // --- SHOULDERS & ARMS ---
    const ExerciseMuscleMapping(
      exerciseName: 'Overhead Press',
      primaryOrientation: BodyOrientation.front,
      primaryMuscles: [MuscleGroup.anteriorDeltoid, MuscleGroup.lateralDeltoid],
      secondaryMuscles: [MuscleGroup.triceps, MuscleGroup.traps, MuscleGroup.abs],
      movementType: 'Compound',
      mechanics: 'Vertical Push',
      coachingCues: [
        'Squeeze glutes and brace core tightly to lock pelvis',
        'Press vertically in a straight bar path past forehead',
        'Shrug shoulders up slightly at full overhead lockout',
      ],
    ),
    const ExerciseMuscleMapping(
      exerciseName: 'Lateral Raise',
      primaryOrientation: BodyOrientation.front,
      primaryMuscles: [MuscleGroup.lateralDeltoid],
      secondaryMuscles: [MuscleGroup.traps],
      movementType: 'Isolation',
      mechanics: 'Shoulder Abduction',
      coachingCues: [
        'Lead with elbows and slightly tilt pinkies upward',
        'Raise to parallel with floor, avoid swinging torso',
        'Control the descent for 3 seconds',
      ],
    ),
    const ExerciseMuscleMapping(
      exerciseName: 'Biceps Curl',
      primaryOrientation: BodyOrientation.front,
      primaryMuscles: [MuscleGroup.biceps],
      secondaryMuscles: [MuscleGroup.forearms],
      movementType: 'Isolation',
      mechanics: 'Elbow Flexion',
      coachingCues: [
        'Pin elbows strictly to sides and supinate wrists at top',
        'Curl without rocking shoulders or torso',
        'Squeeze biceps at peak contraction',
      ],
    ),
    const ExerciseMuscleMapping(
      exerciseName: 'Triceps Pushdown',
      primaryOrientation: BodyOrientation.back,
      primaryMuscles: [MuscleGroup.triceps],
      secondaryMuscles: [MuscleGroup.forearms],
      movementType: 'Isolation',
      mechanics: 'Elbow Extension',
      coachingCues: [
        'Keep elbows pinned to ribcage without flaring',
        'Extend elbows fully and spread cable attachments apart at bottom',
      ],
    ),
  ];

  static final Map<String, ExerciseMuscleMapping> _customMappings = {};

  /// Parses human-readable muscle label into MuscleGroup enum
  static MuscleGroup? parseMuscleGroup(String label) {
    final l = label.toLowerCase().trim();
    if (l.contains('upper chest')) return MuscleGroup.upperChest;
    if (l.contains('chest') || l.contains('pec')) return MuscleGroup.chest;
    if (l.contains('front delt') || l.contains('anterior')) return MuscleGroup.anteriorDeltoid;
    if (l.contains('side delt') || l.contains('lateral delt') || l.contains('shoulder')) return MuscleGroup.lateralDeltoid;
    if (l.contains('rear delt') || l.contains('posterior')) return MuscleGroup.posteriorDeltoid;
    if (l.contains('bicep')) return MuscleGroup.biceps;
    if (l.contains('tricep')) return MuscleGroup.triceps;
    if (l.contains('forearm')) return MuscleGroup.forearms;
    if (l.contains('lat')) return MuscleGroup.latissimusDorsi;
    if (l.contains('upper back') || l.contains('back') && !l.contains('lower')) return MuscleGroup.upperBack;
    if (l.contains('lower back')) return MuscleGroup.lowerBack;
    if (l.contains('trap')) return MuscleGroup.traps;
    if (l.contains('oblique')) return MuscleGroup.obliques;
    if (l.contains('ab') || l.contains('core')) return MuscleGroup.abs;
    if (l.contains('quad') || l.contains('leg')) return MuscleGroup.quads;
    if (l.contains('hamstring')) return MuscleGroup.hamstrings;
    if (l.contains('glute')) return MuscleGroup.glutes;
    if (l.contains('calf') || l.contains('calves')) return MuscleGroup.calves;
    if (l.contains('adductor')) return MuscleGroup.adductors;
    return null;
  }

  /// Registers a user-created custom exercise with explicit primary and secondary muscles
  static ExerciseMuscleMapping registerCustomExercise({
    required String exerciseName,
    required String primaryMuscleLabel,
    List<String> secondaryMuscleLabels = const [],
  }) {
    final primaryGroup = parseMuscleGroup(primaryMuscleLabel) ?? MuscleGroup.chest;
    final secondaryGroups = secondaryMuscleLabels
        .map(parseMuscleGroup)
        .whereType<MuscleGroup>()
        .where((m) => m != primaryGroup)
        .toList();

    final primaryInfo = muscleRegistry[primaryGroup];
    final mapping = ExerciseMuscleMapping(
      exerciseName: exerciseName,
      primaryOrientation: primaryInfo?.orientation ?? BodyOrientation.front,
      primaryMuscles: [primaryGroup],
      secondaryMuscles: secondaryGroups,
      movementType: secondaryGroups.isNotEmpty ? 'Compound' : 'Isolation',
      mechanics: 'Custom Exercise',
      coachingCues: [
        'Focus on controlled tempo through full range of motion',
        'Maintain tension on ${primaryInfo?.commonName ?? primaryMuscleLabel}',
      ],
    );
    _customMappings[exerciseName.toLowerCase().trim()] = mapping;
    return mapping;
  }

  /// Resolves the comprehensive muscle mapping for any exercise query
  static ExerciseMuscleMapping resolveExercise(
    String name, {
    String? targetMuscleFallback,
    List<String>? customSecondaryMuscles,
  }) {
    final query = name.toLowerCase().trim();

    // 1. Check custom user-created mapping cache
    if (_customMappings.containsKey(query)) {
      return _customMappings[query]!;
    }

    // 2. If explicit custom secondary muscles are passed, build custom mapping
    if (customSecondaryMuscles != null && customSecondaryMuscles.isNotEmpty && targetMuscleFallback != null) {
      return registerCustomExercise(
        exerciseName: name,
        primaryMuscleLabel: targetMuscleFallback,
        secondaryMuscleLabels: customSecondaryMuscles,
      );
    }

    // 3. Direct library match
    for (final ex in _library) {
      if (ex.exerciseName.toLowerCase() == query || query.contains(ex.exerciseName.toLowerCase())) {
        return ex;
      }
    }

    // Heuristic fuzzy matching based on exercise name and target muscle
    final tFallback = (targetMuscleFallback ?? '').toLowerCase();

    if (query.contains('bench') || query.contains('chest') || query.contains('push-up') || query.contains('press') && !query.contains('overhead') && !query.contains('shoulder') || tFallback.contains('chest')) {
      return ExerciseMuscleMapping(
        exerciseName: name,
        primaryOrientation: BodyOrientation.front,
        primaryMuscles: [MuscleGroup.chest],
        secondaryMuscles: [MuscleGroup.anteriorDeltoid, MuscleGroup.triceps],
        movementType: 'Compound',
        mechanics: 'Horizontal Push',
        coachingCues: ['Maintain solid arch and scapular retraction', 'Control the eccentric tempo', 'Drive through mid-foot'],
      );
    }

    if (query.contains('squat') || query.contains('leg press') || query.contains('lunge') || query.contains('quad') || tFallback.contains('leg') || tFallback.contains('quad')) {
      return ExerciseMuscleMapping(
        exerciseName: name,
        primaryOrientation: BodyOrientation.front,
        primaryMuscles: [MuscleGroup.quads, MuscleGroup.glutes],
        secondaryMuscles: [MuscleGroup.hamstrings, MuscleGroup.calves],
        movementType: 'Compound',
        mechanics: 'Squat',
        coachingCues: ['Maintain neutral spine', 'Drive knees outwards', 'Press through whole foot'],
      );
    }

    if (query.contains('deadlift') || query.contains('hamstring') || query.contains('rdl') || query.contains('hinge') || tFallback.contains('hamstring')) {
      return ExerciseMuscleMapping(
        exerciseName: name,
        primaryOrientation: BodyOrientation.back,
        primaryMuscles: [MuscleGroup.hamstrings, MuscleGroup.glutes, MuscleGroup.lowerBack],
        secondaryMuscles: [MuscleGroup.traps, MuscleGroup.forearms],
        movementType: 'Compound',
        mechanics: 'Hip Hinge',
        coachingCues: ['Hinge hips backward', 'Keep barbell tight to legs', 'Brace abdominal wall tightly'],
      );
    }

    if (query.contains('pull') || query.contains('row') || query.contains('lat') || query.contains('chin') || tFallback.contains('back')) {
      return ExerciseMuscleMapping(
        exerciseName: name,
        primaryOrientation: BodyOrientation.back,
        primaryMuscles: [MuscleGroup.latissimusDorsi, MuscleGroup.upperBack],
        secondaryMuscles: [MuscleGroup.biceps, MuscleGroup.traps],
        movementType: 'Compound',
        mechanics: 'Pull',
        coachingCues: ['Initiate with back musculature', 'Pull elbows back', 'Hold contraction briefly'],
      );
    }

    if (query.contains('shoulder') || query.contains('overhead') || query.contains('delt') || query.contains('military') || tFallback.contains('shoulder')) {
      return ExerciseMuscleMapping(
        exerciseName: name,
        primaryOrientation: BodyOrientation.front,
        primaryMuscles: [MuscleGroup.anteriorDeltoid, MuscleGroup.lateralDeltoid],
        secondaryMuscles: [MuscleGroup.triceps, MuscleGroup.traps],
        movementType: 'Compound',
        mechanics: 'Vertical Push',
        coachingCues: ['Lock ribcage down', 'Press in smooth vertical path', 'Control downward descent'],
      );
    }

    if (query.contains('curl') || query.contains('bicep') || tFallback.contains('bicep')) {
      return ExerciseMuscleMapping(
        exerciseName: name,
        primaryOrientation: BodyOrientation.front,
        primaryMuscles: [MuscleGroup.biceps],
        secondaryMuscles: [MuscleGroup.forearms],
        movementType: 'Isolation',
        mechanics: 'Elbow Flexion',
        coachingCues: ['Keep elbows stationary', 'Supinate palms at peak', 'Full stretch at bottom'],
      );
    }

    if (query.contains('tricep') || query.contains('extension') || query.contains('skull') || query.contains('dip') || tFallback.contains('tricep')) {
      return ExerciseMuscleMapping(
        exerciseName: name,
        primaryOrientation: BodyOrientation.back,
        primaryMuscles: [MuscleGroup.triceps],
        secondaryMuscles: [MuscleGroup.forearms],
        movementType: 'Isolation',
        mechanics: 'Elbow Extension',
        coachingCues: ['Keep elbows tucked in', 'Squeeze triceps at lockout', 'Avoid swinging upper arm'],
      );
    }

    if (query.contains('ab') || query.contains('crunch') || query.contains('plank') || query.contains('core') || tFallback.contains('core')) {
      return ExerciseMuscleMapping(
        exerciseName: name,
        primaryOrientation: BodyOrientation.front,
        primaryMuscles: [MuscleGroup.abs],
        secondaryMuscles: [MuscleGroup.obliques],
        movementType: 'Isolation',
        mechanics: 'Core Stabilization',
        coachingCues: ['Brace core like taking a punch', 'Flatten lower back', 'Breathe rhythmically'],
      );
    }

    // Default Full-Body / General
    return ExerciseMuscleMapping(
      exerciseName: name,
      primaryOrientation: BodyOrientation.front,
      primaryMuscles: [MuscleGroup.chest, MuscleGroup.quads],
      secondaryMuscles: [MuscleGroup.abs, MuscleGroup.anteriorDeltoid],
      movementType: 'Compound',
      mechanics: 'Functional Training',
      coachingCues: ['Focus on controlled tempo', 'Maintain steady posture', 'Breathe through each repetition'],
    );
  }
}

