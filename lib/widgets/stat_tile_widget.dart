// stat_tile_widget.dart
// KPI tile — مطابق لـ Muzaker/StatTile في فيجما

import 'package:flutter/material.dart';
import '../theme/muzaker_tokens.dart';

class StatTile extends StatelessWidget {
  final String value;
  final String label;
  final Color? backgroundColor;
  final Color? valueColor;

  const StatTile({
    super.key,
    required this.value,
    required this.label,
    this.backgroundColor = MzColors.bgIndigoTint,
    this.valueColor = MzColors.brandPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: MzSpacing.md,
        vertical: MzSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: MzRadius.mdBr,
        border: Border.all(color: MzColors.borderSubtle),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: MzTextStyles.headingSection.copyWith(
              color: valueColor,
              fontFamily: 'JetBrainsMono',
              fontSize: 22,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: MzTextStyles.captionLabel),
        ],
      ),
    );
  }
}
