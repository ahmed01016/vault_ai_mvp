import 'package:flutter/services.dart';

/// Copies a secret and clears the clipboard again after [seconds].
///
/// Clearing needs the clipboard to still be reachable; when the browser refuses
/// the deferred write the secret simply stays until the user copies something
/// else, which the UI copy says.
class ClipboardService {
  static const int clearAfterSeconds = 30;
  static DateTime? _copiedAt;

  static Future<void> copySecret(String value, {int seconds = clearAfterSeconds}) async {
    await Clipboard.setData(ClipboardData(text: value));
    _copiedAt = DateTime.now();
    Future<void>.delayed(Duration(seconds: seconds), () async {
      final at = _copiedAt;
      if (at == null) return;
      if (DateTime.now().difference(at).inSeconds < seconds - 1) return;
      try {
        await Clipboard.setData(const ClipboardData(text: ''));
        _copiedAt = null;
      } catch (_) {
        // Browser refused the deferred write; nothing else to do.
      }
    });
  }

  static Future<void> copyPlain(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
  }
}
