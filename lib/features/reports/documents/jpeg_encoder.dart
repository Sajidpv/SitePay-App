import 'dart:typed_data';

import 'jpeg_encoder_io.dart' if (dart.library.js_interop) 'jpeg_encoder_web.dart' as impl;

/// Encodes RGBA pixels as JPEG: the browser canvas on the web (fast), the
/// `image` package elsewhere.
Future<Uint8List> encodeJpeg(Uint8List rgba, int width, int height, {int quality = 90}) => impl.encodeJpegImpl(rgba, width, height, quality);
