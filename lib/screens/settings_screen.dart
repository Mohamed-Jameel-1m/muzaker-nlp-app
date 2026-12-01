// settings_screen.dart
// شاشة الإعدادات — تعديل الحساب وصورة البروفايل، اللغة، الوضع الليلي، وسجل الاختبارات
// Settings screen: profile & photo editing, theme, language, quiz history (no API keys exposed)

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../services/storage_service.dart';
import '../state/muzaker_controller.dart';
import '../theme/muzaker_tokens.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _gradeCtrl;
  String? _profileImagePath;
  bool _editingProfile = false;

  @override
  void initState() {
    super.initState();
    final ctrl = context.read<MuzakerController>();
    _nameCtrl = TextEditingController(text: ctrl.userProfile.name);
    _emailCtrl = TextEditingController(text: ctrl.userProfile.email);
    _gradeCtrl = TextEditingController(text: ctrl.userProfile.grade);
    _profileImagePath = ctrl.userProfile.profileImagePath;
    _editingProfile = !ctrl.userProfile.isRegistered;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _gradeCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickProfileImage(MuzakerController ctrl) async {
    final picker = ImagePicker();
    final img = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
      maxWidth: 400,
    );
    if (img == null || !mounted) return;
    setState(() => _profileImagePath = img.path);
    if (!_editingProfile && ctrl.userProfile.isRegistered) {
      await ctrl.saveUserProfile(
        ctrl.userProfile.copyWith(profileImagePath: img.path),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ctrl.isArabicUi
                ? 'تم تحديث صورة البروفايل ✅'
                : 'Profile photo updated ✅',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _saveProfile(MuzakerController ctrl) async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ctrl.isArabicUi ? 'اكتب اسمك أولاً' : 'Please enter your name',
          ),
        ),
      );
      return;
    }
    await ctrl.saveUserProfile(
      UserProfile(
        name: name,
        email: _emailCtrl.text.trim(),
        grade: _gradeCtrl.text.trim(),
        isRegistered: true,
        profileImagePath: _profileImagePath,
      ),
    );
    if (!mounted) return;
    setState(() => _editingProfile = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ctrl.isArabicUi
              ? 'تم حفظ بيانات حسابك بنجاح ✅'
              : 'Account saved ✅',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildAvatar(UserProfile profile, {double radius = 28}) {
    final path = _profileImagePath ?? profile.profileImagePath;
    final hasFile = path != null && path.isNotEmpty && File(path).existsSync();
    return GestureDetector(
      onTap: () => _pickProfileImage(context.read<MuzakerController>()),
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          CircleAvatar(
            radius: radius,
            backgroundColor: MzColors.bgIndigoTint,
            backgroundImage: hasFile ? FileImage(File(path)) : null,
            child: !hasFile
                ? Text(
                    profile.name.isNotEmpty
                        ? profile.name[0].toUpperCase()
                        : '🎓',
                    style: TextStyle(
                      fontSize: radius * 0.78,
                      fontWeight: FontWeight.bold,
                      color: MzColors.brandPrimary,
                    ),
                  )
                : null,
          ),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: MzColors.brandPrimary,
              shape: BoxShape.circle,
              border: Border.all(
                color: Theme.of(context).cardColor,
                width: 2,
              ),
            ),
            child: const Icon(
              Icons.camera_alt_rounded,
              size: 12,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<MuzakerController>();
    final isAr = ctrl.isArabicUi;
    final profile = ctrl.userProfile;
    final settings = ctrl.settings;

    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'الإعدادات والحساب' : 'Settings & Account'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(MzSpacing.lg),
        children: [
          // ── 1. Profile & Photo ──────────────────────────────────────────
          _SectionCard(
            title: isAr ? '👤 الملف الشخصي' : '👤 Profile',
            child: !_editingProfile && profile.isRegistered
                ? Row(
                    children: [
                      _buildAvatar(profile, radius: 28),
                      const SizedBox(width: MzSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profile.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            if (profile.email.isNotEmpty)
                              Text(
                                profile.email,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            if (profile.grade.isNotEmpty)
                              Text(
                                profile.grade,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: MzColors.brandTeal),
                              ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => setState(() => _editingProfile = true),
                        icon: const Icon(Icons.edit_rounded, size: 18),
                        label: Text(isAr ? 'تعديل' : 'Edit'),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(child: _buildAvatar(profile, radius: 40)),
                      const SizedBox(height: 6),
                      Text(
                        isAr
                            ? 'اضغط لتغيير صورة البروفايل (اختياري)'
                            : 'Tap to change profile photo (optional)',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: MzSpacing.md),
                      TextField(
                        controller: _nameCtrl,
                        decoration: InputDecoration(
                          labelText: isAr ? 'الاسم الكامل *' : 'Full Name *',
                          prefixIcon: const Icon(Icons.person_outline_rounded),
                        ),
                      ),
                      const SizedBox(height: MzSpacing.md),
                      TextField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: isAr ? 'البريد الإلكتروني' : 'Email',
                          prefixIcon: const Icon(Icons.email_outlined),
                        ),
                      ),
                      const SizedBox(height: MzSpacing.md),
                      TextField(
                        controller: _gradeCtrl,
                        decoration: InputDecoration(
                          labelText: isAr
                              ? 'الفرقة / المرحلة الدراسية'
                              : 'Grade / Major',
                          prefixIcon: const Icon(Icons.school_outlined),
                        ),
                      ),
                      const SizedBox(height: MzSpacing.md),
                      ElevatedButton.icon(
                        onPressed: () => _saveProfile(ctrl),
                        icon: const Icon(Icons.check_circle_outline_rounded),
                        label: Text(isAr ? 'حفظ البيانات' : 'Save Profile'),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: MzSpacing.lg),

          // ── 2. Appearance & Language ────────────────────────────────────
          _SectionCard(
            title: isAr ? '🎨 المظهر واللغة' : '🎨 Appearance & Language',
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(isAr ? 'الوضع الليلي (Dark Mode)' : 'Dark Mode'),
                  secondary: Icon(
                    settings.isDarkMode
                        ? Icons.dark_mode_rounded
                        : Icons.light_mode_rounded,
                    color: MzColors.brandPrimary,
                  ),
                  value: settings.isDarkMode,
                  onChanged: (v) => ctrl.updateSettings(
                    settings.copyWith(isDarkMode: v),
                  ),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.language_rounded,
                    color: MzColors.brandTeal,
                  ),
                  title: Text(isAr ? 'لغة التطبيق' : 'App Language'),
                  trailing: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'ar', label: Text('عربي')),
                      ButtonSegment(value: 'en', label: Text('EN')),
                    ],
                    selected: {settings.languageCode},
                    onSelectionChanged: (sel) => ctrl.updateSettings(
                      settings.copyWith(languageCode: sel.first),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: MzSpacing.lg),

          // ── 3. Quiz History ─────────────────────────────────────────────
          _SectionCard(
            title: isAr ? '📊 سجل نتائج الاختبارات' : '📊 Quiz History',
            trailing: ctrl.quizHistory.isNotEmpty
                ? TextButton(
                    onPressed: () => ctrl.clearQuizHistory(),
                    child: Text(
                      isAr ? 'مسح السجل' : 'Clear',
                      style: const TextStyle(color: MzColors.semanticDanger),
                    ),
                  )
                : null,
            child: ctrl.quizHistory.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: MzSpacing.md),
                    child: Text(
                      isAr
                          ? 'لم تقم بأي اختبارات بعد.'
                          : 'No quiz attempts recorded yet.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  )
                : Column(
                    children: ctrl.quizHistory.take(10).map((a) {
                      final color = a.percent >= 70
                          ? MzColors.semanticSuccess
                          : (a.percent >= 50
                              ? MzColors.semanticWarning
                              : MzColors.semanticDanger);
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: color.withValues(alpha: 0.15),
                          child: Text(
                            '${a.percent}%',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: color,
                            ),
                          ),
                        ),
                        title: Text(
                          a.deckTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${a.score}/${a.total} · ${a.date.day}/${a.date.month}/${a.date.year}',
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;

  const _SectionCard({
    required this.title,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(MzSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: MzSpacing.md),
            child,
          ],
        ),
      ),
    );
  }
}
