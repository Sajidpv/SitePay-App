import 'package:flutter/services.dart';

/// Clipboard behind an interface (tests inject a fake).
abstract class ClipboardService {
  /// Returns false when copying is not possible (the UI then shows the text
  /// in a selectable dialog, like the web "Copy text" fallback).
  Future<bool> copy(String text);
}

class SystemClipboardService implements ClipboardService {
  const SystemClipboardService();

  @override
  Future<bool> copy(String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      return true;
    } catch (_) {
      return false;
    }
  }
}
