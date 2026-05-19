import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutrisense_ai/models/medical_record.dart';
import 'package:nutrisense_ai/services/firestore_service.dart';
import 'package:nutrisense_ai/services/ai_provider.dart';
import 'package:nutrisense_ai/services/profile_provider.dart';
import 'package:nutrisense_ai/services/insight_provider.dart';
import 'dart:io';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;

final medicalRecordsProvider = StreamProvider<List<MedicalRecord>>((ref) {
  final service = ref.watch(firestoreServiceProvider);
  if (service == null) return Stream.value([]);
  return service.streamMedicalRecords();
});

final medicalControllerProvider = Provider((ref) {
  final service = ref.watch(firestoreServiceProvider);
  final aiService = ref.watch(aiServiceProvider);
  final profile = ref.watch(userProfileProvider).value;
  return MedicalController(service, aiService, profile, ref);
});

class MedicalController {
  final FirestoreService? _service;
  final dynamic _aiService;
  final dynamic _profile;
  final Ref _ref;

  MedicalController(this._service, this._aiService, this._profile, this._ref);

  Future<void> addRecord(MedicalRecord record) async {
    await _service?.saveMedicalRecord(record);
  }

  Future<void> analyzeAndSaveRecord(MedicalRecord record) async {
    // 1. Initial Save
    await _service?.saveMedicalRecord(record);

    // 2. Trigger AI Analysis if file exists
    if (record.filePath != null && _aiService != null) {
      try {
        final file = File(record.filePath!);
        String? extractedText;

        // NEW: Check if the file is a PDF and extract text
        if (record.filePath!.toLowerCase().endsWith('.pdf')) {
          final sf.PdfDocument document = sf.PdfDocument(inputBytes: file.readAsBytesSync());
          extractedText = sf.PdfTextExtractor(document).extractText();
          document.dispose();
        }

        final analysis = await _aiService.analyzeMedicalReport(
          file, 
          profile: _profile,
          extractedText: extractedText,
        );

        final updatedRecord = MedicalRecord(
          id: record.id,
          title: record.title,
          date: record.date,
          type: record.type,
          filePath: record.filePath,
          aiAnalysis: analysis,
        );

        await _service?.saveMedicalRecord(updatedRecord);

        // INTELLIGENCE BRIDGE: Automatically refresh Insights Hub when a new Medical Record is analyzed
        _ref.invalidate(dailyHealthInsightProvider);
        _ref.invalidate(healthInsightByDateProvider);
        _ref.read(manualDailyInsightProvider.notifier).generateInsight(); // Force proactive re-analysis
      } catch (e) {
        print("Medical AI Analysis Error: $e");
      }
    }
  }

  Future<void> removeRecord(String id) async {
    await _service?.deleteMedicalRecord(id);
  }
}
