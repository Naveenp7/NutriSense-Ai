import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:nutrisense_ai/services/ai_service.dart';

// Centralized API Provider (Note: Loading from secure .env)
final aiApiKeyProvider = Provider<String>((ref) {
  return dotenv.env['NVIDIA_API_KEY'] ?? "";
});

final aiServiceProvider = Provider<AIService>((ref) {
  final nvidiaKey = dotenv.env['NVIDIA_API_KEY'] ?? "";
  final geminiKey = dotenv.env['GEMINI_API_KEY'] ?? "";
  return AIService(nvidiaKey: nvidiaKey, geminiKey: geminiKey);
});
