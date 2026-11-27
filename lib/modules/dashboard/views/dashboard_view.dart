import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/responsive.dart';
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

    final isWideScreen = Responsive.isWide(context);
    final isDesktop = Responsive.isDesktop(context);
    final isSmall = Responsive.isSmallMobile(context);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: isWideScreen
          ? SafeArea(
              child: Row(
                children: [
                  // Sleek Obsidian Athletic Sidebar
                  _buildSideNavigation(context, isDesktop),

                  // Precision Hairline Vertical Divider
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: AppColors.borderLight,
                  ),

                  // Main Viewport
                  Expanded(
                    child: Obx(
                      () => IndexedStack(
                        index: controller.currentIndex.value,
                        children: pages,
                      ),
                    ),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: Obx(
                    () => IndexedStack(
                      index: controller.currentIndex.value,
                      children: pages,
                    ),
                  ),
                ),
                _buildMobileBottomNav(context, isSmall),
              ],
            ),
    );
  }

  Widget _buildSideNavigation(BuildContext context, bool isDesktop) {
    return Container(
      width: isDesktop ? 220 : 80,
      color: AppColors.panel,
      child: Column(
        children: [
          const SizedBox(height: 20),
          // Brand Header
          Padding(
            padding: EdgeInsets.symmetric(horizontal: isDesktop ? 16 : 8),
            child: Row(
              mainAxisAlignment: isDesktop ? MainAxisAlignment.start : MainAxisAlignment.center,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.cardSolidLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.accent.withValues(alpha: 0.5)),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Image.asset(
                      'assets/logo.png',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(Icons.fitness_center_rounded, color: AppColors.accent, size: 20),
                      ),
                    ),
                  ),
                ),
                if (isDesktop) ...[
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'FIT LOG AI',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                            color: AppColors.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'ATHLETIC SYSTEM',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Divider(color: AppColors.borderLight, height: 1),
          const SizedBox(height: 12),

          // Destinations List
          Expanded(
            child: Obx(() {
              final currentIdx = controller.currentIndex.value;
              return ListView(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                children: [
                  _buildSideNavItem(
                    index: 0,
                    selectedIndex: currentIdx,
                    icon: Icons.fitness_center_outlined,
                    selectedIcon: Icons.fitness_center_rounded,
                    label: 'Training',
                    isExpanded: isDesktop,
                  ),
                  _buildSideNavItem(
                    index: 1,
                    selectedIndex: currentIdx,
                    icon: Icons.assignment_outlined,
                    selectedIcon: Icons.assignment_rounded,
                    label: 'Plans',
                    isExpanded: isDesktop,
                  ),
                  _buildSideNavItem(
                    index: 2,
                    selectedIndex: currentIdx,
                    icon: Icons.restaurant_outlined,
                    selectedIcon: Icons.restaurant_rounded,
                    label: 'Nutrition',
                    isExpanded: isDesktop,
                  ),
                  _buildSideNavItem(
                    index: 3,
                    selectedIndex: currentIdx,
                    icon: Icons.auto_awesome_outlined,
                    selectedIcon: Icons.auto_awesome_rounded,
                    label: 'AI Coach',
                    isExpanded: isDesktop,
                  ),
                  _buildSideNavItem(
                    index: 4,
                    selectedIndex: currentIdx,
                    icon: Icons.query_stats_rounded,
                    selectedIcon: Icons.query_stats_rounded,
                    label: 'Analytics',
                    isExpanded: isDesktop,
                  ),
                  _buildSideNavItem(
                    index: 5,
                    selectedIndex: currentIdx,
                    icon: Icons.person_outline_rounded,
                    selectedIcon: Icons.person_rounded,
                    label: 'Profile',
                    isExpanded: isDesktop,
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildSideNavItem({
    required int index,
    required int selectedIndex,
    required IconData icon,
    required IconData selectedIcon,
    required String label,
    required bool isExpanded,
  }) {
    final isSelected = selectedIndex == index;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => controller.changeTab(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.symmetric(
              horizontal: isExpanded ? 14 : 0,
              vertical: 11,
            ),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.accent.withValues(alpha: 0.12) : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: isSelected
                  ? Border.all(color: AppColors.accent.withValues(alpha: 0.3), width: 1.0)
                  : null,
            ),
            child: Row(
              mainAxisAlignment: isExpanded ? MainAxisAlignment.start : MainAxisAlignment.center,
              children: [
                Icon(
                  isSelected ? selectedIcon : icon,
                  color: isSelected ? AppColors.accent : AppColors.textSecondary,
                  size: 20,
                ),
                if (isExpanded) ...[
                  const SizedBox(width: 12),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileBottomNav(BuildContext context, bool isSmall) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFA11131C),
        border: const Border(
          top: BorderSide(
            color: Color(0xFF222638),
            width: 1.0,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.6),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Obx(() {
          final currentIdx = controller.currentIndex.value;
          return Container(
            height: isSmall ? 64 : 70,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMobileNavItem(0, currentIdx, Icons.fitness_center_outlined, Icons.fitness_center_rounded, 'TRAIN', isSmall),
                _buildMobileNavItem(1, currentIdx, Icons.view_agenda_outlined, Icons.view_agenda_rounded, 'PLANS', isSmall),
                _buildMobileNavItem(2, currentIdx, Icons.restaurant_outlined, Icons.restaurant_rounded, 'DIET', isSmall),
                _buildMobileNavItem(3, currentIdx, Icons.auto_awesome_outlined, Icons.auto_awesome_rounded, 'COACH', isSmall),
                _buildMobileNavItem(4, currentIdx, Icons.insights_outlined, Icons.insights_rounded, 'STATS', isSmall),
                _buildMobileNavItem(5, currentIdx, Icons.person_outline_rounded, Icons.person_rounded, 'PROFILE', isSmall),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildMobileNavItem(
    int index,
    int selectedIndex,
    IconData icon,
    IconData selectedIcon,
    String label,
    bool isSmall,
  ) {
    final isSelected = selectedIndex == index;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          splashColor: AppColors.accent.withValues(alpha: 0.15),
          highlightColor: Colors.transparent,
          onTap: () {
            controller.changeTab(index);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.symmetric(vertical: isSmall ? 4 : 6, horizontal: 4),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.accent.withValues(alpha: 0.12) : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              border: isSelected
                  ? Border.all(color: AppColors.accent.withValues(alpha: 0.35), width: 1.0)
                  : null,
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: AppColors.accent.withValues(alpha: 0.15),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedScale(
                  scale: isSelected ? 1.12 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutBack,
                  child: Icon(
                    isSelected ? selectedIcon : icon,
                    color: isSelected ? AppColors.accent : const Color(0xFF71788E),
                    size: isSmall ? 20 : 22,
                  ),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: isSmall ? 9.5 : 10.5,
                      fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                      color: isSelected ? AppColors.accent : const Color(0xFF71788E),
                      letterSpacing: 0.6,
                    ),
                    maxLines: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
