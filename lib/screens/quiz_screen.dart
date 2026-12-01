// quiz_screen.dart
// شاشة الاختبار المتنوع — اختيار من متعدد + صح وخطأ + مقالي (سهل / متوسط / صعب) + دعم الوضع الليلي
// Quiz screen: MCQ, True/False, and Essay questions with difficulty badges & Dark Mode

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/study_deck.dart';
import '../nlp/models/nlp_models.dart';
import '../state/muzaker_controller.dart';
import '../theme/muzaker_tokens.dart';
import '../widgets/bottom_nav_bar_widget.dart';
import '../widgets/quiz_option_widget.dart';
import '../widgets/tts_button.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int _questionIndex = 0;
  int _score = 0;
  int? _selectedIndex;
  bool _answered = false;
  bool _essayPassed = false;
  String? _translatedQuestion;
  bool _isTranslating = false;
  final TextEditingController _essayCtrl = TextEditingController();

  @override
  void dispose() {
    _essayCtrl.dispose();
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

  List<ClozeQuestion>? _questions(BuildContext context) {
    final ctrl = context.read<MuzakerController>();
    final deckId = ModalRoute.of(context)?.settings.arguments as String?;

    if (deckId != null) {
      StudyDeck? deck;
      for (final d in ctrl.decks) {
        if (d.id == deckId) {
          deck = d;
          break;
        }
      }
      if (deck != null && deck.quizQuestions.isNotEmpty) {
        return deck.quizQuestions;
      }
    }

    if (ctrl.currentResult != null &&
        ctrl.currentResult!.clozeQuestions.isNotEmpty) {
      return ctrl.currentResult!.clozeQuestions;
    }

    for (final d in ctrl.decks) {
      if (d.quizQuestions.isNotEmpty) return d.quizQuestions;
    }
    return null;
  }

  void _advance(BuildContext context, int totalQuestions) {
    if (_questionIndex < totalQuestions - 1) {
      setState(() {
        _questionIndex++;
        _selectedIndex = null;
        _answered = false;
        _essayPassed = false;
        _translatedQuestion = null;
        _essayCtrl.clear();
      });
    } else {
      final ctrl = context.read<MuzakerController>();
      final title = ctrl.currentResult?.suggestedTitle ?? 'اختبار سريع';
      ctrl.addQuizAttempt(title, _score, totalQuestions);
      setState(() {
        _questionIndex = totalQuestions;
        _translatedQuestion = null;
        _essayCtrl.clear();
      });
    }
  }

  void _selectOption(
    BuildContext context,
    int idx,
    int correctIdx,
    int totalQuestions,
  ) {
    if (_answered) return;

    final isCorrect = idx == correctIdx;
    if (isCorrect) _score++;

    setState(() {
      _selectedIndex = idx;
      _answered = true;
    });

    Future.delayed(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      _advance(context, totalQuestions);
    });
  }

  void _submitEssay(ClozeQuestion q) {
    if (_answered) return;
    final userAns = _essayCtrl.text.trim().toLowerCase();
    final target = q.targetTerm.toLowerCase();
    final refWords = q.answer
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 3)
        .toSet();
    final matchedRef = refWords.where((w) => userAns.contains(w)).length;
    final passed = userAns.isNotEmpty &&
        (userAns.contains(target) ||
            matchedRef >= 2 ||
            userAns.split(RegExp(r'\s+')).length >= 4);

    if (passed) _score++;
    setState(() {
      _answered = true;
      _essayPassed = passed;
    });
  }

  void _reset() {
    setState(() {
      _questionIndex = 0;
      _score = 0;
      _selectedIndex = null;
      _answered = false;
      _essayPassed = false;
      _translatedQuestion = null;
      _essayCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<MuzakerController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final deckId = ModalRoute.of(context)?.settings.arguments as String?;
    final questions = _questions(context);

    if (questions == null || questions.isEmpty) {
      return Scaffold(
        appBar: _buildAppBar(context),
        bottomNavigationBar: deckId == null ? const MuzakerBottomNav() : null,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(MzSpacing.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('❓', style: TextStyle(fontSize: 48)),
                const SizedBox(height: MzSpacing.lg),
                Text(
                  'لا توجد أسئلة متاحة حالياً',
                  style: Theme.of(context).textTheme.titleLarge,
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: MzSpacing.sm),
                Text(
                  'قم بتحليل نص أولاً لتوليد أسئلة متنوعة (اختياري، صح/خطأ، ومقالي)',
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

    // ── Finished screen ─────────────────────────────────────────────────────
    if (_questionIndex >= questions.length) {
      final pct = (_score / questions.length * 100).round();
      return Scaffold(
        appBar: _buildAppBar(context),
        bottomNavigationBar: deckId == null ? const MuzakerBottomNav() : null,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(MzSpacing.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  pct >= 70 ? '🏆' : '📖',
                  style: const TextStyle(fontSize: 64),
                ),
                const SizedBox(height: MzSpacing.lg),
                Text(
                  pct >= 70 ? 'أحسنت!' : 'استمر في المذاكرة!',
                  style: Theme.of(context).textTheme.displayLarge,
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: MzSpacing.sm),
                Text(
                  'أجبت صح على $_score من ${questions.length} سؤال',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: MzSpacing.xl),
                SizedBox(
                  width: 120,
                  height: 120,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 120,
                        height: 120,
                        child: CircularProgressIndicator(
                          value: _score / questions.length,
                          strokeWidth: 10,
                          backgroundColor: isDark
                              ? const Color(0xFF334155)
                              : MzColors.bgSubtle,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            pct >= 70
                                ? MzColors.semanticSuccess
                                : MzColors.semanticWarning,
                          ),
                        ),
                      ),
                      Text(
                        '$pct%',
                        style: MzTextStyles.monoMetric.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: pct >= 70
                              ? MzColors.semanticSuccess
                              : MzColors.semanticWarning,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: MzSpacing.xxl),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          ctrl.setNavIndex(0);
                          Navigator.pushNamedAndRemoveUntil(
                            context,
                            '/',
                            (r) => false,
                          );
                        },
                        child: const Text('الرئيسية'),
                      ),
                    ),
                    const SizedBox(width: MzSpacing.sm),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _reset,
                        child: const Text('أعد الاختبار'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    // ── Active quiz ─────────────────────────────────────────────────────────
    final q = questions[_questionIndex];
    final total = questions.length;
    final progress = (_questionIndex + 1) / total;
    final cardBg = Theme.of(context).cardColor;
    final borderColor =
        isDark ? const Color(0xFF334155) : MzColors.borderSubtle;

    return Scaffold(
      appBar: _buildAppBar(context),
      bottomNavigationBar: deckId == null ? const MuzakerBottomNav() : null,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(MzSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Score + progress ──────────────────────────────────────────
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: MzSpacing.md,
                      vertical: MzSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF064E3B)
                          : MzColors.bgEmeraldTint,
                      borderRadius: MzRadius.pillBr,
                    ),
                    child: Text(
                      '✓ $_score',
                      style: MzTextStyles.monoMetric.copyWith(
                        color: MzColors.semanticSuccess,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _QuestionTypeBadge(type: q.type),
                  const Spacer(),
                  Text(
                    '${_questionIndex + 1} / $total',
                    style: MzTextStyles.monoMetric.copyWith(
                      fontSize: 12,
                      color: MzColors.textMuted,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: MzSpacing.sm),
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

              const SizedBox(height: MzSpacing.lg),

              // ── Question Card ─────────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(MzSpacing.lg),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: MzRadius.lgBr,
                  border: Border.all(color: borderColor),
                  boxShadow: isDark ? [] : MzShadows.card,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        // Difficulty badge at corner for Essay (and all questions)
                        _DifficultyBadge(difficulty: q.difficulty),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _questionInstruction(q.type),
                            style: MzTextStyles.captionLabel.copyWith(
                              color: isDark
                                  ? const Color(0xFF818CF8)
                                  : MzColors.brandPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                            textDirection: TextDirection.rtl,
                          ),
                        ),
                        TtsIconButton(
                          text: q.promptSentence,
                          tooltip: 'استماع / إيقاف',
                          color: isDark
                              ? const Color(0xFF818CF8)
                              : MzColors.brandPrimary,
                        ),
                        InkWell(
                          onTap: _isTranslating
                              ? null
                              : () async {
                                  if (_translatedQuestion != null) {
                                    setState(() => _translatedQuestion = null);
                                    return;
                                  }
                                  setState(() => _isTranslating = true);
                                  try {
                                    final isQAr = RegExp(r'[\u0600-\u06FF]')
                                        .hasMatch(q.promptSentence);
                                    final res = await context
                                        .read<MuzakerController>()
                                        .translateText(
                                          q.promptSentence,
                                          toArabic: !isQAr,
                                        );
                                    if (mounted) {
                                      setState(() => _translatedQuestion = res);
                                    }
                                  } catch (e) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(content: Text('$e')),
                                      );
                                    }
                                  } finally {
                                    if (mounted) {
                                      setState(() => _isTranslating = false);
                                    }
                                  }
                                },
                          borderRadius: MzRadius.pillBr,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF312E81)
                                  : MzColors.bgIndigoTint,
                              borderRadius: MzRadius.pillBr,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_isTranslating)
                                  const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                else
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: Image.asset(
                                      'assets/icon/app_icon.png',
                                      width: 18,
                                      height: 18,
                                    ),
                                  ),
                                const SizedBox(width: 4),
                                Text(
                                  _translatedQuestion != null
                                      ? 'الأصلي'
                                      : 'ترجمة',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? const Color(0xFFC7D2FE)
                                        : MzColors.brandPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: MzSpacing.sm),
                    _ClozePromptText(
                      sentence: q.type == QuestionType.mcq
                          ? _formatClozePrompt(q.promptSentence, q.targetTerm)
                          : q.promptSentence,
                    ),
                    if (_translatedQuestion != null) ...[
                      const SizedBox(height: MzSpacing.sm),
                      Container(
                        padding: const EdgeInsets.all(MzSpacing.sm),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF312E81)
                              : MzColors.bgIndigoTint,
                          borderRadius: MzRadius.smBr,
                        ),
                        child: Text(
                          _translatedQuestion!,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? const Color(0xFFE0E7FF)
                                : MzColors.brandPrimaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: MzSpacing.lg),

              // ── Answer Section (MCQ / True-False OR Essay) ────────────────
              Expanded(
                child: q.type == QuestionType.essay
                    ? SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              controller: _essayCtrl,
                              enabled: !_answered,
                              maxLines: 5,
                              minLines: 3,
                              textDirection: RegExp(r'[\u0600-\u06FF]')
                                      .hasMatch(q.promptSentence)
                                  ? TextDirection.rtl
                                  : TextDirection.ltr,
                              decoration: InputDecoration(
                                hintText: 'اكتب إجابتك هنا...',
                                fillColor: cardBg,
                              ),
                            ),
                            const SizedBox(height: MzSpacing.md),
                            if (!_answered)
                              ElevatedButton.icon(
                                onPressed: () => _submitEssay(q),
                                icon: const Icon(Icons.check_rounded),
                                label: const Text('تحقق من الإجابة'),
                              )
                            else ...[
                              Container(
                                padding: const EdgeInsets.all(MzSpacing.md),
                                decoration: BoxDecoration(
                                  color: _essayPassed
                                      ? (isDark
                                          ? const Color(0xFF064E3B)
                                          : MzColors.bgEmeraldTint)
                                      : (isDark
                                          ? const Color(0xFF422006)
                                          : MzColors.bgAmberTint),
                                  borderRadius: MzRadius.mdBr,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      _essayPassed
                                          ? '✅ إجابة جيدة!'
                                          : '💡 الإجابة النموذجية:',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: _essayPassed
                                            ? MzColors.semanticSuccess
                                            : MzColors.semanticWarning,
                                      ),
                                      textDirection: TextDirection.rtl,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      q.answer,
                                      style:
                                          Theme.of(context).textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: MzSpacing.md),
                              ElevatedButton(
                                onPressed: () => _advance(context, total),
                                child: Text(
                                  _questionIndex < total - 1
                                      ? 'السؤال التالي ⬅️'
                                      : 'إنهاء الاختبار 🏆',
                                ),
                              ),
                            ],
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: q.options.length,
                        itemBuilder: (context, i) {
                          QuizOptionState state = QuizOptionState.idle;
                          if (_answered) {
                            if (i == q.correctIndex && _selectedIndex == i) {
                              state = QuizOptionState.correct;
                            } else if (i == q.correctIndex) {
                              state = QuizOptionState.missed;
                            } else if (i == _selectedIndex) {
                              state = QuizOptionState.wrong;
                            }
                          }
                          return QuizOptionWidget(
                            index: i,
                            text: q.options[i],
                            state: state,
                            onTap: _answered
                                ? null
                                : () => _selectOption(
                                      context,
                                      i,
                                      q.correctIndex,
                                      total,
                                    ),
                          );
                        },
                      ),
              ),

              // ── Explanation (after MCQ / True-False answer) ───────────────
              if (_answered &&
                  q.type != QuestionType.essay &&
                  q.explanation.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(MzSpacing.md),
                  margin: const EdgeInsets.only(top: MzSpacing.sm),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF134E4A)
                        : MzColors.bgTealTint,
                    borderRadius: MzRadius.mdBr,
                  ),
                  child: Text(
                    q.explanation,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: isDark
                              ? const Color(0xFF99F6E4)
                              : MzColors.brandTeal,
                        ),
                    textDirection: TextDirection.rtl,
                  ),
                ),

              SizedBox(
                height: MediaQuery.of(context).padding.bottom + MzSpacing.sm,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _questionInstruction(QuestionType type) {
    switch (type) {
      case QuestionType.mcq:
        return 'اختر الإجابة الصحيحة لملء الفراغ:';
      case QuestionType.trueFalse:
        return 'هل العبارة التالية صحيحة أم خاطئة؟';
      case QuestionType.essay:
        return 'سؤال مقالي — اكتب إجابتك:';
    }
  }

  String _formatClozePrompt(String prompt, String term) {
    if (prompt.contains('[ ______ ]')) return prompt;
    if (term.isNotEmpty && prompt.contains(term)) {
      return prompt.replaceFirst(term, '[ ______ ]');
    }
    return prompt;
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded),
        onPressed: () => _navigateBack(context),
      ),
      title: const Text(
        'اختبار سريع',
        textDirection: TextDirection.rtl,
      ),
      centerTitle: true,
    );
  }
}

class _QuestionTypeBadge extends StatelessWidget {
  const _QuestionTypeBadge({required this.type});
  final QuestionType type;

  @override
  Widget build(BuildContext context) {
    final String label;
    final Color color;
    switch (type) {
      case QuestionType.mcq:
        label = 'اختياري';
        color = MzColors.brandPrimary;
        break;
      case QuestionType.trueFalse:
        label = 'صح / خطأ';
        color = MzColors.brandTeal;
        break;
      case QuestionType.essay:
        label = 'مقالي';
        color = const Color(0xFF9333EA);
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: MzRadius.pillBr,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _DifficultyBadge extends StatelessWidget {
  const _DifficultyBadge({required this.difficulty});
  final QuestionDifficulty difficulty;

  @override
  Widget build(BuildContext context) {
    final String label;
    final Color color;
    switch (difficulty) {
      case QuestionDifficulty.easy:
        label = '🟢 سهل';
        color = MzColors.semanticSuccess;
        break;
      case QuestionDifficulty.medium:
        label = '🟡 متوسط';
        color = MzColors.semanticWarning;
        break;
      case QuestionDifficulty.hard:
        label = '🔴 صعب';
        color = MzColors.semanticDanger;
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: MzRadius.pillBr,
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

/// Highlights `[ ______ ]` blank inside the cloze sentence.
class _ClozePromptText extends StatelessWidget {
  const _ClozePromptText({required this.sentence});
  final String sentence;

  @override
  Widget build(BuildContext context) {
    const marker = '[ ______ ]';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(sentence);
    final dir = isArabic ? TextDirection.rtl : TextDirection.ltr;
    final textColor =
        isDark ? const Color(0xFFF1F5F9) : MzColors.textPrimary;

    if (!sentence.contains(marker)) {
      return Text(
        sentence,
        style: MzTextStyles.bodyMedium.copyWith(height: 1.7, color: textColor),
        textDirection: dir,
      );
    }

    final parts = sentence.split(marker);
    final spans = <InlineSpan>[];
    for (var i = 0; i < parts.length; i++) {
      if (parts[i].isNotEmpty) {
        spans.add(TextSpan(text: parts[i]));
      }
      if (i < parts.length - 1) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(
                horizontal: MzSpacing.md,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF312E81) : MzColors.bgIndigoTint,
                borderRadius: MzRadius.smBr,
                border: Border.all(color: MzColors.borderBrand),
              ),
              child: Text(
                '______',
                style: MzTextStyles.monoMetric.copyWith(
                  color: isDark
                      ? const Color(0xFFA5B4FC)
                      : MzColors.brandPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        );
      }
    }

    return Text.rich(
      TextSpan(
        style: MzTextStyles.bodyMedium.copyWith(height: 1.8, color: textColor),
        children: spans,
      ),
      textDirection: dir,
    );
  }
}
