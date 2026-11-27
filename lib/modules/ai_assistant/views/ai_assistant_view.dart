import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/controllers/unit_controller.dart';
import '../../../core/utils/responsive.dart';
import '../../../routes/app_routes.dart';
import '../controllers/ai_assistant_controller.dart';
import '../../workout/controllers/workout_controller.dart';
import '../../dashboard/controllers/dashboard_controller.dart';
import '../../../data/models/ai_chat_model.dart';

class AiAssistantView extends GetView<AiAssistantController> {
  const AiAssistantView({super.key});

  @override
  Widget build(BuildContext context) {
    final workoutCtrl = Get.isRegistered<WorkoutController>() ? Get.find<WorkoutController>() : null;
    final dashboardCtrl = Get.isRegistered<DashboardController>() ? Get.find<DashboardController>() : null;
    final unitCtrl = Get.isRegistered<UnitController>() ? UnitController.to : null;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 900,
          child: Column(
            children: [
              // 1. Top Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: const BoxDecoration(
                  color: AppColors.panel,
                  border: Border(bottom: BorderSide(color: AppColors.borderLight)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'AI COACH',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2.0,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Athletic training, biomechanics & nutrition intelligence',
                            style: TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Center(child: UnitSelectorPill()),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: 'Food AI Analysis',
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          icon: Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: AppColors.cardSolidLight,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.amber.withValues(alpha: 0.5)),
                            ),
                            child: const Icon(Icons.restaurant_rounded, color: AppColors.amber, size: 17),
                          ),
                          onPressed: () => Get.toNamed(AppRoutes.aiFoodAnalysis),
                        ),
                        IconButton(
                          tooltip: 'Clear Chat History',
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          icon: Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: AppColors.cardSolidLight,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.borderLight),
                            ),
                            child: const Icon(Icons.delete_sweep_outlined, color: AppColors.textSecondary, size: 17),
                          ),
                          onPressed: () => controller.clearChat(),
                        ),
                        IconButton(
                          tooltip: 'Physique Photo AI',
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          icon: Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: AppColors.cardSolidLight,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.cyan.withValues(alpha: 0.5)),
                            ),
                            child: const Icon(Icons.camera_alt_rounded, color: AppColors.cyan, size: 17),
                          ),
                          onPressed: () => Get.toNamed(AppRoutes.aiPhotoAnalysis),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // 2. Tactical Fitness Telemetry HUD
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: const BoxDecoration(
                  color: Color(0xFF10121A),
                  border: Border(bottom: BorderSide(color: AppColors.borderLight)),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      // Active Training Split
                      _buildTelemetryBadge(
                        Icons.fitness_center_rounded,
                        'SPLIT',
                        workoutCtrl?.activeRoutine?.name ?? 'PPL Split',
                        AppColors.accent,
                      ),
                      const SizedBox(width: 8),
                      // Current Goal
                      _buildTelemetryBadge(
                        Icons.track_changes_rounded,
                        'GOAL',
                        dashboardCtrl?.goal.value?.goalType ?? 'Hypertrophy',
                        AppColors.cyan,
                      ),
                      const SizedBox(width: 8),
                      // Current Weight in active unit
                      if (dashboardCtrl?.profile.value != null && unitCtrl != null) ...[
                        Obx(() {
                          final w = dashboardCtrl?.profile.value?.currentWeight ?? 75.0;
                          final formatted = unitCtrl.formatWeight(w);
                          return _buildTelemetryBadge(
                            Icons.monitor_weight_outlined,
                            'WEIGHT',
                            formatted,
                            AppColors.emerald,
                          );
                        }),
                        const SizedBox(width: 8),
                      ],
                      // Model Engine
                      _buildTelemetryBadge(
                        Icons.memory_rounded,
                        'ENGINE',
                        'Neural Gym v2.5',
                        AppColors.amber,
                      ),
                    ],
                  ),
                ),
              ),

              // 3. Quick Topic Suggestion Chips
              Container(
                height: 46,
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _buildQuickChip('What workout should I do today?'),
                    _buildQuickChip('Why is my bench press stalled?'),
                    _buildQuickChip('Am I training with enough volume?'),
                    _buildQuickChip('Post-workout protein recommendations?'),
                    _buildQuickChip('How to program progressive overload?'),
                    _buildQuickChip('Calculate my target cutting calories'),
                  ],
                ),
              ),

              // 4. Chat Messages List
              Expanded(
                child: Obx(() {
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    physics: const BouncingScrollPhysics(),
                    itemCount: controller.chatMessages.length,
                    itemBuilder: (context, index) {
                      final msg = controller.chatMessages[index];
                      return _buildMessageBubble(msg);
                    },
                  );
                }),
              ),

              // 5. Loading indicator
              Obx(() {
                if (!controller.isChatLoading.value) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.accent, width: 2),
                        ),
                        child: const CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Coach is analyzing athletic biomechanics...',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 12, fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                );
              }),

              // 6. Chat Input Bar
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                decoration: const BoxDecoration(
                  color: AppColors.panel,
                  border: Border(top: BorderSide(color: AppColors.borderLight)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controller.chatInputController,
                        style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
                        decoration: InputDecoration(
                          hintText: 'Ask about routines, technique, nutrition, or PRs...',
                          hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                          filled: true,
                          fillColor: AppColors.cardSolidLight,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: const BorderSide(color: AppColors.borderLight),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: const BorderSide(color: AppColors.borderLight),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
                          ),
                        ),
                        onSubmitted: (_) => controller.sendMessage(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accent.withValues(alpha: 0.4),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.arrow_upward_rounded, color: Color(0xFF0C0D12), size: 22),
                        onPressed: () => controller.sendMessage(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTelemetryBadge(IconData icon, String title, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.cardSolidLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 5),
          Text(
            '$title: ',
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textMuted),
          ),
          Text(
            value,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickChip(String prompt) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        backgroundColor: AppColors.cardSolidLight,
        side: const BorderSide(color: AppColors.borderLight),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
        label: Text(
          prompt,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
        ),
        onPressed: () => controller.sendMessage(prompt),
      ),
    );
  }

  Widget _buildMessageBubble(AiChatMessage msg) {
    final isUser = msg.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: const BoxConstraints(maxWidth: 580),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isUser ? const Color(0xFF191D2A) : AppColors.cardSolid,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(isUser ? 14 : 4),
            topRight: const Radius.circular(14),
            bottomLeft: const Radius.circular(14),
            bottomRight: Radius.circular(isUser ? 4 : 14),
          ),
          border: Border.all(
            color: isUser ? AppColors.accent.withValues(alpha: 0.5) : AppColors.borderLight,
            width: 1,
          ),
          boxShadow: isUser
              ? [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isUser)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.bolt_rounded, size: 12, color: AppColors.accent),
                        SizedBox(width: 3),
                        Text(
                          'ATHLETIC AI COACH',
                          style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: AppColors.accent, letterSpacing: 0.8),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            if (!isUser) const SizedBox(height: 8),
            Text(
              msg.message,
              style: TextStyle(
                fontSize: 14,
                color: isUser ? AppColors.textPrimary : const Color(0xFFE2E8F0),
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
