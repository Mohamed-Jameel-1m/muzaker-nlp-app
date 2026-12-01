// bottom_nav_bar_widget.dart
// شريط التنقل السفلي — مطابق لمكوّن Muzaker/BottomNavBar في فيجما

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/muzaker_tokens.dart';
import '../state/muzaker_controller.dart';

class MuzakerBottomNav extends StatelessWidget {
  const MuzakerBottomNav({super.key});

  static const List<_NavItem> _items = [
    _NavItem(label: 'الرئيسية', icon: Icons.home_rounded, route: '/'),
    _NavItem(label: 'تحليل', icon: Icons.auto_awesome_rounded, route: '/analyzer'),
    _NavItem(label: 'بطاقات', icon: Icons.style_rounded, route: '/flashcards'),
    _NavItem(label: 'اختبار', icon: Icons.quiz_rounded, route: '/quiz'),
  ];

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<MuzakerController>();
    final current = ctrl.currentNavIndex;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = Theme.of(context).bottomNavigationBarTheme.backgroundColor ??
        (isDark ? const Color(0xFF1E293B) : MzColors.bgSurface);

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        boxShadow: isDark ? [] : MzShadows.bottomNav,
        border: isDark
            ? const Border(top: BorderSide(color: Color(0xFF334155), width: 1))
            : null,
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(_items.length, (i) {
              final item = _items[i];
              final isActive = i == current;
              return Expanded(
                child: InkWell(
                  onTap: () {
                    ctrl.setNavIndex(i);
                    Navigator.pushReplacementNamed(context, item.route);
                  },
                  splashColor: MzColors.brandPrimary.withValues(alpha: 0.08),
                  highlightColor: Colors.transparent,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: MzSpacing.md,
                          vertical: MzSpacing.xs,
                        ),
                        decoration: isActive
                            ? BoxDecoration(
                                color: MzColors.bgIndigoTint,
                                borderRadius: MzRadius.pillBr,
                              )
                            : null,
                        child: Icon(
                          item.icon,
                          size: 22,
                          color: isActive
                              ? MzColors.brandPrimary
                              : MzColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.label,
                        style: MzTextStyles.captionLabel.copyWith(
                          color: isActive
                              ? MzColors.brandPrimary
                              : MzColors.textMuted,
                          fontWeight: isActive
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final String label;
  final IconData icon;
  final String route;
  const _NavItem({
    required this.label,
    required this.icon,
    required this.route,
  });
}
