import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/supabase_service.dart';
import '../../../data/models/user_profile_model.dart';
import '../../../routes/app_routes.dart';

class AuthController extends GetxController {
  final SupabaseService _supabase = SupabaseService();

  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final nameController = TextEditingController();

  final isPasswordVisible = false.obs;
  final isLoading = false.obs;
  final currentUser = Rxn<UserProfile>();

  @override
  void onInit() {
    super.onInit();
    checkExistingAuth();
  }

  Future<void> checkExistingAuth() async {
    final loggedIn = await _supabase.isLoggedIn();
    if (loggedIn) {
      final profile = await _supabase.getProfile();
      currentUser.value = profile;
    }
  }

  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
  }

  Future<void> login() async {
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      Get.snackbar(
        'Required Fields',
        'Please enter both email and password.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent.withValues(alpha: 0.8),
        colorText: Colors.white,
      );
      return;
    }

    if (!GetUtils.isEmail(email)) {
      Get.snackbar(
        'Invalid Email',
        'Please enter a valid email address.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent.withValues(alpha: 0.8),
        colorText: Colors.white,
      );
      return;
    }

    try {
      isLoading.value = true;
      final profile = await _supabase.signIn(email: email, password: password);
      currentUser.value = profile;
      Get.offAllNamed(AppRoutes.dashboard);
    } on EmailVerificationRequiredException catch (e) {
      Get.snackbar(
        'Verify Your Email ✉️',
        e.message,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.withValues(alpha: 0.9),
        colorText: Colors.white,
        duration: const Duration(seconds: 6),
      );
      Get.offAllNamed(AppRoutes.login);
    } catch (e) {
      Get.snackbar(
        'Login Failed',
        _formatAuthError(e),
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.redAccent.withValues(alpha: 0.9),
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> register() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      Get.snackbar(
        'Required Fields',
        'Please fill in all registration fields.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent.withValues(alpha: 0.8),
        colorText: Colors.white,
      );
      return;
    }

    if (!GetUtils.isEmail(email)) {
      Get.snackbar(
        'Invalid Email',
        'Please enter a valid email address.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent.withValues(alpha: 0.8),
        colorText: Colors.white,
      );
      return;
    }

    if (password.length < 6) {
      Get.snackbar(
        'Weak Password',
        'Password must be at least 6 characters.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent.withValues(alpha: 0.8),
        colorText: Colors.white,
      );
      return;
    }

    try {
      isLoading.value = true;
      final profile = await _supabase.signUp(
        email: email,
        password: password,
        fullName: name,
      );
      currentUser.value = profile;
      Get.offAllNamed(AppRoutes.dashboard);
    } on EmailVerificationRequiredException catch (e) {
      Get.snackbar(
        'Verify Your Email ✉️',
        e.message,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.withValues(alpha: 0.9),
        colorText: Colors.white,
        duration: const Duration(seconds: 6),
      );
      Get.offAllNamed(AppRoutes.login);
    } catch (e) {
      Get.snackbar(
        'Registration Failed',
        _formatAuthError(e),
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.redAccent.withValues(alpha: 0.9),
        colorText: Colors.white,
        duration: const Duration(seconds: 5),
      );
    } finally {
      isLoading.value = false;
    }
  }

  String _formatAuthError(Object e) {
    if (e is AuthException) {
      final msg = e.message;
      if (msg.contains('email_address_invalid') || msg.toLowerCase().contains('invalid') && msg.toLowerCase().contains('email')) {
        return 'Supabase rejected this email address. Please use a real reachable email (or disable "Confirm email" in Supabase Auth settings for test emails).';
      }
      if (msg.toLowerCase().contains('rate limit') || msg.toLowerCase().contains('over_email_send_rate_limit')) {
        return 'Supabase hourly email limit reached (free tier allows ~2-4 emails/hr). Disable "Confirm email" in Supabase Dashboard → Authentication → Providers → Email to register immediately without emails.';
      }
      if (msg.toLowerCase().contains('invalid login credentials')) {
        return 'Incorrect email or password. Please try again.';
      }
      if (msg.toLowerCase().contains('email not confirmed')) {
        return 'Please verify your email address from your inbox before signing in.';
      }
      if (msg.toLowerCase().contains('user already registered')) {
        return 'An account with this email already exists. Please Sign In instead.';
      }
      return msg;
    }
    return e.toString().replaceAll('Exception: ', '');
  }

  Future<bool> resetPassword(String email) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty || !GetUtils.isEmail(trimmed)) {
      Get.snackbar(
        'Invalid Email',
        'Please enter a valid registered email address.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent.withValues(alpha: 0.85),
        colorText: Colors.white,
      );
      return false;
    }
    try {
      await _supabase.resetPassword(trimmed);
      Get.snackbar(
        'Recovery Request Processed',
        'Password reset instructions dispatched to $trimmed.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.withValues(alpha: 0.85),
        colorText: Colors.white,
      );
      return true;
    } catch (e) {
      Get.snackbar(
        'Reset Failed',
        e.toString().replaceAll('Exception: ', ''),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent.withValues(alpha: 0.85),
        colorText: Colors.white,
      );
      return false;
    }
  }

  Future<void> logout() async {
    await _supabase.signOut();
    currentUser.value = null;
    Get.offAllNamed(AppRoutes.login);
  }

  @override
  void onClose() {
    // Do not dispose TextEditingControllers here because LoginView and RegisterView
    // share AuthController across animated route transitions.
    super.onClose();
  }
}

