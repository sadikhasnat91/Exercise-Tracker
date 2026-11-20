import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../routes/app_routes.dart';
import '../controllers/ai_assistant_controller.dart';
import '../../../data/models/ai_chat_model.dart';

class AiAssistantView extends GetView<AiAssistantController> {
  const AiAssistantView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'AI FITNESS COACH',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Personalized training & nutrition consultation',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Food & Diet AI',
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.cardSolidLight,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.amber.withValues(alpha: 0.4)),
                          ),
                          child: const Icon(Icons.restaurant_rounded, color: AppColors.amber, size: 20),
                        ),
                        onPressed: () => Get.toNamed(AppRoutes.aiFoodAnalysis),
                      ),
                      IconButton(
                        tooltip: 'Physique Photo AI',
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.cardSolidLight,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.cyan.withValues(alpha: 0.4)),
                          ),
                          child: const Icon(Icons.camera_alt_rounded, color: AppColors.cyan, size: 20),
                        ),
                        onPressed: () => Get.toNamed(AppRoutes.aiPhotoAnalysis),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Quick Topic Suggestion Chips
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _buildQuickChip('What workout should I do today?'),
                  _buildQuickChip('Why is my weight not changing?'),
                  _buildQuickChip('Am I training too much?'),
                  _buildQuickChip('What should I eat after my workout?'),
                  _buildQuickChip('Is my current diet suitable for my goal?'),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Chat Messages List
            Expanded(
              child: Obx(() {
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: controller.chatMessages.length,
                  itemBuilder: (context, index) {
                    final msg = controller.chatMessages[index];
                    return _buildMessageBubble(msg);
                  },
                );
              }),
            ),

            // Loading indicator
            Obx(() {
              if (!controller.isChatLoading.value) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: Row(
                  children: const [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accentLight),
                    ),
                    SizedBox(width: 10),
                    Text('Coach is thinking...', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  ],
                ),
              );
            }),

            // Chat Input Bar
            Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              decoration: BoxDecoration(
                color: AppColors.cardSolid,
                border: Border(top: BorderSide(color: AppColors.borderLight.withValues(alpha: 0.4))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller.chatInputController,
                      style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Ask about routines, diet, recovery, or progress...',
                        hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                        filled: true,
                        fillColor: AppColors.cardSolidLight,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                      ),
                      onSubmitted: (_) => controller.sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: const BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                      onPressed: () => controller.sendMessage(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickChip(String prompt) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        backgroundColor: AppColors.cardSolidLight,
        side: const BorderSide(color: AppColors.borderLight),
        label: Text(
          prompt,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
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
        constraints: BoxConstraints(maxWidth: Get.width * 0.82),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isUser ? AppColors.accent : AppColors.cardSolidLight,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
          border: Border.all(
            color: isUser ? AppColors.accentLight.withValues(alpha: 0.3) : AppColors.borderLight,
            width: 0.8,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isUser)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.fitness_center_rounded, size: 14, color: AppColors.accentLight),
                  SizedBox(width: 6),
                  Text(
                    'FITNESS COACH',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.accentLight, letterSpacing: 0.8),
                  ),
                ],
              ),
            if (!isUser) const SizedBox(height: 6),
            Text(
              msg.message,
              style: TextStyle(
                fontSize: 14,
                color: isUser ? Colors.white : AppColors.textPrimary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
