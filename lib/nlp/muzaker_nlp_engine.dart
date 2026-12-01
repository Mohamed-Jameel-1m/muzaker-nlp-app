// muzaker_nlp_engine.dart
// Main NLP orchestrator — ties together all preprocessing and algorithm stages
// المحرك الرئيسي للمعالجة اللغوية الطبيعية في تطبيق مُذاكِر

import 'models/nlp_models.dart';
import 'preprocessing/text_normalizer.dart';
import 'preprocessing/tokenizer.dart';
import 'preprocessing/stopwords.dart';
import 'preprocessing/stemmer.dart';
import 'algorithms/tfidf_extractor.dart';
import 'algorithms/textrank_summarizer.dart';
import 'algorithms/study_generator.dart';
import 'algorithms/readability_analyzer.dart';

class MuzakerNlpEngine {
  /// Run the complete NLP pipeline on [rawText].
  ///
  /// Pipeline steps:
  ///   1. Normalise Arabic diacritics / orthography
  ///   2. Split into sentences
  ///   3. Tokenise each sentence
  ///   4. Remove stop-words
  ///   5. Stem tokens (Arabic ISRI-inspired + English suffix rules)
  ///   6. TF-IDF keyword extraction
  ///   7. TextRank extractive summarisation
  ///   8. StudyGenerator — flashcards + cloze questions
  ///   9. Readability analysis
  ///  10. Pack into [NlpAnalysisResult]
  static NlpAnalysisResult analyze(
    String rawText, {
    NlpOptions options = const NlpOptions(),
  }) {
    final stopwatch = Stopwatch()..start();

    // ── Step 1 — Normalise ────────────────────────────────────────────────────
    // Strip Arabic diacritics/tatweel while keeping original letters intact
    // for readable summaries, flashcards, and exact sentence surface matching.
    final String normalised =
        TextNormalizer.stripArabicDiacritics(rawText);

    // ── Step 2 — Sentence split ───────────────────────────────────────────────
    final List<String> sentences = BilingualTokenizer.splitSentences(normalised);

    // ── Step 3 — Tokenise per sentence ────────────────────────────────────────
    final List<List<TokenItem>> rawTokens =
        BilingualTokenizer.tokenizeBySentence(sentences);

    // ── Step 4 — Remove stop-words ────────────────────────────────────────────
    final List<List<TokenItem>> filteredTokens = rawTokens
        .map((toks) =>
            toks.where((t) => !StopWords.isStopWord(t.normalized)).toList())
        .toList();

    // ── Step 5 — Stem tokens ──────────────────────────────────────────────────
    final List<List<TokenItem>> stemmedTokens = filteredTokens
        .map((toks) => toks
            .map((t) => t.copyWith(
                  stem: BilingualStemmer.stem(t.normalized, isArabic: t.isArabic),
                ))
            .toList())
        .toList();

    // ── Step 6 — TF-IDF keyword extraction ───────────────────────────────────
    final tfidf = TfIdfExtractor();
    final List<KeywordScore> keywords = options.includeTfIdf
        ? tfidf.extract(stemmedTokens, options)
        : const [];

    // ── Step 7 — TextRank summarisation ───────────────────────────────────────
    final summarizer = TextRankSummarizer();
    final List<ScoredSentence> summary = options.includeTextRank
        ? summarizer.summarize(sentences, stemmedTokens, options)
        : const [];

    // ── Step 8 — Study material ───────────────────────────────────────────────
    final generator = StudyGenerator();
    final List<FlashcardItem> flashcards = options.includeFlashcards
        ? generator.generateFlashcards(sentences, keywords, options)
        : const [];
    final List<ClozeQuestion> clozeQuestions = options.includeCloze
        ? generator.generateCloze(sentences, keywords, options)
        : const [];

    // ── Step 9 — Readability ──────────────────────────────────────────────────
    final readabilityAnalyzer = ReadabilityAnalyzer();
    final ReadabilityMetrics readability =
        readabilityAnalyzer.analyze(rawText, sentences, rawTokens);

    stopwatch.stop();

    // ── Step 10 — Build trace ─────────────────────────────────────────────────
    final trace = PipelineTrace(
      sentenceCount: sentences.length,
      rawTokenCount: rawTokens.fold(0, (s, t) => s + t.length),
      filteredTokenCount: filteredTokens.fold(0, (s, t) => s + t.length),
      uniqueTermCount: _countUnique(stemmedTokens),
      processingMs: stopwatch.elapsedMilliseconds,
    );

    // ── Suggest title from first sentence ─────────────────────────────────────
    final String suggestedTitle = sentences.isNotEmpty
        ? (sentences.first.length > 60
            ? '${sentences.first.substring(0, 60)}…'
            : sentences.first)
        : 'نص جديد · New Text';

    return NlpAnalysisResult(
      rawText: rawText,
      suggestedTitle: suggestedTitle,
      keywords: keywords,
      summary: summary,
      flashcards: flashcards,
      clozeQuestions: clozeQuestions,
      readability: readability,
      trace: trace,
    );
  }

  static int _countUnique(List<List<TokenItem>> tokenMatrix) {
    final Set<String> unique = {};
    for (final sentence in tokenMatrix) {
      for (final tok in sentence) {
        unique.add(tok.stem ?? tok.normalized.toLowerCase());
      }
    }
    return unique.length;
  }
}
