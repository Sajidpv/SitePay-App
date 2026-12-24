/// Pure-Dart description of a formal document (no Flutter): the builders in
/// `builders/` turn app data into a [DocModel], the renderer lays it out as A4
/// pages with Flutter's own text engine.
library;

import 'package:equatable/equatable.dart';

import '../../../data/models/business_details.dart';

/// Colour intent of a cell / value (mapped to the restrained document palette).
enum DocTone { normal, muted, ok, warn, danger, strong }

enum DocAlign { left, right, center }

/// One `label: value` pair.
class DocField extends Equatable {
  const DocField(this.label, this.value, {this.tone = DocTone.normal, this.bold = false});
  final String label;
  final String value;
  final DocTone tone;
  final bool bold;
  @override
  List<Object?> get props => [label, value, tone, bold];
}

class DocCell extends Equatable {
  const DocCell(this.text, {this.tone = DocTone.normal, this.bold = false, this.sub});
  final String text;
  final DocTone tone;
  final bool bold;

  /// Optional smaller second line (muted).
  final String? sub;
  @override
  List<Object?> get props => [text, tone, bold, sub];
}

class DocColumn extends Equatable {
  const DocColumn(this.label, {this.flex = 1, this.align = DocAlign.left});
  final String label;

  /// Relative width.
  final double flex;
  final DocAlign align;
  @override
  List<Object?> get props => [label, flex, align];
}

sealed class DocBlock extends Equatable {
  const DocBlock();
}

/// Section heading.
class DocHeading extends DocBlock {
  const DocHeading(this.text);
  final String text;
  @override
  List<Object?> get props => [text];
}

/// Body text (wraps).
class DocParagraph extends DocBlock {
  const DocParagraph(this.text, {this.tone = DocTone.normal});
  final String text;
  final DocTone tone;
  @override
  List<Object?> get props => [text, tone];
}

/// Party / detail block: label above value, [columns] per row.
class DocParties extends DocBlock {
  const DocParties(this.fields, {this.columns = 2});
  final List<DocField> fields;
  final int columns;
  @override
  List<Object?> get props => [fields, columns];
}

/// Row of key figures (label small, value large).
class DocStats extends DocBlock {
  const DocStats(this.stats, {this.columns = 4});
  final List<DocField> stats;
  final int columns;
  @override
  List<Object?> get props => [stats, columns];
}

/// A table. Rows never split across pages; the header repeats on every page.
class DocTable extends DocBlock {
  const DocTable({required this.columns, required this.rows, this.footer, this.emptyText});
  final List<DocColumn> columns;
  final List<List<DocCell>> rows;

  /// Totals row (kept with the last data row).
  final List<DocCell>? footer;
  final String? emptyText;
  @override
  List<Object?> get props => [columns, rows, footer, emptyText];
}

/// Right-aligned totals (`Subtotal … ₹x`); the last line with [DocField.bold] is the grand total.
class DocTotals extends DocBlock {
  const DocTotals(this.lines);
  final List<DocField> lines;
  @override
  List<Object?> get props => [lines];
}

class DocAmountWords extends DocBlock {
  const DocAmountWords(this.label, this.words);
  final String label;
  final String words;
  @override
  List<Object?> get props => [label, words];
}

class DocNotes extends DocBlock {
  const DocNotes(this.title, this.lines);
  final String title;
  final List<String> lines;
  @override
  List<Object?> get props => [title, lines];
}

/// Signature lines (`Prepared by` / `Received by`).
class DocSignatures extends DocBlock {
  const DocSignatures(this.labels, {this.names = const []});
  final List<String> labels;

  /// Optional printed name under each line.
  final List<String> names;
  @override
  List<Object?> get props => [labels, names];
}

class DocSpacer extends DocBlock {
  const DocSpacer([this.height = 12]);
  final double height;
  @override
  List<Object?> get props => [height];
}

/// Everything a formal document prints.
class DocModel extends Equatable {
  const DocModel({
    required this.kind,
    required this.title,
    required this.number,
    required this.date,
    required this.business,
    required this.blocks,
    required this.fileStem,
    this.subtitle = const [],
    this.numberLabel = 'No.',
    this.dateLabel = 'Date',
    this.generatedOn = '',
    this.compact = false,
    this.labels = const DocLabels(),
  });

  /// `quotation` | `wage-receipt` | `supplier-voucher` | `client-receipt` | `site-report` | `employee-report` | `history` | `statement` | `report`.
  final String kind;

  /// Document heading (`QUOTATION`, `PAYMENT RECEIPT`, …) – already translated.
  final String title;
  final String number;
  final String numberLabel;

  /// `yyyy-MM-dd` (document date).
  final String date;
  final String dateLabel;

  /// `yyyy-MM-dd` the PDF is generated on (footer).
  final String generatedOn;
  final BusinessDetails business;
  final List<String> subtitle;
  final List<DocBlock> blocks;

  /// File name stem (`estimate-EST-0001`), without date / extension.
  final String fileStem;

  /// Compact receipts: A5-width card centred on the A4 sheet.
  final bool compact;

  /// Translated footer strings.
  final DocLabels labels;

  @override
  List<Object?> get props => [kind, title, number, date, business, blocks, fileStem, subtitle, numberLabel, dateLabel, generatedOn, compact, labels];
}

/// Strings the renderer itself prints (translated by the builder).
class DocLabels extends Equatable {
  const DocLabels({
    this.page = 'Page {n} of {total}',
    this.computerGenerated = 'This is a computer generated document',
    this.generatedBy = 'Generated by SitePay',
    this.generatedOn = 'Generated on {date}',
    this.docNo = 'Document no. {no}',
    this.continued = 'continued',
  });
  final String page;
  final String computerGenerated;
  final String generatedBy;
  final String generatedOn;
  final String docNo;
  final String continued;
  @override
  List<Object?> get props => [page, computerGenerated, generatedBy, generatedOn, docNo, continued];
}
