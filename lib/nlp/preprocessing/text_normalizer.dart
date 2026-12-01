/// Bilingual Arabic & English text normalization utilities for NLP matching.
class TextNormalizer {
  const TextNormalizer();

  static final RegExp _arabicDiacriticsAndTatweel =
      RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED\u0640]');
  static final RegExp _arabicAlef = RegExp(r'[أإآٱ]');
  static final RegExp _arabicRange = RegExp(r'[\u0600-\u06FF]');
  static final RegExp _latinRange = RegExp(r'[A-Za-z]');
  static final RegExp _whitespace = RegExp(r'\s+');

  /// Removes Arabic tashkeel diacritics and tatweel elongation characters.
  static String stripArabicDiacritics(String input) {
    return input.replaceAll(_arabicDiacriticsAndTatweel, '');
  }

  /// Normalizes Arabic orthographic variations for consistent token matching.
  static String normalizeArabicForMatching(String input) {
    final cleaned = stripArabicDiacritics(input);
    return cleaned
        .replaceAll(_arabicAlef, 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي');
  }

  /// Normalizes a single word token according to its script.
  static String normalizeToken(String token) {
    final trimmed = token.trim();
    if (trimmed.isEmpty) return '';
    if (containsArabic(trimmed)) {
      return normalizeArabicForMatching(trimmed);
    }
    return trimmed.toLowerCase();
  }

  /// Normalizes a text snippet for display inspection in the pipeline view.
  static String normalizeForTrace(String text) {
    final normalized = normalizeArabicForMatching(text).toLowerCase();
    return normalized.replaceAll(_whitespace, ' ').trim();
  }

  /// Returns true when [input] contains at least one Arabic character.
  static bool containsArabic(String input) => _arabicRange.hasMatch(input);

  /// Returns true when [input] contains at least one Latin letter.
  static bool containsLatin(String input) => _latinRange.hasMatch(input);
}
