// keyword_chip_widget.dart
// Keyword chip with TF-IDF score badge — مطابق لـ Muzaker/KeywordChip

import 'package:flutter/material.dart';
import '../theme/muzaker_tokens.dart';
import '../nlp/models/nlp_models.dart';

class KeywordChip extends StatelessWidget {
  final KeywordScore keyword;
  final VoidCallback? onTap;

  const KeywordChip({super.key, required this.keyword, this.onTap});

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
          color: MzColors.bgIndigoTint,
          borderRadius: MzRadius.pillBr,
          border: Border.all(color: MzColors.borderBrand),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              keyword.keyword,
              style: MzTextStyles.captionLabel.copyWith(
                color: MzColors.brandPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: MzSpacing.xs),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 5,
                vertical: 1,
              ),
              decoration: BoxDecoration(
                color: MzColors.brandPrimary,
                borderRadius: MzRadius.pillBr,
              ),
              child: Text(
                keyword.score.toStringAsFixed(2),
                style: MzTextStyles.captionLabel.copyWith(
                  color: MzColors.textOnBrand,
                  fontFamily: 'JetBrainsMono',
                  fontSize: 10,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
