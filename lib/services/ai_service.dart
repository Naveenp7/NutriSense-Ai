import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:nutrisense_ai/core/ai_prompt.dart';
import 'package:nutrisense_ai/models/user_profile.dart';

class AIService {
  final String _nvidiaKey;
  final String _geminiKey;
  
  // NVIDIA NIM Config (Text/Reasoning Brain)
  final String _nvidiaUrl = "https://integrate.api.nvidia.com/v1/chat/completions";
  final String _textModel = "meta/llama-3.1-70b-instruct";
  
  // Google Generative AI Config (Vision/Seeing Brain)
  final String _visionModelName = "gemma-3-27b-it";
  late final GenerativeModel _visionBrain;

  AIService({required String nvidiaKey, required String geminiKey}) 
      : _nvidiaKey = nvidiaKey, 
        _geminiKey = geminiKey {
    _visionBrain = GenerativeModel(
      model: _visionModelName,
      apiKey: _geminiKey,
      generationConfig: GenerationConfig(
        temperature: 0.15,
        topK: 32,
        topP: 1,
        maxOutputTokens: 2048,
      ),
    );
  }

  /// THE LOGIC BRAIN (NVIDIA Llama 3.1 70B)
  Future<String> _invokeNvidiaLLM(String prompt) async {
    try {
      final headers = {
        "Authorization": "Bearer $_nvidiaKey",
        "Content-Type": "application/json",
        "Accept": "application/json",
      };

      final payload = {
        "model": _textModel,
        "messages": [
          {"role": "user", "content": prompt},
        ],
        "temperature": 0.20,
        "top_p": 0.70,
      };

      final response = await http
          .post(
            Uri.parse(_nvidiaUrl),
            headers: headers,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 90));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return data['choices'][0]['message']['content'] ?? "Clinical Summary Unavailable (100)";
      } else {
        throw Exception("NVIDIA Status: ${response.statusCode}");
      }
    } catch (e) {
      print("NutriSense AI: Logic Brain Error: $e");
      if (e is TimeoutException || e is SocketException) {
        await Future.delayed(const Duration(milliseconds: 1000));
        return _invokeNvidiaLLM(prompt); // Silent Retry
      }
      return "Metabolic Reasoning Paused (500)";
    }
  }

  /// THE VISION BRAIN (Google Gemma 3 27B)
  Future<String> _invokeGemmaVision(String prompt, File imageFile) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final content = [
        Content.multi([
          TextPart(prompt),
          DataPart('image/jpeg', bytes),
        ])
      ];

      final response = await _visionBrain.generateContent(content)
          .timeout(const Duration(seconds: 90));

      return response.text ?? "Vision Summary Unavailable (200)";
    } catch (e) {
      print("NutriSense AI: Vision Brain Error: $e");
      if (e is TimeoutException || e is SocketException) {
        await Future.delayed(const Duration(milliseconds: 1000));
        return _invokeGemmaVision(prompt, imageFile); // Silent Retry
      }
      return "AI Vision Intelligence Error (500)";
    }
  }

  Future<String> analyzeFood(File imageFile, {UserProfile? profile}) async {
    final contextMessage = _getProfileContext(profile);
    final prompt = "${AIPrompts.masterSystemPrompt}\n\n$contextMessage\nAnalyze this food image for calories and macros:";
    return await _invokeGemmaVision(prompt, imageFile);
  }

  Future<String> analyzeActivity(String type, int durationMinutes, {UserProfile? profile}) async {
    final contextMessage = _getProfileContext(profile);
    final prompt = "${AIPrompts.masterSystemPrompt}\n\n$contextMessage\nActivity type: $type, Duration: $durationMinutes minutes. Calculate calories burned.";
    return await _invokeNvidiaLLM(prompt);
  }

  Future<String> analyzeMedicalReport(File file, {UserProfile? profile, String? extractedText}) async {
    final contextMessage = _getProfileContext(profile);

    if (extractedText != null && extractedText.isNotEmpty) {
      final prompt = "${AIPrompts.masterSystemPrompt}\n\n$contextMessage\nAnalyze this medical report text in detail:\n\n$extractedText";
      return await _invokeNvidiaLLM(prompt);
    } else {
      final prompt = "${AIPrompts.masterSystemPrompt}\n\n$contextMessage\nAnalyze this medical report image (Lab result photo, etc.) in detail:";
      return await _invokeGemmaVision(prompt, file);
    }
  }

  Future<String> getHealthInsights(int intakeCalories, int burnedCalories, {UserProfile? profile, String? medicalContext, String? foodItems}) async {
    final contextMessage = _getProfileContext(profile);

    String foodBlock = foodItems != null && foodItems.isNotEmpty
        ? "\n\nFOOD LOGGED TODAY:\n$foodItems\n\nPriority: Use these items for your summary."
        : "";

    String medicalBlock = medicalContext != null && medicalContext.isNotEmpty
        ? "\n\nMEDICAL CONTEXT:\n$medicalContext\n\nPriority: Use this context for clinical tips."
        : "";

    final prompt = "${AIPrompts.masterSystemPrompt}\n\n$contextMessage$foodBlock$medicalBlock\n" +
        "TOTAL DAILY INTAKE: $intakeCalories kcal\n" +
        "TOTAL CALORIES BURNED: $burnedCalories kcal\n\n" +
        "CRITICAL INSTRUCTION: Your '### Summary' MUST acknowledge ALL meals today ($foodItems).";
    
    return await _invokeNvidiaLLM(prompt);
  }

  /// THE DAILY COACH (Focused on Home Screen)
  /// Prioritizes immediate nutrition and activity balance.
  Future<String> getDailyCoaching(
    int intakeCalories,
    int burnedCalories, {
    UserProfile? profile,
    String? foodItems,
  }) async {
    final contextMessage = _getProfileContext(profile);

    String foodBlock = foodItems != null && foodItems.isNotEmpty
        ? "\n\nFOOD LOGGED TODAY:\n$foodItems\n\nInstruction: Use these items for a quick, encouraging summary."
        : "";

    final prompt = "${AIPrompts.masterSystemPrompt}\n\n" +
        "ROLE: Personal Health & Nutrition Coach\n\n" +
        "$contextMessage$foodBlock\n" +
        "CALORIE PERFORMANCE:\n" +
        "- Intake: $intakeCalories kcal\n" +
        "- Burned: $burnedCalories kcal\n\n" +
        "CRITICAL INSTRUCTION: Your '### Summary' MUST be energetic and coach-like. Briefly mention the logged meals.";
    
    return await _invokeNvidiaLLM(prompt);
  }

  /// THE DEEP BIO-ANALYST (Specialized for Insights Hub)
  /// Focuses on cross-referencing Daily Nutrition with Medical Vault data.
  Future<String> getDeepClinicalInsights(
    int intakeCalories,
    int burnedCalories, {
    required UserProfile profile,
    String? medicalContext,
    String? foodItems,
  }) async {
    final contextMessage = _getProfileContext(profile);

    String foodBlock = foodItems != null && foodItems.isNotEmpty
        ? "\n\nDAILY NUTRITION LOG:\n$foodItems"
        : "";

    String medicalBlock = medicalContext != null && medicalContext.isNotEmpty
        ? "\n\nMEDICAL VAULT DATA (CRITICAL PRIORITY):\n$medicalContext\n\nClinical Instruction: You MUST synthesize these lab markers with today's food intake. Mention specific biometrics (e.g., HbA1c, glucose) if relevancy exists with the logged meals."
        : "";

    final prompt = "${AIPrompts.masterSystemPrompt}\n\n" +
        "ROLE: Senior Clinical Bio-Metabolic Consultant\n\n" +
        "$contextMessage$foodBlock$medicalBlock\n" +
        "PERFORMANCE METRICS:\n" +
        "- Intake: $intakeCalories kcal\n" +
        "- Burned: $burnedCalories kcal\n\n" +
        "CRITICAL INSTRUCTION: Your '### Summary' MUST be a deep metabolic synthesis. " +
        "How did today's $intakeCalories kcal impact the user's laboratory profile specifically?";
    
    return await _invokeNvidiaLLM(prompt);
  }

  String _getProfileContext(UserProfile? profile) {
    if (profile == null) return "User profile data is not available.";
    return "USER PROFILE CONTEXT:\n${profile.toString()}\nPlease personalize your response based on this data.";
  }
}
