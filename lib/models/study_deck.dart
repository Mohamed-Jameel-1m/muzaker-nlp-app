// study_deck.dart
// StudyDeck model — represents a saved analysis result as a named study deck
// نموذج حزمة الدراسة — يحتوي على جميع مخرجات التحليل اللغوي

import 'package:flutter/foundation.dart';
import '../nlp/models/nlp_models.dart';

/// A named, persistent study deck created from an NLP analysis result.
@immutable
class StudyDeck {
  final String id;
  final String title;
  final String meta; // e.g. "12 بطاقة · 8 سؤال"
  final List<FlashcardItem> flashcards;
  final List<ClozeQuestion> quizQuestions;
  final List<KeywordScore> keywords;
  final List<ScoredSentence> summary;
  final double masteryPercent; // 0.0 – 1.0
  final DateTime createdAt;
  final ReadabilityMetrics? readability;

  const StudyDeck({
    required this.id,
    required this.title,
    required this.meta,
    required this.flashcards,
    required this.quizQuestions,
    required this.keywords,
    required this.summary,
    this.masteryPercent = 0.0,
    required this.createdAt,
    this.readability,
  });

  /// Create a copy with updated fields.
  StudyDeck copyWith({
    String? id,
    String? title,
    String? meta,
    List<FlashcardItem>? flashcards,
    List<ClozeQuestion>? quizQuestions,
    List<KeywordScore>? keywords,
    List<ScoredSentence>? summary,
    double? masteryPercent,
    DateTime? createdAt,
    ReadabilityMetrics? readability,
  }) {
    return StudyDeck(
      id: id ?? this.id,
      title: title ?? this.title,
      meta: meta ?? this.meta,
      flashcards: flashcards ?? this.flashcards,
      quizQuestions: quizQuestions ?? this.quizQuestions,
      keywords: keywords ?? this.keywords,
      summary: summary ?? this.summary,
      masteryPercent: masteryPercent ?? this.masteryPercent,
      createdAt: createdAt ?? this.createdAt,
      readability: readability ?? this.readability,
    );
  }

  /// Recompute mastery based on rated flashcards.
  double get computedMastery {
    if (flashcards.isEmpty) return 0.0;
    final rated = flashcards
        .where((c) => c.rating != CardRating.unrated)
        .length;
    return rated / flashcards.length;
  }

  /// Human-readable meta string (Arabic + English).
  static String buildMeta(int cardCount, int quizCount) {
    return '$cardCount بطاقة · $quizCount سؤال';
  }
}
