// pdf_service.dart
// PDF Import (text extraction) and Export (download/share summary PDF)
// خدمة رفع ملفات PDF واستخراج النص وتصدير الملخص كملف PDF

import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;

class PdfPickResult {
  final String fileName;
  final String text;
  final int pageCount;

  const PdfPickResult({
    required this.fileName,
    required this.text,
    required this.pageCount,
  });
}

class PdfService {
  PdfService._();

  /// Opens file picker for PDF and extracts all text.
  /// Returns null if user cancels.
  static Future<PdfPickResult?> pickAndExtract() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;

    final file = result.files.first;
    Uint8List? bytes = file.bytes;
    if (bytes == null && file.path != null) {
      bytes = await File(file.path!).readAsBytes();
    }
    if (bytes == null) return null;

    final sf.PdfDocument document = sf.PdfDocument(inputBytes: bytes);
    try {
      final int pageCount = document.pages.count;
      final extractor = sf.PdfTextExtractor(document);
      final buffer = StringBuffer();
      for (int i = 0; i < pageCount; i++) {
        final rawPageText = extractor.extractText(
          startPageIndex: i,
          endPageIndex: i,
          layoutText: true,
        );
        final cleaned = _cleanExtractedPdfText(rawPageText);
        if (cleaned.isNotEmpty) {
          buffer.writeln(cleaned);
          buffer.writeln();
        }
      }
      return PdfPickResult(
        fileName: file.name,
        text: buffer.toString().trim(),
        pageCount: pageCount,
      );
    } finally {
      document.dispose();
    }
  }

  /// Cleans PDF extraction artifacts: broken line wraps, extra spaces,
  /// hyphenated words, control chars, and preserves paragraph breaks.
  static String _cleanExtractedPdfText(String raw) {
    if (raw.trim().isEmpty) return '';

    // 1. Remove invisible/control characters except newlines & tabs
    var text = raw.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F\uFFFD]'), '');
    // Normalize Windows/Mac line endings
    text = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    // Fix hyphenated English line breaks (e.g., "compu-\nter" -> "computer")
    text = text.replaceAll(RegExp(r'([A-Za-z])-\n([A-Za-z])'), r'$1$2');

    // 2. Collapse multiple spaces/tabs per line and trim lines
    final rawLines = text.split('\n');
    final cleanedLines = <String>[];
    for (final line in rawLines) {
      final collapsed = line.replaceAll(RegExp(r'[ \t]+'), ' ').trim();
      cleanedLines.add(collapsed);
    }

    // 3. Merge soft-wrapped lines within the same paragraph
    final paragraphs = <String>[];
    final currentPara = StringBuffer();

    for (final line in cleanedLines) {
      if (line.isEmpty) {
        if (currentPara.isNotEmpty) {
          paragraphs.add(currentPara.toString().trim());
          currentPara.clear();
        }
        continue;
      }

      if (currentPara.isEmpty) {
        currentPara.write(line);
      } else {
        final prev = currentPara.toString();
        final endsSentence = RegExp(r'[.!?؟:؛]$').hasMatch(prev);
        final isBullet = RegExp(r'^([•\-\*]|\d+[.)])').hasMatch(line);
        if (endsSentence || isBullet) {
          paragraphs.add(prev.trim());
          currentPara
            ..clear()
            ..write(line);
        } else {
          currentPara.write(' $line');
        }
      }
    }
    if (currentPara.isNotEmpty) {
      paragraphs.add(currentPara.toString().trim());
    }

    return paragraphs.join('\n\n').trim();
  }

  /// Generates a styled PDF containing the summary and keywords, saves it locally,
  /// and opens the system share/download sheet.
  static Future<String> exportSummaryPdf({
    required String title,
    required String summaryText,
    required List<String> keywords,
    String? aiSummaryText,
  }) async {
    final doc = pw.Document();

    pw.Font? regularFont;
    pw.Font? boldFont;
    try {
      final regData = await rootBundle.load('assets/fonts/Cairo-Regular.ttf');
      regularFont = pw.Font.ttf(regData);
      final boldData = await rootBundle.load('assets/fonts/Cairo-Bold.ttf');
      boldFont = pw.Font.ttf(boldData);
    } catch (_) {
      // Fallback to default PDF font if bundled font is unavailable
    }

    final baseStyle = pw.TextStyle(
      font: regularFont,
      fontSize: 12,
      lineSpacing: 5,
    );
    final boldStyle = pw.TextStyle(
      font: boldFont ?? regularFont,
      fontSize: 15,
      fontWeight: pw.FontWeight.bold,
      color: PdfColors.indigo900,
    );

    bool isRtl(String s) => RegExp(r'[\u0600-\u06FF]').hasMatch(s);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: PdfColors.indigo50,
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Text(
                  'مُذاكِر · Muzaker',
                  style: boldStyle.copyWith(fontSize: 18),
                  textDirection: pw.TextDirection.rtl,
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  title,
                  style: boldStyle.copyWith(fontSize: 14, color: PdfColors.black),
                  textDirection:
                      isRtl(title) ? pw.TextDirection.rtl : pw.TextDirection.ltr,
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          if (aiSummaryText != null && aiSummaryText.trim().isNotEmpty) ...[
            pw.Text(
              'ملخص الذكاء الاصطناعي (AI Summary)',
              style: boldStyle,
              textDirection: pw.TextDirection.rtl,
            ),
            pw.SizedBox(height: 6),
            pw.Text(
              aiSummaryText,
              style: baseStyle,
              textDirection: isRtl(aiSummaryText)
                  ? pw.TextDirection.rtl
                  : pw.TextDirection.ltr,
            ),
            pw.SizedBox(height: 16),
          ],
          pw.Text(
            'الملخص الاستخراجي (TextRank Summary)',
            style: boldStyle,
            textDirection: pw.TextDirection.rtl,
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            summaryText,
            style: baseStyle,
            textDirection: isRtl(summaryText)
                ? pw.TextDirection.rtl
                : pw.TextDirection.ltr,
          ),
          if (keywords.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            pw.Text(
              'أهم المصطلحات (Keywords)',
              style: boldStyle,
              textDirection: pw.TextDirection.rtl,
            ),
            pw.SizedBox(height: 6),
            pw.Wrap(
              spacing: 6,
              runSpacing: 6,
              children: keywords
                  .map(
                    (kw) => pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.grey200,
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Text(
                        kw,
                        style: baseStyle.copyWith(fontSize: 10),
                        textDirection: isRtl(kw)
                            ? pw.TextDirection.rtl
                            : pw.TextDirection.ltr,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );

    final bytes = await doc.save();
    final dir = await getApplicationDocumentsDirectory();
    final safeName = title
        .replaceAll(RegExp(r'[^\w\u0600-\u06FF]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final fileName =
        'Muzaker_${safeName.isEmpty ? 'summary' : safeName}_${DateTime.now().millisecondsSinceEpoch}.pdf';
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/pdf')],
      subject: 'ملخص مُذاكِر: $title',
    );

    return file.path;
  }
}
