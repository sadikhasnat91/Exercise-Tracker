import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../data/models/reminder_model.dart';

class ReminderController extends GetxController {
  final SupabaseService _supabase = SupabaseService();
  final NotificationService _notifications = NotificationService();

  final reminders = <GymReminder>[].obs;
  final isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadReminders();
  }

  Future<void> loadReminders() async {
    try {
      isLoading.value = true;
      reminders.value = await _supabase.getReminders();
    } catch (e) {
      debugPrint('Error loading reminders: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> toggleReminder(GymReminder reminder, bool isEnabled) async {
    final updated = reminder.copyWith(isEnabled: isEnabled);
    await _supabase.saveReminder(updated);

    if (isEnabled) {
      final granted = await _notifications.requestPermissions();
      if (granted) {
        await _notifications.scheduleGymReminder(
          id: reminder.id.hashCode.abs() % 10000,
          title: updated.title,
          body: updated.message,
          time: updated.reminderTime,
          daysOfWeek: updated.daysOfWeek,
        );
      }
    } else {
      await _notifications.cancelReminder(
        reminder.id.hashCode.abs() % 10000,
        daysOfWeek: reminder.daysOfWeek,
      );
    }

    await loadReminders();
  }

  Future<void> updateReminderTime(GymReminder reminder, TimeOfDay time) async {
    final updated = reminder.copyWith(reminderTime: time);
    await _supabase.saveReminder(updated);

    if (updated.isEnabled) {
      await _notifications.scheduleGymReminder(
        id: reminder.id.hashCode.abs() % 10000,
        title: updated.title,
        body: updated.message,
        time: time,
        daysOfWeek: updated.daysOfWeek,
      );
    }

    await loadReminders();
  }

  Future<void> updateReminderDays(GymReminder reminder, List<int> days) async {
    final updated = reminder.copyWith(daysOfWeek: days);
    await _supabase.saveReminder(updated);

    if (updated.isEnabled) {
      await _notifications.cancelReminder(reminder.id.hashCode.abs() % 10000);
      await _notifications.scheduleGymReminder(
        id: reminder.id.hashCode.abs() % 10000,
        title: updated.title,
        body: updated.message,
        time: updated.reminderTime,
        daysOfWeek: days,
      );
    }

    await loadReminders();
  }

  Future<void> sendTestNotification() async {
    final granted = await _notifications.requestPermissions();
    if (!granted) {
      Get.snackbar(
        'Permission Required',
        'Please allow notifications in your device settings.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    await _notifications.showInstantTestNotification(
      title: 'Gym Time Reminder 🏋️',
      body: "It's your scheduled workout time! Pack your gym bag and stay consistent.",
    );

    Get.snackbar(
      'Notification Triggered 🔔',
      'Test notification delivered to system tray.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green.withValues(alpha: 0.85),
      colorText: Colors.white,
    );
  }
}
