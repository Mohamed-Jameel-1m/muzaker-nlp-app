// textrank_summarizer.dart
// TextRank extractive summarisation — Pure Dart, bilingual
// خوارزمية TextRank لاستخراج أهم الجمل كملخص

import 'dart:math' as math;
import '../models/nlp_models.dart';
import '../preprocessing/tokenizer.dart';
import 'tfidf_extractor.dart';

class TextRankSummarizer {
  static const int _iterations = 20;
  static const double _damping = 0.85;
  static const double _minSimilarity = 0.001;

  final TfIdfExtractor _tfidf = TfIdfExtractor();

  /// Summarise [sentences] returning top [options.maxSummarySentences] [ScoredSentence] objects.
  /// Results are sorted by **original sentence index** (reading order), not by score.
  List<ScoredSentence> summarize(
    List<String> sentences,
    List<List<TokenItem>> sentenceTokens,
    NlpOptions options,
  ) {
    final int n = sentences.length;
    if (n == 0) return [];
    if (n == 1) {
      return [ScoredSentence(sentence: sentences[0], score: 1.0, originalIndex: 0)];
    }

    // ── 1. Build IDF map once ─────────────────────────────────────────────────
    final idfMap = _tfidf.computeIdfMap(sentenceTokens);

    // ── 2. TF-IDF vectors per sentence ───────────────────────────────────────
    final List<Map<String, double>> vectors = [
      for (final toks in sentenceTokens) _tfidf.buildVector(toks, idfMap),
    ];

    // ── 3. Similarity matrix (cosine similarity) ─────────────────────────────
    final List<List<double>> sim = List.generate(
      n,
      (i) => List.generate(n, (j) {
        if (i == j) return 0.0;
        return _cosineSim(vectors[i], vectors[j]);
      }),
    );

    // ── 4. Normalise rows so they sum to 1 ───────────────────────────────────
    for (int i = 0; i < n; i++) {
      final double rowSum = sim[i].fold(0.0, (a, b) => a + b);
      if (rowSum > 0) {
        for (int j = 0; j < n; j++) {
          sim[i][j] /= rowSum;
        }
      }
    }

    // ── 5. PageRank iterations ────────────────────────────────────────────────
    List<double> scores = List.filled(n, 1.0 / n);

    for (int iter = 0; iter < _iterations; iter++) {
      final List<double> newScores = List.filled(n, (1.0 - _damping) / n);
      for (int i = 0; i < n; i++) {
        for (int j = 0; j < n; j++) {
          if (sim[j][i] > _minSimilarity) {
            newScores[i] += _damping * sim[j][i] * scores[j];
          }
        }
      }
      scores = newScores;
    }

    // ── 6. Normalise PageRank scores to 0.0–1.0 ──────────────────────────────
    final double maxScore = scores.reduce(math.max);
    if (maxScore > 0) {
      scores = scores.map((s) => s / maxScore).toList();
    }

    // ── 7. Pick top-K by score ────────────────────────────────────────────────
    final int k = math.min(options.maxSummarySentences, n);
    final List<int> ranked = List.generate(n, (i) => i)
      ..sort((a, b) => scores[b].compareTo(scores[a]));
    final Set<int> topIndices = ranked.take(k).toSet();

    // ── 8. Return in original reading order ───────────────────────────────────
    final List<ScoredSentence> result = [];
    for (int i = 0; i < n; i++) {
      if (topIndices.contains(i)) {
        result.add(ScoredSentence(
          sentence: sentences[i].trim(),
          score: double.parse(scores[i].toStringAsFixed(2)),
          originalIndex: i,
        ));
      }
    }

    return result;
  }

  // ── Cosine similarity between two sparse TF-IDF vectors ───────────────────
  double _cosineSim(Map<String, double> a, Map<String, double> b) {
    if (a.isEmpty || b.isEmpty) return 0.0;

    double dot = 0.0;
    double normA = 0.0;
    double normB = 0.0;

    for (final entry in a.entries) {
      normA += entry.value * entry.value;
      final bVal = b[entry.key];
      if (bVal != null) dot += entry.value * bVal;
    }
    for (final val in b.values) {
      normB += val * val;
    }

    final denom = math.sqrt(normA) * math.sqrt(normB);
    return denom < 1e-10 ? 0.0 : dot / denom;
  }
}
