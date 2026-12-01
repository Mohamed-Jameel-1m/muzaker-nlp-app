// storage_service.dart
// Local persistence using SharedPreferences for decks, quiz history, user profile & settings
// خدمة الحفظ المحلي للبيانات والإعدادات وتسجيل الدخول لمرة واحدة

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../models/study_deck.dart';
import '../nlp/models/nlp_models.dart';
import 'ai_service.dart';

class UserProfile {
  final String name;
  final String email;
  final String grade;
  final bool isRegistered;
  final String? profileImagePath;

  const UserProfile({
    this.name = '',
    this.email = '',
    this.grade = '',
    this.isRegistered = false,
    this.profileImagePath,
  });

  UserProfile copyWith({
    String? name,
    String? email,
    String? grade,
    bool? isRegistered,
    String? profileImagePath,
  }) =>
      UserProfile(
        name: name ?? this.name,
        email: email ?? this.email,
        grade: grade ?? this.grade,
        isRegistered: isRegistered ?? this.isRegistered,
        profileImagePath: profileImagePath ?? this.profileImagePath,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'grade': grade,
        'isRegistered': isRegistered,
        'profileImagePath': profileImagePath,
      };

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        name: j['name'] as String? ?? '',
        email: j['email'] as String? ?? '',
        grade: j['grade'] as String? ?? '',
        isRegistered: j['isRegistered'] as bool? ?? false,
        profileImagePath: j['profileImagePath'] as String?,
      );
}

class QuizAttempt {
  final String id;
  final String deckTitle;
  final int score;
  final int total;
  final DateTime date;

  const QuizAttempt({
    required this.id,
    required this.deckTitle,
    required this.score,
    required this.total,
    required this.date,
  });

  int get percent => total == 0 ? 0 : ((score / total) * 100).round();

  Map<String, dynamic> toJson() => {
        'id': id,
        'deckTitle': deckTitle,
        'score': score,
        'total': total,
        'date': date.toIso8601String(),
      };

  factory QuizAttempt.fromJson(Map<String, dynamic> j) => QuizAttempt(
        id: j['id'] as String? ?? '',
        deckTitle: j['deckTitle'] as String? ?? '',
        score: j['score'] as int? ?? 0,
        total: j['total'] as int? ?? 0,
        date: DateTime.tryParse(j['date'] as String? ?? '') ?? DateTime.now(),
      );
}

class AppSettingsData {
  final bool isDarkMode;
  final String languageCode; // 'ar' | 'en'
  final String geminiApiKey;
  final String openaiApiKey;
  final AiProvider preferredAiProvider;

  const AppSettingsData({
    this.isDarkMode = false,
    this.languageCode = 'ar',
    this.geminiApiKey = '',
    this.openaiApiKey = '',
    this.preferredAiProvider = AiProvider.gemini,
  });

  String get activeApiKey {
    final userKey = preferredAiProvider == AiProvider.gemini
        ? geminiApiKey
        : openaiApiKey;
    if (userKey.isNotEmpty) return userKey;
    return preferredAiProvider == AiProvider.gemini
        ? AppConfig.geminiApiKey
        : AppConfig.openaiApiKey;
  }

  AppSettingsData copyWith({
    bool? isDarkMode,
    String? languageCode,
    String? geminiApiKey,
    String? openaiApiKey,
    AiProvider? preferredAiProvider,
  }) =>
      AppSettingsData(
        isDarkMode: isDarkMode ?? this.isDarkMode,
        languageCode: languageCode ?? this.languageCode,
        geminiApiKey: geminiApiKey ?? this.geminiApiKey,
        openaiApiKey: openaiApiKey ?? this.openaiApiKey,
        preferredAiProvider: preferredAiProvider ?? this.preferredAiProvider,
      );

  Map<String, dynamic> toJson() => {
        'isDarkMode': isDarkMode,
        'languageCode': languageCode,
        'geminiApiKey': geminiApiKey,
        'openaiApiKey': openaiApiKey,
        'preferredAiProvider': preferredAiProvider.name,
      };

  factory AppSettingsData.fromJson(Map<String, dynamic> j) => AppSettingsData(
        isDarkMode: j['isDarkMode'] as bool? ?? false,
        languageCode: j['languageCode'] as String? ?? 'ar',
        geminiApiKey: j['geminiApiKey'] as String? ?? '',
        openaiApiKey: j['openaiApiKey'] as String? ?? '',
        preferredAiProvider: (j['preferredAiProvider'] as String?) == 'openai'
            ? AiProvider.openai
            : AiProvider.gemini,
      );
}

class StorageService {
  StorageService._();

  static const _kDecksKey = 'muzaker_decks_v1';
  static const _kHistoryKey = 'muzaker_quiz_history_v1';
  static const _kProfileKey = 'muzaker_user_profile_v1';
  static const _kSettingsKey = 'muzaker_settings_v1';

  // ── Decks ──────────────────────────────────────────────────────────────────
  static Future<List<StudyDeck>?> loadDecks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kDecksKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => _deckFromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveDecks(List<StudyDeck> decks) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(decks.map(_deckToJson).toList());
    await prefs.setString(_kDecksKey, encoded);
  }

  // ── Quiz History ───────────────────────────────────────────────────────────
  static Future<List<QuizAttempt>> loadQuizHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kHistoryKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => QuizAttempt.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveQuizHistory(List<QuizAttempt> history) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(history.map((e) => e.toJson()).toList());
    await prefs.setString(_kHistoryKey, encoded);
  }

  // ── User Profile ───────────────────────────────────────────────────────────
  static Future<UserProfile> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kProfileKey);
    if (raw == null || raw.isEmpty) return const UserProfile();
    try {
      return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const UserProfile();
    }
  }

  static Future<void> saveProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kProfileKey, jsonEncode(profile.toJson()));
  }

  // ── Settings ───────────────────────────────────────────────────────────────
  static Future<AppSettingsData> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kSettingsKey);
    if (raw == null || raw.isEmpty) return const AppSettingsData();
    try {
      return AppSettingsData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AppSettingsData();
    }
  }

  static Future<void> saveSettings(AppSettingsData settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSettingsKey, jsonEncode(settings.toJson()));
  }

  // ── Serialization helpers for StudyDeck ────────────────────────────────────
  static Map<String, dynamic> _deckToJson(StudyDeck d) => {
        'id': d.id,
        'title': d.title,
        'meta': d.meta,
        'masteryPercent': d.masteryPercent,
        'createdAt': d.createdAt.toIso8601String(),
        'flashcards': d.flashcards
            .map((f) => {
                  'id': f.id,
                  'question': f.question,
                  'answer': f.answer,
                  'sourceQuote': f.sourceQuote,
                  'keyword': f.keyword,
                  'isArabic': f.isArabic,
                  'rating': f.rating.name,
                })
            .toList(),
        'quizQuestions': d.quizQuestions
            .map((q) => {
                  'id': q.id,
                  'clozeText': q.clozeText,
                  'answer': q.answer,
                  'options': q.options,
                  'correctOptionIndex': q.correctOptionIndex,
                  'sourceKeyword': q.sourceKeyword,
                  'explanation': q.explanation,
                })
            .toList(),
        'keywords': d.keywords
            .map((k) => {
                  'keyword': k.keyword,
                  'score': k.score,
                  'isArabic': k.isArabic,
                  'stem': k.stem,
                  'frequency': k.frequency,
                })
            .toList(),
        'summary': d.summary
            .map((s) => {
                  'sentence': s.sentence,
                  'score': s.score,
                  'originalIndex': s.originalIndex,
                })
            .toList(),
      };

  static StudyDeck _deckFromJson(Map<String, dynamic> j) => StudyDeck(
        id: j['id'] as String? ?? '',
        title: j['title'] as String? ?? '',
        meta: j['meta'] as String? ?? '',
        masteryPercent: (j['masteryPercent'] as num?)?.toDouble() ?? 0.0,
        createdAt:
            DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
        flashcards: ((j['flashcards'] as List?) ?? []).map((e) {
          final m = e as Map<String, dynamic>;
          return FlashcardItem(
            id: m['id'] as String? ?? '',
            question: m['question'] as String? ?? '',
            answer: m['answer'] as String? ?? '',
            sourceQuote: m['sourceQuote'] as String? ?? '',
            keyword: m['keyword'] as String? ?? '',
            isArabic: m['isArabic'] as bool?,
            rating: CardRating.values.firstWhere(
              (r) => r.name == m['rating'],
              orElse: () => CardRating.unrated,
            ),
          );
        }).toList(),
        quizQuestions: ((j['quizQuestions'] as List?) ?? []).map((e) {
          final m = e as Map<String, dynamic>;
          return ClozeQuestion(
            id: m['id'] as String? ?? '',
            clozeText: m['clozeText'] as String? ?? '',
            answer: m['answer'] as String? ?? '',
            options: ((m['options'] as List?) ?? [])
                .map((x) => x.toString())
                .toList(),
            correctOptionIndex: m['correctOptionIndex'] as int? ?? 0,
            sourceKeyword: m['sourceKeyword'] as String? ?? '',
            explanation: m['explanation'] as String? ?? '',
          );
        }).toList(),
        keywords: ((j['keywords'] as List?) ?? []).map((e) {
          final m = e as Map<String, dynamic>;
          return KeywordScore(
            keyword: m['keyword'] as String? ?? '',
            score: (m['score'] as num?)?.toDouble() ?? 0.0,
            isArabic: m['isArabic'] as bool? ?? false,
            stem: m['stem'] as String? ?? '',
            frequency: m['frequency'] as int? ?? 1,
          );
        }).toList(),
        summary: ((j['summary'] as List?) ?? []).map((e) {
          final m = e as Map<String, dynamic>;
          return ScoredSentence(
            sentence: m['sentence'] as String? ?? '',
            score: (m['score'] as num?)?.toDouble() ?? 0.0,
            originalIndex: m['originalIndex'] as int? ?? 0,
          );
        }).toList(),
      );
}
