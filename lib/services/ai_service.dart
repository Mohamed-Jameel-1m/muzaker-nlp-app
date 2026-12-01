// ai_service.dart
// Unified AI Service supporting Google Gemini & OpenAI ChatGPT + offline fallback
// خدمة الذكاء الاصطناعي (Gemini + ChatGPT) مع بديل محلي
// 🔒 API keys are embedded via AppConfig — users never see or enter them.

import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

/// Resolves the effective API key:
/// uses embedded AppConfig key if no user-provided key is set.
String _resolveKey(String userKey, AiProvider provider) {
  if (userKey.trim().isNotEmpty) return userKey.trim();
  return provider == AiProvider.gemini
      ? AppConfig.geminiApiKey
      : AppConfig.openaiApiKey;
}

enum AiProvider { gemini, openai }

enum SummaryLevel { easy, medium, hard }

class ChatMessage {
  final String role; // 'user' | 'assistant'
  final String text;
  final DateTime timestamp;

  ChatMessage({
    required this.role,
    required this.text,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'role': role,
        'text': text,
        'timestamp': timestamp.toIso8601String(),
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        role: json['role'] as String? ?? 'user',
        text: json['text'] as String? ?? '',
        timestamp: DateTime.tryParse(json['timestamp'] as String? ?? ''),
      );
}

class AiService {
  AiService._();

  static String _levelInstruction(SummaryLevel level) {
    switch (level) {
      case SummaryLevel.easy:
        return 'اشرح ولخص بأسلوب بسيط جداً ومختصر يناسب المبتدئين (مستوى سهل - Easy)، في جمل قصيرة وواضحة ومباشرة.';
      case SummaryLevel.medium:
        return 'لخص في نقاط منظمة ومرتبة تغطي الأفكار الأساسية والأمثلة المهمة (مستوى متوسط - Medium).';
      case SummaryLevel.hard:
        return 'قدّم تحليلاً وملخصاً أكاديمياً مفصلاً وشاملاً يغطي المصطلحات الدقيقة والعلاقات المنطقية والتفاصيل العميقة (مستوى متقدم/صعب - Hard).';
    }
  }

  /// Calls Gemini or OpenAI to summarize [text] at [level].
  static Future<String> summarizeWithAi({
    required String text,
    required SummaryLevel level,
    required AiProvider provider,
    required String apiKey,
    String targetLang = 'ar',
  }) async {
    final langNote = targetLang == 'ar'
        ? 'اكتب الملخص باللغة العربية الواضحة (مع إبقاء المصطلحات العلمية الإنجليزية بين قوسين إن لزم).'
        : 'Write the summary in clear English.';
    final prompt = '''
أنت مساعد مذاكرة ذكي اسمك مُذاكِر (Muzaker).
المطلوب: ${_levelInstruction(level)}
$langNote

النص:
$text
''';

    return _generateText(
      prompt: prompt,
      provider: provider,
      apiKey: apiKey,
    );
  }

  /// Translates [text] between English and Arabic.
  /// Uses AI API if [apiKey] is provided; otherwise uses Google Translate web endpoint.
  static Future<String> translateText({
    required String text,
    required bool toArabic,
    required AiProvider provider,
    required String apiKey,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return '';

    if (apiKey.trim().isNotEmpty) {
      try {
        final target = toArabic ? 'العربية' : 'English';
        final prompt =
            'Translate the following educational text accurately into $target. Return ONLY the translation without extra commentary:\n\n$trimmed';
        return await _generateText(
          prompt: prompt,
          provider: provider,
          apiKey: apiKey,
        );
      } catch (_) {
        // Fallback to web translate below
      }
    }

    // Free online fallback via translate.googleapis.com
    final sl = toArabic ? 'en' : 'ar';
    final tl = toArabic ? 'ar' : 'en';
    final uri = Uri.https('translate.googleapis.com', '/translate_a/single', {
      'client': 'gtx',
      'sl': sl,
      'tl': tl,
      'dt': 't',
      'q': trimmed,
    });

    final resp = await http.get(uri).timeout(const Duration(seconds: 12));
    if (resp.statusCode == 200) {
      final decoded = jsonDecode(resp.body);
      if (decoded is List && decoded.isNotEmpty && decoded[0] is List) {
        final buffer = StringBuffer();
        for (final part in decoded[0] as List) {
          if (part is List && part.isNotEmpty && part[0] != null) {
            buffer.write(part[0].toString());
          }
        }
        final out = buffer.toString().trim();
        if (out.isNotEmpty) return out;
      }
    }
    throw Exception('تعذر الترجمة — تأكد من الاتصال بالإنترنت أو مفتاح الـ API');
  }

  /// Chatbot turn with optional [contextText] (from PDF / lecture).
  static Future<String> chat({
    required List<ChatMessage> history,
    required String userMessage,
    String? contextText,
    required AiProvider provider,
    required String apiKey,
  }) async {
    final key = _resolveKey(apiKey, provider);
    if (key.trim().isEmpty) {
      return _offlineChatFallback(userMessage, contextText);
    }

    final contextSnippet = (contextText != null && contextText.trim().isNotEmpty)
        ? '\n\nسياق المحاضرة/الـ PDF الحالي (استخدمه للإجابة بدقة):\n${contextText.length > 6000 ? contextText.substring(0, 6000) : contextText}'
        : '';

    final systemPrompt =
        'أنت شات بوت تعليمي ذكي داخل تطبيق مُذاكِر (Muzaker). ساعد الطالب في فهم المحاضرات والملفات، واشرح الأجزاء الصعبة بأسلوب مبسط وبالعربية أو الإنجليزية حسب سؤاله.$contextSnippet';

    if (provider == AiProvider.gemini) {
      return _callGeminiChat(
        systemPrompt: systemPrompt,
        history: history,
        userMessage: userMessage,
        apiKey: key.trim(),
      );
    } else {
      return _callOpenAiChat(
        systemPrompt: systemPrompt,
        history: history,
        userMessage: userMessage,
        apiKey: key.trim(),
      );
    }
  }

  /// Google Lens-like image analysis (OCR + translation + concise summary) via Vision AI.
  static Future<String> analyzeImageWithVision({
    required Uint8List imageBytes,
    required AiProvider provider,
    required String apiKey,
    bool translateToArabic = true,
  }) async {
    final key = _resolveKey(apiKey, provider);
    if (key.trim().isEmpty) {
      throw Exception('تحليل الصور يتطلب اتصالاً بالإنترنت');
    }

    final encoded = base64Encode(imageBytes);
    final prompt = translateToArabic
        ? 'استخرج كل النص الموجود في هذه الصورة بدقة، ثم إذا كان بالإنجليزية ترجمه للعربية، وبعدها قدّم ملخصاً مفيداً ومختصراً لأهم النقاط للمذاكرة.'
        : 'Extract all text from this image accurately, then provide a concise and useful study summary of the key points.';

    if (provider == AiProvider.gemini) {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent?key=${key.trim()}',
      );
      final body = jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt},
              {
                'inline_data': {
                  'mime_type': 'image/jpeg',
                  'data': encoded,
                }
              }
            ]
          }
        ]
      });
      final resp = await http
          .post(uri, headers: {'Content-Type': 'application/json'}, body: body)
          .timeout(const Duration(seconds: 35));
      return _parseGeminiResponse(resp);
    } else {
      final uri = Uri.parse('https://api.openai.com/v1/chat/completions');
      final body = jsonEncode({
        'model': 'gpt-4o-mini',
        'messages': [
          {
            'role': 'user',
            'content': [
              {'type': 'text', 'text': prompt},
              {
                'type': 'image_url',
                'image_url': {'url': 'data:image/jpeg;base64,$encoded'}
              }
            ]
          }
        ],
        'max_tokens': 1200,
      });
      final resp = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${key.trim()}',
            },
            body: body,
          )
          .timeout(const Duration(seconds: 35));
      return _parseOpenAiResponse(resp);
    }
  }

  static Future<String> _generateText({
    required String prompt,
    required AiProvider provider,
    required String apiKey,
  }) async {
    final key = _resolveKey(apiKey, provider);
    if (key.trim().isEmpty) {
      throw Exception('لم يتم ضبط مفتاح API');
    }

    if (provider == AiProvider.gemini) {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent?key=${key.trim()}',
      );
      final body = jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt}
            ]
          }
        ]
      });
      final resp = await http
          .post(uri, headers: {'Content-Type': 'application/json'}, body: body)
          .timeout(const Duration(seconds: 30));
      return _parseGeminiResponse(resp);
    } else {
      final uri = Uri.parse('https://api.openai.com/v1/chat/completions');
      final body = jsonEncode({
        'model': 'gpt-4o-mini',
        'messages': [
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.5,
      });
      final resp = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${key.trim()}',
            },
            body: body,
          )
          .timeout(const Duration(seconds: 30));
      return _parseOpenAiResponse(resp);
    }
  }

  static Future<String> _callGeminiChat({
    required String systemPrompt,
    required List<ChatMessage> history,
    required String userMessage,
    required String apiKey,
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent?key=$apiKey',
    );
    final contents = <Map<String, dynamic>>[];
    for (final m in history.take(12)) {
      contents.add({
        'role': m.role == 'assistant' ? 'model' : 'user',
        'parts': [
          {'text': m.text}
        ],
      });
    }
    contents.add({
      'role': 'user',
      'parts': [
        {'text': userMessage}
      ],
    });

    final body = jsonEncode({
      'system_instruction': {
        'parts': [
          {'text': systemPrompt}
        ]
      },
      'contents': contents,
    });

    final resp = await http
        .post(uri, headers: {'Content-Type': 'application/json'}, body: body)
        .timeout(const Duration(seconds: 30));
    return _parseGeminiResponse(resp);
  }

  static Future<String> _callOpenAiChat({
    required String systemPrompt,
    required List<ChatMessage> history,
    required String userMessage,
    required String apiKey,
  }) async {
    final uri = Uri.parse('https://api.openai.com/v1/chat/completions');
    final messages = <Map<String, String>>[
      {'role': 'system', 'content': systemPrompt},
      for (final m in history.take(12))
        {'role': m.role == 'assistant' ? 'assistant' : 'user', 'content': m.text},
      {'role': 'user', 'content': userMessage},
    ];
    final body = jsonEncode({
      'model': 'gpt-4o-mini',
      'messages': messages,
      'temperature': 0.6,
    });

    final resp = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
          body: body,
        )
        .timeout(const Duration(seconds: 30));
    return _parseOpenAiResponse(resp);
  }

  static String _parseGeminiResponse(http.Response resp) {
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode != 200) {
      throw Exception('تعذر الاتصال بالمساعد الذكي حالياً، حاول مرة أخرى');
    }
    final candidates = data['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) {
      throw Exception('لم يتم استلام رد، حاول مرة أخرى');
    }
    final parts = candidates[0]['content']?['parts'] as List?;
    final text = parts?.map((p) => p['text'] ?? '').join('\n').trim() ?? '';
    if (text.isEmpty) throw Exception('تم استلام رد فارغ، حاول مرة أخرى');
    return text;
  }

  static String _parseOpenAiResponse(http.Response resp) {
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode != 200) {
      throw Exception('تعذر الاتصال بالمساعد الذكي حالياً، حاول مرة أخرى');
    }
    final choices = data['choices'] as List?;
    if (choices == null || choices.isEmpty) {
      throw Exception('لم يتم استلام رد، حاول مرة أخرى');
    }
    final text =
        (choices[0]['message']?['content'] as String? ?? '').trim();
    if (text.isEmpty) throw Exception('تم استلام رد فارغ، حاول مرة أخرى');
    return text;
  }

  static String _offlineChatFallback(String userMessage, String? contextText) {
    final hasCtx = contextText != null && contextText.trim().isNotEmpty;
    if (!hasCtx) {
      return '🤖 أهلاً بك في شات بوت مُذاكِر!\n\nارفع ملف PDF أو الصق نص محاضرتك في شاشة التحليل، وسأساعدك في تلخيصه وشرح أي جزء غير واضح فوراً!';
    }
    final lines = contextText
        .split(RegExp(r'[.!؟\n]+'))
        .map((s) => s.trim())
        .where((s) => s.length > 15)
        .toList();
    final qWords = userMessage
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 2)
        .toSet();
    final matched = lines.where((line) {
      final lower = line.toLowerCase();
      return qWords.any((w) => lower.contains(w));
    }).take(3).toList();

    if (matched.isNotEmpty) {
      return '📌 بناءً على النص المحلَّل:\n\n• ${matched.join('\n• ')}';
    }
    return '📄 لديّ سياق النص (${lines.length} جملة). اسألني عن أي مصطلح أو فكرة داخل النص وسأبحث لك عنها فوراً!';
  }
}
