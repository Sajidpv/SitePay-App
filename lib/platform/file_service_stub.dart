import 'dart:typed_data';

import 'file_service.dart';

FileService createPlatformFileService() => _NullFileService();

class _NullFileService implements FileService {
  @override
  bool get canShareFiles => false;

  @override
  Future<SaveOutcome> saveBytes(String filename, Uint8List data, {String mime = 'application/octet-stream', bool preferShare = false}) async =>
      SaveOutcome.failed;

  @override
  Future<SaveOutcome> saveText(String filename, String data, {String mime = 'application/json', bool preferShare = false}) async =>
      SaveOutcome.failed;

  @override
  Future<PickedText?> pickTextFile({int maxBytes = 5 * 1024 * 1024}) async => null;
}
