/// Lightweight bilingual stemmer for Arabic (ISRI-inspired) and English.
class BilingualStemmer {
  const BilingualStemmer();

  static const List<String> _arabicPrefixes3 = ['وال', 'بال', 'كال', 'فال', 'ولل'];
  static const List<String> _arabicPrefixes2 = ['ال', 'لل'];
  static const List<String> _arabicPrefixes1 = ['و', 'ف', 'ب', 'ك', 'ل'];

  static const List<String> _arabicSuffixes2 = [
    'ات',
    'ون',
    'ين',
    'ان',
    'يه',
    'ها',
    'هم',
    'هن',
    'كم',
    'نا',
    'تم',
    'تن',
  ];
  static const List<String> _arabicSuffixes1 = ['ه', 'ي', 'ك'];

  // Ordered longest-first to avoid partial truncation.
  static const List<List<String>> _englishSuffixRules = [
    ['ational', 'ate'],
    ['ization', 'ize'],
    ['iveness', 'ive'],
    ['fulness', 'ful'],
    ['ousness', 'ous'],
    ['ements', ''],
    ['ement', ''],
    ['ation', ''],
    ['ities', 'ity'],
    ['ivity', 'ive'],
    ['ments', ''],
    ['ment', ''],
    ['ness', ''],
    ['ings', ''],
    ['ing', ''],
    ['ied', 'y'],
    ['ies', 'y'],
    ['ed', ''],
    ['ly', ''],
    ['es', ''],
    ['s', ''],
  ];

  /// Reduces a normalized [token] to its stem/root approximation.
  static String stem(String normalizedToken, {required bool isArabic}) {
    if (normalizedToken.length <= 2) return normalizedToken;
    return isArabic ? _stemArabic(normalizedToken) : _stemEnglish(normalizedToken);
  }

  static String _stemArabic(String word) {
    var result = word;

    // 1. Strip compound definite-article prefixes when stem remains >= 3 chars.
    var strippedPrefix = false;
    for (final prefix in _arabicPrefixes3) {
      if (result.startsWith(prefix) && result.length - prefix.length >= 3) {
        result = result.substring(prefix.length);
        strippedPrefix = true;
        break;
      }
    }
    if (!strippedPrefix) {
      for (final prefix in _arabicPrefixes2) {
        if (result.startsWith(prefix) && result.length - prefix.length >= 3) {
          result = result.substring(prefix.length);
          strippedPrefix = true;
          break;
        }
      }
    }
    if (!strippedPrefix) {
      for (final prefix in _arabicPrefixes1) {
        if (result.startsWith(prefix) && result.length >= 5) {
          result = result.substring(1);
          break;
        }
      }
    }

    // 2. Strip plural / possessive / feminine-ending suffixes safely.
    var strippedSuffix = false;
    for (final suffix in _arabicSuffixes2) {
      if (result.endsWith(suffix) && result.length - suffix.length >= 3) {
        result = result.substring(0, result.length - suffix.length);
        strippedSuffix = true;
        break;
      }
    }
    if (!strippedSuffix) {
      for (final suffix in _arabicSuffixes1) {
        if (result.endsWith(suffix) && result.length >= 4) {
          result = result.substring(0, result.length - 1);
          break;
        }
      }
    }

    return result;
  }

  static String _stemEnglish(String word) {
    // Keep technical acronyms / hyphenated identifiers (e.g., tf-idf, nlp, sql) intact.
    if (word.contains('-') || word.length <= 3) return word;
    if (word.endsWith('ss') || word.endsWith('sis') || word.endsWith('us')) {
      return word;
    }

    for (final rule in _englishSuffixRules) {
      final suffix = rule[0];
      final replacement = rule[1];
      if (word.endsWith(suffix)) {
        final baseLen = word.length - suffix.length;
        if (baseLen + replacement.length >= 3 && baseLen >= 3) {
          return '${word.substring(0, baseLen)}$replacement';
        }
      }
    }
    return word;
  }
}
