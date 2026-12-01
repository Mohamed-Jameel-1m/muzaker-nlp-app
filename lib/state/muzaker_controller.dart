// muzaker_controller.dart
// App state management using ChangeNotifier with persistence, AI, TTS, and Settings
// إدارة حالة التطبيق مع الحفظ المحلي والذكاء الاصطناعي والإعدادات

import 'package:flutter/foundation.dart';
import '../nlp/models/nlp_models.dart';
import '../nlp/muzaker_nlp_engine.dart';
import '../nlp/preprocessing/tokenizer.dart';
import '../models/study_deck.dart';
import '../services/ai_service.dart';
import '../services/storage_service.dart';

class MuzakerController extends ChangeNotifier {
  MuzakerController() {
    Future.microtask(_loadPersisted);
  }

  // ── Core State ──────────────────────────────────────────────────────────────
  List<StudyDeck> _decks = _initialDecks();
  List<QuizAttempt> _quizHistory = [];
  UserProfile _userProfile = const UserProfile();
  AppSettingsData _settings = const AppSettingsData();

  bool _isAnalyzing = false;
  NlpAnalysisResult? _currentResult;
  String _inputText = '';
  NlpOptions _options = const NlpOptions();
  int _currentNavIndex = 0;
  String? _errorMessage;

  // ── AI Summary & Chatbot State ──────────────────────────────────────────────
  SummaryLevel _summaryLevel = SummaryLevel.medium;
  String? _aiSummary;
  bool _isAiSummarizing = false;
  String? _aiSummaryError;

  final List<ChatMessage> _chatMessages = [];
  bool _isChatLoading = false;

  // ── Getters ─────────────────────────────────────────────────────────────────
  List<StudyDeck> get decks => List.unmodifiable(_decks);
  List<QuizAttempt> get quizHistory => List.unmodifiable(_quizHistory);
  UserProfile get userProfile => _userProfile;
  AppSettingsData get settings => _settings;

  bool get isDarkMode => _settings.isDarkMode;
  String get languageCode => _settings.languageCode;
  bool get isArabicUi => _settings.languageCode == 'ar';

  bool get isAnalyzing => _isAnalyzing;
  NlpAnalysisResult? get currentResult => _currentResult;
  String get inputText => _inputText;
  NlpOptions get options => _options;
  int get currentNavIndex => _currentNavIndex;
  String? get errorMessage => _errorMessage;
  bool get hasResult => _currentResult != null;

  SummaryLevel get summaryLevel => _summaryLevel;
  String? get aiSummary => _aiSummary;
  bool get isAiSummarizing => _isAiSummarizing;
  String? get aiSummaryError => _aiSummaryError;

  List<ChatMessage> get chatMessages => List.unmodifiable(_chatMessages);
  bool get isChatLoading => _isChatLoading;

  // ── Persistence Bootstrap ───────────────────────────────────────────────────
  Future<void> _loadPersisted() async {
    try {
      final loadedDecks = await StorageService.loadDecks();
      if (loadedDecks != null) {
        _decks = loadedDecks;
      }
      _quizHistory = await StorageService.loadQuizHistory();
      _userProfile = await StorageService.loadProfile();
      _settings = await StorageService.loadSettings();
      notifyListeners();
    } catch (e) {
      debugPrint('Storage load warning: $e');
    }
  }

  // ── Input & Options ─────────────────────────────────────────────────────────
  void setInputText(String text) {
    _inputText = text;
    _errorMessage = null;
    notifyListeners();
  }

  void setOptions(NlpOptions opts) {
    _options = opts;
    notifyListeners();
  }

  void setNavIndex(int index) {
    _currentNavIndex = index;
    notifyListeners();
  }

  void setSummaryLevel(SummaryLevel level) {
    _summaryLevel = level;
    final sentences = level == SummaryLevel.easy
        ? 2
        : (level == SummaryLevel.medium ? 4 : 7);
    _options = _options.copyWith(maxSummarySentences: sentences);
    notifyListeners();
  }

  // ── Settings & User Profile ─────────────────────────────────────────────────
  Future<void> updateSettings(AppSettingsData newSettings) async {
    _settings = newSettings;
    notifyListeners();
    await StorageService.saveSettings(newSettings);
  }

  Future<void> saveUserProfile(UserProfile profile) async {
    _userProfile = profile;
    notifyListeners();
    await StorageService.saveProfile(profile);
  }

  /// Scales summary, keyword, flashcard, and quiz counts based on text length.
  NlpOptions _scaledOptionsForText(String text, SummaryLevel level) {
    final sentenceCount = BilingualTokenizer.splitSentences(text).length;
    final int summaryCount;
    final int keywordsCount;
    final int cardsCount;
    final int quizCount;

    if (sentenceCount > 50) {
      summaryCount = level == SummaryLevel.easy
          ? 8
          : (level == SummaryLevel.medium ? 14 : 22);
      keywordsCount = 18;
      cardsCount = 18;
      quizCount = 15;
    } else if (sentenceCount >= 15) {
      summaryCount = level == SummaryLevel.easy
          ? 5
          : (level == SummaryLevel.medium ? 9 : 14);
      keywordsCount = 12;
      cardsCount = 12;
      quizCount = 9;
    } else {
      summaryCount = level == SummaryLevel.easy
          ? 3
          : (level == SummaryLevel.medium ? 5 : 7);
      keywordsCount = 8;
      cardsCount = 6;
      quizCount = 5;
    }

    return _options.copyWith(
      maxSummarySentences: summaryCount,
      maxKeywords: keywordsCount,
      maxFlashcards: cardsCount,
      maxQuizQuestions: quizCount,
    );
  }

  // ── NLP Analysis ────────────────────────────────────────────────────────────
  Future<void> analyzeText() async {
    if (_inputText.trim().length < 20) {
      _errorMessage = isArabicUi
          ? 'الرجاء إدخال نص أطول (20 حرف على الأقل)'
          : 'Please enter a longer text (at least 20 characters)';
      notifyListeners();
      return;
    }

    _isAnalyzing = true;
    _errorMessage = null;
    _aiSummary = null;
    _aiSummaryError = null;
    notifyListeners();

    try {
      await Future.delayed(const Duration(milliseconds: 50));
      final scaled = _scaledOptionsForText(_inputText, _summaryLevel);
      _options = scaled;
      _currentResult = MuzakerNlpEngine.analyze(_inputText, options: scaled);
    } catch (e, stackTrace) {
      _errorMessage = 'خطأ في التحليل · Analysis error: $e';
      debugPrint('MuzakerNlpEngine error: $e\n$stackTrace');
    } finally {
      _isAnalyzing = false;
      notifyListeners();
    }
  }

  /// Generates an AI summary at [level] using Gemini or ChatGPT if API key is set,
  /// or generates a multi-level on-device summary if offline.
  Future<void> generateMultiLevelSummary(SummaryLevel level) async {
    setSummaryLevel(level);
    if (_inputText.trim().length < 20) return;

    _isAiSummarizing = true;
    _aiSummaryError = null;
    notifyListeners();

    try {
      final key = _settings.activeApiKey;
      if (key.trim().isNotEmpty) {
        _aiSummary = await AiService.summarizeWithAi(
          text: _inputText,
          level: level,
          provider: _settings.preferredAiProvider,
          apiKey: key,
          targetLang: _settings.languageCode,
        );
      } else {
        // On-device multi-level fallback
        final scaled = _scaledOptionsForText(_inputText, level);
        final res = MuzakerNlpEngine.analyze(
          _inputText,
          options: scaled,
        );
        _currentResult = res;
        final header = level == SummaryLevel.easy
            ? '🟢 ملخص مبسط (سهل):'
            : (level == SummaryLevel.medium
                ? '🟡 ملخص متوسط (نقاط أساسية):'
                : '🔴 ملخص تفصيلي (مستوى متقدم):');
        _aiSummary =
            '$header\n\n${res.summary.map((s) => '• ${s.sentence}').join('\n\n')}';
      }
    } catch (e) {
      _aiSummaryError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isAiSummarizing = false;
      notifyListeners();
    }
  }

  /// Translates any text (question/flashcard/summary) between EN & AR.
  Future<String> translateText(String text, {required bool toArabic}) {
    return AiService.translateText(
      text: text,
      toArabic: toArabic,
      provider: _settings.preferredAiProvider,
      apiKey: _settings.activeApiKey,
    );
  }

  // ── Chatbot ─────────────────────────────────────────────────────────────────
  Future<void> sendChatMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    _chatMessages.add(ChatMessage(role: 'user', text: trimmed));
    _isChatLoading = true;
    notifyListeners();

    try {
      final reply = await AiService.chat(
        history: _chatMessages,
        userMessage: trimmed,
        contextText: _inputText,
        provider: _settings.preferredAiProvider,
        apiKey: _settings.activeApiKey,
      );
      _chatMessages.add(ChatMessage(role: 'assistant', text: reply));
    } catch (e) {
      _chatMessages.add(
        ChatMessage(
          role: 'assistant',
          text: '⚠️ تعذر الاتصال: ${e.toString().replaceFirst('Exception: ', '')}',
        ),
      );
    } finally {
      _isChatLoading = false;
      notifyListeners();
    }
  }

  void clearChat() {
    _chatMessages.clear();
    notifyListeners();
  }

  // ── Deck Management (Persisted) ─────────────────────────────────────────────
  Future<void> saveAsDeck(String title) async {
    if (_currentResult == null) return;
    final r = _currentResult!;
    final deck = StudyDeck(
      id: 'deck_${DateTime.now().millisecondsSinceEpoch}',
      title: title.isNotEmpty ? title : r.suggestedTitle,
      meta: StudyDeck.buildMeta(r.flashcards.length, r.clozeQuestions.length),
      flashcards: r.flashcards,
      quizQuestions: r.clozeQuestions,
      keywords: r.keywords,
      summary: r.summary,
      masteryPercent: 0.0,
      createdAt: DateTime.now(),
      readability: r.readability,
    );
    _decks = [deck, ..._decks];
    notifyListeners();
    await StorageService.saveDecks(_decks);
  }

  Future<void> deleteDeck(String deckId) async {
    _decks = _decks.where((d) => d.id != deckId).toList();
    notifyListeners();
    await StorageService.saveDecks(_decks);
  }

  Future<void> deleteDecks(Set<String> deckIds) async {
    _decks = _decks.where((d) => !deckIds.contains(d.id)).toList();
    notifyListeners();
    await StorageService.saveDecks(_decks);
  }

  // ── Flashcard Rating (Persisted) ────────────────────────────────────────────
  Future<void> updateCardRating(
    String deckId,
    String cardId,
    CardRating rating,
  ) async {
    _decks = _decks.map((deck) {
      if (deck.id != deckId) return deck;
      final updatedCards = deck.flashcards.map((card) {
        if (card.id != cardId) return card;
        return card.copyWith(rating: rating);
      }).toList();
      final mastery = updatedCards.isEmpty
          ? 0.0
          : updatedCards
                  .where((c) => c.rating != CardRating.unrated)
                  .length /
              updatedCards.length;
      return deck.copyWith(
        flashcards: updatedCards,
        masteryPercent: mastery,
      );
    }).toList();
    notifyListeners();
    await StorageService.saveDecks(_decks);
  }

  // ── Quiz History (Persisted) ────────────────────────────────────────────────
  Future<void> addQuizAttempt(String deckTitle, int score, int total) async {
    final attempt = QuizAttempt(
      id: 'quiz_${DateTime.now().millisecondsSinceEpoch}',
      deckTitle: deckTitle,
      score: score,
      total: total,
      date: DateTime.now(),
    );
    _quizHistory = [attempt, ..._quizHistory.take(29)];
    notifyListeners();
    await StorageService.saveQuizHistory(_quizHistory);
  }

  Future<void> clearQuizHistory() async {
    _quizHistory = [];
    notifyListeners();
    await StorageService.saveQuizHistory(_quizHistory);
  }

  bool answerQuizQuestion(
    String deckId,
    String questionId,
    int selectedIndex,
  ) {
    final deck = _decks.firstWhere(
      (d) => d.id == deckId,
      orElse: () => throw StateError('Deck not found'),
    );
    final question = deck.quizQuestions.firstWhere(
      (q) => q.id == questionId,
      orElse: () => throw StateError('Question not found'),
    );
    return selectedIndex == question.correctOptionIndex;
  }

  // ── Preset text templates ───────────────────────────────────────────────────
  static const List<Map<String, String>> presetTemplates = [
    {
      'label': '🧪 تجريبي',
      'text':
          'الذكاء الاصطناعي هو فرع من علم الحاسوب يهتم بتطوير أنظمة قادرة على تنفيذ مهام تتطلب عادةً ذكاءً بشرياً. '
              'يشمل الذكاء الاصطناعي مجالات عدة مثل التعلم الآلي، ومعالجة اللغة الطبيعية، والرؤية الحاسوبية. '
              'يُعرَّف التعلم الآلي بأنه قدرة الآلة على التعلم من البيانات دون برمجة صريحة. '
              'تُستخدم هذه التقنيات في تطبيقات متعددة كالتعرف على الصور والترجمة الآلية.',
    },
    {
      'label': '🔬 علمي',
      'text':
          'Machine learning is a subset of artificial intelligence that enables systems to learn from data. '
              'Supervised learning uses labeled datasets to train models for classification and regression tasks. '
              'Neural networks are computing systems inspired by biological neural networks in human brains. '
              'Deep learning refers to neural networks with multiple hidden layers that can extract complex features.',
    },
    {
      'label': '📚 محاضرة',
      'text':
          'النظرية النسبية الخاصة هي نظرية فيزيائية وضعها ألبرت أينشتاين عام 1905. '
              'تقوم على مبدأين: ثبات سرعة الضوء في الفراغ، وتطابق قوانين الفيزياء في جميع الأطر المرجعية العطالية. '
              'المعادلة الشهيرة E=mc² تعني أن الطاقة تساوي الكتلة مضروبة في مربع سرعة الضوء. '
              'يُعرَّف الزمن المتمدد بأنه تباطؤ ساعة المتحرك نسبةً إلى الساكن.',
    },
  ];
}

List<StudyDeck> _initialDecks() {
  final ts = DateTime.now().millisecondsSinceEpoch;
  return [
    StudyDeck(
      id: 'demo_$ts',
      title: 'مقدمة في الذكاء الاصطناعي',
      meta: '5 بطاقة · 4 سؤال',
      flashcards: const [],
      quizQuestions: const [],
      keywords: const [],
      summary: const [],
      masteryPercent: 0.6,
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
    StudyDeck(
      id: 'demo2_$ts',
      title: 'Introduction to Machine Learning',
      meta: '8 بطاقة · 6 سؤال',
      flashcards: const [],
      quizQuestions: const [],
      keywords: const [],
      summary: const [],
      masteryPercent: 0.3,
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
  ];
}
