import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/services/supabase_service.dart';
import 'app_routes.dart';

// Splash
import '../modules/splash/controllers/splash_controller.dart';
import '../modules/splash/views/splash_view.dart';

// Auth
import '../modules/auth/controllers/auth_controller.dart';
import '../modules/auth/views/login_view.dart';
import '../modules/auth/views/register_view.dart';

// Dashboard
import '../modules/dashboard/controllers/dashboard_controller.dart';
import '../modules/dashboard/views/dashboard_view.dart';

// Workouts
import '../modules/workout/controllers/workout_controller.dart';
import '../modules/workout/views/active_workout_view.dart';
import '../modules/workout/views/workout_history_view.dart';
import '../modules/workout/views/plan_management_view.dart';
import '../modules/workout/views/plan_builder_view.dart';
import '../modules/workout/views/plan_detail_view.dart';
import '../modules/workout/views/workout_summary_view.dart';
import '../data/models/workout_routine_model.dart';

// Nutrition
import '../modules/nutrition/controllers/nutrition_controller.dart';

// AI Assistant
import '../modules/ai_assistant/controllers/ai_assistant_controller.dart';
import '../modules/ai_assistant/views/ai_food_analysis_view.dart';
import '../modules/ai_assistant/views/ai_photo_analysis_view.dart';

// Progress
import '../modules/progress/controllers/progress_controller.dart';

// Profile
import '../modules/profile/controllers/profile_controller.dart';

// Reminders
import '../modules/reminders/controllers/reminder_controller.dart';
import '../modules/reminders/views/reminder_view.dart';

class AuthMiddleware extends GetMiddleware {
  @override
  int? get priority => 1;

  @override
  RouteSettings? redirect(String? route) {
    if (!SupabaseService().isLoggedInSync) {
      return const RouteSettings(name: AppRoutes.login);
    }
    return null;
  }
}

class AppPages {
  static const initial = AppRoutes.splash;

  static final routes = [
    GetPage(
      name: AppRoutes.splash,
      page: () => const SplashView(),
      binding: BindingsBuilder(() {
        Get.put<SplashController>(SplashController());
      }),
    ),
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<AuthController>(() => AuthController(), fenix: true);
      }),
    ),
    GetPage(
      name: AppRoutes.register,
      page: () => const RegisterView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<AuthController>(() => AuthController(), fenix: true);
      }),
    ),
    GetPage(
      name: AppRoutes.dashboard,
      page: () => const DashboardView(),
      middlewares: [AuthMiddleware()],
      binding: BindingsBuilder(() {
        Get.put<DashboardController>(DashboardController());
        Get.put<WorkoutController>(WorkoutController());
        Get.put<NutritionController>(NutritionController());
        Get.put<AiAssistantController>(AiAssistantController());
        Get.put<ProgressController>(ProgressController());
        Get.put<ProfileController>(ProfileController());
      }),
    ),
    GetPage(
      name: AppRoutes.planManagement,
      page: () => const PlanManagementView(),
      middlewares: [AuthMiddleware()],
      binding: BindingsBuilder(() {
        Get.lazyPut<WorkoutController>(() => WorkoutController(), fenix: true);
      }),
    ),
    GetPage(
      name: AppRoutes.planDetail,
      page: () => PlanDetailView(initialRoutine: Get.arguments is WorkoutRoutine ? Get.arguments as WorkoutRoutine : null),
      middlewares: [AuthMiddleware()],
      binding: BindingsBuilder(() {
        Get.lazyPut<WorkoutController>(() => WorkoutController(), fenix: true);
      }),
    ),
    GetPage(
      name: '/PlanDetailView',
      page: () => PlanDetailView(initialRoutine: Get.arguments is WorkoutRoutine ? Get.arguments as WorkoutRoutine : null),
      middlewares: [AuthMiddleware()],
      binding: BindingsBuilder(() {
        Get.lazyPut<WorkoutController>(() => WorkoutController(), fenix: true);
      }),
    ),
    GetPage(
      name: AppRoutes.routineDetail,
      page: () => PlanBuilderView(initialRoutine: Get.arguments is WorkoutRoutine ? Get.arguments as WorkoutRoutine : null),
      middlewares: [AuthMiddleware()],
      binding: BindingsBuilder(() {
        Get.lazyPut<WorkoutController>(() => WorkoutController(), fenix: true);
      }),
    ),
    GetPage(
      name: '/PlanBuilderView',
      page: () => PlanBuilderView(initialRoutine: Get.arguments is WorkoutRoutine ? Get.arguments as WorkoutRoutine : null),
      middlewares: [AuthMiddleware()],
      binding: BindingsBuilder(() {
        Get.lazyPut<WorkoutController>(() => WorkoutController(), fenix: true);
      }),
    ),
    GetPage(
      name: AppRoutes.activeWorkout,
      page: () => const ActiveWorkoutView(),
      middlewares: [AuthMiddleware()],
      binding: BindingsBuilder(() {
        Get.lazyPut<WorkoutController>(() => WorkoutController(), fenix: true);
      }),
    ),
    GetPage(
      name: AppRoutes.workoutSummary,
      page: () => const WorkoutSummaryView(),
      middlewares: [AuthMiddleware()],
      binding: BindingsBuilder(() {
        Get.lazyPut<WorkoutController>(() => WorkoutController(), fenix: true);
      }),
    ),
    GetPage(
      name: AppRoutes.workoutHistory,
      page: () => const WorkoutHistoryView(),
      middlewares: [AuthMiddleware()],
      binding: BindingsBuilder(() {
        Get.lazyPut<WorkoutController>(() => WorkoutController(), fenix: true);
      }),
    ),
    GetPage(
      name: AppRoutes.aiFoodAnalysis,
      page: () => const AiFoodAnalysisView(),
      middlewares: [AuthMiddleware()],
      binding: BindingsBuilder(() {
        Get.lazyPut<AiAssistantController>(() => AiAssistantController(), fenix: true);
      }),
    ),
    GetPage(
      name: AppRoutes.aiPhotoAnalysis,
      page: () => const AiPhotoAnalysisView(),
      middlewares: [AuthMiddleware()],
      binding: BindingsBuilder(() {
        Get.lazyPut<AiAssistantController>(() => AiAssistantController(), fenix: true);
      }),
    ),
    GetPage(
      name: AppRoutes.reminders,
      page: () => const ReminderView(),
      middlewares: [AuthMiddleware()],
      binding: BindingsBuilder(() {
        Get.lazyPut<ReminderController>(() => ReminderController(), fenix: true);
      }),
    ),
  ];
}

