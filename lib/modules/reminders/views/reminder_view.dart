import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/custom_button.dart';
import '../controllers/reminder_controller.dart';
import '../../../data/models/reminder_model.dart';

class ReminderView extends GetView<ReminderController> {
  const ReminderView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Gym Time Reminders'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => Get.back(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Hero Intro Card
            GlassCard(
              padding: const EdgeInsets.all(18),
              borderColor: AppColors.orange.withValues(alpha: 0.4),
              glowColor: AppColors.orange,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.orange.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.notifications_active_rounded, color: AppColors.orange, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Consistent Training',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Real local notifications notify you before your scheduled gym session starts.',
                          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Reminders List
            Obx(() {
              if (controller.isLoading.value && controller.reminders.isEmpty) {
                return const Center(child: CircularProgressIndicator(color: AppColors.accent));
              }

              return Column(
                children: controller.reminders.map((reminder) => _buildReminderCard(context, reminder)).toList(),
              );
            }),
            const SizedBox(height: 24),

            // Instant Test Notification Trigger Button
            CustomButton(
              text: 'TRIGGER TEST NOTIFICATION NOW',
              icon: Icons.notifications_none_rounded,
              backgroundColor: AppColors.cardSolidLight,
              onPressed: controller.sendTestNotification,
              height: 48,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReminderCard(BuildContext context, GymReminder reminder) {
    final timeStr = reminder.reminderTime.format(context);
    final daysMap = {
      1: 'M',
      2: 'T',
      3: 'W',
      4: 'Th',
      5: 'F',
      6: 'Sa',
      7: 'Su',
    };

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      borderColor: AppColors.borderLight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                reminder.title,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              Switch(
                value: reminder.isEnabled,
                activeThumbColor: AppColors.orange,
                onChanged: (val) => controller.toggleReminder(reminder, val),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Time Selector Tile
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: reminder.reminderTime,
              );
              if (picked != null) {
                controller.updateReminderTime(reminder, picked);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.cardSolidLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.access_time_rounded, color: AppColors.orange, size: 20),
                      SizedBox(width: 10),
                      Text('Scheduled Time', style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                    ],
                  ),
                  Text(
                    timeStr,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Day of week chips
          const Text('Active Days:', style: TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [1, 2, 3, 4, 5, 6, 7].map((day) {
              final isSelected = reminder.daysOfWeek.contains(day);
              return GestureDetector(
                onTap: () {
                  final updated = List<int>.from(reminder.daysOfWeek);
                  if (isSelected) {
                    if (updated.length > 1) updated.remove(day);
                  } else {
                    updated.add(day);
                  }
                  controller.updateReminderDays(reminder, updated);
                },
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.orange : AppColors.cardSolidLight,
                    shape: BoxShape.circle,
                    border: Border.all(color: isSelected ? AppColors.orange : AppColors.borderLight),
                  ),
                  child: Center(
                    child: Text(
                      daysMap[day] ?? '',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? Colors.white : AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

