/// Firebase is not configured in this build: no remote config, no crash
/// reporting. [ready] stays false so every caller takes its offline path.
class FirebaseBoot {
  FirebaseBoot._();

  static bool get ready => false;

  static Future<void> init() async {}
}
