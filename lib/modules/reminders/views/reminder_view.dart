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
        actions: [
          IconButton(
            tooltip: 'Add Reminder',
            icon: const Icon(Icons.add_alarm_rounded, color: AppColors.accent),
            onPressed: () => _showAddReminderDialog(context),
          ),
        ],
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
              Expanded(
                child: Text(
                  reminder.title,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(
                    value: reminder.isEnabled,
                    activeThumbColor: AppColors.accent,
                    activeTrackColor: AppColors.accent.withValues(alpha: 0.3),
                    onChanged: (val) => controller.toggleReminder(reminder, val),
                  ),
                  if (controller.reminders.length > 1)
                    IconButton(
                      tooltip: 'Delete Reminder',
                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.coral, size: 20),
                      onPressed: () => controller.deleteReminder(reminder),
                    ),
                ],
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

  void _showAddReminderDialog(BuildContext context) {
    final titleCtrl = TextEditingController();
    final msgCtrl = TextEditingController(text: 'Time to hit the gym and stay consistent!');
    TimeOfDay selectedTime = const TimeOfDay(hour: 18, minute: 0);
    final selectedDays = <int>{1, 2, 3, 4, 5};
    final daysMap = {1: 'M', 2: 'T', 3: 'W', 4: 'Th', 5: 'F', 6: 'Sa', 7: 'Su'};

    Get.dialog(
      StatefulBuilder(
        builder: (context, setDlgState) {
          return Dialog(
            backgroundColor: AppColors.panel,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.borderLight),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('New Gym Reminder', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                      const SizedBox(height: 14),
                      TextField(
                        controller: titleCtrl,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: InputDecoration(
                          labelText: 'Reminder Title',
                          hintText: 'e.g. Evening Push Session',
                          filled: true,
                          fillColor: AppColors.cardSolidLight,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: msgCtrl,
                        style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'Notification Message',
                          filled: true,
                          fillColor: AppColors.cardSolidLight,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.borderLight)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () async {
                          final picked = await showTimePicker(context: context, initialTime: selectedTime);
                          if (picked != null) {
                            setDlgState(() => selectedTime = picked);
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
                              const Text('Reminder Time', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                              Text(selectedTime.format(context), style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold, fontSize: 15)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [1, 2, 3, 4, 5, 6, 7].map((d) {
                          final isSel = selectedDays.contains(d);
                          return GestureDetector(
                            onTap: () {
                              setDlgState(() {
                                if (isSel && selectedDays.length > 1) {
                                  selectedDays.remove(d);
                                } else {
                                  selectedDays.add(d);
                                }
                              });
                            },
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: isSel ? AppColors.accent : AppColors.cardSolidLight,
                                shape: BoxShape.circle,
                                border: Border.all(color: isSel ? AppColors.accent : AppColors.borderLight),
                              ),
                              child: Center(
                                child: Text(daysMap[d]!, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isSel ? AppColors.bg : AppColors.textMuted)),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),
                      CustomButton(
                        text: 'SAVE REMINDER',
                        onPressed: () {
                          final title = titleCtrl.text.trim();
                          if (title.isEmpty) {
                            Get.snackbar('Required', 'Please enter a reminder title.', snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.redAccent.withValues(alpha: 0.85), colorText: Colors.white);
                            return;
                          }
                          controller.addReminder(
                            title: title,
                            message: msgCtrl.text.trim().isEmpty ? 'Time to train!' : msgCtrl.text.trim(),
                            time: selectedTime,
                            daysOfWeek: selectedDays.toList()..sort(),
                          );
                          Get.back();
                        },
                        height: 46,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
