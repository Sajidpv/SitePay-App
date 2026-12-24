import 'dart:convert';
import 'dart:typed_data';

import 'package:sitepay/platform/clipboard_service.dart';
import 'package:sitepay/platform/file_service.dart';
import 'package:sitepay/platform/share_service.dart';

/// Test doubles for the platform services (use these in feature tests).
class FakeFiles implements FileService {
  final saved = <String>[];
  final texts = <String, String>{};
  PickedText? toPick;
  SaveOutcome outcome = SaveOutcome.saved;
  @override
  Future<SaveOutcome> saveBytes(String filename, Uint8List data, {String mime = 'application/octet-stream', bool preferShare = false}) async {
    saved.add(filename);
    texts[filename] = utf8.decode(data);
    return outcome;
  }

  @override
  Future<SaveOutcome> saveText(String filename, String data, {String mime = 'application/json', bool preferShare = false}) =>
      saveBytes(filename, Uint8List.fromList(utf8.encode(data)), mime: mime, preferShare: preferShare);

  @override
  bool get canShareFiles => true;

  @override
  Future<PickedText?> pickTextFile({int maxBytes = 5 * 1024 * 1024}) async => toPick;
}

class FakeClipboard implements ClipboardService {
  String? last;
  @override
  Future<bool> copy(String text) async {
    last = text;
    return true;
  }
}

class FakeShare implements ShareService {
  final sent = <String>[];
  @override
  Future<bool> whatsApp(String text, {int maxLen = 3500}) async {
    sent.add(text);
    return true;
  }

  @override
  Future<bool> shareText(String text, {String? subject}) async => true;
}

