class UserProfile {
  final String id;
  final String? email;
  final String? fullName;
  final String? avatarUrl;
  final int? age;
  final double? height; // cm
  final double? currentWeight; // kg
  final double? targetWeight; // kg
  final String? gender;
  final String experienceLevel; // Beginner, Intermediate, Advanced
  final String weightUnit; // 'kg' or 'lb'
  final DateTime? createdAt;
  final DateTime? updatedAt;

  UserProfile({
    required this.id,
    this.email,
    this.fullName,
    this.avatarUrl,
    this.age,
    this.height,
    this.currentWeight,
    this.targetWeight,
    this.gender,
    this.experienceLevel = 'Intermediate',
    this.weightUnit = 'kg',
    this.createdAt,
    this.updatedAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      email: json['email'] as String?,
      fullName: json['full_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      age: json['age'] as int?,
      height: (json['height'] as num?)?.toDouble(),
      currentWeight: (json['current_weight'] as num?)?.toDouble(),
      targetWeight: (json['target_weight'] as num?)?.toDouble(),
      gender: json['gender'] as String?,
      experienceLevel: json['experience_level'] as String? ?? 'Intermediate',
      weightUnit: json['weight_unit'] as String? ?? 'kg',
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at']) : null,
      updatedAt: json['updated_at'] != null ? DateTime.tryParse(json['updated_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'full_name': fullName,
      'avatar_url': avatarUrl,
      'age': age,
      'height': height,
      'current_weight': currentWeight,
      'target_weight': targetWeight,
      'gender': gender,
      'experience_level': experienceLevel,
      'weight_unit': weightUnit,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  UserProfile copyWith({
    String? email,
    String? fullName,
    String? avatarUrl,
    int? age,
    double? height,
    double? currentWeight,
    double? targetWeight,
    String? gender,
    String? experienceLevel,
    String? weightUnit,
  }) {
    return UserProfile(
      id: id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      age: age ?? this.age,
      height: height ?? this.height,
      currentWeight: currentWeight ?? this.currentWeight,
      targetWeight: targetWeight ?? this.targetWeight,
      gender: gender ?? this.gender,
      experienceLevel: experienceLevel ?? this.experienceLevel,
      weightUnit: weightUnit ?? this.weightUnit,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}

