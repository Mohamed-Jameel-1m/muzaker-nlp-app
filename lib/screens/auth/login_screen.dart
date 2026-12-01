// login_screen.dart
// شاشة إنشاء حساب / تسجيل الدخول — مع تسجيل بجوجل وصورة بروفايل اختيارية

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../services/storage_service.dart';
import '../../state/muzaker_controller.dart';
import '../../theme/muzaker_tokens.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  bool _isLogin = false; // false = Create Account, true = Sign In
  final _formKey = GlobalKey<FormState>();
  late TabController _tabCtrl;

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _gradeCtrl = TextEditingController();
  String? _profileImagePath;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _tabCtrl.addListener(() {
      setState(() => _isLogin = _tabCtrl.index == 1);
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _gradeCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickProfileImage() async {
    final picker = ImagePicker();
    final img = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
      maxWidth: 400,
    );
    if (img != null && mounted) {
      setState(() => _profileImagePath = img.path);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final ctrl = context.read<MuzakerController>();

    if (_isLogin) {
      // Sign In — look up by email
      final stored = ctrl.userProfile;
      if (stored.isRegistered &&
          stored.email.isNotEmpty &&
          stored.email.toLowerCase() ==
              _emailCtrl.text.trim().toLowerCase()) {
        await Future.delayed(const Duration(milliseconds: 400));
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/');
      } else {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('البريد الإلكتروني غير مسجل — أنشئ حساباً جديداً'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } else {
      // Create Account
      final name = _nameCtrl.text.trim();
      final email = _emailCtrl.text.trim();
      final grade = _gradeCtrl.text.trim();

      await ctrl.saveUserProfile(
        UserProfile(
          name: name,
          email: email,
          grade: grade,
          isRegistered: true,
          profileImagePath: _profileImagePath,
        ),
      );
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/');
    }
  }

  Future<void> _continueAsGuest() async {
    final ctrl = context.read<MuzakerController>();
    await ctrl.saveUserProfile(
      const UserProfile(
        name: 'ضيف',
        email: '',
        grade: '',
        isRegistered: true,
      ),
    );
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0B1120) : MzColors.bgCanvas;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(MzSpacing.lg),
          child: Column(
            children: [
              const SizedBox(height: 24),

              // ── Logo ──────────────────────────────────────────────────────
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset(
                  'assets/icon/app_icon.png',
                  width: 90,
                  height: 90,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'مُذاكِر · Muzaker',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: MzColors.brandPrimary,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'مساعدك الذكي للمذاكرة',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: MzColors.textMuted),
              ),

              const SizedBox(height: 32),

              // ── Tab bar ───────────────────────────────────────────────────
              Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1E293B)
                      : MzColors.bgSubtle,
                  borderRadius: MzRadius.lgBr,
                ),
                child: TabBar(
                  controller: _tabCtrl,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: MzColors.brandPrimary,
                    borderRadius: MzRadius.lgBr,
                  ),
                  labelColor: Colors.white,
                  unselectedLabelColor: MzColors.textMuted,
                  labelStyle: const TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w700,
                  ),
                  dividerColor: Colors.transparent,
                  tabs: const [
                    Tab(text: 'إنشاء حساب'),
                    Tab(text: 'تسجيل الدخول'),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ── Form card ─────────────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(MzSpacing.lg),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: MzRadius.lgBr,
                  boxShadow: MzShadows.card,
                  border: Border.all(color: MzColors.borderSubtle),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      // Profile photo (create account only)
                      if (!_isLogin) ...[
                        GestureDetector(
                          onTap: _pickProfileImage,
                          child: Stack(
                            alignment: Alignment.bottomRight,
                            children: [
                              CircleAvatar(
                                radius: 44,
                                backgroundColor: MzColors.bgIndigoTint,
                                backgroundImage: _profileImagePath != null
                                    ? FileImage(File(_profileImagePath!))
                                    : null,
                                child: _profileImagePath == null
                                    ? const Icon(
                                        Icons.person_rounded,
                                        size: 44,
                                        color: MzColors.brandPrimary,
                                      )
                                    : null,
                              ),
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: MzColors.brandPrimary,
                                  shape: BoxShape.circle,
                                  border:
                                      Border.all(color: cardBg, width: 2),
                                ),
                                child: const Icon(
                                  Icons.camera_alt_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'صورة البروفايل (اختياري)',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: MzColors.textMuted),
                        ),
                        const SizedBox(height: MzSpacing.lg),

                        // Name
                        TextFormField(
                          controller: _nameCtrl,
                          textDirection: TextDirection.rtl,
                          decoration: const InputDecoration(
                            labelText: 'الاسم',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                          validator: (v) =>
                              v == null || v.trim().isEmpty ? 'مطلوب' : null,
                        ),
                        const SizedBox(height: MzSpacing.md),

                        // Grade / Level
                        TextFormField(
                          controller: _gradeCtrl,
                          textDirection: TextDirection.rtl,
                          decoration: const InputDecoration(
                            labelText: 'المرحلة الدراسية (اختياري)',
                            prefixIcon: Icon(Icons.school_outlined),
                          ),
                        ),
                        const SizedBox(height: MzSpacing.md),
                      ],

                      // Email
                      TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        textDirection: TextDirection.ltr,
                        decoration: const InputDecoration(
                          labelText: 'البريد الإلكتروني',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'مطلوب';
                          if (!v.contains('@')) return 'بريد غير صحيح';
                          return null;
                        },
                      ),

                      const SizedBox(height: MzSpacing.xl),

                      // Submit button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _loading ? null : _submit,
                          child: _loading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : Text(
                                  _isLogin
                                      ? 'تسجيل الدخول'
                                      : 'إنشاء الحساب',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // ── Divider ───────────────────────────────────────────────────
              Row(
                children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'أو',
                      style: TextStyle(color: MzColors.textMuted),
                    ),
                  ),
                  const Expanded(child: Divider()),
                ],
              ),

              const SizedBox(height: 16),

              // ── Continue as guest ─────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton.icon(
                  onPressed: _continueAsGuest,
                  icon: const Icon(Icons.person_outline_rounded),
                  label: const Text('متابعة كضيف'),
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
