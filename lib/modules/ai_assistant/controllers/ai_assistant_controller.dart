import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/ai_service.dart';
import '../../../data/models/ai_chat_model.dart';
import '../../../data/models/body_photo_model.dart';
import '../../../data/models/nutrition_model.dart';
import '../../nutrition/controllers/nutrition_controller.dart';

class AiAssistantController extends GetxController {
  final SupabaseService _supabase = SupabaseService();
  final AiService _ai = AiService();
  final _picker = ImagePicker();
  final _uuid = const Uuid();

  // Chat State
  final chatMessages = <AiChatMessage>[].obs;
  final chatInputController = TextEditingController();
  final isChatLoading = false.obs;

  // Food Analysis State
  final foodInputController = TextEditingController();
  final foodAnalysisResult = Rxn<AiFoodAnalysisResult>();
  final isFoodAnalyzing = false.obs;

  // Photo Analysis State
  final selectedPhotoFile = Rxn<File>();
  final selectedPhotoBytes = Rxn<Uint8List>();
  final selectedPhotoName = RxnString();
  final selectedPoseType = 'Front'.obs;
  final photoNotesController = TextEditingController();
  final photoAnalysisResult = Rxn<AiPhotoAnalysisResult>();
  final isPhotoAnalyzing = false.obs;
  final savedPhotos = <BodyProgressPhoto>[].obs;

  @override
  void onInit() {
    super.onInit();
    loadChatHistory();
    loadSavedPhotos();
  }

  // ==========================================
  // CHAT ASSISTANT
  // ==========================================
  Future<void> loadChatHistory() async {
    try {
      final messages = await _supabase.getChatMessages();
      if (messages.isEmpty) {
        // Welcome initial message
        chatMessages.add(
          AiChatMessage(
            id: _uuid.v4(),
            sessionId: 'default',
            sender: 'ai',
            message: "Hello! I'm your AI Personal Fitness Coach. I analyze your actual workout history, daily nutrition, and physical goals to provide tailored guidance. Ask me anything about your training, diet, or progress!",
            createdAt: DateTime.now(),
          ),
        );
      } else {
        chatMessages.value = messages;
      }
    } catch (e) {
      debugPrint('Error loading chat history: $e');
    }
  }

  Future<void> sendMessage([String? prePrompt]) async {
    final text = prePrompt ?? chatInputController.text.trim();
    if (text.isEmpty) return;

    if (prePrompt == null) {
      chatInputController.clear();
    }

    final userMsg = AiChatMessage(
      id: _uuid.v4(),
      sessionId: 'default',
      sender: 'user',
      message: text,
      createdAt: DateTime.now(),
    );

    chatMessages.add(userMsg);
    await _supabase.saveChatMessage(userMsg);

    try {
      isChatLoading.value = true;
      final aiResponseText = await _ai.askFitnessCoach(
        userPrompt: text,
        conversationHistory: chatMessages,
      );

      final aiMsg = AiChatMessage(
        id: _uuid.v4(),
        sessionId: 'default',
        sender: 'ai',
        message: aiResponseText,
        createdAt: DateTime.now(),
      );

      chatMessages.add(aiMsg);
      await _supabase.saveChatMessage(aiMsg);
    } catch (e) {
      final errMsg = AiChatMessage(
        id: _uuid.v4(),
        sessionId: 'default',
        sender: 'ai',
        message: "Sorry, I encountered an issue analyzing your request. Please try again.",
        createdAt: DateTime.now(),
      );
      chatMessages.add(errMsg);
    } finally {
      isChatLoading.value = false;
    }
  }

  // ==========================================
  // FOOD & DIET ANALYSIS
  // ==========================================
  Future<void> analyzeMeal() async {
    final text = foodInputController.text.trim();
    if (text.isEmpty) {
      Get.snackbar(
        'Empty Meal',
        'Please enter what you are eating (e.g. 200g chicken breast and rice).',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent.withValues(alpha: 0.8),
        colorText: Colors.white,
      );
      return;
    }

    try {
      isFoodAnalyzing.value = true;
      final result = await _ai.analyzeMeal(mealText: text);
      foodAnalysisResult.value = result;
    } catch (e) {
      Get.snackbar(
        'Analysis Error',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isFoodAnalyzing.value = false;
    }
  }

  Future<void> saveAnalyzedMealToTracker(String mealType) async {
    final res = foodAnalysisResult.value;
    if (res == null) return;

    final log = await _supabase.getNutritionLog(DateTime.now());
    final entry = FoodEntry(
      id: _uuid.v4(),
      nutritionLogId: log.id,
      userId: _supabase.currentUserId ?? 'local-user-id',
      foodName: res.mealName,
      mealType: mealType,
      servingSize: '1 meal portion',
      calories: res.estimatedCalories,
      protein: res.estimatedProtein,
      carbs: res.estimatedCarbs,
      fat: res.estimatedFat,
      loggedAt: DateTime.now(),
    );

    await _supabase.addFoodEntry(entry);
    if (Get.isRegistered<NutritionController>()) {
      final nc = Get.find<NutritionController>();
      await nc.loadNutritionForDate(nc.selectedDate.value);
    }
    Get.snackbar(
      'Saved to Nutrition Tracker! 🥗',
      '${res.mealName} logged to $mealType (${res.estimatedCalories.round()} kcal, ${res.estimatedProtein.round()}g P)',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green.withValues(alpha: 0.85),
      colorText: Colors.white,
    );
  }

  // ==========================================
  // BODY PHOTO PHYSIQUE ANALYSIS
  // ==========================================
  Future<void> loadSavedPhotos() async {
    try {
      savedPhotos.value = await _supabase.getBodyPhotos();
    } catch (e) {
      debugPrint('Error loading saved photos: $e');
    }
  }

  Future<void> clearChat() async {
    await _supabase.clearChatMessages();
    chatMessages.clear();
    await loadChatHistory();
  }

  Future<void> pickPhoto(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 85);
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        selectedPhotoBytes.value = bytes;
        selectedPhotoName.value = picked.name;
        if (!kIsWeb) {
          selectedPhotoFile.value = File(picked.path);
        }
        photoAnalysisResult.value = null;
      }
    } catch (e) {
      Get.snackbar(
        'Photo Picker Error',
        'Unable to access image: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent.withValues(alpha: 0.85),
        colorText: Colors.white,
      );
    }
  }

  Future<void> runPhotoPhysiqueAnalysis() async {
    final bytes = selectedPhotoBytes.value;
    final file = selectedPhotoFile.value;
    if (bytes == null && file == null) {
      Get.snackbar(
        'No Photo Selected',
        'Please select or capture a progress photo first.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent.withValues(alpha: 0.8),
        colorText: Colors.white,
      );
      return;
    }

    try {
      isPhotoAnalyzing.value = true;
      // Upload photo to Supabase Storage / local
      final photo = await _supabase.uploadBodyPhoto(
        file: file,
        bytes: bytes,
        fileName: selectedPhotoName.value,
        poseType: selectedPoseType.value,
        notes: photoNotesController.text.trim(),
      );

      final analysis = await _ai.analyzeBodyPhoto(
        photoUrl: photo.photoUrl,
        poseType: selectedPoseType.value,
        notes: photoNotesController.text.trim(),
      );

      photoAnalysisResult.value = analysis;
      await _supabase.updatePhotoAnalysis(photo.id, analysis.overallObservation);
      await loadSavedPhotos();

      Get.snackbar(
        'Analysis Complete 📸',
        'Your physique feedback is ready and saved to your private progress gallery.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.withValues(alpha: 0.85),
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Analysis Failed',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isPhotoAnalyzing.value = false;
    }
  }

  @override
  void onClose() {
    chatInputController.dispose();
    foodInputController.dispose();
    photoNotesController.dispose();
    super.onClose();
  }
}

