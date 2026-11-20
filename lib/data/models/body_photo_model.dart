class BodyProgressPhoto {
  final String id;
  final String userId;
  final String photoUrl;
  final String poseType; // Front, Side, Back, Flexed, Relaxed
  final DateTime logDate;
  final String? notes;
  final String? aiAnalysis;
  final DateTime? createdAt;

  BodyProgressPhoto({
    required this.id,
    required this.userId,
    required this.photoUrl,
    this.poseType = 'Front',
    required this.logDate,
    this.notes,
    this.aiAnalysis,
    this.createdAt,
  });

  factory BodyProgressPhoto.fromJson(Map<String, dynamic> json) {
    return BodyProgressPhoto(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      photoUrl: json['photo_url'] as String,
      poseType: json['pose_type'] as String? ?? 'Front',
      logDate: DateTime.tryParse(json['log_date'] ?? '') ?? DateTime.now(),
      notes: json['notes'] as String?,
      aiAnalysis: json['ai_analysis'] as String?,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'photo_url': photoUrl,
      'pose_type': poseType,
      'log_date': logDate.toIso8601String().split('T').first,
      'notes': notes,
      'ai_analysis': aiAnalysis,
    };
  }

  BodyProgressPhoto copyWith({
    String? photoUrl,
    String? poseType,
    DateTime? logDate,
    String? notes,
    String? aiAnalysis,
  }) {
    return BodyProgressPhoto(
      id: id,
      userId: userId,
      photoUrl: photoUrl ?? this.photoUrl,
      poseType: poseType ?? this.poseType,
      logDate: logDate ?? this.logDate,
      notes: notes ?? this.notes,
      aiAnalysis: aiAnalysis ?? this.aiAnalysis,
      createdAt: createdAt,
    );
  }
}

