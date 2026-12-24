/// Saving / sharing / picking files, hidden behind one interface so views stay
/// platform-agnostic.
///
/// * Web: browser download (Blob + `<a download>`) or the Web Share API.
/// * Android / iOS: temp file (path_provider) + system share sheet (share_plus).
library;

import 'dart:convert';
import 'dart:typed_data';

import 'file_service_stub.dart'
    if (dart.library.js_interop) 'file_service_web.dart'
    if (dart.library.io) 'file_service_io.dart' as impl;

/// Result of a save/share (web `saveFile`): `saved` (downloaded / written),
/// `shared` (share sheet completed), `cancel` (user declined), `failed`.
enum SaveOutcome { saved, shared, cancel, failed }

/// A picked file's text, or why it could not be read.
class PickedText {
  const PickedText.text(String this.text, this.size) : error = null;
  const PickedText.error(String this.error)
      : text = null,
        size = 0;
  final String? text;
  final int size;

  /// English key (`t()`) of the problem.
  final String? error;
}

abstract class FileService {
  /// Save [data] as [filename]. [preferShare] = open the share sheet when the
  /// platform has one (mobile always does; web only when supported).
  Future<SaveOutcome> saveBytes(String filename, Uint8List data, {String mime = 'application/octet-stream', bool preferShare = false});

  Future<SaveOutcome> saveText(String filename, String data, {String mime = 'application/json', bool preferShare = false}) =>
      saveBytes(filename, Uint8List.fromList(utf8.encode(data)), mime: mime, preferShare: preferShare);

  /// Can files be handed to a share sheet on this platform?
  bool get canShareFiles;

  /// Let the user pick a backup file and read it as text (max [maxBytes]).
  Future<PickedText?> pickTextFile({int maxBytes = 5 * 1024 * 1024});
}

/// The platform implementation.
FileService createFileService() => impl.createPlatformFileService();
