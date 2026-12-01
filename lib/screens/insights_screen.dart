// insights_screen.dart
// شاشة النتائج — ملخص متعدد المستويات + نطق + نسخ + مشاركة + تحميل PDF + شات بوت

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../nlp/models/nlp_models.dart';
import '../services/ai_service.dart';
import '../services/pdf_service.dart';
import '../services/tts_service.dart';
import '../state/muzaker_controller.dart';
import '../theme/muzaker_tokens.dart';
import '../widgets/keyword_chip_widget.dart';
import '../widgets/tts_button.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  final _deckTitleCtrl = TextEditingController();
  bool _exportingPdf = false;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    _deckTitleCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveDeck(BuildContext context) async {
    final ctrl = context.read<MuzakerController>();
    await ctrl.saveAsDeck(_deckTitleCtrl.text.trim());
    ctrl.setNavIndex(0);
    if (!context.mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/', (r) => false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ctrl.isArabicUi ? 'تم حفظ الحزمة ✅' : 'Deck saved ✅',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _exportPdf(MuzakerController ctrl, NlpAnalysisResult result) async {
    setState(() => _exportingPdf = true);
    try {
      final summaryText = result.summary.map((s) => '• ${s.sentence}').join('\n\n');
      final title = _deckTitleCtrl.text.trim().isNotEmpty
          ? _deckTitleCtrl.text.trim()
          : result.suggestedTitle;
      await PdfService.exportSummaryPdf(
        title: title,
        summaryText: summaryText,
        keywords: result.keywords.map((k) => k.keyword).toList(),
        aiSummaryText: ctrl.aiSummary,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطأ في تصدير PDF: $e'),
          backgroundColor: MzColors.semanticDanger,
        ),
      );
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
  }

  void _copyAll(MuzakerController ctrl, NlpAnalysisResult result) {
    final text = (ctrl.aiSummary != null && ctrl.aiSummary!.isNotEmpty)
        ? ctrl.aiSummary!
        : result.summary.map((s) => '• ${s.sentence}').join('\n');
    final kw = result.keywords.map((k) => k.keyword).join('، ');
    Clipboard.setData(ClipboardData(text: '$text\n\nالكلمات المفتاحية:\n$kw'));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ctrl.isArabicUi ? 'تم نسخ الملخص والكلمات 📋' : 'Copied 📋'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _shareAll(MuzakerController ctrl, NlpAnalysisResult result) {
    final text = (ctrl.aiSummary != null && ctrl.aiSummary!.isNotEmpty)
        ? ctrl.aiSummary!
        : result.summary.map((s) => '• ${s.sentence}').join('\n');
    Share.share('${result.suggestedTitle}\n\n$text');
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<MuzakerController>();
    final result = ctrl.currentResult;
    final isAr = ctrl.isArabicUi;

    if (result == null) {
      return Scaffold(
        appBar: AppBar(
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('⚠️', style: TextStyle(fontSize: 40)),
              const SizedBox(height: MzSpacing.lg),
              Text(
                isAr ? 'لا توجد نتائج' : 'No results yet',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: MzSpacing.lg),
              ElevatedButton(
                onPressed: () =>
                    Navigator.pushReplacementNamed(context, '/analyzer'),
                child: Text(isAr ? 'تحليل نص' : 'Analyze Text'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(isAr ? 'النتائج' : 'Insights'),
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: isAr ? 'اسأل الشات بوت' : 'Ask AI Chat',
            icon: const Icon(Icons.smart_toy_rounded),
            onPressed: () => Navigator.pushNamed(context, '/chat'),
          ),
          IconButton(
            tooltip: isAr ? 'تحميل PDF' : 'Download PDF',
            icon: _exportingPdf
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.picture_as_pdf_rounded),
            onPressed: _exportingPdf ? null : () => _exportPdf(ctrl, result),
          ),
          PopupMenuButton<String>(
            onSelected: (val) {
              if (val == 'copy') _copyAll(ctrl, result);
              if (val == 'share') _shareAll(ctrl, result);
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'copy',
                child: Row(
                  children: [
                    const Icon(Icons.copy_rounded, size: 18),
                    const SizedBox(width: 8),
                    Text(isAr ? 'نسخ الملخص' : 'Copy Summary'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'share',
                child: Row(
                  children: [
                    const Icon(Icons.share_rounded, size: 18),
                    const SizedBox(width: 8),
                    Text(isAr ? 'مشاركة' : 'Share'),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tab,
          labelColor: MzColors.brandPrimary,
          unselectedLabelColor: MzColors.textMuted,
          indicatorColor: MzColors.brandPrimary,
          indicatorWeight: 2.5,
          tabs: [
            Tab(text: isAr ? 'ملخص' : 'Summary'),
            Tab(text: isAr ? 'كلمات' : 'Keywords'),
            Tab(text: isAr ? 'تتبع' : 'Trace'),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [
                _SummaryTab(
                  summarySentences: result.summary,
                  ctrl: ctrl,
                ),
                _KeywordsTab(keywords: result.keywords, isAr: isAr),
                _TraceTab(result: result, isAr: isAr),
              ],
            ),
          ),

          // ── Bottom action bar ─────────────────────────────────────────
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              boxShadow: MzShadows.bottomNav,
            ),
            padding: EdgeInsets.fromLTRB(
              MzSpacing.lg,
              MzSpacing.md,
              MzSpacing.lg,
              MzSpacing.lg + MediaQuery.of(context).padding.bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _deckTitleCtrl,
                  decoration: InputDecoration(
                    hintText: result.suggestedTitle,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: MzSpacing.md,
                      vertical: MzSpacing.sm,
                    ),
                  ),
                ),
                const SizedBox(height: MzSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () =>
                            Navigator.pushNamed(context, '/flashcards'),
                        child: Text(isAr ? 'بطاقات 🃏' : 'Cards 🃏'),
                      ),
                    ),
                    const SizedBox(width: MzSpacing.sm),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: () => _saveDeck(context),
                        child: Text(isAr ? 'احفظ كحزمة 💾' : 'Save Deck 💾'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Summary tab with Multi-Level AI Summarizer & TTS ──────────────────────────
class _SummaryTab extends StatelessWidget {
  const _SummaryTab({required this.summarySentences, required this.ctrl});
  final List<ScoredSentence> summarySentences;
  final MuzakerController ctrl;

  @override
  Widget build(BuildContext context) {
    final isAr = ctrl.isArabicUi;

    return ListView(
      padding: const EdgeInsets.all(MzSpacing.lg),
      children: [
        // ── Multi-level Summary Controls ─────────────────────────────────
        Card(
          child: Padding(
            padding: const EdgeInsets.all(MzSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isAr
                            ? '⚡ تلخيص بمستويات (من السهل للصعب)'
                            : '⚡ Multi-Level Summary',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                    Text(
                      isAr ? 'ملخص ذكي' : 'Smart AI',
                      style: const TextStyle(
                        fontSize: 11,
                        color: MzColors.brandPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: MzSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: ctrl.isAiSummarizing
                            ? null
                            : () => ctrl
                                .generateMultiLevelSummary(SummaryLevel.easy),
                        child: Text(isAr ? '🟢 سهل' : '🟢 Easy'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: ctrl.isAiSummarizing
                            ? null
                            : () => ctrl
                                .generateMultiLevelSummary(SummaryLevel.medium),
                        child: Text(isAr ? '🟡 متوسط' : '🟡 Medium'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: ctrl.isAiSummarizing
                            ? null
                            : () => ctrl
                                .generateMultiLevelSummary(SummaryLevel.hard),
                        child: Text(isAr ? '🔴 صعب' : '🔴 Hard'),
                      ),
                    ),
                  ],
                ),
                if (ctrl.isAiSummarizing) ...[
                  const SizedBox(height: MzSpacing.sm),
                  const LinearProgressIndicator(),
                ],
                if (ctrl.aiSummaryError != null) ...[
                  const SizedBox(height: MzSpacing.sm),
                  Text(
                    ctrl.aiSummaryError!,
                    style: const TextStyle(
                      color: MzColors.semanticDanger,
                      fontSize: 12,
                    ),
                  ),
                ],
                if (ctrl.aiSummary != null && ctrl.aiSummary!.isNotEmpty) ...[
                  const SizedBox(height: MzSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(MzSpacing.md),
                    decoration: BoxDecoration(
                      color: MzColors.bgIndigoTint.withValues(alpha: 0.45),
                      borderRadius: MzRadius.mdBr,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SelectableText(
                          ctrl.aiSummary!,
                          style: const TextStyle(height: 1.6),
                        ),
                        const SizedBox(height: MzSpacing.sm),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TtsIconButton(
                              text: ctrl.aiSummary!,
                              tooltip: isAr ? 'استماع / إيقاف' : 'Listen / Stop',
                            ),
                            IconButton(
                              tooltip: isAr ? 'نسخ' : 'Copy',
                              icon: const Icon(Icons.copy_rounded),
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: ctrl.aiSummary!),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(isAr ? 'تم النسخ 📋' : 'Copied'),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        const SizedBox(height: MzSpacing.md),

        if (summarySentences.isEmpty)
          _centeredEmpty(
            isAr ? 'لا يوجد ملخص' : 'No summary',
            isAr ? 'قم بتمكين وحدة TextRank أولاً' : 'Enable TextRank first',
          )
        else
          ...summarySentences.map((s) {
            final pct = (s.score * 100).clamp(0, 100).round();
            return Card(
              margin: const EdgeInsets.only(bottom: MzSpacing.sm),
              child: Padding(
                padding: const EdgeInsets.all(MzSpacing.lg),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SelectableText(
                        s.text,
                        style: Theme.of(context)
                            .textTheme
                            .bodyLarge
                            ?.copyWith(height: 1.65),
                      ),
                    ),
                    const SizedBox(width: MzSpacing.sm),
                    Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: MzSpacing.xs,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: MzColors.bgIndigoTint,
                            borderRadius: MzRadius.smBr,
                          ),
                          child: Text(
                            '$pct',
                            style: MzTextStyles.monoMetric.copyWith(
                              fontSize: 11,
                              color: MzColors.brandPrimary,
                            ),
                          ),
                        ),
                        TtsIconButton(
                          text: s.text,
                          iconSize: 18,
                          color: MzColors.brandPrimary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _KeywordsTab extends StatelessWidget {
  const _KeywordsTab({required this.keywords, required this.isAr});
  final List<KeywordScore> keywords;
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    if (keywords.isEmpty) {
      return _centeredEmpty(
        isAr ? 'لا توجد كلمات مفتاحية' : 'No keywords',
        isAr ? 'قم بتمكين وحدة TF-IDF أولاً' : 'Enable TF-IDF first',
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(MzSpacing.lg),
      child: Wrap(
        spacing: MzSpacing.sm,
        runSpacing: MzSpacing.sm,
        children: keywords
            .map(
              (kw) => GestureDetector(
                onTap: () => TtsService.toggleSpeak(kw.keyword),
                child: KeywordChip(keyword: kw),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _TraceTab extends StatelessWidget {
  const _TraceTab({required this.result, required this.isAr});
  final NlpAnalysisResult result;
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final trace = result.trace;
    final readability = result.readability;

    return ListView(
      padding: const EdgeInsets.all(MzSpacing.lg),
      children: [
        _SectionHeader(title: isAr ? 'مراحل المعالجة' : 'Processing Pipeline'),
        const SizedBox(height: MzSpacing.sm),
        _TraceCard(
          rows: [
            _TraceRow(isAr ? 'الجمل المعالجة' : 'Sentences', '${trace.sentenceCount}'),
            _TraceRow(isAr ? 'إجمالي الرموز' : 'Raw Tokens', '${trace.rawTokenCount}'),
            _TraceRow(isAr ? 'بعد إزالة التوقف' : 'Filtered Tokens', '${trace.filteredTokenCount}'),
            _TraceRow(isAr ? 'الجذور الفريدة' : 'Unique Stems', '${trace.uniqueTermCount}'),
            _TraceRow(isAr ? 'وقت المعالجة' : 'Processing Time', '${trace.processingMs} ms'),
          ],
        ),
        const SizedBox(height: MzSpacing.lg),
        _SectionHeader(title: isAr ? 'قابلية القراءة' : 'Readability'),
        const SizedBox(height: MzSpacing.sm),
        _TraceCard(
          rows: [
            _TraceRow(isAr ? 'النتيجة' : 'Score', '${readability.score}/100'),
            _TraceRow(isAr ? 'المستوى' : 'Level', readability.levelLabel),
            _TraceRow(
              isAr ? 'متوسط طول الجملة' : 'Avg Sentence Length',
              readability.avgSentenceLength.toStringAsFixed(1),
            ),
            _TraceRow(
              isAr ? 'التنوع اللفظي' : 'Lexical Diversity',
              '${(readability.lexicalDiversity * 100).toStringAsFixed(1)}%',
            ),
            _TraceRow(
              isAr ? 'وقت القراءة المقدّر' : 'Est. Read Time',
              '${readability.estimatedMinutes.toStringAsFixed(1)} min',
            ),
            _TraceRow(isAr ? 'لغة النص' : 'Language', _langLabel(readability.languageMix)),
          ],
        ),
      ],
    );
  }

  String _langLabel(ScriptLanguage lang) {
    switch (lang) {
      case ScriptLanguage.arabic:
        return 'عربي 🇸🇦';
      case ScriptLanguage.english:
        return 'English 🇬🇧';
      case ScriptLanguage.mixed:
        return 'مختلط';
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
    );
  }
}

class _TraceCard extends StatelessWidget {
  const _TraceCard({required this.rows});
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: MzSpacing.lg,
          vertical: MzSpacing.sm,
        ),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              rows[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _TraceRow extends StatelessWidget {
  const _TraceRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MzSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          Text(
            value,
            style: MzTextStyles.monoMetric.copyWith(
              color: MzColors.brandPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

Widget _centeredEmpty(String title, String sub) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(MzSpacing.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🔍', style: TextStyle(fontSize: 40)),
          const SizedBox(height: MzSpacing.lg),
          Text(title, style: MzTextStyles.headingCard),
          const SizedBox(height: MzSpacing.sm),
          Text(sub, style: MzTextStyles.bodyRegular),
        ],
      ),
    ),
  );
}
