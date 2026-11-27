import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../routes/app_routes.dart';
import '../controllers/auth_controller.dart';

class RegisterView extends GetView<AuthController> {
  const RegisterView({super.key});

  @override
  Widget build(BuildContext context) {
    final hPadding = Responsive.horizontalPadding(context);

    return Scaffold(
      backgroundColor: const Color(0xFF08090C),
      body: Stack(
        children: [
          // 1. Gym Photography Backdrop
          Positioned.fill(
            child: Image.asset(
              'assets/athlete_onboarding.png',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),

          // 2. Obsidian Atmospheric Fade
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.25, 0.65, 1.0],
                  colors: [
                    const Color(0xFF07080B).withValues(alpha: 0.85),
                    const Color(0xFF0B0D14).withValues(alpha: 0.92),
                    const Color(0xFF0A0C13).withValues(alpha: 0.98),
                    const Color(0xFF07080C),
                  ],
                ),
              ),
            ),
          ),

          // 3. Scrollable Form Content
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 20),
                physics: const BouncingScrollPhysics(),
                child: ResponsiveCenter(
                  maxWidth: 440,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Back to Login Button
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          icon: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF131622),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFF252A3C)),
                            ),
                            child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 18),
                          ),
                          onPressed: () {
                            if (Navigator.of(context).canPop()) {
                              Get.back();
                            } else {
                              Get.offAllNamed(AppRoutes.login);
                            }
                          },
                        ),
                      ),

                      // Athletic Brand Logo Emblem
                      Center(
                        child: Container(
                          width: 68,
                          height: 68,
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10131E),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: AppColors.cyan.withValues(alpha: 0.65),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.cyan.withValues(alpha: 0.25),
                                blurRadius: 18,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: Image.asset(
                              'assets/logo.png',
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Center(
                                child: Icon(Icons.fitness_center_rounded, color: AppColors.cyan, size: 28),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Top Athlete Badge
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.cyan.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.cyan.withValues(alpha: 0.4)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(Icons.person_add_alt_1_rounded, size: 14, color: AppColors.cyan),
                              SizedBox(width: 6),
                              Text(
                                'NEW ATHLETE REGISTRATION',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.2,
                                  color: AppColors.cyan,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Editorial Title
                      const Text(
                        'FORGE YOUR\nPHYSIQUE.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                          height: 1.05,
                          color: Colors.white,
                          fontFamily: 'sans-serif',
                          shadows: [
                            Shadow(color: Colors.black87, blurRadius: 16, offset: Offset(0, 4)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Create your athletic profile to unlock automated progressive overload & 3D biomechanics.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF9CA3AF),
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                        ),
                      ),

                      const SizedBox(height: 28),

                      // Registration Form Surface
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: const Color(0xFF131622),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF252A3C), width: 1.2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.5),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Full Name Input
                            _buildInputLabel('FULL NAME / ATHLETE ALIAS'),
                            const SizedBox(height: 6),
                            TextField(
                              controller: controller.nameController,
                              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                              decoration: _buildInputDecoration(
                                hint: 'Enter your full name',
                                icon: Icons.badge_outlined,
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Email Input
                            _buildInputLabel('ATHLETE EMAIL'),
                            const SizedBox(height: 6),
                            TextField(
                              controller: controller.emailController,
                              keyboardType: TextInputType.emailAddress,
                              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                              decoration: _buildInputDecoration(
                                hint: 'Enter your email',
                                icon: Icons.alternate_email_rounded,
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Password Input
                            _buildInputLabel('PASSWORD (MIN. 6 CHARACTERS)'),
                            const SizedBox(height: 6),
                            Obx(
                              () => TextField(
                                controller: controller.passwordController,
                                obscureText: !controller.isPasswordVisible.value,
                                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                                decoration: _buildInputDecoration(
                                  hint: '••••••••••••',
                                  icon: Icons.lock_outline_rounded,
                                  suffix: IconButton(
                                    icon: Icon(
                                      controller.isPasswordVisible.value
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color: const Color(0xFF8B949E),
                                      size: 18,
                                    ),
                                    onPressed: controller.togglePasswordVisibility,
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Submit Button
                            Obx(
                              () => CustomButton(
                                text: 'ACTIVATE ATHLETE PASS',
                                icon: Icons.check_circle_outline_rounded,
                                isLoading: controller.isLoading.value,
                                height: 50,
                                onPressed: controller.register,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Existing Athlete Sign In Link
                      Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Already registered?  ',
                              style: TextStyle(
                                color: Color(0xFF8B949E),
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            TextButton(
                              onPressed: () => Get.offAllNamed(AppRoutes.login),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'Sign In Here',
                                style: TextStyle(
                                  color: AppColors.accent,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.0,
        color: Color(0xFF8B949E),
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF4B5563), fontSize: 13),
      prefixIcon: Icon(icon, color: const Color(0xFF8B949E), size: 18),
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFF1A1E2E),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF252A3C)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF252A3C)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.cyan, width: 1.5),
      ),
    );
  }
}
