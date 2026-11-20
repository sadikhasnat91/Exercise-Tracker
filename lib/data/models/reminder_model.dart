import 'package:flutter/material.dart';

class GymReminder {
  final String id;
  final String userId;
  final String title;
  final String message;
  final TimeOfDay reminderTime;
  final List<int> daysOfWeek; // 1=Mon ... 7=Sun
  final bool isEnabled;

  GymReminder({
    required this.id,
    required this.userId,
    this.title = 'Gym Time',
    this.message = 'Time for your workout session!',
    required this.reminderTime,
    this.daysOfWeek = const [1, 2, 3, 4, 5],
    this.isEnabled = true,
  });

  factory GymReminder.fromJson(Map<String, dynamic> json) {
    TimeOfDay tod = const TimeOfDay(hour: 18, minute: 0);
    if (json['reminder_time'] != null) {
      final parts = (json['reminder_time'] as String).split(':');
      if (parts.length >= 2) {
        tod = TimeOfDay(
          hour: int.tryParse(parts[0]) ?? 18,
          minute: int.tryParse(parts[1]) ?? 0,
        );
      }
    }

    final rawDays = json['days_of_week'] as List<dynamic>?;
    final List<int> days = rawDays != null
        ? rawDays.map((d) => (d as num).toInt()).toList()
        : [1, 2, 3, 4, 5];

    return GymReminder(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title'] as String? ?? 'Gym Time',
      message: json['message'] as String? ?? 'Time for your workout session!',
      reminderTime: tod,
      daysOfWeek: days,
      isEnabled: json['is_enabled'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    final hourStr = reminderTime.hour.toString().padLeft(2, '0');
    final minuteStr = reminderTime.minute.toString().padLeft(2, '0');
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'message': message,
      'reminder_time': '$hourStr:$minuteStr:00',
      'days_of_week': daysOfWeek,
      'is_enabled': isEnabled,
    };
  }

  GymReminder copyWith({
    String? title,
    String? message,
    TimeOfDay? reminderTime,
    List<int>? daysOfWeek,
    bool? isEnabled,
  }) {
    return GymReminder(
      id: id,
      userId: userId,
      title: title ?? this.title,
      message: message ?? this.message,
      reminderTime: reminderTime ?? this.reminderTime,
      daysOfWeek: daysOfWeek ?? this.daysOfWeek,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }
}

