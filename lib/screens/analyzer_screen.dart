// analyzer_screen.dart
// شاشة تحليل النص — رفع PDF، عدسة الكاميرا (OCR + AI)، QR، نطق صوتي، ومستويات التلخيص
// Text analysis screen: PDF import, Camera OCR, QR, TTS, bilingual input, summary levels

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../nlp/models/nlp_models.dart';
import '../services/ai_service.dart';
import '../services/ocr_service.dart';
import '../services/pdf_service.dart';
import '../services/tts_service.dart';
import '../state/muzaker_controller.dart';
import '../theme/muzaker_tokens.dart';
import '../widgets/bottom_nav_bar_widget.dart';
import '../widgets/tts_button.dart';

class AnalyzerScreen extends StatefulWidget {
  const AnalyzerScreen({super.key});

  @override
  State<AnalyzerScreen> createState() => _AnalyzerScreenState();
}

class _AnalyzerScreenState extends State<AnalyzerScreen> {
  late final TextEditingController _textCtrl;
  NlpOptions _options = const NlpOptions();
  bool _isBusyImport = false;
  bool _inputRtl = true;

  @override
  void initState() {
    super.initState();
    final ctrl = context.read<MuzakerController>();
    _textCtrl = TextEditingController(text: ctrl.inputText);
    _options = ctrl.options;
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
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

  Future<void> _importPdf() async {
    setState(() => _isBusyImport = true);
    try {
      final res = await PdfService.pickAndExtract();
      if (!mounted) return;
      if (res == null) return;
      if (res.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'لم يتم العثور على نص قابل للاستخراج في هذا الـ PDF (قد يكون مصوراً — جرّب عدسة الكاميرا)',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      _textCtrl.text = res.text;
      context.read<MuzakerController>().setInputText(res.text);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✅ تم استخراج ${res.pageCount} صفحة من ${res.fileName}',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطأ في قراءة الـ PDF: $e'),
          backgroundColor: MzColors.semanticDanger,
        ),
      );
    } finally {
      if (mounted) setState(() => _isBusyImport = false);
    }
  }

  Future<void> _scanWithLens(ImageSource source) async {
    final ctrl = context.read<MuzakerController>();
    setState(() => _isBusyImport = true);
    try {
      final res = await OcrService.scanImage(
        source: source,
        provider: ctrl.settings.preferredAiProvider,
        apiKey: ctrl.settings.activeApiKey,
      );
      if (!mounted || res == null) return;
      if (res.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('لم يتم التعرف على نص في الصورة'),
          ),
        );
        return;
      }
      _textCtrl.text = res.text;
      ctrl.setInputText(res.text);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res.usedAiVision
                ? '✨ تم تحليل وترجمة الصورة بالذكاء الاصطناعي'
                : '📸 تم استخراج النص من الصورة',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطأ في العدسة: $e'),
          backgroundColor: MzColors.semanticDanger,
        ),
      );
    } finally {
      if (mounted) setState(() => _isBusyImport = false);
    }
  }

  void _showLensPicker() {
    final isAr = context.read<MuzakerController>().isArabicUi;
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(MzSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isAr ? '📸 عدسة مُذاكِر (OCR + ترجمة)' : '📸 Muzaker Lens (OCR)',
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
              const SizedBox(height: MzSpacing.md),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded,
                    color: MzColors.brandPrimary),
                title: Text(isAr ? 'تصوير بالكاميرا' : 'Take Photo'),
                onTap: () {
                  Navigator.pop(ctx);
                  _scanWithLens(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded,
                    color: MzColors.brandTeal),
                title: Text(isAr ? 'اختيار صورة من المعرض' : 'Choose from Gallery'),
                onTap: () {
                  Navigator.pop(ctx);
                  _scanWithLens(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _analyze(BuildContext context) async {
    final ctrl = context.read<MuzakerController>();
    ctrl.setInputText(_textCtrl.text);
    ctrl.setOptions(_options);

    await ctrl.analyzeText();

    if (!context.mounted) return;

    if (ctrl.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ctrl.errorMessage!),
          backgroundColor: MzColors.semanticDanger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      Navigator.pushNamed(context, '/insights');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<MuzakerController>();
    final isAr = ctrl.isArabicUi;

    // Sync if text arrived from QR scanner
    if (ctrl.inputText.isNotEmpty && _textCtrl.text != ctrl.inputText && !_isBusyImport) {
      _textCtrl.text = ctrl.inputText;
    }

    return Scaffold(
      bottomNavigationBar: const MuzakerBottomNav(),
      appBar: AppBar(
        elevation: 0,
        title: Text(isAr ? 'تحليل النص والملفات' : 'Analyze Text & Files'),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => _navigateBack(context),
        ),
        actions: [
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _textCtrl,
            builder: (_, val, __) => TtsIconButton(
              text: val.text,
              tooltip: isAr ? 'استماع / إيقاف' : 'Listen / Stop',
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _textCtrl,
            builder: (_, val, __) => val.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded),
                    tooltip: isAr ? 'مسح النص' : 'Clear',
                    onPressed: () {
                      _textCtrl.clear();
                      context.read<MuzakerController>().setInputText('');
                    },
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(MzSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Quick Import Bar (PDF / Camera Lens / QR / Chatbot) ───────
            Row(
              children: [
                Expanded(
                  child: _ImportTile(
                    icon: Icons.picture_as_pdf_rounded,
                    label: isAr ? 'رفع PDF' : 'Upload PDF',
                    color: MzColors.semanticDanger,
                    onTap: _isBusyImport ? null : _importPdf,
                  ),
                ),
                const SizedBox(width: MzSpacing.sm),
                Expanded(
                  child: _ImportTile(
                    icon: Icons.camera_alt_rounded,
                    label: isAr ? 'عدسة الكاميرا' : 'Camera Lens',
                    color: MzColors.brandPrimary,
                    onTap: _isBusyImport ? null : _showLensPicker,
                  ),
                ),
                const SizedBox(width: MzSpacing.sm),
                Expanded(
                  child: _ImportTile(
                    icon: Icons.qr_code_scanner_rounded,
                    label: 'QR',
                    color: MzColors.brandTeal,
                    onTap: () => Navigator.pushNamed(context, '/qr'),
                  ),
                ),
              ],
            ),

            if (_isBusyImport) ...[
              const SizedBox(height: MzSpacing.sm),
              const LinearProgressIndicator(),
            ],

            const SizedBox(height: MzSpacing.md),

            // ── Writing Direction Toggle (عربي / English) ─────────────────
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: MzSpacing.xs,
              runSpacing: MzSpacing.xs,
              children: [
                Text(
                  isAr ? 'اتجاه الكتابة:' : 'Input direction:',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                ChoiceChip(
                  label: const Text('عربي (RTL)'),
                  selected: _inputRtl,
                  onSelected: (_) => setState(() => _inputRtl = true),
                ),
                ChoiceChip(
                  label: const Text('English (LTR)'),
                  selected: !_inputRtl,
                  onSelected: (_) => setState(() => _inputRtl = false),
                ),
              ],
            ),

            const SizedBox(height: MzSpacing.sm),

            // ── Text area (scrollable inside fixed max height) ────────────
            Card(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: 150,
                  maxHeight: 220,
                ),
                child: TextField(
                  controller: _textCtrl,
                  maxLines: null,
                  minLines: 6,
                  expands: false,
                  keyboardType: TextInputType.multiline,
                  scrollPhysics: const BouncingScrollPhysics(),
                  textDirection:
                      _inputRtl ? TextDirection.rtl : TextDirection.ltr,
                  style: Theme.of(context)
                      .textTheme
                      .bodyLarge
                      ?.copyWith(height: 1.7),
                  decoration: InputDecoration(
                    filled: false,
                    hintText: isAr
                        ? 'الصق نص محاضرتك أو ارفع PDF أو صوّر بالكاميرا...'
                        : 'Paste lecture text, upload a PDF, or scan with camera...',
                    contentPadding: const EdgeInsets.all(MzSpacing.lg),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                  onChanged: (v) =>
                      context.read<MuzakerController>().setInputText(v),
                ),
              ),
            ),

            const SizedBox(height: MzSpacing.sm),

            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _textCtrl,
              builder: (_, v, __) => Text(
                '${v.text.length} ${isAr ? 'حرف' : 'chars'}',
                style: MzTextStyles.monoMetric.copyWith(
                  fontSize: 12,
                  color: MzColors.textMuted,
                ),
              ),
            ),

            const SizedBox(height: MzSpacing.lg),

            // ── Summary Level Selector (Easy -> Medium -> Hard) ───────────
            Text(
              isAr ? 'مستوى التلخيص (من السهل للصعب)' : 'Summary Level',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: MzSpacing.sm),
            SegmentedButton<SummaryLevel>(
              segments: [
                ButtonSegment(
                  value: SummaryLevel.easy,
                  label: Text(isAr ? '🟢 سهل' : '🟢 Easy'),
                ),
                ButtonSegment(
                  value: SummaryLevel.medium,
                  label: Text(isAr ? '🟡 متوسط' : '🟡 Medium'),
                ),
                ButtonSegment(
                  value: SummaryLevel.hard,
                  label: Text(isAr ? '🔴 مفصل' : '🔴 Hard'),
                ),
              ],
              selected: {ctrl.summaryLevel},
              onSelectionChanged: (sel) {
                ctrl.setSummaryLevel(sel.first);
                setState(() => _options = ctrl.options);
              },
            ),

            const SizedBox(height: MzSpacing.lg),

            // ── Preset templates ──────────────────────────────────────────
            Text(
              isAr ? 'نماذج جاهزة' : 'Preset Templates',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: MzSpacing.sm),
            Wrap(
              spacing: MzSpacing.sm,
              runSpacing: MzSpacing.sm,
              children: MuzakerController.presetTemplates.map((tpl) {
                return ActionChip(
                  label: Text(tpl['label'] ?? ''),
                  onPressed: () {
                    final text = tpl['text'] ?? '';
                    _textCtrl.text = text;
                    context.read<MuzakerController>().setInputText(text);
                    setState(() {});
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: MzSpacing.xl),

            // ── NLP Module toggles ─────────────────────────────────────────
            Text(
              isAr ? 'وحدات التحليل' : 'NLP Modules',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: MzSpacing.sm),
            Card(
              child: Column(
                children: [
                  _NlpToggle(
                    icon: Icons.bar_chart_rounded,
                    title: isAr ? 'استخراج الكلمات المفتاحية' : 'Keywords',
                    subtitle: 'TF-IDF',
                    value: _options.enableKeywords,
                    color: MzColors.brandPrimary,
                    onChanged: (v) => setState(
                      () => _options = _options.copyWith(enableKeywords: v),
                    ),
                  ),
                  const Divider(),
                  _NlpToggle(
                    icon: Icons.summarize_rounded,
                    title: isAr ? 'التلخيص التلقائي' : 'Auto Summary',
                    subtitle: 'TextRank + AI',
                    value: _options.enableSummary,
                    color: MzColors.brandTeal,
                    onChanged: (v) => setState(
                      () => _options = _options.copyWith(enableSummary: v),
                    ),
                  ),
                  const Divider(),
                  _NlpToggle(
                    icon: Icons.style_rounded,
                    title: isAr ? 'توليد البطاقات' : 'Flashcards',
                    subtitle: 'Flashcards',
                    value: _options.enableFlashcards,
                    color: MzColors.semanticSuccess,
                    onChanged: (v) => setState(
                      () => _options = _options.copyWith(enableFlashcards: v),
                    ),
                  ),
                  const Divider(),
                  _NlpToggle(
                    icon: Icons.quiz_rounded,
                    title: isAr ? 'أسئلة الاختيار المتعدد' : 'Multiple Choice',
                    subtitle: 'Cloze Quiz',
                    value: _options.enableQuiz,
                    color: MzColors.semanticWarning,
                    onChanged: (v) => setState(
                      () => _options = _options.copyWith(enableQuiz: v),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: MzSpacing.xxl),

            // ── Analyze button ────────────────────────────────────────────
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: ctrl.isAnalyzing ? null : () => _analyze(context),
                child: ctrl.isAnalyzing
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        isAr ? 'تحليل النص  🔍' : 'Analyze Text  🔍',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
              ),
            ),

            const SizedBox(height: MzSpacing.xl),
          ],
        ),
      ),
    );
  }
}

class _ImportTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _ImportTile({
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: MzRadius.mdBr,
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: MzSpacing.md,
          horizontal: MzSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: MzRadius.mdBr,
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NlpToggle extends StatelessWidget {
  const _NlpToggle({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.color,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final Color color;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: MzSpacing.lg,
        vertical: MzSpacing.sm,
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: MzRadius.smBr,
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: MzSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.bodyLarge),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: MzSpacing.sm),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeThumbColor: color,
          ),
        ],
      ),
    );
  }
}
