// Template for app/lib/core/secrets.dart (which is gitignored).
//
// FIRST-TIME SETUP:
//   1. Copy this file to app/lib/core/secrets.dart
//   2. Replace PASTE_YOUR_GEMINI_KEY_HERE with your real key from
//      https://aistudio.google.com/apikey
//   3. (Recommended) restrict the Gemini key to your Android package
//      'com.coderush.fooddiscovery' + your release SHA-1 fingerprint
//      so leaking the APK does NOT leak a usable key.

class Secrets {
  /// Gemini API key. Used only by the NLP search service.
  static const String geminiApiKey = 'PASTE_YOUR_GEMINI_KEY_HERE';
}
