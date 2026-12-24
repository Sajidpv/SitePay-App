import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:web/web.dart' as web;

import 'file_service.dart';

FileService createPlatformFileService() => WebFileService();

bool _isIos() {
  final ua = web.window.navigator.userAgent.toLowerCase();
  return ua.contains('iphone') || ua.contains('ipad') || ua.contains('ipod');
}

/// Browser: Web Share API when asked (and always on iOS), else a download.
class WebFileService implements FileService {
  @override
  bool get canShareFiles {
    try {
      final f = web.File(<JSAny>[Uint8List.fromList([120]).toJS].toJS, 'x.json', web.FilePropertyBag(type: 'application/json'));
      return web.window.navigator.canShare(web.ShareData(files: <web.File>[f].toJS));
    } catch (_) {
      return false;
    }
  }

  @override
  Future<SaveOutcome> saveBytes(String filename, Uint8List data, {String mime = 'application/octet-stream', bool preferShare = false}) async {
    if ((_isIos() || preferShare) && canShareFiles) {
      try {
        final r = await SharePlus.instance.share(ShareParams(files: [XFile.fromData(data, mimeType: mime, name: filename)], fileNameOverrides: [filename], title: filename));
        if (r.status == ShareResultStatus.dismissed) return SaveOutcome.cancel;
        return SaveOutcome.shared;
      } catch (e) {
        final s = e.toString();
        if (s.contains('AbortError')) return SaveOutcome.cancel;
        // fall through to a normal download
      }
    }
    try {
      final blob = web.Blob(<JSAny>[data.toJS].toJS, web.BlobPropertyBag(type: mime));
      final url = web.URL.createObjectURL(blob);
      final a = web.document.createElement('a') as web.HTMLAnchorElement;
      a.href = url;
      a.download = filename;
      a.rel = 'noopener';
      a.style.display = 'none';
      web.document.body!.append(a);
      a.click();
      a.remove();
      Timer(const Duration(seconds: 30), () => web.URL.revokeObjectURL(url));
      return SaveOutcome.saved;
    } catch (_) {
      return SaveOutcome.failed;
    }
  }

  @override
  Future<SaveOutcome> saveText(String filename, String data, {String mime = 'application/json', bool preferShare = false}) =>
      saveBytes(filename, Uint8List.fromList(utf8.encode(data)), mime: mime, preferShare: preferShare);

  @override
  Future<PickedText?> pickTextFile({int maxBytes = 5 * 1024 * 1024}) async {
    try {
      final f = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: const ['json', 'txt']);
      if (f == null) return null;
      final size = await f.length() ?? 0;
      if (size > maxBytes) return const PickedText.error('This file is too big (over 5 MB), nothing was changed.');
      final bytes = await f.readAsBytes();
      return PickedText.text(utf8.decode(bytes, allowMalformed: true), bytes.length);
    } catch (_) {
      return const PickedText.error('Could not read that file.');
    }
  }
}
