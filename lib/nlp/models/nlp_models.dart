// nlp_models.dart
// Data models for Muzaker's bilingual on-device NLP pipeline
// نماذج البيانات لمحرك المعالجة اللغوية الطبيعية في مُذاكِر

/// Supported language detection outcomes for analyzed text.
enum ScriptLanguage { arabic, english, mixed }

/// Spaced-repetition self-rating for a generated flashcard.
enum CardRating { unrated, hard, good, mastered }

/// Configuration flags controlling which NLP tasks execute during analysis.
class NlpOptions {
  const NlpOptions({
    this.maxSummarySentences = 3,
    this.maxKeywords = 8,
    this.maxFlashcards = 8,
    this.maxQuizQuestions = 5,
    this.enableSummary = true,
    this.enableKeywords = true,
    this.enableFlashcards = true,
    this.enableQuiz = true,
  });

  final int maxSummarySentences;
  final int maxKeywords;
  final int maxFlashcards;
  final int maxQuizQuestions;
  final bool enableSummary;
  final bool enableKeywords;
  final bool enableFlashcards;
  final bool enableQuiz;

  // ── Aliases used by NLP modules ───────────────────────────────────────────
  int get maxClozeQuestions => maxQuizQuestions;
  bool get includeTfIdf => enableKeywords;
  bool get includeTextRank => enableSummary;
  bool get includeFlashcards => enableFlashcards;
  bool get includeCloze => enableQuiz;

  NlpOptions copyWith({
    int? maxSummarySentences,
    int? maxKeywords,
    int? maxFlashcards,
    int? maxQuizQuestions,
    bool? enableSummary,
    bool? enableKeywords,
    bool? enableFlashcards,
    bool? enableQuiz,
  }) {
    return NlpOptions(
      maxSummarySentences: maxSummarySentences ?? this.maxSummarySentences,
      maxKeywords: maxKeywords ?? this.maxKeywords,
      maxFlashcards: maxFlashcards ?? this.maxFlashcards,
      maxQuizQuestions: maxQuizQuestions ?? this.maxQuizQuestions,
      enableSummary: enableSummary ?? this.enableSummary,
      enableKeywords: enableKeywords ?? this.enableKeywords,
      enableFlashcards: enableFlashcards ?? this.enableFlashcards,
      enableQuiz: enableQuiz ?? this.enableQuiz,
    );
  }
}

/// Extracted keyword or keyphrase ranked by TF-IDF relevance.
class KeywordScore {
  const KeywordScore({
    required this.keyword,
    required this.score,
    required this.isArabic,
    this.stem = '',
    this.frequency = 1,
  });

  final String keyword;
  final double score;
  final bool isArabic;
  final String stem;
  final int frequency;

  /// Convenience alias for callers expecting [term].
  String get term => keyword;
}

/// Sentence extracted and scored by the TextRank summarizer.
class ScoredSentence {
  const ScoredSentence({
    required this.sentence,
    required this.score,
    required this.originalIndex,
  });

  final String sentence;
  final double score;
  final int originalIndex;

  /// Convenience aliases for UI screens.
  String get text => sentence;
  int get index => originalIndex;
}

/// Study flashcard automatically synthesized from lecture definitions and concepts.
class FlashcardItem {
  const FlashcardItem({
    required this.id,
    required this.question,
    required this.answer,
    required this.sourceQuote,
    required this.keyword,
    bool? isArabic,
    this.rating = CardRating.unrated,
  }) : _isArabicOverride = isArabic;

  final String id;
  final String question;
  final String answer;
  final String sourceQuote;
  final String keyword;
  final bool? _isArabicOverride;
  final CardRating rating;

  static final RegExp _arabicChars = RegExp(r'[\u0600-\u06FF]');

  bool get isArabic =>
      _isArabicOverride ?? _arabicChars.hasMatch('$question $answer');
  String get sourceSentence => sourceQuote;
  String get concept => keyword;

  FlashcardItem copyWith({
    String? id,
    String? question,
    String? answer,
    String? sourceQuote,
    String? keyword,
    bool? isArabic,
    CardRating? rating,
  }) {
    return FlashcardItem(
      id: id ?? this.id,
      question: question ?? this.question,
      answer: answer ?? this.answer,
      sourceQuote: sourceQuote ?? this.sourceQuote,
      keyword: keyword ?? this.keyword,
      isArabic: isArabic ?? _isArabicOverride,
      rating: rating ?? this.rating,
    );
  }
}

/// Type of generated quiz question.
enum QuestionType { mcq, trueFalse, essay }

/// Difficulty level for quiz questions (especially essay questions).
enum QuestionDifficulty { easy, medium, hard }

/// Cloze / True-False / Essay question generated from lecture text.
class ClozeQuestion {
  const ClozeQuestion({
    required this.id,
    required this.clozeText,
    required this.answer,
    required this.options,
    required this.correctOptionIndex,
    required this.sourceKeyword,
    this.explanation = '',
    this.type = QuestionType.mcq,
    this.difficulty = QuestionDifficulty.medium,
  });

  final String id;
  final String clozeText;
  final String answer;
  final List<String> options;
  final int correctOptionIndex;
  final String sourceKeyword;
  final String explanation;
  final QuestionType type;
  final QuestionDifficulty difficulty;

  // Aliases for UI consistency
  String get promptSentence => clozeText;
  String get correctAnswer => answer;
  int get correctIndex => correctOptionIndex;
  String get targetTerm => sourceKeyword;
}

/// Readability and linguistic complexity statistics for the analyzed text.
class ReadabilityMetrics {
  const ReadabilityMetrics({
    required this.score,
    required this.levelLabel,
    required this.avgSentenceLength,
    required this.lexicalDiversity,
    required this.estimatedMinutes,
    required this.script,
  });

  final int score;
  final String levelLabel;
  final double avgSentenceLength;
  final double lexicalDiversity;
  final double estimatedMinutes;
  final ScriptLanguage script;

  /// Alias kept for screen compatibility.
  ScriptLanguage get languageMix => script;
}

/// Transparent inspection log of each preprocessing stage in the NLP pipeline.
class PipelineTrace {
  const PipelineTrace({
    required this.sentenceCount,
    required this.rawTokenCount,
    required this.filteredTokenCount,
    required this.uniqueTermCount,
    required this.processingMs,
  });

  final int sentenceCount;
  final int rawTokenCount;
  final int filteredTokenCount;
  final int uniqueTermCount;
  final int processingMs;
}

/// Full output returned by [MuzakerNlpEngine.analyze].
class NlpAnalysisResult {
  const NlpAnalysisResult({
    required this.rawText,
    required this.suggestedTitle,
    required this.summary,
    required this.keywords,
    required this.flashcards,
    required this.clozeQuestions,
    required this.readability,
    required this.trace,
  });

  final String rawText;
  final String suggestedTitle;
  final List<ScoredSentence> summary;
  final List<KeywordScore> keywords;
  final List<FlashcardItem> flashcards;
  final List<ClozeQuestion> clozeQuestions;
  final ReadabilityMetrics readability;
  final PipelineTrace trace;
}
