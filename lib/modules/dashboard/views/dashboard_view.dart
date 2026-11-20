import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../controllers/dashboard_controller.dart';
import '../../workout/views/workout_routines_view.dart';
import '../../workout/views/plan_management_view.dart';
import '../../nutrition/views/nutrition_view.dart';
import '../../ai_assistant/views/ai_assistant_view.dart';
import '../../progress/views/progress_view.dart';
import '../../profile/views/profile_view.dart';

class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = const [
      WorkoutRoutinesView(),
      PlanManagementView(),
      NutritionView(),
      AiAssistantView(),
      ProgressView(),
      ProfileView(),
    ];

    final List<String> bgImages = [
      'assets/IM1.jpeg',
      'assets/IM2.jpeg',
      'assets/IM3.jpeg',
      'assets/IM4.jpeg',
      'assets/IM5.jpeg',
      'assets/IM1.jpeg',
    ];

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background Dynamic Image based on tab
          Obx(() {
            final idx = controller.currentIndex.value.clamp(0, bgImages.length - 1);
            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 600),
              child: Image.asset(
                bgImages[idx],
                key: ValueKey(bgImages[idx]),
                fit: BoxFit.cover,
                errorBuilder: (ctx, err, stack) => const ColoredBox(color: AppColors.bg),
              ),
            );
          }),

          // Background Dark Glass Gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.bg.withValues(alpha: 0.85),
                  AppColors.bg.withValues(alpha: 0.96),
                ],
              ),
            ),
          ),

          // Active Page
          Obx(() => IndexedStack(
                index: controller.currentIndex.value,
                children: pages,
              )),

          // Bottom Glass Navigation Bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.cardSolid.withValues(alpha: 0.88),
                    border: Border(
                      top: BorderSide(
                        color: AppColors.borderLight.withValues(alpha: 0.4),
                        width: 0.8,
                      ),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Obx(() {
                      final currentIdx = controller.currentIndex.value;
                      return NavigationBar(
                        selectedIndex: currentIdx,
                        onDestinationSelected: controller.changeTab,
                        backgroundColor: Colors.transparent,
                        indicatorColor: AppColors.accent.withValues(alpha: 0.25),
                        elevation: 0,
                        height: 64,
                        destinations: const [
                          NavigationDestination(
                            icon: Icon(Icons.fitness_center_outlined, color: AppColors.textMuted),
                            selectedIcon: Icon(Icons.fitness_center_rounded, color: AppColors.accentLight),
                            label: 'Workouts',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.assignment_outlined, color: AppColors.textMuted),
                            selectedIcon: Icon(Icons.assignment_rounded, color: AppColors.cyan),
                            label: 'Plan',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.restaurant_outlined, color: AppColors.textMuted),
                            selectedIcon: Icon(Icons.restaurant_rounded, color: AppColors.amber),
                            label: 'Nutrition',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.auto_awesome_outlined, color: AppColors.textMuted),
                            selectedIcon: Icon(Icons.auto_awesome_rounded, color: AppColors.cyan),
                            label: 'AI Coach',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.show_chart_rounded, color: AppColors.textMuted),
                            selectedIcon: Icon(Icons.show_chart_rounded, color: AppColors.green),
                            label: 'Progress',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.person_outline_rounded, color: AppColors.textMuted),
                            selectedIcon: Icon(Icons.person_rounded, color: AppColors.coral),
                            label: 'Profile',
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
