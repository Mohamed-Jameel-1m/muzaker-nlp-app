// app.dart
// Root MaterialApp — dynamic RTL/LTR + locale + Light/Dark theme + all routes
// إعدادات التطبيق الجذر مع دعم العربية والإنجليزية والوضع الليلي

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'state/muzaker_controller.dart';
import 'theme/muzaker_theme.dart';
import 'screens/home_screen.dart';
import 'screens/analyzer_screen.dart';
import 'screens/insights_screen.dart';
import 'screens/flashcards_screen.dart';
import 'screens/quiz_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/qr_scanner_screen.dart';
import 'screens/chatbot_screen.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/auth/login_screen.dart';

class MuzakerApp extends StatelessWidget {
  const MuzakerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<MuzakerController>();

    return MaterialApp(
      title: 'مُذاكِر · Muzaker',
      debugShowCheckedModeBanner: false,
      theme: MuzakerTheme.light(),
      darkTheme: MuzakerTheme.dark(),
      themeMode: ctrl.isDarkMode ? ThemeMode.dark : ThemeMode.light,

      // ── Localisation & RTL ─────────────────────────────────────────────────
      locale: Locale(ctrl.languageCode),
      supportedLocales: const [
        Locale('ar'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      // ── Routes ─────────────────────────────────────────────────────────────
      initialRoute: '/splash',
      routes: {
        '/splash': (_) => const SplashScreen(),
        '/login': (_) => const LoginScreen(),
        '/': (_) => const HomeScreen(),
        '/analyzer': (_) => const AnalyzerScreen(),
        '/insights': (_) => const InsightsScreen(),
        '/flashcards': (_) => const FlashcardsScreen(),
        '/quiz': (_) => const QuizScreen(),
        '/settings': (_) => const SettingsScreen(),
        '/qr': (_) => const QrScannerScreen(),
        '/chat': (_) => const ChatbotScreen(),
      },
    );
  }
}
