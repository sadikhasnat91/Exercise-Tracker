import 'package:get/get.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../routes/app_routes.dart';

class SplashController extends GetxController {
  final SupabaseService _supabase = SupabaseService();
  final NotificationService _notifications = NotificationService();

  @override
  void onInit() {
    super.onInit();
    bootstrapApp();
  }

  Future<void> bootstrapApp() async {
    // 1. Initialize services
    await _notifications.init();
    await _supabase.init();

    // 2. Allow splash animation to play smoothly
    await Future.delayed(const Duration(milliseconds: 1600));

    // 3. Check login status
    final loggedIn = await _supabase.isLoggedIn();
    if (loggedIn) {
      Get.offAllNamed(AppRoutes.dashboard);
    } else {
      Get.offAllNamed(AppRoutes.login);
    }
  }
}

