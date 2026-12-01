// nlp_engine_test.dart
// وحدات اختبار محرك NLP — Tokenizer · StopWords · Stemmer · Full Pipeline
// Unit tests for Muzaker NLP Engine

import 'package:flutter_test/flutter_test.dart';
import 'package:muzaker/nlp/preprocessing/tokenizer.dart';
import 'package:muzaker/nlp/preprocessing/stopwords.dart';
import 'package:muzaker/nlp/preprocessing/stemmer.dart';
import 'package:muzaker/nlp/models/nlp_models.dart';
import 'package:muzaker/nlp/muzaker_nlp_engine.dart';

void main() {
  // ── 1. BilingualTokenizer.splitSentences ───────────────────────────────────
  group('BilingualTokenizer.splitSentences', () {
    test('splits Arabic text on Arabic question mark ؟ and period .', () {
      const text =
          'الذكاء الاصطناعي مجال واسع. هل يشمل التعلم الآلي؟ نعم ومعالجة اللغة الطبيعية.';
      final sentences = BilingualTokenizer.splitSentences(text);
      expect(sentences.length, equals(3));
      expect(sentences.first, contains('الذكاء'));
    });

    test('splits English text on period and exclamation', () {
      const text =
          'Machine learning is powerful. It enables intelligent systems! Deep learning extends this.';
      final sentences = BilingualTokenizer.splitSentences(text);
      expect(sentences.length, greaterThanOrEqualTo(2));
    });

    test('splits mixed Arabic/English text', () {
      const text =
          'Neural networks are inspired by the brain. الشبكات العصبية تحاكي الدماغ. '
          'Deep learning uses many layers.';
      final sentences = BilingualTokenizer.splitSentences(text);
      expect(sentences.length, greaterThanOrEqualTo(2));
    });

    test('removes very short or punctuation-only fragments', () {
      const text = 'علم الحاسوب. ... .';
      final sentences = BilingualTokenizer.splitSentences(text);
      // Dot-only or empty fragments should be filtered out
      for (final s in sentences) {
        expect(s.trim().length, greaterThanOrEqualTo(4));
      }
    });

    test('does not split decimal numbers like 3.14', () {
      const text = 'The value of pi is approximately 3.14 in mathematics.';
      final sentences = BilingualTokenizer.splitSentences(text);
      // Should be one sentence or very few — the decimal point must not split
      expect(sentences.length, lessThanOrEqualTo(2));
    });
  });

  // ── 2. StopWords.isStopWord ────────────────────────────────────────────────
  group('StopWords.isStopWord', () {
    test('recognises Arabic stop words', () {
      expect(StopWords.isStopWord('في'), isTrue);
      expect(StopWords.isStopWord('من'), isTrue);
      expect(StopWords.isStopWord('علي'), isTrue);
      expect(StopWords.isStopWord('ان'), isTrue);
      expect(StopWords.isStopWord('هو'), isTrue);
    });

    test('recognises English stop words', () {
      expect(StopWords.isStopWord('the'), isTrue);
      expect(StopWords.isStopWord('is'), isTrue);
      expect(StopWords.isStopWord('and'), isTrue);
      expect(StopWords.isStopWord('in'), isTrue);
      expect(StopWords.isStopWord('of'), isTrue);
    });

    test('does not flag content words as stop words', () {
      expect(StopWords.isStopWord('الذكاء'), isFalse);
      expect(StopWords.isStopWord('تعلم'), isFalse);
      expect(StopWords.isStopWord('neural'), isFalse);
      expect(StopWords.isStopWord('learning'), isFalse);
      expect(StopWords.isStopWord('intelligence'), isFalse);
    });

    test('flags single-character tokens as stop words', () {
      expect(StopWords.isStopWord('ا'), isTrue);
      expect(StopWords.isStopWord('i'), isTrue);
      expect(StopWords.isStopWord('و'), isTrue);
    });
  });

  // ── 3. BilingualStemmer.stem ───────────────────────────────────────────────
  group('BilingualStemmer.stem', () {
    group('Arabic prefixes', () {
      test('strips وال prefix', () {
        // والذكاء → ذكاء (prefix وال stripped if stem >= 3 chars)
        final result = BilingualStemmer.stem('والذكاء', isArabic: true);
        expect(result, isNot(startsWith('وال')));
        expect(result.length, greaterThanOrEqualTo(3));
      });

      test('strips بال prefix', () {
        final result = BilingualStemmer.stem('بالتعلم', isArabic: true);
        expect(result, isNot(startsWith('بال')));
        expect(result.length, greaterThanOrEqualTo(3));
      });

      test('strips ال prefix', () {
        final result = BilingualStemmer.stem('الحاسوب', isArabic: true);
        expect(result, equals('حاسوب'));
      });
    });

    group('English suffixes', () {
      test('strips -ing', () {
        final result = BilingualStemmer.stem('learning', isArabic: false);
        expect(result, isNot(endsWith('ing')));
      });

      test('strips -ed', () {
        final result = BilingualStemmer.stem('trained', isArabic: false);
        expect(result, isNot(endsWith('ed')));
      });

      test('strips -tion', () {
        final result = BilingualStemmer.stem('classification', isArabic: false);
        // 'ation' rule → empty replacement; base 'classific' kept
        expect(result.length, lessThan('classification'.length));
      });

      test('preserves short words (<=3 chars)', () {
        expect(BilingualStemmer.stem('is', isArabic: false), equals('is'));
        expect(BilingualStemmer.stem('the', isArabic: false), equals('the'));
      });

      test('preserves hyphenated tech terms', () {
        expect(
          BilingualStemmer.stem('TF-IDF', isArabic: false),
          equals('TF-IDF'),
        );
      });
    });
  });

  // ── 4. Full NLP Pipeline via MuzakerNlpEngine.analyze ─────────────────────
  group('MuzakerNlpEngine.analyze', () {
    const arabicParagraph =
        'الذكاء الاصطناعي هو فرع من علم الحاسوب يهتم بتطوير أنظمة ذكية. '
        'يشمل الذكاء الاصطناعي مجالات مثل التعلم الآلي ومعالجة اللغة الطبيعية. '
        'يُعرَّف التعلم الآلي بأنه قدرة الآلة على التعلم من البيانات دون برمجة صريحة. '
        'تُستخدم هذه التقنيات في الرؤية الحاسوبية والترجمة الآلية وتحليل المشاعر.';

    const englishParagraph =
        'Machine learning is a subset of artificial intelligence. '
        'Supervised learning uses labeled datasets to train classification models. '
        'Neural networks are inspired by biological neurons in the human brain. '
        'Deep learning uses many hidden layers to extract complex representations from data.';

    test('Arabic paragraph — extracts at least 3 keywords', () {
      final result = MuzakerNlpEngine.analyze(arabicParagraph);
      expect(result.keywords.length, greaterThanOrEqualTo(3));
    });

    test('Arabic paragraph — produces at least 1 summary sentence', () {
      final result = MuzakerNlpEngine.analyze(arabicParagraph);
      expect(result.summary.length, greaterThanOrEqualTo(1));
    });

    test('Arabic paragraph — generates at least 1 flashcard', () {
      final result = MuzakerNlpEngine.analyze(arabicParagraph);
      expect(result.flashcards.length, greaterThanOrEqualTo(1));
    });

    test('Arabic paragraph — generates at least 1 cloze question', () {
      final result = MuzakerNlpEngine.analyze(arabicParagraph);
      expect(result.clozeQuestions.length, greaterThanOrEqualTo(1));
    });

    test('English paragraph — extracts keywords', () {
      final result = MuzakerNlpEngine.analyze(englishParagraph);
      expect(result.keywords.length, greaterThanOrEqualTo(3));
    });

    test('English paragraph — produces summary sentences', () {
      final result = MuzakerNlpEngine.analyze(englishParagraph);
      expect(result.summary.length, greaterThanOrEqualTo(1));
    });

    test('suggestedTitle is non-empty and truncated to <= 63 chars (60 + ellipsis)', () {
      final result = MuzakerNlpEngine.analyze(arabicParagraph);
      expect(result.suggestedTitle, isNotEmpty);
      expect(result.suggestedTitle.length, lessThanOrEqualTo(63));
    });

    test('pipeline trace reports sentenceCount > 0', () {
      final result = MuzakerNlpEngine.analyze(arabicParagraph);
      expect(result.trace.sentenceCount, greaterThan(0));
      expect(result.trace.rawTokenCount, greaterThan(0));
      expect(result.trace.processingMs, greaterThanOrEqualTo(0));
    });

    test('readability levelLabel is non-empty', () {
      final result = MuzakerNlpEngine.analyze(arabicParagraph);
      expect(result.readability.levelLabel, isNotEmpty);
    });

    test('all generated questions have valid options for their type', () {
      final result = MuzakerNlpEngine.analyze(englishParagraph);
      expect(result.clozeQuestions, isNotEmpty);
      for (final q in result.clozeQuestions) {
        if (q.type == QuestionType.mcq) {
          expect(q.options.length, equals(4));
          expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
          expect(q.options[q.correctIndex], equals(q.correctAnswer));
        } else if (q.type == QuestionType.trueFalse) {
          expect(q.options.length, equals(2));
          expect(q.correctIndex, inInclusiveRange(0, 1));
        } else if (q.type == QuestionType.essay) {
          expect(q.options, isEmpty);
          expect(q.correctAnswer, isNotEmpty);
        }
      }
    });

    test('flashcard IDs are unique', () {
      final result = MuzakerNlpEngine.analyze(arabicParagraph);
      expect(result.flashcards, isNotEmpty);
      final ids = result.flashcards.map((c) => c.id).toList();
      expect(ids.toSet().length, equals(ids.length));
    });

    test('short input returns empty results gracefully', () {
      // Input shorter than the 20-char validation in the controller
      // but engine itself may still return something — just must not throw.
      expect(
        () => MuzakerNlpEngine.analyze('قصير.'),
        returnsNormally,
      );
    });
  });
}
