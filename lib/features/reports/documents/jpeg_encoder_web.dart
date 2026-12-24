import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

Future<Uint8List> encodeJpegImpl(Uint8List rgba, int width, int height, int quality) async {
  final canvas = web.HTMLCanvasElement()
    ..width = width
    ..height = height;
  final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D;
  final clamped = Uint8ClampedList.view(rgba.buffer, rgba.offsetInBytes, rgba.length);
  ctx.putImageData(web.ImageData(clamped.toJS, width, height.toJS), 0, 0);
  final url = canvas.toDataURL('image/jpeg', (quality / 100).toJS);
  final comma = url.indexOf(',');
  return base64Decode(url.substring(comma + 1));
}
