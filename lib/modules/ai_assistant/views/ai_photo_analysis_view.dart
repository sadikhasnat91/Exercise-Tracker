import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/custom_button.dart';
import '../controllers/ai_assistant_controller.dart';
import '../../../data/models/body_photo_model.dart';

class AiPhotoAnalysisView extends GetView<AiAssistantController> {
  const AiPhotoAnalysisView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text(
          'Physique Photo Analysis',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, letterSpacing: 0.5),
        ),
        backgroundColor: AppColors.panel,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => Get.back(),
        ),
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
              // Upload & Pose Selection Card
              Container(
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
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.cardSolidLight,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.cyan.withValues(alpha: 0.4)),
                          ),
                          child: const Icon(Icons.camera_alt_outlined, color: AppColors.cyan, size: 18),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'Upload Physique Photo',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                            ),
                            Text(
                              'Front, side, or back pose for athletic posture analysis',
                              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Image Preview or Placeholder
                    Obx(() {
                      final bytes = controller.selectedPhotoBytes.value;
                      final file = controller.selectedPhotoFile.value;
                      if (bytes != null || file != null) {
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Stack(
                            alignment: Alignment.topRight,
                            children: [
                              if (bytes != null)
                                Image.memory(bytes, height: 260, width: double.infinity, fit: BoxFit.cover)
                              else if (file != null && !kIsWeb)
                                Image.file(file, height: 260, width: double.infinity, fit: BoxFit.cover),
                              IconButton(
                                icon: const CircleAvatar(
                                  backgroundColor: Colors.black87,
                                  child: Icon(Icons.close, color: Colors.white, size: 18),
                                ),
                                onPressed: () {
                                  controller.selectedPhotoBytes.value = null;
                                  controller.selectedPhotoFile.value = null;
                                },
                              ),
                            ],
                          ),
                        );
                      }

                      return Container(
                        height: 150,
                        decoration: BoxDecoration(
                          color: AppColors.cardSolidLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.textPrimary,
                                side: const BorderSide(color: AppColors.borderLight),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () => controller.pickPhoto(ImageSource.gallery),
                              icon: const Icon(Icons.photo_library_outlined, size: 18, color: AppColors.cyan),
                              label: const Text('Gallery', style: TextStyle(fontWeight: FontWeight.w600)),
                            ),
                            const SizedBox(width: 14),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.cyan,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () => controller.pickPhoto(ImageSource.camera),
                              icon: const Icon(Icons.camera_alt_outlined, size: 18),
                              label: const Text('Camera', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 16),

                    // Pose Selection Chips
                    const Text('Pose Type:', style: TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Obx(() {
                      return Wrap(
                        spacing: 8,
                        children: ['Front', 'Side', 'Back', 'Flexed', 'Relaxed'].map((pose) {
                          final isSelected = controller.selectedPoseType.value == pose;
                          return ChoiceChip(
                            label: Text(pose),
                            selected: isSelected,
                            selectedColor: AppColors.cyan,
                            backgroundColor: AppColors.cardSolidLight,
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.black : AppColors.textSecondary,
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            ),
                            onSelected: (val) {
                              if (val) controller.selectedPoseType.value = pose;
                            },
                          );
                        }).toList(),
                      );
                    }),
                    const SizedBox(height: 18),

                    Obx(
                      () => CustomButton(
                        text: 'ANALYZE VISUAL PHYSIQUE',
                        icon: Icons.auto_awesome_rounded,
                        isLoading: controller.isPhotoAnalyzing.value,
                        onPressed: controller.runPhotoPhysiqueAnalysis,
                        height: 48,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // AI Physique Analysis Results
              Obx(() {
                final result = controller.photoAnalysisResult.value;
                if (result == null) return const SizedBox.shrink();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.cyan.withValues(alpha: 0.5)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: AppColors.cyan,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'PHYSIQUE ASSESSMENT',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 1.1, color: AppColors.textPrimary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            result.overallObservation,
                            style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.45),
                          ),
                          const SizedBox(height: 16),
                          const Divider(color: AppColors.borderLight, height: 1),
                          const SizedBox(height: 14),

                          // Muscle Group Breakdown
                          const Text('Muscle Group Observations:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.cyan)),
                          const SizedBox(height: 8),
                          ...result.muscleDevelopment.entries.map((entry) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${entry.key}: ', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                                    Expanded(child: Text(entry.value, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
                                  ],
                                ),
                              )),

                          const SizedBox(height: 12),
                          const Divider(color: AppColors.borderLight, height: 1),
                          const SizedBox(height: 12),

                          // Symmetry & Posture
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Symmetry: ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.amber)),
                              Expanded(child: Text(result.symmetryObservation, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Posture: ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.emerald)),
                              Expanded(child: Text(result.postureObservation, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
                            ],
                          ),

                          const SizedBox(height: 16),
                          const Divider(color: AppColors.borderLight, height: 1),
                          const SizedBox(height: 12),

                          // Recommendations
                          const Text('Training Recommendations:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                          const SizedBox(height: 6),
                          ...result.recommendations.map((rec) => Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('• ', style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold)),
                                    Expanded(child: Text(rec, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
                                  ],
                                ),
                              )),

                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.cardSolidLight,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.borderLight),
                            ),
                            child: Text(
                              result.disclaimer,
                              style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: AppColors.textMuted),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                );
              }),

              // Saved Photo History Gallery
              Obx(() {
                final photos = controller.savedPhotos;
                if (photos.isEmpty) return const SizedBox.shrink();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'PROGRESS PHOTO TIMELINE',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: AppColors.textPrimary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 160,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: photos.length,
                        itemBuilder: (context, index) {
                          final p = photos[index];
                          return _buildPhotoHistoryThumbnail(p);
                        },
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoHistoryThumbnail(BodyProgressPhoto p) {
    final dateStr = DateFormat('MMM d, y').format(p.logDate);
    final isLocal = !p.photoUrl.startsWith('http');

    return Container(
      width: 120,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              child: p.photoUrl.startsWith('data:image')
                  ? Image.memory(
                      base64Decode(p.photoUrl.split(',').last),
                      fit: BoxFit.cover,
                      errorBuilder: (ctx, err, stack) => const ColoredBox(color: AppColors.cardSolidLight),
                    )
                  : isLocal && !kIsWeb
                      ? Image.file(File(p.photoUrl), fit: BoxFit.cover, errorBuilder: (ctx, err, stack) => const ColoredBox(color: AppColors.cardSolidLight))
                      : Image.network(p.photoUrl, fit: BoxFit.cover, errorBuilder: (ctx, err, stack) => const ColoredBox(color: AppColors.cardSolidLight)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.poseType, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.cyan)),
                Text(dateStr, style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
