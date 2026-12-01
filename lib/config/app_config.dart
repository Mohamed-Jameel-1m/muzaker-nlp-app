// app_config.dart
// 🔒 DEVELOPER ONLY — API keys embedded directly into the app.
// Users never see or enter these keys.
// مفاتيح الـ API مدمجة في التطبيق — لا يراها المستخدم أبداً

class AppConfig {
  AppConfig._();

  // ── Gemini API Key (Google AI Studio) ─────────────────────────────────────
  // Get your free key at: https://aistudio.google.com/app/apikey
  static const String geminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );

  // ── OpenAI API Key (ChatGPT) ───────────────────────────────────────────────
  // Get your key at: https://platform.openai.com/api-keys
  static const String openaiApiKey = '';

  // ── Default AI provider ───────────────────────────────────────────────────
  // 'gemini' or 'openai'
  static const String defaultProvider = 'gemini';

  // ── App version ───────────────────────────────────────────────────────────
  static const String appVersion = '1.0.0';
}
