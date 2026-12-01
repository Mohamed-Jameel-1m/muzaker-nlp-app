// study_generator.dart
// Flashcard & Diverse Quiz generator (MCQ + True/False + Essay with Easy/Medium/Hard levels)
// مولّد البطاقات التعليمية والأسئلة المتنوعة (اختياري + صح/خطأ + مقالي بمستويات)

import '../models/nlp_models.dart';

class StudyGenerator {
  static final _arabicDefPatterns = RegExp(
    r'(هو|هي|هما|هم|يُعرَّف|يُعرَّفُ|يعني|تعني|يُقصد|المقصود|وهو|وهي|تُعرَّف)',
  );

  static final _englishDefPatterns = RegExp(
    r'\b(is|are|refers to|defined as|means|known as|called)\b',
    caseSensitive: false,
  );

  /// Generate flashcard items from sentences + extracted keywords.
  List<FlashcardItem> generateFlashcards(
    List<String> sentences,
    List<KeywordScore> keywords,
    NlpOptions options,
  ) {
    final List<FlashcardItem> cards = [];
    final int ts = DateTime.now().millisecondsSinceEpoch;

    for (int i = 0; i < sentences.length; i++) {
      final s = sentences[i];
      final isArabicSent = _hasArabic(s);

      final bool isDefinition = isArabicSent
          ? _arabicDefPatterns.hasMatch(s)
          : _englishDefPatterns.hasMatch(s);

      if (!isDefinition) continue;

      final kw = keywords.firstWhere(
        (k) => s.contains(k.keyword),
        orElse: () => keywords.isNotEmpty
            ? keywords.first
            : const KeywordScore(keyword: '', score: 0, isArabic: false),
      );

      if (kw.keyword.isEmpty) continue;

      final String question = isArabicSent
          ? 'ما هو ${kw.keyword}؟'
          : 'What is ${kw.keyword}?';

      cards.add(FlashcardItem(
        id: 'fc_${ts}_$i',
        question: question,
        answer: s.trim(),
        sourceQuote: s.trim(),
        keyword: kw.keyword,
      ));

      if (cards.length >= options.maxFlashcards) break;
    }

    if (cards.length < options.maxFlashcards) {
      final used = cards.map((c) => c.keyword).toSet();
      for (int ki = 0; ki < keywords.length; ki++) {
        if (cards.length >= options.maxFlashcards) break;
        final kw = keywords[ki];
        if (used.contains(kw.keyword)) continue;

        final String hostSentence = sentences.firstWhere(
          (s) => s.contains(kw.keyword),
          orElse: () => '',
        );
        if (hostSentence.isEmpty) continue;

        final isArabic = kw.isArabic;
        final String question = isArabic
            ? 'اشرح مفهوم "${kw.keyword}" بكلماتك'
            : 'Explain the concept of "${kw.keyword}"';

        cards.add(FlashcardItem(
          id: 'fc_${ts}_k$ki',
          question: question,
          answer: hostSentence.trim(),
          sourceQuote: hostSentence.trim(),
          keyword: kw.keyword,
        ));
        used.add(kw.keyword);
      }
    }

    return cards;
  }

  /// Generate diverse questions: MCQ (Cloze) + True/False + Essay (Easy/Medium/Hard).
  List<ClozeQuestion> generateCloze(
    List<String> sentences,
    List<KeywordScore> keywords,
    NlpOptions options,
  ) {
    final List<ClozeQuestion> questions = [];
    final int ts = DateTime.now().millisecondsSinceEpoch;
    final Set<String> usedKeywords = {};

    // Ensure at least 5-7 diverse questions when text allows
    final int targetTotal = options.maxClozeQuestions.clamp(3, 12);

    for (int ki = 0; ki < keywords.length; ki++) {
      if (questions.length >= targetTotal) break;

      final kw = keywords[ki];
      if (usedKeywords.contains(kw.keyword)) continue;

      final String hostSentence = sentences.firstWhere(
        (s) => s.contains(kw.keyword) && s.trim().split(' ').length > 4,
        orElse: () => '',
      );
      if (hostSentence.isEmpty) continue;

      final int slot = questions.length % 3;

      if (slot == 1 && keywords.length >= 2) {
        // ── True / False Question ─────────────────────────────────────────
        final bool makeTrue = (questions.length % 2 == 1);
        String statement = hostSentence.trim();
        String explanation = hostSentence.trim();
        if (!makeTrue) {
          final swapKw = keywords.firstWhere(
            (k) => k.keyword != kw.keyword && k.isArabic == kw.isArabic,
            orElse: () => kw,
          );
          if (swapKw.keyword != kw.keyword) {
            statement = statement.replaceFirst(kw.keyword, swapKw.keyword);
            explanation = kw.isArabic
                ? 'العبارة خاطئة — الكلمة الصحيحة هي "${kw.keyword}": $hostSentence'
                : 'False — the correct term is "${kw.keyword}": $hostSentence';
          }
        }
        final bool isTrueStatement = statement == hostSentence.trim();
        final opts = kw.isArabic ? ['صح ✓', 'خطأ ✗'] : ['True ✓', 'False ✗'];
        questions.add(ClozeQuestion(
          id: 'tf_${ts}_$ki',
          clozeText: statement,
          answer: isTrueStatement ? opts[0] : opts[1],
          options: opts,
          correctOptionIndex: isTrueStatement ? 0 : 1,
          sourceKeyword: kw.keyword,
          explanation: explanation,
          type: QuestionType.trueFalse,
          difficulty: QuestionDifficulty.easy,
        ));
      } else if (slot == 2) {
        // ── Essay Question (Easy / Medium / Hard) ─────────────────────────
        final essayCount =
            questions.where((q) => q.type == QuestionType.essay).length;
        final QuestionDifficulty diff = essayCount % 3 == 0
            ? QuestionDifficulty.easy
            : (essayCount % 3 == 1
                ? QuestionDifficulty.medium
                : QuestionDifficulty.hard);

        final String prompt = _buildEssayPrompt(kw, diff);
        questions.add(ClozeQuestion(
          id: 'es_${ts}_$ki',
          clozeText: prompt,
          answer: hostSentence.trim(),
          options: const [],
          correctOptionIndex: 0,
          sourceKeyword: kw.keyword,
          explanation: hostSentence.trim(),
          type: QuestionType.essay,
          difficulty: diff,
        ));
      } else {
        // ── Multiple Choice (Cloze) ───────────────────────────────────────
        final String clozeText =
            hostSentence.replaceFirst(kw.keyword, '[ ______ ]');

        final List<String> distractors = keywords
            .where((k) =>
                k.keyword != kw.keyword &&
                k.isArabic == kw.isArabic &&
                k.keyword.isNotEmpty)
            .take(3)
            .map((k) => k.keyword)
            .toList();

        final List<String> arabicPad = ['المعرفة', 'النظام', 'الأسلوب', 'العملية'];
        final List<String> englishPad = ['system', 'method', 'process', 'concept'];
        final List<String> pad = kw.isArabic ? arabicPad : englishPad;
        int pi = 0;
        while (distractors.length < 3 && pi < pad.length) {
          if (!distractors.contains(pad[pi]) && pad[pi] != kw.keyword) {
            distractors.add(pad[pi]);
          }
          pi++;
        }

        final List<String> options4 = [kw.keyword, ...distractors.take(3)];
        options4.shuffle();
        final int correctIndex = options4.indexOf(kw.keyword);

        questions.add(ClozeQuestion(
          id: 'cq_${ts}_$ki',
          clozeText: clozeText,
          answer: kw.keyword,
          options: options4,
          correctOptionIndex: correctIndex,
          sourceKeyword: kw.keyword,
          explanation: hostSentence.trim(),
          type: QuestionType.mcq,
          difficulty: QuestionDifficulty.medium,
        ));
      }

      usedKeywords.add(kw.keyword);
    }

    return questions;
  }

  String _buildEssayPrompt(KeywordScore kw, QuestionDifficulty diff) {
    if (kw.isArabic) {
      switch (diff) {
        case QuestionDifficulty.easy:
          return 'عرّف بإيجاز مفهوم "${kw.keyword}" كما ورد في النص.';
        case QuestionDifficulty.medium:
          return 'اشرح دور وأهمية "${kw.keyword}" في سياق الموضوع.';
        case QuestionDifficulty.hard:
          return 'حلّل العلاقة بين "${kw.keyword}" وبقية المفاهيم الأساسية في النص مع ذكر التفاصيل.';
      }
    } else {
      switch (diff) {
        case QuestionDifficulty.easy:
          return 'Briefly define "${kw.keyword}" based on the text.';
        case QuestionDifficulty.medium:
          return 'Explain the role and importance of "${kw.keyword}" in this context.';
        case QuestionDifficulty.hard:
          return 'Analyze in detail how "${kw.keyword}" connects to the core concepts in the lecture.';
      }
    }
  }

  bool _hasArabic(String s) => RegExp(r'[\u0600-\u06FF]').hasMatch(s);
}
