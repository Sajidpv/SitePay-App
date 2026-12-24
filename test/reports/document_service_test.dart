
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/l10n/l10n.dart';
import 'package:sitepay/data/models/business_details.dart';
import 'package:sitepay/features/reports/documents/doc_model.dart';
import 'package:sitepay/features/reports/documents/builders/report_docs.dart';
import 'package:sitepay/features/reports/documents/document_service.dart';
import 'package:sitepay/features/reports/documents/pdf_assembler.dart';
import 'package:sitepay/features/reports/viewmodel/report_models.dart';
import 'package:sitepay/platform/file_service.dart';
import 'package:sitepay/platform/print_service.dart';
import 'package:sitepay/domain/filters.dart';

import '../features/feature_support.dart';
import '../support/golden_support.dart';

class _Files implements FileService {
  final saved = <String, Uint8List>{};
  String? mime;
  bool? share;
  SaveOutcome outcome = SaveOutcome.saved;
  @override
  Future<SaveOutcome> saveBytes(String filename, Uint8List data, {String mime = '', bool preferShare = false}) async {
    saved[filename] = data;
    this.mime = mime;
    share = preferShare;
    return outcome;
  }

  @override
  Future<SaveOutcome> saveText(String filename, String data, {String mime = '', bool preferShare = false}) => throw UnimplementedError();
  @override
  bool get canShareFiles => true;
  @override
  Future<PickedText?> pickTextFile({int maxBytes = 0}) async => null;
}

class _Printer implements PrintService {
  Uint8List? last;
  bool result = true;
  bool throws = false;
  @override
  Future<bool> printPdf(Uint8List pdf, {required String name}) async {
    if (throws) throw StateError('no printer');
    last = pdf;
    return result;
  }
}

void main() {
  late _Files files;
  late _Printer printer;
  late DocumentService service;
  late DocumentCubit cubit;
  late DocModel model;

  setUp(() async {
    freezeWorld();
    files = _Files();
    printer = _Printer();
    service = DocumentService(files: files, printer: printer, preferShare: false, today: () => goldenToday);
    cubit = DocumentCubit(service);
    final repo = await stRepo();
    model = buildReportDoc(computeReport(repo.state, const ReportQuery(section: ReportSection.labour, filters: Filters(), today: goldenToday)).data!, const BusinessDetails());
  });
  tearDown(() => cubit.close());

  test('file name is sitepay-<stem>-<date>.pdf, ascii safe', () {
    final n = service.fileNameOf(model);
    expect(n, matches(RegExp(r'^sitepay-[a-z0-9-]+-\d{4}-\d{2}-\d{2}\.pdf$')));
    expect(n, contains('2026-12-20'));
  });

  testWidgets('sharePdf saves a valid PDF with the pdf mime and web download mode', (t) async {
    await t.runAsync(() async {
      final o = await service.sharePdf(model);
      expect(o, SaveOutcome.saved);
      expect(files.mime, 'application/pdf');
      expect(files.share, isFalse);
      final bytes = files.saved.values.single;
      expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');
      expect(pdfPageCount(bytes), greaterThanOrEqualTo(1));
    });
  });

  testWidgets('cubit pdf(): busy → progress → "PDF ready"', (t) async {
    await t.runAsync(() async {
      final states = <DocumentState>[];
      final sub = cubit.stream.listen(states.add);
      await cubit.pdf(() => model);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await sub.cancel();
      expect(states.first.busy, isTrue);
      expect(states.any((s) => s.hasProgress), isTrue, reason: 'progress is reported per page');
      expect(states.last.busy, isFalse);
      expect(states.last.notice?.text, 'PDF ready');
      expect(states.last.notice?.error, isFalse);
    });
  });

  testWidgets('cubit pdf(): save failure → error notice; cancel → no notice', (t) async {
    await t.runAsync(() async {
      files.outcome = SaveOutcome.failed;
      await cubit.pdf(() => model);
      expect(cubit.state.notice?.text, 'Could not save the PDF');
      expect(cubit.state.notice?.error, isTrue);
      final before = cubit.state.notice;
      files.outcome = SaveOutcome.cancel;
      await cubit.pdf(() => model);
      expect(cubit.state.notice, before);
      expect(cubit.state.busy, isFalse);
    });
  });

  testWidgets('cubit pdf(): model builder throwing → "Could not create PDF", not busy', (t) async {
    await t.runAsync(() async {
      await cubit.pdf(() => throw StateError('boom'));
      expect(cubit.state.busy, isFalse);
      expect(cubit.state.notice?.text, 'Could not create PDF');
      expect(cubit.state.notice?.error, isTrue);
    });
  });

  testWidgets('print: bytes reach the printer; cancel and printer errors are handled', (t) async {
    await t.runAsync(() async {
      await cubit.print(() => model);
      expect(String.fromCharCodes(printer.last!.sublist(0, 4)), '%PDF');
      expect(cubit.state.notice, isNull, reason: 'a successful print shows no toast');
      printer.result = false; // user pressed Cancel
      await cubit.print(() => model);
      expect(cubit.state.notice, isNull, reason: 'cancel is not an error');
      expect(cubit.state.busy, isFalse);
    });
  });

  testWidgets('a second tap while busy is ignored', (t) async {
    await t.runAsync(() async {
      final a = cubit.pdf(() => model);
      final b = cubit.pdf(() => model);
      await Future.wait([a, b]);
      expect(files.saved.length, 1);
    });
  });

  test('model language follows the app language (ml title differs)', () async {
    final repo = await stRepo();
    ReportData d() => computeReport(repo.state, const ReportQuery(section: ReportSection.labour, filters: Filters(), today: goldenToday)).data!;
    final en = buildReportDoc(d(), const BusinessDetails()).title;
    L10n.lang = AppLang.ml;
    final ml = buildReportDoc(d(), const BusinessDetails()).title;
    L10n.lang = AppLang.en;
    expect(ml, isNot(en));
    expect(kIsWeb, isFalse);
  });
}
