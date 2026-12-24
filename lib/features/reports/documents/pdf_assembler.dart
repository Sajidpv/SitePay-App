import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Assembles one full-bleed A4 page per JPEG into a PDF.
///
/// The text itself is already rasterised by Flutter's text engine (the `pdf`
/// package cannot shape Malayalam conjuncts), so each page is a single image.
Future<Uint8List> assemblePdf(List<Uint8List> jpegPages, {String title = 'SitePay', String? subject}) async {
  final doc = pw.Document(title: title, author: 'SitePay', creator: 'SitePay', producer: 'SitePay', subject: subject, compress: true);
  for (final jpg in jpegPages) {
    final image = pw.MemoryImage(jpg);
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Image(image, fit: pw.BoxFit.fill, width: PdfPageFormat.a4.width, height: PdfPageFormat.a4.height),
      ),
    );
  }
  return doc.save();
}

/// Number of pages of a PDF made by [assemblePdf] (counts `/Type /Page`).
int pdfPageCount(Uint8List bytes) {
  final s = String.fromCharCodes(bytes);
  return RegExp(r'/Type\s*/Page(?![a-zA-Z])').allMatches(s).length;
}
