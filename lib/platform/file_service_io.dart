import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'file_service.dart';

FileService createPlatformFileService() => IoFileService();

/// Android / iOS (and desktop): temp file + share sheet.
class IoFileService implements FileService {
  @override
  bool get canShareFiles => Platform.isAndroid || Platform.isIOS || Platform.isMacOS;

  @override
  Future<SaveOutcome> saveBytes(String filename, Uint8List data, {String mime = 'application/octet-stream', bool preferShare = false}) async {
    try {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}${Platform.pathSeparator}$filename');
      await f.writeAsBytes(data, flush: true);
      final r = await SharePlus.instance.share(ShareParams(files: [XFile(f.path, mimeType: mime)], title: filename, subject: filename));
      return r.status == ShareResultStatus.dismissed ? SaveOutcome.cancel : SaveOutcome.shared;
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
