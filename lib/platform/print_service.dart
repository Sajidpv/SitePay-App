import 'dart:typed_data';

import 'package:printing/printing.dart';

/// Opens the system print dialog for a PDF (web: browser print, mobile: the
/// OS print UI). Behind an interface so tests use a fake.
abstract class PrintService {
  /// `false` when printing is not available / failed.
  Future<bool> printPdf(Uint8List pdf, {required String name});
}

class PlatformPrintService implements PrintService {
  const PlatformPrintService();

  @override
  Future<bool> printPdf(Uint8List pdf, {required String name}) async {
    try {
      return await Printing.layoutPdf(name: name, onLayout: (_) async => pdf);
    } catch (_) {
      return false;
    }
  }
}
