// tts_service.dart
// Text-to-Speech service supporting Arabic & English pronunciation with live speaking state
// خدمة النطق الصوتي مع تتبع حالة التشغيل وإمكانية الإيقاف الفوري

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  TtsService._();

  static final FlutterTts _tts = FlutterTts();
  static bool _initialized = false;

  /// Live speaking state notifier for UI highlight & toggle-stop.
  static final ValueNotifier<bool> isSpeakingNotifier = ValueNotifier(false);

  /// Tracks which text is currently being spoken so only its button lights up.
  static final ValueNotifier<String?> activeTextNotifier = ValueNotifier(null);

  static bool get isSpeaking => isSpeakingNotifier.value;

  static void _setIdle() {
    isSpeakingNotifier.value = false;
    activeTextNotifier.value = null;
  }

  static Future<void> _ensureInit() async {
    if (_initialized) return;
    await _tts.setSpeechRate(0.48);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    _tts.setStartHandler(() => isSpeakingNotifier.value = true);
    _tts.setCompletionHandler(_setIdle);
    _tts.setCancelHandler(_setIdle);
    _tts.setErrorHandler((_) => _setIdle());
    _initialized = true;
  }

  /// Detects if [text] is predominantly Arabic.
  static bool _isArabic(String text) {
    final arabicMatches = RegExp(r'[\u0600-\u06FF]').allMatches(text).length;
    final latinMatches = RegExp(r'[A-Za-z]').allMatches(text).length;
    return arabicMatches >= latinMatches;
  }

  /// Speaks [text] aloud in Arabic or English automatically.
  static Future<void> speak(String text, {String? forceLang}) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return;

    await _ensureInit();
    await _tts.stop();

    final isAr = forceLang != null ? forceLang == 'ar' : _isArabic(cleaned);
    await _tts.setLanguage(isAr ? 'ar-SA' : 'en-US');
    activeTextNotifier.value = cleaned;
    isSpeakingNotifier.value = true;
    await _tts.speak(cleaned);
  }

  /// Toggles speech: if currently speaking [text], stops immediately; otherwise speaks [text].
  static Future<void> toggleSpeak(String text, {String? forceLang}) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return;

    if (isSpeakingNotifier.value && activeTextNotifier.value == cleaned) {
      await stop();
      return;
    }
    await speak(cleaned, forceLang: forceLang);
  }

  static Future<void> stop() async {
    await _ensureInit();
    await _tts.stop();
    _setIdle();
  }
}
