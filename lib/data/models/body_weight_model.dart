class BodyWeightLog {
  final String id;
  final String userId;
  final double weight;
  final DateTime logDate;
  final String? notes;
  final DateTime? createdAt;

  BodyWeightLog({
    required this.id,
    required this.userId,
    required this.weight,
    required this.logDate,
    this.notes,
    this.createdAt,
  });

  factory BodyWeightLog.fromJson(Map<String, dynamic> json) {
    return BodyWeightLog(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      weight: (json['weight'] as num).toDouble(),
      logDate: DateTime.tryParse(json['log_date'] ?? '') ?? DateTime.now(),
      notes: json['notes'] as String?,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'weight': weight,
      'log_date': logDate.toIso8601String().split('T').first,
      'notes': notes,
    };
  }
}

