// chatbot_screen.dart
// شات بوت الذكاء الاصطناعي داخل التطبيق (مع سياق الـ PDF والمحاضرة)
// In-app AI Chatbot screen

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../state/muzaker_controller.dart';
import '../theme/muzaker_tokens.dart';
import '../widgets/tts_button.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    if (text.trim().isEmpty) return;
    _msgCtrl.clear();
    await context.read<MuzakerController>().sendChatMessage(text);
    await Future.delayed(const Duration(milliseconds: 100));
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<MuzakerController>();
    final isAr = ctrl.isArabicUi;
    final hasContext = ctrl.inputText.trim().isNotEmpty;

    final quickPrompts = isAr
        ? [
            'لخصلي المحاضرة بأسلوب سهل جداً',
            'اشرحلي أهم النقاط الصعبة',
            'اعمللي 5 أسئلة للمراجعة',
            'ترجم أهم المصطلحات للعربي',
          ]
        : [
            'Summarize this simply',
            'Explain the hardest concepts',
            'Create 5 review questions',
            'Translate key terms to Arabic',
          ];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isAr ? 'شات بوت مُذاكِر' : 'Muzaker AI Chat'),
            Text(
              isAr ? 'المساعد الذكي متصل ✅' : 'Smart Assistant Online ✅',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          if (ctrl.chatMessages.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded),
              tooltip: isAr ? 'مسح المحادثة' : 'Clear chat',
              onPressed: () => ctrl.clearChat(),
            ),
          IconButton(
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => Navigator.pushNamed(context, '/settings'),
          ),
        ],
      ),
      body: Column(
        children: [
          if (hasContext)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: MzSpacing.lg,
                vertical: MzSpacing.sm,
              ),
              color: MzColors.bgIndigoTint,
              child: Text(
                isAr
                    ? '📄 سياق النص / الـ PDF مرفق (${ctrl.inputText.length} حرف)'
                    : '📄 Lecture / PDF context attached (${ctrl.inputText.length} chars)',
                style: const TextStyle(
                  fontSize: 12,
                  color: MzColors.brandPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

          // Quick prompts
          SizedBox(
            height: 46,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(
                horizontal: MzSpacing.lg,
                vertical: 6,
              ),
              scrollDirection: Axis.horizontal,
              itemCount: quickPrompts.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ActionChip(
                label: Text(
                  quickPrompts[i],
                  style: const TextStyle(fontSize: 12),
                ),
                onPressed: () => _send(quickPrompts[i]),
              ),
            ),
          ),

          const Divider(height: 1),

          // Messages
          Expanded(
            child: ctrl.chatMessages.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(MzSpacing.xxl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset('assets/icon/app_icon.png', height: 72),
                          const SizedBox(height: MzSpacing.md),
                          Text(
                            isAr
                                ? 'اسألني أي سؤال عن محاضرتك أو ملف الـ PDF!'
                                : 'Ask me anything about your lecture or PDF!',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.all(MzSpacing.lg),
                    itemCount: ctrl.chatMessages.length,
                    itemBuilder: (_, i) {
                      final m = ctrl.chatMessages[i];
                      final isUser = m.role == 'user';
                      return Align(
                        alignment: isUser
                            ? AlignmentDirectional.centerEnd
                            : AlignmentDirectional.centerStart,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: MzSpacing.md),
                          padding: const EdgeInsets.all(MzSpacing.md),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.82,
                          ),
                          decoration: BoxDecoration(
                            color: isUser
                                ? MzColors.brandPrimary
                                : Theme.of(context).cardColor,
                            borderRadius: MzRadius.lgBr,
                            border: isUser
                                ? null
                                : Border.all(color: MzColors.borderSubtle),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SelectableText(
                                m.text,
                                style: TextStyle(
                                  color: isUser ? Colors.white : null,
                                  height: 1.5,
                                ),
                              ),
                              if (!isUser) ...[
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    TtsIconButton(
                                      text: m.text,
                                      iconSize: 18,
                                      color: MzColors.brandPrimary,
                                    ),
                                    const SizedBox(width: 4),
                                    InkWell(
                                      onTap: () {
                                        Clipboard.setData(
                                          ClipboardData(text: m.text),
                                        );
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              isAr ? 'تم النسخ 📋' : 'Copied',
                                            ),
                                          ),
                                        );
                                      },
                                      child: const Padding(
                                        padding: EdgeInsets.all(4),
                                        child: Icon(
                                          Icons.copy_rounded,
                                          size: 16,
                                          color: MzColors.textMuted,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),

          if (ctrl.isChatLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: LinearProgressIndicator(minHeight: 2),
            ),

          // Input bar
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(MzSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _send,
                      decoration: InputDecoration(
                        hintText: isAr
                            ? 'اكتب سؤالك هنا...'
                            : 'Ask a question...',
                      ),
                    ),
                  ),
                  const SizedBox(width: MzSpacing.sm),
                  IconButton.filled(
                    onPressed:
                        ctrl.isChatLoading ? null : () => _send(_msgCtrl.text),
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
