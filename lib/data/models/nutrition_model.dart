class NutritionLog {
  final String id;
  final String userId;
  final DateTime logDate;
  final double totalCalories;
  final double totalProtein;
  final double totalCarbs;
  final double totalFat;
  final double targetCalories;
  final double targetProtein;
  final List<FoodEntry> entries;

  NutritionLog({
    required this.id,
    required this.userId,
    required this.logDate,
    this.totalCalories = 0,
    this.totalProtein = 0,
    this.totalCarbs = 0,
    this.totalFat = 0,
    this.targetCalories = 2200,
    this.targetProtein = 140,
    this.entries = const [],
  });

  factory NutritionLog.fromJson(Map<String, dynamic> json) {
    return NutritionLog(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      logDate: DateTime.tryParse(json['log_date'] ?? '') ?? DateTime.now(),
      totalCalories: (json['total_calories'] as num?)?.toDouble() ?? 0.0,
      totalProtein: (json['total_protein'] as num?)?.toDouble() ?? 0.0,
      totalCarbs: (json['total_carbs'] as num?)?.toDouble() ?? 0.0,
      totalFat: (json['total_fat'] as num?)?.toDouble() ?? 0.0,
      targetCalories: (json['target_calories'] as num?)?.toDouble() ?? 2200.0,
      targetProtein: (json['target_protein'] as num?)?.toDouble() ?? 140.0,
      entries: (json['food_entries'] as List<dynamic>?)
              ?.map((e) => FoodEntry.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'log_date': logDate.toIso8601String().split('T').first,
      'total_calories': totalCalories,
      'total_protein': totalProtein,
      'total_carbs': totalCarbs,
      'total_fat': totalFat,
      'target_calories': targetCalories,
      'target_protein': targetProtein,
    };
  }

  double get remainingCalories => (targetCalories - totalCalories).clamp(0, 99999);
  double get proteinProgress => targetProtein > 0 ? (totalProtein / targetProtein).clamp(0.0, 1.0) : 0.0;
  double get caloriesProgress => targetCalories > 0 ? (totalCalories / targetCalories).clamp(0.0, 1.0) : 0.0;
}

class FoodEntry {
  final String id;
  final String nutritionLogId;
  final String userId;
  final String foodName;
  final String mealType; // Breakfast, Lunch, Dinner, Snack, Pre-Workout, Post-Workout
  final String servingSize;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final DateTime loggedAt;

  FoodEntry({
    required this.id,
    required this.nutritionLogId,
    required this.userId,
    required this.foodName,
    required this.mealType,
    this.servingSize = '1 serving',
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.loggedAt,
  });

  factory FoodEntry.fromJson(Map<String, dynamic> json) {
    return FoodEntry(
      id: json['id'] as String,
      nutritionLogId: json['nutrition_log_id'] as String,
      userId: json['user_id'] as String,
      foodName: json['food_name'] as String,
      mealType: json['meal_type'] as String? ?? 'Snack',
      servingSize: json['serving_size'] as String? ?? '1 serving',
      calories: (json['calories'] as num?)?.toDouble() ?? 0.0,
      protein: (json['protein'] as num?)?.toDouble() ?? 0.0,
      carbs: (json['carbs'] as num?)?.toDouble() ?? 0.0,
      fat: (json['fat'] as num?)?.toDouble() ?? 0.0,
      loggedAt: DateTime.tryParse(json['logged_at'] ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nutrition_log_id': nutritionLogId,
      'user_id': userId,
      'food_name': foodName,
      'meal_type': mealType,
      'serving_size': servingSize,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'logged_at': loggedAt.toIso8601String(),
    };
  }
}

