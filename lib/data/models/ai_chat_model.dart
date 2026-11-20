class AiChatMessage {
  final String id;
  final String sessionId;
  final String sender; // 'user' or 'ai'
  final String message;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;

  AiChatMessage({
    required this.id,
    required this.sessionId,
    required this.sender,
    required this.message,
    this.metadata = const {},
    required this.createdAt,
  });

  factory AiChatMessage.fromJson(Map<String, dynamic> json) {
    return AiChatMessage(
      id: json['id'] as String,
      sessionId: json['session_id'] as String,
      sender: json['sender'] as String,
      message: json['message'] as String,
      metadata: json['metadata'] as Map<String, dynamic>? ?? {},
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'session_id': sessionId,
      'sender': sender,
      'message': message,
      'metadata': metadata,
      'created_at': createdAt.toIso8601String(),
    };
  }

  bool get isUser => sender == 'user';
}

class AiChatSession {
  final String id;
  final String userId;
  final String title;
  final DateTime createdAt;

  AiChatSession({
    required this.id,
    required this.userId,
    this.title = 'Fitness Consultation',
    required this.createdAt,
  });

  factory AiChatSession.fromJson(Map<String, dynamic> json) {
    return AiChatSession(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title'] as String? ?? 'Fitness Consultation',
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
    };
  }
}

class AiFoodAnalysisResult {
  final String mealName;
  final double estimatedCalories;
  final double estimatedProtein;
  final double estimatedCarbs;
  final double estimatedFat;
  final bool isGoalAligned;
  final String goalVerdict;
  final List<String> pros;
  final List<String> improvements;
  final String advice;

  AiFoodAnalysisResult({
    required this.mealName,
    required this.estimatedCalories,
    required this.estimatedProtein,
    required this.estimatedCarbs,
    required this.estimatedFat,
    required this.isGoalAligned,
    required this.goalVerdict,
    required this.pros,
    required this.improvements,
    required this.advice,
  });

  factory AiFoodAnalysisResult.fromJson(Map<String, dynamic> json) {
    return AiFoodAnalysisResult(
      mealName: json['meal_name'] as String? ?? 'Meal',
      estimatedCalories: (json['estimated_calories'] as num?)?.toDouble() ?? 0.0,
      estimatedProtein: (json['estimated_protein'] as num?)?.toDouble() ?? 0.0,
      estimatedCarbs: (json['estimated_carbs'] as num?)?.toDouble() ?? 0.0,
      estimatedFat: (json['estimated_fat'] as num?)?.toDouble() ?? 0.0,
      isGoalAligned: json['is_goal_aligned'] as bool? ?? true,
      goalVerdict: json['goal_verdict'] as String? ?? 'Moderate fit for your goal.',
      pros: (json['pros'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      improvements: (json['improvements'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      advice: json['advice'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'meal_name': mealName,
      'estimated_calories': estimatedCalories,
      'estimated_protein': estimatedProtein,
      'estimated_carbs': estimatedCarbs,
      'estimated_fat': estimatedFat,
      'is_goal_aligned': isGoalAligned,
      'goal_verdict': goalVerdict,
      'pros': pros,
      'improvements': improvements,
      'advice': advice,
    };
  }
}

class AiPhotoAnalysisResult {
  final String overallObservation;
  final Map<String, String> muscleDevelopment; // Chest, Back, Shoulders, Arms, Legs
  final String symmetryObservation;
  final String postureObservation;
  final List<String> strongAreas;
  final List<String> focusAreas;
  final List<String> recommendations;
  final String disclaimer;

  AiPhotoAnalysisResult({
    required this.overallObservation,
    required this.muscleDevelopment,
    required this.symmetryObservation,
    required this.postureObservation,
    required this.strongAreas,
    required this.focusAreas,
    required this.recommendations,
    this.disclaimer = 'Visual analysis is subject to lighting, angle, and camera distance. Not a clinical measurement.',
  });

  factory AiPhotoAnalysisResult.fromJson(Map<String, dynamic> json) {
    return AiPhotoAnalysisResult(
      overallObservation: json['overall_observation'] as String? ?? 'Good athletic foundation visible.',
      muscleDevelopment: (json['muscle_development'] as Map<String, dynamic>?)
              ?.map((k, v) => MapEntry(k, v.toString())) ??
          {},
      symmetryObservation: json['symmetry_observation'] as String? ?? 'Balanced symmetry observed.',
      postureObservation: json['posture_observation'] as String? ?? 'Upright posture observed.',
      strongAreas: (json['strong_areas'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      focusAreas: (json['focus_areas'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      recommendations: (json['recommendations'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      disclaimer: json['disclaimer'] as String? ??
          'Visual analysis is subject to lighting, angle, and camera distance. Not a clinical measurement.',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'overall_observation': overallObservation,
      'muscle_development': muscleDevelopment,
      'symmetry_observation': symmetryObservation,
      'posture_observation': postureObservation,
      'strong_areas': strongAreas,
      'focus_areas': focusAreas,
      'recommendations': recommendations,
      'disclaimer': disclaimer,
    };
  }
}

class DailyFitnessSummaryResult {
  final String workoutStatus;
  final String proteinStatus;
  final String calorieStatus;
  final String consistencyStatus;
  final String aiRecommendation;
  final DateTime date;

  DailyFitnessSummaryResult({
    required this.workoutStatus,
    required this.proteinStatus,
    required this.calorieStatus,
    required this.consistencyStatus,
    required this.aiRecommendation,
    required this.date,
  });

  factory DailyFitnessSummaryResult.fromJson(Map<String, dynamic> json) {
    return DailyFitnessSummaryResult(
      workoutStatus: json['workout_status'] as String? ?? 'No workout logged today',
      proteinStatus: json['protein_status'] as String? ?? 'No protein data logged',
      calorieStatus: json['calorie_status'] as String? ?? 'No calorie data logged',
      consistencyStatus: json['consistency_status'] as String? ?? 'Consistent',
      aiRecommendation: json['ai_recommendation'] as String? ?? 'Keep staying active and track your nutrition.',
      date: DateTime.tryParse(json['date'] ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'workout_status': workoutStatus,
      'protein_status': proteinStatus,
      'calorie_status': calorieStatus,
      'consistency_status': consistencyStatus,
      'ai_recommendation': aiRecommendation,
      'date': date.toIso8601String(),
    };
  }
}

