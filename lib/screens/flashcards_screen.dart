// flashcards_screen.dart
// شاشة البطاقات التعليمية — PageView مع تقييم الإتقان، ترجمة تحت الجملة، وتلميح ذكي
// Flashcards screen: swipeable cards, Dark Mode, inline translation, TTS, and Hint

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/study_deck.dart';
import '../nlp/models/nlp_models.dart';
import '../state/muzaker_controller.dart';
import '../theme/muzaker_tokens.dart';
import '../widgets/bottom_nav_bar_widget.dart';
import '../widgets/flashcard_widget.dart';
import '../widgets/tts_button.dart';

class FlashcardsScreen extends StatefulWidget {
  const FlashcardsScreen({super.key});

  @override
  State<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends State<FlashcardsScreen> {
  final PageController _pageCtrl = PageController();
  int _currentPage = 0;
  bool _showingAnswer = false;
  String? _translatedText;
  String? _hintText;
  bool _isTranslating = false;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  StudyDeck? _findDeck(MuzakerController ctrl, String? deckId) {
    if (deckId != null) {
      for (final d in ctrl.decks) {
        if (d.id == deckId) return d;
      }
      return null;
    }
    return null;
  }

  Future<void> _translateCard(FlashcardItem card) async {
    if (_translatedText != null) {
      setState(() => _translatedText = null);
      return;
    }
    setState(() => _isTranslating = true);
    try {
      final raw = _showingAnswer ? card.answer : card.question;
      final isCardAr = RegExp(r'[\u0600-\u06FF]').hasMatch(raw);
      final translated = await context.read<MuzakerController>().translateText(
            raw,
            toArabic: !isCardAr,
          );
      if (!mounted) return;
      setState(() => _translatedText = translated);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    } finally {
      if (mounted) setState(() => _isTranslating = false);
    }
  }

  void _toggleHint(FlashcardItem card) {
    if (_hintText != null) {
      setState(() => _hintText = null);
      return;
    }
    final words = card.answer.trim().split(RegExp(r'\s+'));
    String hint;
    if (words.length <= 2) {
      final first = card.answer.trim();
      hint = first.length > 3
          ? 'تبدأ بـ: "${first.substring(0, (first.length / 2).ceil())}..."'
          : 'الكلمة الأساسية: ${card.keyword}';
    } else {
      final preview = words.take(4).join(' ');
      hint = 'تلميح: $preview ... (${words.length} كلمة)';
    }
    setState(() => _hintText = hint);
  }

  void _navigateBack(BuildContext context) {
    final ctrl = context.read<MuzakerController>();
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      ctrl.setNavIndex(0);
      Navigator.pushReplacementNamed(context, '/');
    }
  }

  void _rate(
    BuildContext context,
    StudyDeck? deck,
    int totalCards,
    String cardId,
    CardRating rating,
  ) {
    if (deck != null) {
      context
          .read<MuzakerController>()
          .updateCardRating(deck.id, cardId, rating);
    }

    if (_currentPage < totalCards - 1) {
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
      setState(() {
        _showingAnswer = false;
        _translatedText = null;
        _hintText = null;
      });
    } else {
      setState(() {
        _showingAnswer = false;
        _translatedText = null;
        _hintText = null;
      });
      _showFinishedDialog(context, totalCards);
    }
  }

  void _showFinishedDialog(BuildContext context, int total) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: MzRadius.lgBr),
        title: const Text(
          '🎉 أحسنت!',
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.right,
        ),
        content: Text(
          'أتممت جميع البطاقات الـ $total بنجاح.',
          style: Theme.of(context).textTheme.bodyMedium,
          textDirection: TextDirection.rtl,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          OutlinedButton(
            onPressed: () {
              Navigator.pop(context);
              _pageCtrl.jumpToPage(0);
              setState(() {
                _currentPage = 0;
                _showingAnswer = false;
                _translatedText = null;
                _hintText = null;
              });
            },
            child: const Text('إعادة'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              final ctrl = context.read<MuzakerController>();
              ctrl.setNavIndex(0);
              Navigator.pushNamedAndRemoveUntil(context, '/', (r) => false);
            },
            child: const Text('الرئيسية'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final deckId = ModalRoute.of(context)?.settings.arguments as String?;
    final ctrl = context.watch<MuzakerController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    StudyDeck? deck = _findDeck(ctrl, deckId);

    List<FlashcardItem> flashcards;
    String title;
    if (deck != null) {
      flashcards = deck.flashcards;
      title = deck.title;
    } else if (ctrl.currentResult != null &&
        ctrl.currentResult!.flashcards.isNotEmpty) {
      flashcards = ctrl.currentResult!.flashcards;
      title = ctrl.currentResult!.suggestedTitle;
    } else {
      StudyDeck? nonEmptyDeck;
      for (final d in ctrl.decks) {
        if (d.flashcards.isNotEmpty) {
          nonEmptyDeck = d;
          break;
        }
      }
      deck = nonEmptyDeck;
      flashcards = nonEmptyDeck?.flashcards ?? const [];
      title = nonEmptyDeck?.title ?? 'بطاقات';
    }

    if (flashcards.isEmpty) {
      return Scaffold(
        appBar: _buildAppBar(title, context, deck?.id),
        bottomNavigationBar: deckId == null ? const MuzakerBottomNav() : null,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(MzSpacing.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🃏', style: TextStyle(fontSize: 48)),
                const SizedBox(height: MzSpacing.lg),
                Text(
                  'لا توجد بطاقات متاحة حالياً',
                  style: Theme.of(context).textTheme.titleLarge,
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: MzSpacing.sm),
                Text(
                  'حلّل نصاً جديداً لتوليد بطاقات المذاكرة تلقائياً',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: MzSpacing.xl),
                ElevatedButton(
                  onPressed: () {
                    ctrl.setNavIndex(1);
                    Navigator.pushNamed(context, '/analyzer');
                  },
                  child: const Text('تحليل نص'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final safePage = _currentPage.clamp(0, flashcards.length - 1);
    final progress = (safePage + 1) / flashcards.length;

    return Scaffold(
      appBar: _buildAppBar(title, context, deck?.id),
      bottomNavigationBar: deckId == null ? const MuzakerBottomNav() : null,
      body: SafeArea(
        child: Column(
          children: [
            // ── Progress bar ──────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: MzSpacing.lg,
                vertical: MzSpacing.sm,
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${safePage + 1} / ${flashcards.length}',
                        style: MzTextStyles.monoMetric.copyWith(fontSize: 12),
                      ),
                      Text(
                        '${(progress * 100).round()}%',
                        style: MzTextStyles.captionLabel.copyWith(
                          color: isDark
                              ? const Color(0xFF818CF8)
                              : MzColors.brandPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: MzSpacing.xs),
                  ClipRRect(
                    borderRadius: MzRadius.pillBr,
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: isDark
                          ? const Color(0xFF334155)
                          : MzColors.bgSubtle,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        MzColors.brandPrimary,
                      ),
                      minHeight: 5,
                    ),
                  ),
                ],
              ),
            ),

            // ── Card PageView (inline translation & hint rendered inside) ──
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: MzSpacing.lg),
                child: PageView.builder(
                  controller: _pageCtrl,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (i) => setState(() {
                    _currentPage = i;
                    _showingAnswer = false;
                    _translatedText = null;
                    _hintText = null;
                  }),
                  itemCount: flashcards.length,
                  itemBuilder: (context, i) {
                    final card = flashcards[i];
                    return Padding(
                      padding:
                          const EdgeInsets.symmetric(vertical: MzSpacing.md),
                      child: FlashcardWidget(
                        key: ValueKey(card.id),
                        card: card,
                        translatedText: i == safePage ? _translatedText : null,
                        hintText: i == safePage ? _hintText : null,
                        onFlip: (showing) => setState(() {
                          _showingAnswer = showing;
                          _translatedText = null;
                        }),
                      ),
                    );
                  },
                ),
              ),
            ),

            // ── Action Bar: TTS + Translate + Hint ─────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: MzSpacing.lg),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: MzSpacing.sm,
                runSpacing: MzSpacing.xs,
                children: [
                  TtsOutlinedButton(
                    text: _showingAnswer
                        ? flashcards[safePage].answer
                        : flashcards[safePage].question,
                  ),
                  OutlinedButton.icon(
                    onPressed: _isTranslating
                        ? null
                        : () => _translateCard(flashcards[safePage]),
                    icon: _isTranslating
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: Image.asset(
                              'assets/icon/app_icon.png',
                              width: 20,
                              height: 20,
                            ),
                          ),
                    label: Text(
                      _translatedText != null ? 'الأصلي' : 'ترجمة',
                    ),
                  ),
                  if (!_showingAnswer)
                    OutlinedButton.icon(
                      onPressed: () => _toggleHint(flashcards[safePage]),
                      icon: Icon(
                        Icons.lightbulb_outline_rounded,
                        size: 18,
                        color: _hintText != null
                            ? MzColors.semanticWarning
                            : null,
                      ),
                      label: Text(_hintText != null ? 'إخفاء التلميح' : 'تلميح 💡'),
                    ),
                ],
              ),
            ),

            // ── Rating row (visible after flip) ──────────────────────────
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 280),
              crossFadeState: _showingAnswer
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              firstChild: const Padding(
                padding: EdgeInsets.all(MzSpacing.md),
                child: Text(
                  'اقلب البطاقة للتقييم',
                  style: MzTextStyles.captionLabel,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                ),
              ),
              secondChild: _RatingRow(
                onRate: (rating) {
                  final card = flashcards[safePage];
                  _rate(context, deck, flashcards.length, card.id, rating);
                },
              ),
            ),

            SizedBox(
              height: MediaQuery.of(context).padding.bottom + MzSpacing.sm,
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    String title,
    BuildContext context,
    String? activeDeckId,
  ) {
    return AppBar(
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded),
        onPressed: () => _navigateBack(context),
      ),
      title: Text(
        title,
        textDirection: TextDirection.rtl,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      centerTitle: true,
      actions: [
        IconButton(
          icon: const Icon(Icons.quiz_rounded),
          tooltip: 'اختبار',
          onPressed: () => Navigator.pushNamed(
            context,
            '/quiz',
            arguments: activeDeckId,
          ),
        ),
      ],
    );
  }
}

// ── Rating row ────────────────────────────────────────────────────────────────
class _RatingRow extends StatelessWidget {
  const _RatingRow({required this.onRate});
  final ValueChanged<CardRating> onRate;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MzSpacing.lg,
        MzSpacing.xs,
        MzSpacing.lg,
        MzSpacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: _RatingButton(
              label: '😓 صعب',
              color: MzColors.semanticDanger,
              bg: isDark ? const Color(0xFF450A0A) : MzColors.bgRoseTint,
              onTap: () => onRate(CardRating.hard),
            ),
          ),
          const SizedBox(width: MzSpacing.sm),
          Expanded(
            child: _RatingButton(
              label: '🙂 حسناً',
              color: MzColors.semanticWarning,
              bg: isDark ? const Color(0xFF422006) : MzColors.bgAmberTint,
              onTap: () => onRate(CardRating.good),
            ),
          ),
          const SizedBox(width: MzSpacing.sm),
          Expanded(
            child: _RatingButton(
              label: '😊 سهل',
              color: MzColors.semanticSuccess,
              bg: isDark ? const Color(0xFF064E3B) : MzColors.bgEmeraldTint,
              onTap: () => onRate(CardRating.mastered),
            ),
          ),
        ],
      ),
    );
  }
}

class _RatingButton extends StatelessWidget {
  const _RatingButton({
    required this.label,
    required this.color,
    required this.bg,
    required this.onTap,
  });

  final String label;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: MzSpacing.md),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: MzRadius.lgBr,
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: MzTextStyles.bodyMedium.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
