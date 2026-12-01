// tfidf_extractor.dart
// TF-IDF keyword extraction — Pure Dart, bilingual (Arabic + English)
// خوارزمية استخراج الكلمات المفتاحية بمعيار TF-IDF

import 'dart:math' as math;
import '../models/nlp_models.dart';
import '../preprocessing/tokenizer.dart';

class TfIdfExtractor {

  /// Extract keywords using TF-IDF from tokenised sentences.
  /// [sentenceTokens] — one list of [TokenItem] per sentence (after stop-word removal + stemming).
  /// Returns top [options.maxKeywords] [KeywordScore] objects, sorted descending by score.
  List<KeywordScore> extract(
    List<List<TokenItem>> sentenceTokens,
    NlpOptions options,
  ) {
    if (sentenceTokens.isEmpty) return [];

    final int N = sentenceTokens.length;

    // ── 1. Build unigram term frequency per sentence ──────────────────────────
    // termSentenceCounts[term] = number of sentences that contain the term (for IDF)
    final Map<String, int> documentFreq = {};
    // sentenceTf[s][term] = raw count in sentence s
    final List<Map<String, int>> sentenceTf = List.generate(N, (_) => {});

    for (int s = 0; s < N; s++) {
      final tokens = sentenceTokens[s];
      final Set<String> seenInSentence = {};
      for (final tok in tokens) {
        final term = tok.stem ?? tok.text.toLowerCase();
        if (!_isValidTerm(term, tok.isArabic)) continue;

        sentenceTf[s][term] = (sentenceTf[s][term] ?? 0) + 1;
        if (!seenInSentence.contains(term)) {
          documentFreq[term] = (documentFreq[term] ?? 0) + 1;
          seenInSentence.add(term);
        }
      }
    }

    // ── 2. Collect bigrams (bonus ×1.5) ───────────────────────────────────────
    final Map<String, double> bigramRawScores = {};
    for (int s = 0; s < N; s++) {
      final tokens = sentenceTokens[s]
          .where((t) => _isValidTerm(t.stem ?? t.text.toLowerCase(), t.isArabic))
          .toList();
      for (int i = 0; i < tokens.length - 1; i++) {
        final a = tokens[i].stem ?? tokens[i].text.toLowerCase();
        final b = tokens[i + 1].stem ?? tokens[i + 1].text.toLowerCase();
        // Only pair same-script tokens for meaningful bigrams
        if (tokens[i].isArabic == tokens[i + 1].isArabic) {
          final bigram = '$a $b';
          bigramRawScores[bigram] = (bigramRawScores[bigram] ?? 0.0) + 1.5;
        }
      }
    }

    // ── 3. Compute TF-IDF for every unigram ───────────────────────────────────
    final Map<String, double> termScores = {};

    for (final entry in documentFreq.entries) {
      final term = entry.key;
      final df = entry.value;
      final double idf = math.log((N + 1) / (df + 1)) + 1.0; // smoothed IDF

      double totalTf = 0.0;
      for (int s = 0; s < N; s++) {
        final raw = sentenceTf[s][term] ?? 0;
        if (raw > 0) {
          final int sentLen = sentenceTf[s].values.fold(0, (a, b) => a + b);
          totalTf += raw / math.max(sentLen, 1);
        }
      }

      termScores[term] = totalTf * idf;
    }

    // ── 4. Merge bigram bonus scores ──────────────────────────────────────────
    for (final be in bigramRawScores.entries) {
      final parts = be.key.split(' ');
      // Add bigram bonus to both component terms
      for (final p in parts) {
        if (termScores.containsKey(p)) {
          termScores[p] = termScores[p]! + be.value * 0.3;
        }
      }
    }

    if (termScores.isEmpty) return [];

    // ── 5. Normalise to 0.0–1.0 ──────────────────────────────────────────────
    final double maxScore = termScores.values.reduce(math.max);
    if (maxScore == 0) return [];

    // ── 6. Build result list ──────────────────────────────────────────────────
    // Reconstruct original surface form from sentenceTokens for display
    final Map<String, String> stemToSurface = {};
    for (final sentence in sentenceTokens) {
      for (final tok in sentence) {
        final stem = tok.stem ?? tok.text.toLowerCase();
        stemToSurface.putIfAbsent(stem, () => tok.surface);
      }
    }

    final List<KeywordScore> results = termScores.entries
        .where((e) => e.value > 0)
        .map((e) {
          final surface = stemToSurface[e.key] ?? e.key;
          final isArabic = _isArabicString(surface);
          return KeywordScore(
            keyword: surface,
            score: e.value / maxScore,
            isArabic: isArabic,
          );
        })
        .toList()
      ..sort((a, b) => b.score.compareTo(a.score));

    return results.take(options.maxKeywords).toList();
  }

  /// Build a TF-IDF vector (bag-of-words) for a single sentence — used by TextRank.
  Map<String, double> buildVector(
    List<TokenItem> tokens,
    Map<String, double> idfMap,
  ) {
    final Map<String, int> tf = {};
    for (final tok in tokens) {
      final term = tok.stem ?? tok.text.toLowerCase();
      if (_isValidTerm(term, tok.isArabic)) {
        tf[term] = (tf[term] ?? 0) + 1;
      }
    }

    final Map<String, double> vec = {};
    for (final entry in tf.entries) {
      final idf = idfMap[entry.key] ?? 1.0;
      vec[entry.key] = (entry.value / math.max(tf.values.fold(0, (a, b) => a + b), 1)) * idf;
    }
    return vec;
  }

  /// Pre-compute IDF map for a corpus — reusable across computations.
  Map<String, double> computeIdfMap(List<List<TokenItem>> sentenceTokens) {
    final int N = sentenceTokens.length;
    final Map<String, int> df = {};

    for (final sentence in sentenceTokens) {
      final Set<String> seen = {};
      for (final tok in sentence) {
        final term = tok.stem ?? tok.text.toLowerCase();
        if (_isValidTerm(term, tok.isArabic) && !seen.contains(term)) {
          df[term] = (df[term] ?? 0) + 1;
          seen.add(term);
        }
      }
    }

    final Map<String, double> idf = {};
    for (final entry in df.entries) {
      idf[entry.key] = math.log((N + 1) / (entry.value + 1)) + 1.0;
    }
    return idf;
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  bool _isValidTerm(String term, bool isArabic) {
    if (term.isEmpty) return false;
    // Min length: Arabic 2 chars, English 3 chars
    if (isArabic && term.length < 2) return false;
    if (!isArabic && term.length < 3) return false;
    // Filter pure numbers
    if (RegExp(r'^\d+$').hasMatch(term)) return false;
    return true;
  }

  bool _isArabicString(String s) {
    final arabic = RegExp(r'[\u0600-\u06FF]');
    return arabic.hasMatch(s);
  }
}
