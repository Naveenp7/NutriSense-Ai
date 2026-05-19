import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import 'package:nutrisense_ai/models/user_profile.dart';
import 'package:nutrisense_ai/models/meal_entry.dart';

class WeeklyReportService {
  static Future<void> generateAndPrintReport({
    required UserProfile profile,
    required List<MealEntry> weeklyMeals,
    required List<int> calorieTrend,
    required Map<String, double> macros,
    required String aiSummary,
  }) async {
    final pdf = pw.Document();
    final now = DateTime.now();
    final dateFormat = DateFormat('MMMM dd, yyyy');

    // Calculate averages
    final avgCalories = calorieTrend.isEmpty ? 0 : (calorieTrend.reduce((a, b) => a + b) / 7).toInt();
    
    // Load Pink Theme Color
    const pinkColor = PdfColor.fromInt(0xFFD14D72);

    // Load Assets
    final font = await PdfGoogleFonts.robotoRegular();
    final boldFont = await PdfGoogleFonts.robotoBold();
    final italicFont = await PdfGoogleFonts.robotoItalic();
    
    // Load watermark image
    final watermarkImage = pw.MemoryImage(
      (await rootBundle.load('assets/icon.png')).buffer.asUint8List(),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        theme: pw.ThemeData.withFont(
          base: font,
          bold: boldFont,
          italic: italicFont,
        ),
        header: (pw.Context context) => pw.Column(
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text("NutriSense AI", style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: pinkColor)),
                    pw.Text("Weekly Health Intelligence Report", style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text("Date: ${dateFormat.format(now)}"),
                    pw.Text("User: ${profile.name}"),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 8),
            pw.Divider(thickness: 2, color: pinkColor.shade(0.1)),
            pw.SizedBox(height: 12),
          ],
        ),
        footer: (pw.Context context) => pw.Column(
          children: [
            pw.Divider(thickness: 1, color: PdfColors.grey200),
            pw.SizedBox(height: 8),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text("NutriSense AI - Intelligence Vault", style: pw.TextStyle(fontSize: 8, color: PdfColors.grey500)),
                pw.Text("Page ${context.pageNumber} of ${context.pagesCount}", style: pw.TextStyle(fontSize: 8, color: PdfColors.grey500)),
              ],
            ),
          ],
        ),
        build: (pw.Context context) {
          return [
            // Watermark implemented as a faint image at top of build
            pw.Center(
               child: pw.Opacity(opacity: 0.1, child: pw.Image(watermarkImage, width: 200)),
            ),
            pw.SizedBox(height: 24),

            // PHYSICAL METRICS SECTION
            pw.Text("USER METRICS", style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 12),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _buildMetricBox("Weight", "${profile.weightKg} kg"),
                _buildMetricBox("BMI", profile.bmi.toStringAsFixed(1)),
                _buildMetricBox("Goal", profile.goals.isNotEmpty ? profile.goals.first : "General Health"),
                _buildMetricBox("Daily Target", "${profile.dailyCalorieGoal} kcal"),
              ],
            ),
            pw.SizedBox(height: 32),

            // NUTRITION SUMMARY
            pw.Text("WEEKLY NUTRITION SUMMARY", style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 12),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                  children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text("Day")),
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text("Calories (kcal)")),
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text("Status")),
                  ],
                ),
                ...List.generate(7, (index) {
                  final day = now.subtract(Duration(days: 6 - index));
                  final cals = calorieTrend[index];
                  final status = cals > profile.dailyCalorieGoal ? "Above Target" : "On Track";
                  return pw.TableRow(
                    children: [
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(DateFormat('EEEE').format(day))),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(cals.toString())),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(status, style: pw.TextStyle(color: status == "Above Target" ? PdfColors.red : PdfColors.green))),
                    ],
                  );
                }),
              ],
            ),
            pw.SizedBox(height: 12),
            pw.Text("Average Daily Intake: $avgCalories kcal", style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 32),

            // AI INSIGHTS SECTION
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: pinkColor.shade(0.02),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                border: pw.Border.all(color: pinkColor.shade(0.1)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    children: [
                      pw.Text("AI ANALYTICS - CLINICAL INSIGHTS", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: pinkColor)),
                    ],
                  ),
                  pw.SizedBox(height: 12),
                  ..._buildFormattedAiSection(_cleanAiSummary(aiSummary), pinkColor),
                ],
              ),
            ),

            pw.SizedBox(height: 48),
            pw.Center(
              child: pw.Text(
                "Disclaimer: This report is generated by AI for informational purposes only. Consult a medical professional for dietary changes.",
                style: pw.TextStyle(fontSize: 8, color: PdfColors.grey500, fontStyle: pw.FontStyle.italic),
              ),
            ),
          ];
        },
      ),
    );

    // Save or Print
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'NutriSense_Weekly_Report_${DateFormat('yyyyMMdd').format(now)}.pdf',
    );
  }

  static List<pw.Widget> _buildFormattedAiSection(String markdown, PdfColor accentColor) {
    final List<pw.Widget> widgets = [];
    final lines = markdown.split('\n');

    for (var line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) {
        widgets.add(pw.SizedBox(height: 6));
        continue;
      }

      // Handle Headers
      if (trimmed.startsWith('###')) {
        final title = trimmed.replaceFirst('###', '').trim();
        widgets.add(
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 12, bottom: 6),
            child: pw.Text(
              title,
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: accentColor,
              ),
            ),
          ),
        );
      } 
      // Handle Bullet Points and Normal Text with Bold support
      else {
        widgets.add(
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 4),
            child: _parseInlineFormatting(trimmed),
          ),
        );
      }
    }
    return widgets;
  }

  static pw.Widget _parseInlineFormatting(String text) {
    final List<pw.InlineSpan> spans = [];
    // Regex to find **bold text**
    final regex = RegExp(r'\*\*(.*?)\*\*');
    int lastMatchEnd = 0;

    for (final match in regex.allMatches(text)) {
      // Add regular text before match
      if (match.start > lastMatchEnd) {
        spans.add(pw.TextSpan(text: text.substring(lastMatchEnd, match.start)));
      }
      // Add bold text
      spans.add(pw.TextSpan(
        text: match.group(1),
        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
      ));
      lastMatchEnd = match.end;
    }

    // Add remaining text
    if (lastMatchEnd < text.length) {
      spans.add(pw.TextSpan(text: text.substring(lastMatchEnd)));
    }

    return pw.RichText(
      text: pw.TextSpan(
        style: const pw.TextStyle(fontSize: 10, color: PdfColors.black, lineSpacing: 1.5),
        children: spans,
      ),
    );
  }

  static String _cleanAiSummary(String raw) {
    var clean = raw;
    // Replace typical emojis with text versions
    // We remove the redundant titles here
    clean = clean.replaceAll('### 📊 BIOMETRIC DASHBOARD SUMMARY', '### BIOMETRIC DASHBOARD');
    clean = clean.replaceAll('### 📊', '### BIOMETRIC');
    clean = clean.replaceAll('### 💡 CLINICAL INTELLIGENCE - REPORT SUMMARY', '### CLINICAL INTELLIGENCE');
    clean = clean.replaceAll('### 💡', '### INTELLIGENCE');
    clean = clean.replaceAll('### 🚀 GOAL-SPECIFIC RECOMMENDATIONS', '### GOAL-SPECIFIC RECOMMENDATIONS');
    clean = clean.replaceAll('### 🚀', '### ACTION PLAN');
    clean = clean.replaceAll('### 🍱', '### MEAL SUMMARY');
    
    // Clean up inline goal/status emojis
    clean = clean.replaceAll('🟢', '-');
    clean = clean.replaceAll('🟡', 'o');
    clean = clean.replaceAll('🔴', '!');
    clean = clean.replaceAll('🔵', '*');
    clean = clean.replaceAll('🛑', '!');
    clean = clean.replaceAll('🩸', ' ');
    clean = clean.replaceAll('📈', ' ');
    clean = clean.replaceAll('🚦', ' ');
    clean = clean.replaceAll('🔬', ' ');
    clean = clean.replaceAll('📋', ' ');
    clean = clean.replaceAll('🩺', ' ');
    clean = clean.replaceAll('💊', ' ');
    clean = clean.replaceAll('🍎', ' ');
    clean = clean.replaceAll('💧', ' ');
    clean = clean.replaceAll('🔥', ' ');
    clean = clean.replaceAll('🥩', ' ');
    clean = clean.replaceAll('🥗', ' ');
    clean = clean.replaceAll('✅', '[OK]');
    clean = clean.replaceAll('⚠', '[!]');
    
    // Catch-all: remove any remaining non-common-punctuation or alphanumeric characters
    // This handles any emojis we might have missed
    // We keep basic punctuation: . , ! ? ( ) - + / : * o ▪
    // Using RegExp for a broad sweep of emojis/special symbols
    clean = clean.replaceAll(RegExp(r'[^\x00-\x7F]+'), '');

    // Aggressive Section Filtering: Remove any blocks starting with '### METADATA'
    final List<String> blocks = clean.split('###');
    final List<String> filteredBlocks = [];
    
    for (var block in blocks) {
      final blockLower = block.toLowerCase();
      if (block.isEmpty || blockLower.contains('metadata')) continue;
      
      // Clean up trailing noise in the remaining content
      var blockContent = block.trim();
      blockContent = blockContent.split('\n')
          .where((line) => !RegExp(r'^[-.]{2,}$').hasMatch(line.trim()))
          .join('\n');
      
      filteredBlocks.add(blockContent);
    }
    
    return filteredBlocks.join('\n\n### ').trim();
  }

  static pw.Widget _buildMetricBox(String label, String value) {
    return pw.Container(
      width: 100,
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.blueGrey50),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Column(
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
          pw.SizedBox(height: 4),
          pw.Text(value, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
        ],
      ),
    );
  }
}
