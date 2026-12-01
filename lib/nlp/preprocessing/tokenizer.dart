import 'text_normalizer.dart';

/// Represents a single extracted word token with surface and normalized forms.
class TokenItem {
  const TokenItem({
    required this.surface,
    required this.normalized,
    required this.sentenceIndex,
    required this.isArabic,
    this.stem,
  });

  final String surface;
  final String normalized;
  final int sentenceIndex;
  final bool isArabic;

  /// Stem set by the stemming pass; null until the stemmer runs.
  final String? stem;

  /// Convenience alias: returns [normalized] form of this token.
  String get text => normalized;

  /// Returns a copy with the given fields overridden.
  TokenItem copyWith({
    String? surface,
    String? normalized,
    int? sentenceIndex,
    bool? isArabic,
    String? stem,
  }) {
    return TokenItem(
      surface: surface ?? this.surface,
      normalized: normalized ?? this.normalized,
      sentenceIndex: sentenceIndex ?? this.sentenceIndex,
      isArabic: isArabic ?? this.isArabic,
      stem: stem ?? this.stem,
    );
  }
}

/// Bilingual sentence and word tokenizer for Arabic and English lecture text.
class BilingualTokenizer {
  const BilingualTokenizer();

  // Matches Arabic letters or English/hyphenated tech terms like TF-IDF.
  static final RegExp _wordPattern = RegExp(
    r'[\u0621-\u064A\u064B-\u065F\u0671-\u06D3]+|[A-Za-z][A-Za-z0-9\-]*',
  );

  // Splits sentences on Arabic/English end punctuation or line breaks,
  // avoiding splits inside decimal numbers (e.g., 3.14).
  static final RegExp _sentenceSplitter = RegExp(
    r'(?<!\d)[.!؟]+(?!\d)|\n+',
  );

  static final RegExp _multiSpace = RegExp(r'\s+');

  /// Segments [text] into clean, non-empty sentences.
  static List<String> splitSentences(String text) {
    final rawParts = text.split(_sentenceSplitter);
    final sentences = <String>[];
    for (final part in rawParts) {
      final clean = part.replaceAll(_multiSpace, ' ').trim();
      if (clean.length >= 4 && _wordPattern.hasMatch(clean)) {
        sentences.add(clean);
      }
    }
    return sentences;
  }

  /// Extracts word tokens from a single [sentence].
  static List<TokenItem> tokenizeSentence(
    String sentence, {
    int sentenceIndex = 0,
  }) {
    final tokens = <TokenItem>[];
    for (final match in _wordPattern.allMatches(sentence)) {
      final surface = match.group(0)!;
      // Strip trailing punctuation/hyphens from English matches if any.
      final cleanSurface = surface.replaceAll(RegExp(r'^-+|-+$'), '');
      if (cleanSurface.isEmpty) continue;
      final isArabic = TextNormalizer.containsArabic(cleanSurface);
      final normalized = TextNormalizer.normalizeToken(cleanSurface);
      if (normalized.isEmpty) continue;
      tokens.add(
        TokenItem(
          surface: cleanSurface,
          normalized: normalized,
          sentenceIndex: sentenceIndex,
          isArabic: isArabic,
        ),
      );
    }
    return tokens;
  }

  /// Tokenizes all sentences in [text] and returns per-sentence token lists.
  static List<List<TokenItem>> tokenizeBySentence(List<String> sentences) {
    return [
      for (var i = 0; i < sentences.length; i++)
        tokenizeSentence(sentences[i], sentenceIndex: i),
    ];
  }
}
