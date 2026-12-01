// quiz_option_widget.dart
// خيار الاختبار — ثلاث حالات: افتراضي / صحيح / خطأ
// Quiz option with default / correct / wrong visual states

import 'package:flutter/material.dart';
import '../theme/muzaker_tokens.dart';

/// Visual state of a quiz answer option.
enum QuizOptionState {
  idle,    // Not yet answered — interactive
  correct, // This was the right answer
  wrong,   // This was selected but is wrong
  missed,  // Was correct but user selected another
}

class QuizOptionWidget extends StatelessWidget {
  const QuizOptionWidget({
    super.key,
    required this.index,
    required this.text,
    required this.state,
    this.onTap,
  });

  final int index;
  final String text;
  final QuizOptionState state;

  /// Null once an answer has been submitted (disables interaction).
  final VoidCallback? onTap;

  static const _letters = ['A', 'B', 'C', 'D', 'E'];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final letter = index < _letters.length ? _letters[index] : '${index + 1}';
    final colors = _resolveColors(state, isDark);
    final isEnabled = state == QuizOptionState.idle && onTap != null;

    return GestureDetector(
      onTap: isEnabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
        margin: const EdgeInsets.symmetric(vertical: MzSpacing.xs),
        padding: const EdgeInsets.symmetric(
          horizontal: MzSpacing.lg,
          vertical: MzSpacing.md,
        ),
        decoration: BoxDecoration(
          color: colors.bg,
          borderRadius: MzRadius.lgBr,
          border: Border.all(color: colors.border, width: 1.5),
          boxShadow: state == QuizOptionState.idle ? MzShadows.card : [],
        ),
        child: Row(
          children: [
            // ── Letter badge ─────────────────────────────────────────────
            AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: colors.badgeBg,
                borderRadius: MzRadius.smBr,
              ),
              alignment: Alignment.center,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: state == QuizOptionState.correct
                    ? const Icon(
                        Icons.check_rounded,
                        key: ValueKey('check'),
                        size: 18,
                        color: MzColors.bgSurface,
                      )
                    : state == QuizOptionState.wrong
                        ? const Icon(
                            Icons.close_rounded,
                            key: ValueKey('close'),
                            size: 18,
                            color: MzColors.bgSurface,
                          )
                        : state == QuizOptionState.missed
                            ? Icon(
                                Icons.check_rounded,
                                key: const ValueKey('missed'),
                                size: 18,
                                color: colors.badgeFg,
                              )
                            : Text(
                                letter,
                                key: ValueKey(letter),
                                style: MzTextStyles.bodyMedium.copyWith(
                                  color: colors.badgeFg,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
              ),
            ),

            const SizedBox(width: MzSpacing.md),

            // ── Option text ──────────────────────────────────────────────
            Expanded(
              child: Text(
                text,
                style: MzTextStyles.bodyMedium.copyWith(
                  color: colors.text,
                  fontWeight: state != QuizOptionState.idle
                      ? FontWeight.w600
                      : FontWeight.w400,
                ),
                textDirection: TextDirection.rtl,
              ),
            ),

            // ── State icon ───────────────────────────────────────────────
            if (state != QuizOptionState.idle) ...[
              const SizedBox(width: MzSpacing.sm),
              Icon(
                state == QuizOptionState.correct ||
                        state == QuizOptionState.missed
                    ? Icons.check_circle_rounded
                    : Icons.cancel_rounded,
                size: 18,
                color: colors.border,
              ),
            ],
          ],
        ),
      ),
    );
  }

  _OptionColors _resolveColors(QuizOptionState state, bool isDark) {
    switch (state) {
      case QuizOptionState.correct:
        return _OptionColors(
          bg: isDark ? const Color(0xFF064E3B) : MzColors.bgEmeraldTint,
          border: MzColors.semanticSuccess,
          text: isDark ? const Color(0xFF6EE7B7) : MzColors.semanticSuccess,
          badgeBg: MzColors.semanticSuccess,
          badgeFg: Colors.white,
        );
      case QuizOptionState.wrong:
        return _OptionColors(
          bg: isDark ? const Color(0xFF7F1D1D) : MzColors.bgRoseTint,
          border: MzColors.semanticDanger,
          text: isDark ? const Color(0xFFFCA5A5) : MzColors.semanticDanger,
          badgeBg: MzColors.semanticDanger,
          badgeFg: Colors.white,
        );
      case QuizOptionState.missed:
        return _OptionColors(
          bg: (isDark ? const Color(0xFF064E3B) : MzColors.bgEmeraldTint)
              .withValues(alpha: 0.5),
          border: MzColors.semanticSuccess.withValues(alpha: 0.5),
          text: isDark ? Colors.white70 : MzColors.textSecondary,
          badgeBg: MzColors.semanticSuccess.withValues(alpha: 0.3),
          badgeFg: MzColors.semanticSuccess,
        );
      case QuizOptionState.idle:
        return _OptionColors(
          bg: isDark ? const Color(0xFF1E293B) : MzColors.bgSurface,
          border: isDark ? const Color(0xFF334155) : MzColors.borderSubtle,
          text: isDark ? const Color(0xFFF1F5F9) : MzColors.textPrimary,
          badgeBg: isDark ? const Color(0xFF334155) : MzColors.bgSubtle,
          badgeFg: isDark ? const Color(0xFF94A3B8) : MzColors.textSecondary,
        );
    }
  }
}

class _OptionColors {
  const _OptionColors({
    required this.bg,
    required this.border,
    required this.text,
    required this.badgeBg,
    required this.badgeFg,
  });
  final Color bg;
  final Color border;
  final Color text;
  final Color badgeBg;
  final Color badgeFg;
}
