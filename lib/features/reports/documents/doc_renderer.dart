/// Document engine: [DocModel] → measured atoms → pages → raster → JPEG → PDF.
library;

import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import 'doc_atoms.dart';
import 'doc_model.dart';
import 'doc_style.dart';
import 'jpeg_encoder.dart';
import 'offscreen.dart';
import 'paginator.dart';
import 'pdf_assembler.dart';

/// Wraps [child] with the context a bare `Text` needs (no Material theme).
Widget _docRoot(Widget child, Size size) => Directionality(
  textDirection: TextDirection.ltr,
  child: MediaQuery(
    data: MediaQueryData(size: size, devicePixelRatio: 1, textScaler: TextScaler.noScaling),
    child: DefaultTextStyle(style: DocStyle.body, child: child),
  ),
);

/// Result of laying a document out (no pixels yet).
class DocLayout {
  const DocLayout({required this.atoms, required this.measured, required this.pages, required this.spec});
  final List<AtomWidget> atoms;
  final List<Atom> measured;
  final List<PageLayout> pages;
  final PageSpec spec;
  int get pageCount => pages.length;
}

class RenderedDocument {
  const RenderedDocument({required this.pdf, required this.pageCount, required this.layout, required this.jpegSizes});
  final Uint8List pdf;
  final int pageCount;
  final DocLayout layout;
  final List<int> jpegSizes;
}

/// Progress callback: page [done] of [total] rasterised.
typedef DocProgress = void Function(int done, int total);

class DocRenderer {
  const DocRenderer({this.spec = PageSpec.a4, this.pixelRatio = 2.5, this.jpegQuality = 82});
  final PageSpec spec;
  final double pixelRatio;
  final int jpegQuality;

  PageSpec _specFor(DocModel m) => m.compact ? PageSpec(width: spec.width, height: spec.height, marginTop: spec.marginTop + 48, marginHorizontal: spec.marginHorizontal, footerHeight: spec.footerHeight, runningHeaderHeight: spec.runningHeaderHeight) : spec;

  /// Measures every atom with the real text engine and paginates.
  DocLayout layout(DocModel m) {
    final atoms = buildAtoms(m);
    final w = docContentWidth(m, spec);
    final heights = List<double>.filled(atoms.length, 0);
    final tree = OffscreenTree(
      _docRoot(
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: w,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < atoms.length; i++) MeasureHeight(onHeight: (h) => heights[i] = h, child: atoms[i].widget),
              ],
            ),
          ),
        ),
        Size(w, 1000),
      ),
      constraints: BoxConstraints(minWidth: w, maxWidth: w, minHeight: 0, maxHeight: double.infinity),
    );
    tree.layout();
    final measured = [for (var i = 0; i < atoms.length; i++) atoms[i].measured(heights[i])];
    return DocLayout(atoms: atoms, measured: measured, pages: paginate(measured, _specFor(m)), spec: spec);
  }

  Widget _pageWidget(DocModel m, DocLayout l, int index) {
    final page = l.pages[index];
    final children = <Widget>[
      for (final p in page.items) l.atoms[p.atom].widget,
    ];
    return DocPage(model: m, spec: spec, page: index + 1, total: l.pages.length, children: children);
  }

  /// Rasterises one page to JPEG.
  Future<Uint8List> renderPage(DocModel m, DocLayout l, int index) async {
    final size = Size(spec.width, spec.height);
    final tree = OffscreenTree(_docRoot(_pageWidget(m, l, index), size), constraints: BoxConstraints.tight(size));
    tree.paint();
    final px = await tree.toRgba(pixelRatio: pixelRatio);
    return encodeJpeg(px.rgba, px.width, px.height, quality: jpegQuality);
  }

  /// Full pipeline: layout, rasterise, assemble the PDF.
  Future<RenderedDocument> renderPdf(DocModel m, {DocProgress? onProgress}) async {
    final l = layout(m);
    final jpegs = <Uint8List>[];
    onProgress?.call(0, l.pageCount);
    for (var i = 0; i < l.pageCount; i++) {
      jpegs.add(await renderPage(m, l, i));
      onProgress?.call(i + 1, l.pageCount);
    }
    final pdf = await assemblePdf(jpegs, title: '${m.title} ${m.number}'.trim(), subject: m.kind);
    return RenderedDocument(pdf: pdf, pageCount: l.pageCount, layout: l, jpegSizes: [for (final j in jpegs) j.length]);
  }
}
