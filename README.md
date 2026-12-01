# Muzaker (مُذاكِر) — Smart Study & NLP Companion

تطبيق موبايل بلغة **Dart / Flutter** مع محرك **NLP (معالجة اللغات الطبيعية)** مدمج بالكامل بلغة Dart يعمل أوفلاين على الجهاز (On-Device) لتحويل المحاضرات والملخصات (عربي وإنجليزي) إلى ملخصات ذكية، كلمات مفتاحية، بطاقات مراجعة (Flashcards)، واختبارات أكمل الفراغ (Cloze Quiz).

---

## 🎨 تصميم Figma
تم تصميم جميع الشاشات والمكونات أولاً في Figma باستخدام Design Tokens متوافقة بالكامل مع الكود:
- **الصفحات المصممة (5 شاشات موبايل 390×844):**
  1. `01 · Home & Study Decks` — الرئيسية، مؤشر الاستمرارية، إحصائيات التقدم، وقائمة المحاضرات.
  2. `02 · NLP Lecture Analyzer` — إدخال النص، أمثلة جاهزة عربي/إنجليزي، تفعيل مهام الـ NLP، ومؤشر القراءة المسبق.
  3. `03 · NLP Insights & Summary` — الملخص الاستخراجي (TextRank)، الكلمات المفتاحية (TF-IDF)، وتبويب **NLP Pipeline Inspector** لعرض خطوات المعالجة اللغوية خطوة بخطوة.
  4. `04 · Smart Flashcards` — بطاقات مراجعة تفاعلية (Flip Card) مع تقييم الحفظ (Spaced Repetition).
  5. `05 · Cloze Quiz & NLP Lab` — اختبارات أكمل الفراغ المولدة تلقائيًا عبر إخفاء أهم الكلمات المفتاحية مع مشتتات ذكية.

---

## 🧠 محرك الـ NLP المدمج (`lib/nlp/`)
محرك Pure Dart مستقل بالكامل (بدون اعتماد على Flutter UI) قابل لإعادة الاستخدام والاختبار والتطوير مستقبلاً:

1. **التطبيع والتنظيف (`preprocessing/text_normalizer.dart`)**:
   - إزالة التشكيل العربي والتطويل (`ـ`)، توحيد الألف (`أ إ آ ← ا`) والياء (`ى ← ي`) والتاء المربوطة (`ة ← ه`) لأغراض المطابقة والتجذير.
2. **التقطيع ثنائي اللغة (`preprocessing/tokenizer.dart`)**:
   - تقطيع الجمل (Sentence Segmentation) للنصوص العربية والإنجليزية (`؟ . ! \n`) وتقطيع الكلمات مع الحفاظ على الشكل الأصلي للعرض.
3. **حذف كلمات التوقف (`preprocessing/stopwords.dart`)**:
   - قوائم شاملة لكلمات التوقف العربية والإنجليزية (Stop-words Removal).
4. **التجذير الخفيف (`preprocessing/stemmer.dart`)**:
   - Arabic ISRI-inspired light stemmer (إزالة السوابق مثل `وال`، `بال`، `ال` واللواحق مثل `ات`، `ون`، `ية`، `ها`) + English suffix stemmer.
5. **استخراج الكلمات المفتاحية (`algorithms/tfidf_extractor.dart`)**:
   - حساب **TF-IDF** عبر جمل المحاضرة + ترجيح الكلمات المزدوجة (Bigrams) لإخراج أهم المفاهيم مع وزن `0.00 - 1.00`.
6. **التلخيص الاستخراجي (`algorithms/textrank_summarizer.dart`)**:
   - خوارزمية **TextRank** (Graph PageRank مع Cosine Similarity بين متجهات الجمل) لترتيب وأخذ أهم الجمل المحورية.
7. **توليد أدوات المذاكرة (`algorithms/study_generator.dart`)**:
   - استخراج تعريفات لبناء **Flashcards** ذكية.
   - توليد أسئلة **Cloze Quiz** بإخفاء أعلى الكلمات المفتاحية مع اختيار 3 مشتتات (Distractors) من نفس اللغة.
8. **تحليل سهولة القراءة (`algorithms/readability_analyzer.dart`)**:
   - حساب نسبة العربي/الإنجليزي، التنوع المعجمي (TTR)، درجة السهولة (`0–100`)، والمستوى (`سهل A2` / `متوسط B1` / `متقدم C1`).

---

## 📁 هيكل المشروع
```text
muzaker/
├── pubspec.yaml
├── lib/
│   ├── main.dart
│   ├── app.dart
│   ├── theme/
│   │   ├── muzaker_tokens.dart
│   │   └── muzaker_theme.dart
│   ├── nlp/
│   │   ├── muzaker_nlp_engine.dart
│   │   ├── models/nlp_models.dart
│   │   ├── preprocessing/
│   │   └── algorithms/
│   ├── models/study_deck.dart
│   ├── state/muzaker_controller.dart
│   ├── widgets/
│   └── screens/
└── test/
    └── nlp_engine_test.dart
```

---

## 🚀 التشغيل والاختبار
بعد تثبيت Flutter SDK:
```bash
cd muzaker
flutter create . --platforms=android,ios
flutter pub get
flutter test
flutter run
```
*(ملاحظة: `flutter create .` يولّد مجلدات المنصات `android/` و`ios/` تلقائيًا دون المساس بكود `lib/` أو `test/`.)*
