/// Turns a [DocModel] into measurable atoms (widgets) and builds the page
/// chrome (running header, footer, page frame).
library;

import 'package:flutter/widgets.dart';

import '../../../core/l10n/l10n.dart';
import 'doc_model.dart';
import 'doc_style.dart';
import 'paginator.dart';

/// A widget that can be measured and placed.
class AtomWidget {
  const AtomWidget(this.widget, {this.keepWithNext = false, this.tableId, this.isTableHeader = false, this.label = ''});
  final Widget widget;
  final bool keepWithNext;
  final int? tableId;
  final bool isTableHeader;
  final String label;

  Atom measured(double height) => Atom(height: height, keepWithNext: keepWithNext, tableId: tableId, isTableHeader: isTableHeader, label: label);
}

/// Width of the document body in logical px (A5 card for compact documents).
double docContentWidth(DocModel m, PageSpec spec) => m.compact ? 520 : spec.contentWidth;

Widget _hairline({Color color = DocStyle.line, double h = 1}) => SizedBox(height: h, child: ColoredBox(color: color));

/// Letterhead + title row (first page only).
Widget _masthead(DocModel m) {
  final b = m.business;
  final hasHead = b.hasAny;
  final meta = <Widget>[
    if (m.number.isNotEmpty) _kv(m.numberLabel, m.number),
    if (m.date.isNotEmpty) _kv(m.dateLabel, fmtDate(m.date)),
  ];
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (hasHead) ...[
        Text(b.displayName, style: DocStyle.business),
        if (b.address.trim().isNotEmpty) Text(b.address.trim(), style: DocStyle.small),
        if (b.phone.trim().isNotEmpty) Text(b.phone.trim(), style: DocStyle.small),
        if (b.registration.trim().isNotEmpty) Text(b.registration.trim(), style: DocStyle.small),
        const SizedBox(height: 10),
      ],
      const SizedBox(height: 2, child: ColoredBox(color: DocStyle.accent)),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.title, style: DocStyle.title),
                for (final s in m.subtitle) Text(s, style: DocStyle.small.copyWith(fontSize: 10.5)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: meta),
        ],
      ),
      const SizedBox(height: 14),
    ],
  );
}

Widget _kv(String k, String v) => Padding(
  padding: const EdgeInsets.only(top: 2),
  child: Text.rich(
    TextSpan(
      children: [
        TextSpan(text: '$k  ', style: DocStyle.small),
        TextSpan(text: v, style: DocStyle.text(size: 11, weight: FontWeight.w700)),
      ],
    ),
    textAlign: TextAlign.right,
  ),
);

Widget _field(DocField f, {bool large = false}) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(f.label, style: DocStyle.label),
    Text(
      f.value.isEmpty ? '—' : f.value,
      style: DocStyle.text(size: large ? 15 : 11.5, weight: f.bold || large ? FontWeight.w800 : FontWeight.w600, color: DocStyle.tone(f.tone), height: 1.4),
    ),
  ],
);

Widget _grid(List<Widget> cells, int columns, {double gap = 18}) {
  final rows = <Widget>[];
  for (var i = 0; i < cells.length; i += columns) {
    final slice = cells.sublist(i, (i + columns).clamp(0, cells.length));
    rows.add(
      Padding(
        padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var k = 0; k < columns; k++) ...[
              if (k > 0) SizedBox(width: gap),
              Expanded(child: k < slice.length ? slice[k] : const SizedBox.shrink()),
            ],
          ],
        ),
      ),
    );
  }
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
}

Widget _cell(DocCell c, DocColumn col) => Column(
  crossAxisAlignment: switch (col.align) {
    DocAlign.right => CrossAxisAlignment.end,
    DocAlign.center => CrossAxisAlignment.center,
    DocAlign.left => CrossAxisAlignment.start,
  },
  children: [
    Text(c.text, textAlign: DocStyle.align(col.align), style: DocStyle.text(size: 10.5, weight: c.bold ? FontWeight.w800 : FontWeight.w500, color: DocStyle.tone(c.tone), height: 1.45)),
    if (c.sub != null && c.sub!.isNotEmpty) Text(c.sub!, textAlign: DocStyle.align(col.align), style: DocStyle.small.copyWith(fontSize: 9, height: 1.4)),
  ],
);

Widget _tableRow(List<DocColumn> cols, List<DocCell> cells, {bool footer = false}) => DecoratedBox(
  decoration: BoxDecoration(
    border: Border(
      top: footer ? const BorderSide(color: DocStyle.lineStrong, width: 1.2) : BorderSide.none,
      bottom: footer ? BorderSide.none : const BorderSide(color: DocStyle.line),
    ),
  ),
  child: Padding(
    padding: const EdgeInsets.symmetric(vertical: 5.5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < cols.length; i++)
          Expanded(
            flex: (cols[i].flex * 100).round(),
            child: Padding(
              padding: EdgeInsets.only(left: i == 0 ? 0 : 6, right: i == cols.length - 1 ? 0 : 0),
              child: i < cells.length ? _cell(cells[i], cols[i]) : const SizedBox.shrink(),
            ),
          ),
      ],
    ),
  ),
);

Widget _tableHead(List<DocColumn> cols) => DecoratedBox(
  decoration: const BoxDecoration(
    border: Border(top: BorderSide(color: DocStyle.lineStrong, width: 1.2), bottom: BorderSide(color: DocStyle.lineStrong, width: 1.2)),
  ),
  child: Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < cols.length; i++)
          Expanded(
            flex: (cols[i].flex * 100).round(),
            child: Padding(
              padding: EdgeInsets.only(left: i == 0 ? 0 : 6),
              child: Text(cols[i].label, textAlign: DocStyle.align(cols[i].align), style: DocStyle.label.copyWith(fontSize: 9)),
            ),
          ),
      ],
    ),
  ),
);

/// The header widget of table [id] (also used for the repeated header).
Widget tableHeaderWidget(DocTable t) => _tableHead(t.columns);

/// Atoms of a model, in order. The first atom is the masthead.
List<AtomWidget> buildAtoms(DocModel m) {
  final out = <AtomWidget>[AtomWidget(_masthead(m), label: 'masthead')];
  var tableSeq = 0;
  for (final b in m.blocks) {
    switch (b) {
      case DocHeading(:final text):
        out.add(AtomWidget(Padding(padding: const EdgeInsets.only(top: 6, bottom: 6), child: Text(text, style: DocStyle.heading)), keepWithNext: true, label: 'heading'));
      case DocParagraph(:final text, :final tone):
        out.add(AtomWidget(Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(text, style: DocStyle.text(size: tone == DocTone.muted ? 10 : 11, color: DocStyle.tone(tone)))), label: 'paragraph'));
      case DocParties(:final fields, :final columns):
        out.add(
          AtomWidget(
            DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: DocStyle.line), bottom: BorderSide(color: DocStyle.line)),
              ),
              child: Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: _grid([for (final f in fields) _field(f)], columns)),
            ),
            label: 'parties',
          ),
        );
        out.add(const AtomWidget(SizedBox(height: 12), label: 'gap'));
      case DocStats(:final stats, :final columns):
        out.add(
          AtomWidget(
            DecoratedBox(
              decoration: BoxDecoration(color: DocStyle.tint, border: Border.all(color: DocStyle.line)),
              child: Padding(padding: const EdgeInsets.all(12), child: _grid([for (final f in stats) _field(f, large: true)], columns)),
            ),
            label: 'stats',
          ),
        );
        out.add(const AtomWidget(SizedBox(height: 12), label: 'gap'));
      case final DocTable t:
        final id = ++tableSeq;
        if (t.rows.isEmpty && t.footer == null) {
          out.add(AtomWidget(Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(t.emptyText ?? '—', style: DocStyle.small.copyWith(fontSize: 10.5))), label: 'empty'));
          break;
        }
        out.add(AtomWidget(_tableHead(t.columns), keepWithNext: true, tableId: id, isTableHeader: true, label: 'th'));
        for (var i = 0; i < t.rows.length; i++) {
          final last = i == t.rows.length - 1;
          out.add(AtomWidget(_tableRow(t.columns, t.rows[i]), keepWithNext: last && t.footer != null, tableId: id, label: 'tr'));
        }
        if (t.footer != null) out.add(AtomWidget(_tableRow(t.columns, t.footer!, footer: true), tableId: id, label: 'tf'));
        out.add(const AtomWidget(SizedBox(height: 14), label: 'gap'));
      case DocTotals(:final lines):
        out.add(
          AtomWidget(
            Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: 290,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < lines.length; i++)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          border: lines[i].bold && i > 0 ? const Border(top: BorderSide(color: DocStyle.lineStrong, width: 1.2), bottom: BorderSide(color: DocStyle.lineStrong, width: 1.2)) : null,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4.5),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: Text(lines[i].label, style: DocStyle.text(size: lines[i].bold ? 12 : 10.5, weight: lines[i].bold ? FontWeight.w800 : FontWeight.w500, color: lines[i].bold ? DocStyle.ink : DocStyle.muted))),
                              const SizedBox(width: 10),
                              Text(lines[i].value, textAlign: TextAlign.right, style: DocStyle.text(size: lines[i].bold ? 13.5 : 10.5, weight: lines[i].bold ? FontWeight.w800 : FontWeight.w600, color: DocStyle.tone(lines[i].tone))),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            label: 'totals',
          ),
        );
        out.add(const AtomWidget(SizedBox(height: 10), label: 'gap'));
      case DocAmountWords(:final label, :final words):
        out.add(
          AtomWidget(
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '$label: ', style: DocStyle.small.copyWith(fontSize: 10.5)),
                    TextSpan(text: words, style: DocStyle.text(size: 11, weight: FontWeight.w800)),
                  ],
                ),
              ),
            ),
            label: 'words',
          ),
        );
      case DocNotes(:final title, :final lines):
        out.add(AtomWidget(Padding(padding: const EdgeInsets.only(top: 4, bottom: 3), child: Text(title, style: DocStyle.heading.copyWith(fontSize: 11.5))), keepWithNext: lines.isNotEmpty, label: 'notes-title'));
        for (final l in lines) {
          out.add(AtomWidget(Padding(padding: const EdgeInsets.only(bottom: 3), child: Text(l, style: DocStyle.text(size: 10.5, color: DocStyle.muted, height: 1.5))), label: 'note'));
        }
        out.add(const AtomWidget(SizedBox(height: 10), label: 'gap'));
      case DocSignatures(:final labels, :final names):
        out.add(
          AtomWidget(
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < labels.length; i++) ...[
                    if (i > 0) const SizedBox(width: 48),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _hairline(color: DocStyle.ink),
                          const SizedBox(height: 4),
                          Text(labels[i], style: DocStyle.label),
                          if (i < names.length && names[i].isNotEmpty) Text(names[i], style: DocStyle.text(size: 10.5, weight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            label: 'signatures',
          ),
        );
      case DocSpacer(:final height):
        out.add(AtomWidget(SizedBox(height: height), label: 'spacer'));
    }
  }
  return out;
}

/// Slim header of continuation pages: `QUOTATION · EST-0001 · continued`.
Widget runningHeader(DocModel m) => Row(
  crossAxisAlignment: CrossAxisAlignment.center,
  children: [
    Expanded(
      child: Text('${m.title}  ·  ${m.number}  ·  ${m.labels.continued}', maxLines: 1, overflow: TextOverflow.clip, style: DocStyle.small),
    ),
  ],
);

String _fill(String s, Map<String, Object> v) {
  var r = s;
  v.forEach((k, x) => r = r.replaceAll('{$k}', '$x'));
  return r;
}

/// Footer: doc number, generated date, "Generated by SitePay", page n of N.
Widget pageFooter(DocModel m, int page, int total) {
  final gen = m.generatedOn.isEmpty ? '' : _fill(m.labels.generatedOn, {'date': fmtDate(m.generatedOn)});
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _hairline(),
      const SizedBox(height: 6),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text([if (m.number.isNotEmpty) _fill(m.labels.docNo, {'no': m.number}), if (gen.isNotEmpty) gen].join('   ·   '), style: DocStyle.small),
          ),
          const SizedBox(width: 12),
          Text(_fill(m.labels.page, {'n': page, 'total': total}), style: DocStyle.text(size: 9.5, weight: FontWeight.w700, color: DocStyle.ink)),
        ],
      ),
      Text('${m.labels.generatedBy}   ·   ${m.labels.computerGenerated}', style: DocStyle.small.copyWith(fontSize: 8.5)),
    ],
  );
}

/// One A4 page: white paper, content column, footer pinned to the bottom.
class DocPage extends StatelessWidget {
  const DocPage({super.key, required this.model, required this.spec, required this.children, required this.page, required this.total});
  final DocModel model;
  final PageSpec spec;
  final List<Widget> children;
  final int page;
  final int total;

  @override
  Widget build(BuildContext context) {
    final w = docContentWidth(model, spec);
    final cont = page > 1;
    final body = SizedBox(
      width: w,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (cont) SizedBox(height: spec.runningHeaderHeight, child: Align(alignment: Alignment.topLeft, child: runningHeader(model))),
          ...children,
        ],
      ),
    );
    return SizedBox(
      width: spec.width,
      height: spec.height,
      child: ColoredBox(
        color: DocStyle.paper,
        child: Stack(
          children: [
            Positioned(
              top: spec.marginTop,
              left: 0,
              right: 0,
              child: Center(child: model.compact ? DecoratedBox(decoration: BoxDecoration(border: Border.all(color: DocStyle.line)), child: Padding(padding: const EdgeInsets.all(24), child: body)) : body),
            ),
            Positioned(
              bottom: 26,
              left: 0,
              right: 0,
              child: Center(child: SizedBox(width: spec.contentWidth, child: pageFooter(model, page, total))),
            ),
          ],
        ),
      ),
    );
  }
}
