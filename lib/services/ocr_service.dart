// ocr_service.dart
// Camera & Gallery OCR service (ML Kit on-device + AI Vision for Arabic/English)
// خدمة استخراج النصوص من الصور بالكاميرا أو المعرض

import 'dart:io';
import 'dart:typed_data';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'ai_service.dart';

class OcrResult {
  final String text;
  final bool usedAiVision;
  const OcrResult({required this.text, required this.usedAiVision});
}

class OcrService {
  OcrService._();

  static final ImagePicker _picker = ImagePicker();

  /// Picks an image from [source] (camera or gallery) and extracts text.
  /// If an AI API key is configured, uses Vision AI (supports Arabic + English + smart summary).
  /// Otherwise uses on-device ML Kit Text Recognition.
  static Future<OcrResult?> scanImage({
    required ImageSource source,
    required AiProvider provider,
    required String apiKey,
    bool useAiIfAvailable = true,
  }) async {
    final XFile? picked = await _picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (picked == null) return null;

    if (useAiIfAvailable && apiKey.trim().isNotEmpty) {
      try {
        final Uint8List bytes = await picked.readAsBytes();
        final aiText = await AiService.analyzeImageWithVision(
          imageBytes: bytes,
          provider: provider,
          apiKey: apiKey,
        );
        return OcrResult(text: aiText, usedAiVision: true);
      } catch (_) {
        // Fall through to on-device ML Kit if AI Vision fails
      }
    }

    final inputImage = InputImage.fromFile(File(picked.path));
    final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final RecognizedText recognized =
          await textRecognizer.processImage(inputImage);
      return OcrResult(text: recognized.text.trim(), usedAiVision: false);
    } finally {
      await textRecognizer.close();
    }
  }
}
