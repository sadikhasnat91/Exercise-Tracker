import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/responsive.dart';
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
        title: const Text(
          'Gym Time Reminders',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, letterSpacing: 0.5),
        ),
        backgroundColor: AppColors.panel,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => Get.back(),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(color: AppColors.borderLight, height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: Responsive.horizontalPadding(context), vertical: 14),
        physics: const BouncingScrollPhysics(),
        child: ResponsiveCenter(
          maxWidth: 800,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Intro Info Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.cardSolidLight,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.amber.withValues(alpha: 0.5)),
                      ),
                      child: const Icon(Icons.notifications_active_rounded, color: AppColors.amber, size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Consistent Training Schedule',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Receive device notifications before your scheduled training sessions.',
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
              const SizedBox(height: 20),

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
      ),
    );
  }

  Widget _buildReminderCard(BuildContext context, GymReminder reminder) {
    final timeStr = reminder.reminderTime.format(context);
    final isSmall = Responsive.isSmallMobile(context);
    final daysMap = {
      1: 'M',
      2: 'T',
      3: 'W',
      4: 'Th',
      5: 'F',
      6: 'Sa',
      7: 'Su',
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                reminder.title,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
              ),
              Switch(
                value: reminder.isEnabled,
                activeThumbColor: AppColors.accent,
                activeTrackColor: AppColors.accent.withValues(alpha: 0.3),
                onChanged: (val) => controller.toggleReminder(reminder, val),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Time Selector Tile
          InkWell(
            borderRadius: BorderRadius.circular(10),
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
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.access_time_rounded, color: AppColors.accent, size: 18),
                      SizedBox(width: 10),
                      Text('Scheduled Time', style: TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w500)),
                    ],
                  ),
                  Text(
                    timeStr,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, fontFamily: 'monospace', color: AppColors.textPrimary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Day of week chips
          const Text('Active Days:', style: TextStyle(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [1, 2, 3, 4, 5, 6, 7].map((day) {
              final isSelected = reminder.daysOfWeek.contains(day);
              final circleSize = isSmall ? 32.0 : 38.0;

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
                  width: circleSize,
                  height: circleSize,
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.accent : AppColors.cardSolidLight,
                    shape: BoxShape.circle,
                    border: Border.all(color: isSelected ? AppColors.accent : AppColors.borderLight),
                  ),
                  child: Center(
                    child: Text(
                      daysMap[day] ?? '',
                      style: TextStyle(
                        fontSize: isSmall ? 10 : 12,
                        fontWeight: FontWeight.w800,
                        color: isSelected ? AppColors.bg : AppColors.textMuted,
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
