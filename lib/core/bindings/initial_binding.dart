import 'package:get/get.dart';
import '../controllers/unit_controller.dart';
import '../../modules/splash/controllers/splash_controller.dart';
import '../../modules/auth/controllers/auth_controller.dart';
import '../../modules/dashboard/controllers/dashboard_controller.dart';
import '../../modules/workout/controllers/workout_controller.dart';
import '../../modules/nutrition/controllers/nutrition_controller.dart';
import '../../modules/ai_assistant/controllers/ai_assistant_controller.dart';
import '../../modules/progress/controllers/progress_controller.dart';
import '../../modules/profile/controllers/profile_controller.dart';
import '../../modules/reminders/controllers/reminder_controller.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<UnitController>(UnitController(), permanent: true);
    Get.lazyPut<WorkoutController>(() => WorkoutController(), fenix: true);
    Get.lazyPut<DashboardController>(() => DashboardController(), fenix: true);
    Get.lazyPut<NutritionController>(() => NutritionController(), fenix: true);
    Get.lazyPut<AiAssistantController>(() => AiAssistantController(), fenix: true);
    Get.lazyPut<ProgressController>(() => ProgressController(), fenix: true);
    Get.lazyPut<ProfileController>(() => ProfileController(), fenix: true);
    Get.lazyPut<ReminderController>(() => ReminderController(), fenix: true);
    Get.lazyPut<AuthController>(() => AuthController(), fenix: true);
    Get.lazyPut<SplashController>(() => SplashController(), fenix: true);
  }
}

