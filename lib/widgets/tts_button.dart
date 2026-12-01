// tts_button.dart
// زر النطق الصوتي — يضيء بإضاءة شفافة خفيفة أثناء القراءة ويتوقف فوراً عند الضغط مرة أخرى

import 'package:flutter/material.dart';
import '../services/tts_service.dart';
import '../theme/muzaker_tokens.dart';

class TtsIconButton extends StatelessWidget {
  const TtsIconButton({
    super.key,
    required this.text,
    this.iconSize = 20,
    this.tooltip = 'نطق / إيقاف',
    this.color,
  });

  final String text;
  final double iconSize;
  final String tooltip;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final activeColor = color ?? MzColors.brandPrimary;
    return ValueListenableBuilder<bool>(
      valueListenable: TtsService.isSpeakingNotifier,
      builder: (_, speaking, __) {
        return ValueListenableBuilder<String?>(
          valueListenable: TtsService.activeTextNotifier,
          builder: (_, activeText, __) {
            final isActive = speaking &&
                activeText != null &&
                activeText == text.trim() &&
                text.trim().isNotEmpty;

            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive
                    ? activeColor.withValues(alpha: 0.16)
                    : Colors.transparent,
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: activeColor.withValues(alpha: 0.28),
                          blurRadius: 12,
                          spreadRadius: 1,
                        ),
                      ]
                    : const [],
              ),
              child: IconButton(
                tooltip: tooltip,
                icon: Icon(
                  isActive
                      ? Icons.stop_circle_outlined
                      : Icons.volume_up_rounded,
                  size: iconSize,
                  color: isActive ? activeColor : color,
                ),
                onPressed: () => TtsService.toggleSpeak(text),
              ),
            );
          },
        );
      },
    );
  }
}

class TtsOutlinedButton extends StatelessWidget {
  const TtsOutlinedButton({
    super.key,
    required this.text,
    this.idleLabel = 'نطق 🔊',
    this.activeLabel = 'إيقاف ⏹',
  });

  final String text;
  final String idleLabel;
  final String activeLabel;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: TtsService.isSpeakingNotifier,
      builder: (_, speaking, __) {
        return ValueListenableBuilder<String?>(
          valueListenable: TtsService.activeTextNotifier,
          builder: (_, activeText, __) {
            final isActive = speaking &&
                activeText != null &&
                activeText == text.trim() &&
                text.trim().isNotEmpty;

            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              decoration: BoxDecoration(
                borderRadius: MzRadius.lgBr,
                color: isActive
                    ? MzColors.brandPrimary.withValues(alpha: 0.12)
                    : Colors.transparent,
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: MzColors.brandPrimary.withValues(alpha: 0.24),
                          blurRadius: 12,
                          spreadRadius: 1,
                        ),
                      ]
                    : const [],
              ),
              child: OutlinedButton.icon(
                onPressed: () => TtsService.toggleSpeak(text),
                icon: Icon(
                  isActive ? Icons.stop_rounded : Icons.volume_up_rounded,
                  size: 18,
                ),
                label: Text(isActive ? activeLabel : idleLabel),
              ),
            );
          },
        );
      },
    );
  }
}
