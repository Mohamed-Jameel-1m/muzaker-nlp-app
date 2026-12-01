// readability_analyzer.dart
// Readability metrics for Arabic / English / mixed text — Pure Dart
// حساب مؤشرات سهولة القراءة للنصوص العربية والإنجليزية

import '../models/nlp_models.dart';
import '../preprocessing/tokenizer.dart';

class ReadabilityAnalyzer {
  /// Analyse raw text and return [ReadabilityMetrics].
  ReadabilityMetrics analyze(
    String rawText,
    List<String> sentences,
    List<List<TokenItem>> sentenceTokens,
  ) {
    if (rawText.trim().isEmpty) {
      return const ReadabilityMetrics(
        score: 0,
        levelLabel: 'متقدم · Advanced C1',
        avgSentenceLength: 0,
        lexicalDiversity: 0,
        estimatedMinutes: 0,
        script: ScriptLanguage.mixed,
      );
    }

    // ── 1. Detect dominant script ─────────────────────────────────────────────
    final int arabicChars =
        RegExp(r'[\u0600-\u06FF]').allMatches(rawText).length;
    final int latinChars = RegExp(r'[a-zA-Z]').allMatches(rawText).length;
    final ScriptLanguage script;
    if (arabicChars > latinChars * 2) {
      script = ScriptLanguage.arabic;
    } else if (latinChars > arabicChars * 2) {
      script = ScriptLanguage.english;
    } else {
      script = ScriptLanguage.mixed;
    }

    // ── 2. Word counts ────────────────────────────────────────────────────────
    final List<String> allTokens = [];
    for (final sentence in sentenceTokens) {
      for (final tok in sentence) {
        allTokens.add(tok.text.toLowerCase());
      }
    }

    final int totalWords = allTokens.length;
    final int uniqueWords = allTokens.toSet().length;

    // ── 3. Average sentence length ────────────────────────────────────────────
    final int sentCount = sentences.length;
    final double avgSentenceLength =
        sentCount > 0 ? totalWords / sentCount : 0.0;

    // ── 4. Lexical diversity (type-token ratio) ───────────────────────────────
    final double lexicalDiversity =
        totalWords > 0 ? uniqueWords / totalWords : 0.0;

    // ── 5. Readability score ──────────────────────────────────────────────────
    // Formula: 100 - (avgSentLen - 10) × 2 - (1 - lexDiv) × 20
    // A short, diverse text scores high (easy); a long, repetitive text scores low.
    double score =
        100.0 - (avgSentenceLength - 10) * 2 - (1 - lexicalDiversity) * 20;
    score = score.clamp(0.0, 100.0);

    // ── 6. Level label ────────────────────────────────────────────────────────
    final String levelLabel;
    if (score >= 70) {
      levelLabel = 'سهل · Easy A2';
    } else if (score >= 45) {
      levelLabel = 'متوسط · Moderate B1';
    } else {
      levelLabel = 'متقدم · Advanced C1';
    }

    // ── 7. Estimated reading time (200 wpm average) ───────────────────────────
    final double estimatedMinutes = totalWords / 200.0;

    return ReadabilityMetrics(
      score: score.round(),
      levelLabel: levelLabel,
      avgSentenceLength: double.parse(avgSentenceLength.toStringAsFixed(1)),
      lexicalDiversity: double.parse(lexicalDiversity.toStringAsFixed(2)),
      estimatedMinutes: double.parse(estimatedMinutes.toStringAsFixed(1)),
      script: script,
    );
  }
}
