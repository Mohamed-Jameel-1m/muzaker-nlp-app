// study_deck_card_widget.dart
// بطاقة حزمة الدراسة — تعرض عنوان الحزمة والميتا ونسبة الإتقان
// Study deck summary card with mastery progress bar

import 'package:flutter/material.dart';
import '../models/study_deck.dart';
import '../theme/muzaker_tokens.dart';

class StudyDeckCard extends StatelessWidget {
  const StudyDeckCard({
    super.key,
    required this.deck,
    this.onTap,
  });

  final StudyDeck deck;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final mastery = deck.masteryPercent.clamp(0.0, 1.0);
    final masteryPercent = (mastery * 100).round();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(
          horizontal: MzSpacing.lg,
          vertical: MzSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: MzRadius.lgBr,
          boxShadow: Theme.of(context).brightness == Brightness.dark
              ? []
              : MzShadows.card,
        ),
        child: Padding(
          padding: const EdgeInsets.all(MzSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Title row ────────────────────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: Text(
                      deck.title,
                      style: MzTextStyles.headingCard,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.rtl,
                    ),
                  ),
                  const SizedBox(width: MzSpacing.sm),
                  _MasteryBadge(masteryPercent: masteryPercent),
                ],
              ),

              const SizedBox(height: MzSpacing.sm),

              // ── Meta (cards · questions) ─────────────────────────────────
              Text(
                deck.meta,
                style: MzTextStyles.captionLabel,
                textDirection: TextDirection.rtl,
              ),

              const SizedBox(height: MzSpacing.md),

              // ── Mastery progress bar ─────────────────────────────────────
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'مستوى الإتقان',
                        style: MzTextStyles.captionLabel,
                        textDirection: TextDirection.rtl,
                      ),
                      Text(
                        '$masteryPercent%',
                        style: MzTextStyles.monoMetric.copyWith(
                          fontSize: 11,
                          color: MzColors.brandPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: MzSpacing.xs),
                  ClipRRect(
                    borderRadius: MzRadius.pillBr,
                    child: LinearProgressIndicator(
                      value: mastery,
                      backgroundColor: MzColors.bgSubtle,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _masteryColor(mastery),
                      ),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: MzSpacing.md),

              // ── Action row ───────────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _ChipButton(
                    icon: Icons.style_rounded,
                    label: 'بطاقات',
                    color: MzColors.brandPrimary,
                    onTap: onTap,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _masteryColor(double mastery) {
    if (mastery >= 0.8) return MzColors.semanticSuccess;
    if (mastery >= 0.5) return MzColors.brandPrimary;
    if (mastery >= 0.2) return MzColors.semanticWarning;
    return MzColors.textMuted;
  }
}

// ── Mastery badge ──────────────────────────────────────────────────────────────
class _MasteryBadge extends StatelessWidget {
  const _MasteryBadge({required this.masteryPercent});
  final int masteryPercent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: MzSpacing.sm,
        vertical: MzSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: MzColors.bgIndigoTint,
        borderRadius: MzRadius.pillBr,
      ),
      child: Text(
        '$masteryPercent%',
        style: MzTextStyles.captionLabel.copyWith(
          color: MzColors.brandPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ── Small chip button ─────────────────────────────────────────────────────────
class _ChipButton extends StatelessWidget {
  const _ChipButton({
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: MzSpacing.md,
          vertical: MzSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: MzRadius.pillBr,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: MzSpacing.xs),
            Text(
              label,
              style: MzTextStyles.captionLabel.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
