// flashcard_widget.dart
// بطاقة تعليمية قابلة للقلب — الوجه الأمامي للسؤال والخلفي للإجابة + الترجمة والتلميح داخل البطاقة
// Flip flashcard with AnimationController — supports Dark Mode, inline translation, and hint

import 'dart:math' show pi;
import 'package:flutter/material.dart';
import '../nlp/models/nlp_models.dart';
import '../theme/muzaker_tokens.dart';

class FlashcardWidget extends StatefulWidget {
  const FlashcardWidget({
    super.key,
    required this.card,
    this.onFlip,
    this.translatedText,
    this.hintText,
  });

  final FlashcardItem card;

  /// Called when the card is flipped (true = showing answer).
  final ValueChanged<bool>? onFlip;

  /// Optional translated text rendered directly under the card's main sentence.
  final String? translatedText;

  /// Optional hint text rendered inside the card when the user requests a hint.
  final String? hintText;

  @override
  State<FlashcardWidget> createState() => _FlashcardWidgetState();
}

class _FlashcardWidgetState extends State<FlashcardWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;
  bool _showingAnswer = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _anim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _flip() {
    if (_showingAnswer) {
      _ctrl.reverse();
    } else {
      _ctrl.forward();
    }
    setState(() => _showingAnswer = !_showingAnswer);
    widget.onFlip?.call(_showingAnswer);
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = widget.card.isArabic;

    return GestureDetector(
      onTap: _flip,
      child: AnimatedBuilder(
        animation: _anim,
        builder: (context, _) {
          final angle = _anim.value * pi;
          final isFirstHalf = angle < (pi / 2);

          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            child: isFirstHalf
                ? _CardFace.front(
                    card: widget.card,
                    isRtl: isRtl,
                    translatedText: widget.translatedText,
                    hintText: widget.hintText,
                  )
                : Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(pi),
                    child: _CardFace.back(
                      card: widget.card,
                      isRtl: isRtl,
                      translatedText: widget.translatedText,
                    ),
                  ),
          );
        },
      ),
    );
  }
}

// ── Card face ─────────────────────────────────────────────────────────────────
class _CardFace extends StatelessWidget {
  const _CardFace({
    required this.isFront,
    required this.card,
    required this.isRtl,
    this.translatedText,
    this.hintText,
  });

  factory _CardFace.front({
    required FlashcardItem card,
    required bool isRtl,
    String? translatedText,
    String? hintText,
  }) =>
      _CardFace(
        isFront: true,
        card: card,
        isRtl: isRtl,
        translatedText: translatedText,
        hintText: hintText,
      );

  factory _CardFace.back({
    required FlashcardItem card,
    required bool isRtl,
    String? translatedText,
  }) =>
      _CardFace(
        isFront: false,
        card: card,
        isRtl: isRtl,
        translatedText: translatedText,
      );

  final bool isFront;
  final FlashcardItem card;
  final bool isRtl;
  final String? translatedText;
  final String? hintText;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isFront
        ? (isDark ? const Color(0xFF1E293B) : MzColors.bgIndigoTint)
        : (isDark ? const Color(0xFF0F2922) : MzColors.bgEmeraldTint);
    final accentColor = isFront
        ? (isDark ? const Color(0xFF818CF8) : MzColors.brandPrimary)
        : MzColors.semanticSuccess;
    final textColor =
        isDark ? const Color(0xFFF1F5F9) : MzColors.textPrimary;
    final subTextColor =
        isDark ? const Color(0xFF94A3B8) : MzColors.textSecondary;

    final label = isFront ? 'سؤال' : 'إجابة';
    final labelEn = isFront ? 'QUESTION' : 'ANSWER';
    final textDir = isRtl ? TextDirection.rtl : TextDirection.ltr;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: MzRadius.xlBr,
        boxShadow: isDark ? [] : MzShadows.hero,
        border: Border.all(
          color: accentColor.withValues(alpha: isDark ? 0.35 : 0.18),
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(MzSpacing.xxl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Badge ────────────────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _FlipHint(isFront: isFront),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: MzSpacing.md,
                    vertical: MzSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: MzRadius.pillBr,
                  ),
                  child: Text(
                    isRtl ? label : labelEn,
                    style: MzTextStyles.captionLabel.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),

            const Spacer(),

            // ── Main text ────────────────────────────────────────────────
            Text(
              isFront ? card.question : card.answer,
              style: MzTextStyles.headingSection.copyWith(
                color: textColor,
                height: 1.5,
              ),
              textAlign: isRtl ? TextAlign.right : TextAlign.left,
              textDirection: textDir,
            ),

            // ── Inline Translation directly under the sentence ───────────
            if (translatedText != null && translatedText!.isNotEmpty) ...[
              const SizedBox(height: MzSpacing.md),
              Container(
                padding: const EdgeInsets.all(MzSpacing.md),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.25)
                      : Colors.white.withValues(alpha: 0.78),
                  borderRadius: MzRadius.mdBr,
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.25),
                  ),
                ),
                child: Text(
                  translatedText!,
                  style: MzTextStyles.bodyMedium.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w600,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],

            // ── Hint box inside front card ───────────────────────────────
            if (isFront && hintText != null && hintText!.isNotEmpty) ...[
              const SizedBox(height: MzSpacing.md),
              Container(
                padding: const EdgeInsets.all(MzSpacing.md),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF422006)
                      : MzColors.bgAmberTint,
                  borderRadius: MzRadius.mdBr,
                  border: Border.all(
                    color: MzColors.semanticWarning.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.lightbulb_rounded,
                      size: 18,
                      color: MzColors.semanticWarning,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        hintText!,
                        style: MzTextStyles.bodyRegular.copyWith(
                          color: isDark
                              ? const Color(0xFFFDE68A)
                              : const Color(0xFF92400E),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (!isFront && card.sourceSentence.isNotEmpty) ...[
              const SizedBox(height: MzSpacing.lg),
              Container(
                padding: const EdgeInsets.all(MzSpacing.md),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.25)
                      : MzColors.bgSurface.withValues(alpha: 0.6),
                  borderRadius: MzRadius.mdBr,
                ),
                child: Text(
                  '"${card.sourceSentence}"',
                  style: MzTextStyles.bodyRegular.copyWith(
                    fontStyle: FontStyle.italic,
                    color: subTextColor,
                  ),
                  textDirection: textDir,
                  textAlign: isRtl ? TextAlign.right : TextAlign.left,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],

            const Spacer(),

            // ── Concept chip ─────────────────────────────────────────────
            if (card.concept.isNotEmpty)
              Align(
                alignment: isRtl ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: MzSpacing.sm,
                    vertical: MzSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: MzRadius.pillBr,
                  ),
                  child: Text(
                    card.concept,
                    style: MzTextStyles.captionLabel.copyWith(
                      color: accentColor,
                    ),
                    textDirection: textDir,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FlipHint extends StatelessWidget {
  const _FlipHint({required this.isFront});
  final bool isFront;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.touch_app_rounded,
          size: 14,
          color: MzColors.textMuted,
        ),
        const SizedBox(width: MzSpacing.xs),
        Text(
          isFront ? 'اضغط للإجابة' : 'اضغط للسؤال',
          style: MzTextStyles.captionLabel,
        ),
      ],
    );
  }
}
