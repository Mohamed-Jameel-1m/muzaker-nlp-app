// widget_test.dart
// اختبارات واجهة تطبيق مُذاكِر — التحقق من الشاشة الرئيسية والتنقل والتحليل
// Widget smoke tests for MuzakerApp

import 'dart:convert';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:muzaker/app.dart';
import 'package:muzaker/state/muzaker_controller.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'muzaker_user_profile_v1': jsonEncode({
        'name': 'طالب',
        'email': 'student@test.com',
        'grade': 'الفرقة الثالثة',
        'isRegistered': true,
      }),
    });
  });

  testWidgets('MuzakerApp renders HomeScreen with initial decks and CTA',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => MuzakerController(),
        child: const MuzakerApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('مُذاكِر'), findsOneWidget);
    expect(find.text('حزم الدراسة'), findsOneWidget);
    expect(find.text('تحليل نص / PDF'), findsOneWidget);
    expect(find.text('مقدمة في الذكاء الاصطناعي'), findsOneWidget);
  });

  testWidgets('Navigates to AnalyzerScreen and runs NLP analysis flow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => MuzakerController(),
        child: const MuzakerApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    // Tap FAB to open AnalyzerScreen
    await tester.tap(find.text('تحليل نص / PDF'));
    await tester.pumpAndSettle();

    // Load a preset template
    final presetFinder = find.text('🧪 تجريبي');
    await tester.ensureVisible(presetFinder);
    await tester.tap(presetFinder);
    await tester.pump();

    // Tap Analyze button
    final analyzeBtn = find.text('تحليل النص  🔍');
    await tester.ensureVisible(analyzeBtn);
    await tester.tap(analyzeBtn);
    // Wait for microtask / 50ms delay + navigation to InsightsScreen
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(find.text('النتائج'), findsOneWidget);
    expect(find.text('ملخص'), findsOneWidget);
    expect(find.text('كلمات'), findsOneWidget);
    expect(find.text('تتبع'), findsOneWidget);

    // Ensure TextField/Scrollable didn't throw errors
    expect(tester.takeException(), isNull);
  });
}
