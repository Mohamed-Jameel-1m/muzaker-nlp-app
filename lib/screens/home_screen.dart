// home_screen.dart
// الشاشة الرئيسية — قائمة الحزم + تحديد وحذف + اختصارات الشات بوت وQR والإعدادات
// Home screen: hero card, stat tiles, multi-select deck list, quick actions

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../nlp/models/nlp_models.dart';
import '../state/muzaker_controller.dart';
import '../theme/muzaker_tokens.dart';
import '../widgets/bottom_nav_bar_widget.dart';
import '../widgets/stat_tile_widget.dart';
import '../widgets/study_deck_card_widget.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _selectionMode = false;
  final Set<String> _selectedIds = {};

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
        if (_selectedIds.isEmpty) _selectionMode = false;
      } else {
        _selectedIds.add(id);
      }
    });
  }

  Future<void> _deleteSelected(MuzakerController ctrl) async {
    if (_selectedIds.isEmpty) return;
    final count = _selectedIds.length;
    final isAr = ctrl.isArabicUi;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr ? 'حذف الحزم المحددة' : 'Delete Selected Decks'),
        content: Text(
          isAr
              ? 'هل أنت متأكد من حذف $count حزمة؟'
              : 'Are you sure you want to delete $count deck(s)?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: MzColors.semanticDanger,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isAr ? 'حذف' : 'Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ctrl.deleteDecks(Set.from(_selectedIds));
      if (!mounted) return;
      setState(() {
        _selectedIds.clear();
        _selectionMode = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<MuzakerController>();
    final decks = ctrl.decks;
    final isAr = ctrl.isArabicUi;

    final int totalCards = decks.fold<int>(
      0,
      (sum, deck) => sum + deck.flashcards.length,
    );
    final int avgMastery = decks.isEmpty
        ? 0
        : (decks.fold<double>(0, (sum, d) => sum + d.masteryPercent) /
                decks.length *
                100)
            .round();

    return Scaffold(
      bottomNavigationBar: const MuzakerBottomNav(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          ctrl.setNavIndex(1);
          Navigator.pushNamed(context, '/analyzer');
        },
        backgroundColor: MzColors.brandPrimary,
        foregroundColor: MzColors.textOnBrand,
        icon: const Icon(Icons.add_rounded),
        label: Text(
          isAr ? 'تحليل نص / PDF' : 'Analyze Text / PDF',
          style: MzTextStyles.bodyMedium.copyWith(
            color: MzColors.textOnBrand,
          ),
        ),
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── Header Bar ─────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  MzSpacing.lg,
                  MzSpacing.lg,
                  MzSpacing.lg,
                  MzSpacing.sm,
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        'assets/icon/app_icon.png',
                        width: 36,
                        height: 36,
                      ),
                    ),
                    const SizedBox(width: MzSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr ? 'مُذاكِر' : 'Muzaker',
                            style: MzTextStyles.headingSection.copyWith(
                              color: MzColors.brandPrimary,
                            ),
                          ),
                          if (ctrl.userProfile.isRegistered &&
                              ctrl.userProfile.name.isNotEmpty)
                            Text(
                              isAr
                                  ? 'أهلاً ${ctrl.userProfile.name} 👋'
                                  : 'Hi ${ctrl.userProfile.name} 👋',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: isAr ? 'شات بوت AI' : 'AI Chatbot',
                      icon: const Icon(Icons.smart_toy_rounded),
                      color: MzColors.brandPrimary,
                      onPressed: () => Navigator.pushNamed(context, '/chat'),
                    ),
                    IconButton(
                      tooltip: isAr ? 'ماسح QR' : 'QR Scanner',
                      icon: const Icon(Icons.qr_code_scanner_rounded),
                      color: MzColors.brandTeal,
                      onPressed: () => Navigator.pushNamed(context, '/qr'),
                    ),
                    IconButton(
                      tooltip: isAr ? 'الإعدادات' : 'Settings',
                      icon: const Icon(Icons.settings_rounded),
                      onPressed: () =>
                          Navigator.pushNamed(context, '/settings'),
                    ),
                  ],
                ),
              ),
            ),

            // ── Hero Card ──────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  MzSpacing.lg,
                  MzSpacing.sm,
                  MzSpacing.lg,
                  MzSpacing.lg,
                ),
                child: _HeroCard(
                  isAr: isAr,
                  hasResult: ctrl.hasResult,
                  result: ctrl.currentResult,
                  onStartTap: () {
                    ctrl.setNavIndex(1);
                    Navigator.pushNamed(context, '/analyzer');
                  },
                ),
              ),
            ),

            // ── Stat Tiles ─────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: MzSpacing.lg),
                child: Row(
                  children: [
                    Expanded(
                      child: StatTile(
                        label: isAr ? 'الحزم' : 'Decks',
                        value: '${decks.length}',
                        backgroundColor: MzColors.bgIndigoTint,
                        valueColor: MzColors.brandPrimary,
                      ),
                    ),
                    const SizedBox(width: MzSpacing.sm),
                    Expanded(
                      child: StatTile(
                        label: isAr ? 'البطاقات' : 'Cards',
                        value: '$totalCards',
                        backgroundColor: MzColors.bgTealTint,
                        valueColor: MzColors.brandTeal,
                      ),
                    ),
                    const SizedBox(width: MzSpacing.sm),
                    Expanded(
                      child: StatTile(
                        label: isAr ? 'الإتقان' : 'Mastery',
                        value: '$avgMastery%',
                        backgroundColor: MzColors.bgEmeraldTint,
                        valueColor: MzColors.semanticSuccess,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(
              child: SizedBox(height: MzSpacing.xl),
            ),

            // ── Section Header + Multi-Select Delete Controls ──────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: MzSpacing.lg),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _selectionMode
                            ? (isAr
                                ? 'تم تحديد ${_selectedIds.length}'
                                : '${_selectedIds.length} selected')
                            : (isAr ? 'حزم الدراسة' : 'Study Decks'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                    if (_selectionMode) ...[
                      TextButton(
                        onPressed: () {
                          setState(() {
                            if (_selectedIds.length == decks.length) {
                              _selectedIds.clear();
                            } else {
                              _selectedIds.addAll(decks.map((d) => d.id));
                            }
                          });
                        },
                        child: Text(
                          _selectedIds.length == decks.length
                              ? (isAr ? 'إلغاء الكل' : 'Deselect')
                              : (isAr ? 'تحديد الكل' : 'Select All'),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_rounded),
                        color: MzColors.semanticDanger,
                        tooltip: isAr ? 'حذف المحدد' : 'Delete selected',
                        onPressed: _selectedIds.isEmpty
                            ? null
                            : () => _deleteSelected(ctrl),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(() {
                          _selectionMode = false;
                          _selectedIds.clear();
                        }),
                      ),
                    ] else if (decks.isNotEmpty)
                      TextButton.icon(
                        onPressed: () => setState(() => _selectionMode = true),
                        icon: const Icon(Icons.checklist_rounded, size: 18),
                        label: Text(isAr ? 'تحديد وحذف' : 'Select'),
                      ),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(
              child: SizedBox(height: MzSpacing.sm),
            ),

            // ── Deck List or Empty State ───────────────────────────────────
            if (decks.isEmpty)
              SliverToBoxAdapter(
                child: _EmptyState(
                  isAr: isAr,
                  onAnalyze: () {
                    ctrl.setNavIndex(1);
                    Navigator.pushNamed(context, '/analyzer');
                  },
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) {
                    final deck = decks[i];
                    final isSelected = _selectedIds.contains(deck.id);
                    return GestureDetector(
                      onLongPress: () {
                        setState(() {
                          _selectionMode = true;
                          _selectedIds.add(deck.id);
                        });
                      },
                      child: Row(
                        children: [
                          if (_selectionMode)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                start: MzSpacing.sm,
                              ),
                              child: Checkbox(
                                value: isSelected,
                                onChanged: (_) => _toggleSelection(deck.id),
                              ),
                            ),
                          Expanded(
                            child: StudyDeckCard(
                              deck: deck,
                              onTap: () {
                                if (_selectionMode) {
                                  _toggleSelection(deck.id);
                                } else {
                                  Navigator.pushNamed(
                                    context,
                                    '/flashcards',
                                    arguments: deck.id,
                                  );
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                  childCount: decks.length,
                ),
              ),

            const SliverToBoxAdapter(
              child: SizedBox(height: 88),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.isAr,
    required this.hasResult,
    required this.result,
    required this.onStartTap,
  });

  final bool isAr;
  final bool hasResult;
  final NlpAnalysisResult? result;
  final VoidCallback onStartTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: hasResult
          ? () => Navigator.pushNamed(context, '/insights')
          : onStartTap,
      borderRadius: MzRadius.xlBr,
      child: Container(
        padding: const EdgeInsets.all(MzSpacing.xxl),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [MzColors.brandPrimary, MzColors.brandPrimaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: MzRadius.xlBr,
          boxShadow: MzShadows.hero,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text('📚', style: TextStyle(fontSize: 24)),
                const SizedBox(width: MzSpacing.sm),
                Expanded(
                  child: Text(
                    hasResult
                        ? (isAr ? 'آخر تحليل' : 'Latest Analysis')
                        : (isAr ? 'ابدأ المذاكرة الذكية' : 'Start Smart Study'),
                    style: MzTextStyles.headingCard.copyWith(
                      color: MzColors.textOnBrand,
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: MzColors.textOnBrand.withValues(alpha: 0.8),
                ),
              ],
            ),
            const SizedBox(height: MzSpacing.sm),
            Text(
              hasResult && result != null
                  ? result!.suggestedTitle
                  : (isAr
                      ? 'ارفع ملف PDF أو صوّر بالكاميرا أو الصق نصاً وسيستخرج مُذاكِر الملخص والبطاقات والاختبار تلقائياً'
                      : 'Upload a PDF, scan with camera, or paste text to generate summaries, flashcards & quizzes'),
              style: MzTextStyles.bodyRegular.copyWith(
                color: MzColors.textOnBrand.withValues(alpha: 0.88),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (hasResult && result != null) ...[
              const SizedBox(height: MzSpacing.lg),
              Row(
                children: [
                  _HeroStat(
                    value: '${result!.flashcards.length}',
                    label: isAr ? 'بطاقة' : 'Cards',
                  ),
                  _HeroStat(
                    value: '${result!.clozeQuestions.length}',
                    label: isAr ? 'سؤال' : 'Quiz',
                  ),
                  _HeroStat(
                    value: '${result!.keywords.length}',
                    label: isAr ? 'كلمة' : 'Terms',
                  ),
                  _HeroStat(
                    value: '${result!.readability.score}',
                    label: isAr ? 'قابلية' : 'Score',
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: MzTextStyles.monoMetric.copyWith(
              color: MzColors.textOnBrand,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: MzTextStyles.captionLabel.copyWith(
              color: MzColors.textOnBrand.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.isAr, required this.onAnalyze});
  final bool isAr;
  final VoidCallback onAnalyze;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: MzSpacing.xxl,
        vertical: MzSpacing.xxl,
      ),
      child: Column(
        children: [
          const Text('📂', style: TextStyle(fontSize: 48)),
          const SizedBox(height: MzSpacing.lg),
          Text(
            isAr ? 'لا توجد حزم بعد' : 'No decks yet',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: MzSpacing.sm),
          Text(
            isAr
                ? 'اضغط + لتحليل نص أو ملف PDF جديد وإنشاء حزمة دراسة'
                : 'Tap + to analyze text or PDF and create a study deck',
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: MzSpacing.xl),
          ElevatedButton.icon(
            onPressed: onAnalyze,
            icon: const Icon(Icons.add_rounded),
            label: Text(isAr ? 'تحليل نص / PDF' : 'Analyze Text / PDF'),
          ),
        ],
      ),
    );
  }
}
