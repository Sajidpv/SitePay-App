import 'dart:typed_data';

import 'package:image/image.dart' as img;

Future<Uint8List> encodeJpegImpl(Uint8List rgba, int width, int height, int quality) async {
  final image = img.Image.fromBytes(width: width, height: height, bytes: rgba.buffer, bytesOffset: rgba.offsetInBytes, numChannels: 4, order: img.ChannelOrder.rgba);
  return Uint8List.fromList(img.encodeJpg(image, quality: quality));
}
