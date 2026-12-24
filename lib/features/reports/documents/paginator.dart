/// Page-layout logic of the document engine: pure Dart, driven by measured
/// heights, so it is unit-testable without rendering anything.
///
/// Rules:
///  * an [Atom] (a table row, a heading, a block) is never split across pages;
///  * `keepWithNext` chains (heading → table header → first row, last row →
///    totals row) move together to the next page;
///  * when a table continues on a new page its header row is repeated;
///  * every page reserves [PageSpec.footerHeight]; continuation pages also
///    reserve [PageSpec.runningHeaderHeight].
library;

import 'package:equatable/equatable.dart';

/// Physical page geometry in logical pixels (A4 at 96 dpi: 794 × 1123).
class PageSpec extends Equatable {
  const PageSpec({
    this.width = 794,
    this.height = 1123,
    this.marginTop = 44,
    this.marginHorizontal = 48,
    this.footerHeight = 64,
    this.runningHeaderHeight = 30,
  });
  final double width;
  final double height;
  final double marginTop;
  final double marginHorizontal;
  final double footerHeight;
  final double runningHeaderHeight;

  double get contentWidth => width - 2 * marginHorizontal;

  /// Usable height of the first page / of a continuation page.
  double get firstCapacity => height - marginTop - footerHeight;
  double get nextCapacity => firstCapacity - runningHeaderHeight;

  static const PageSpec a4 = PageSpec();

  @override
  List<Object?> get props => [width, height, marginTop, marginHorizontal, footerHeight, runningHeaderHeight];
}

/// A measured, unbreakable piece of the document.
class Atom extends Equatable {
  const Atom({required this.height, this.keepWithNext = false, this.tableId, this.isTableHeader = false, this.label = ''});

  /// Measured height in logical pixels.
  final double height;
  final bool keepWithNext;

  /// Rows (and the header) of one table share an id; headers repeat per page.
  final int? tableId;
  final bool isTableHeader;

  /// Debug name.
  final String label;

  @override
  List<Object?> get props => [height, keepWithNext, tableId, isTableHeader, label];
}

/// One placed item: [atom] index, and whether it is a *repeated* table header.
class Placed extends Equatable {
  const Placed(this.atom, {this.repeatedHeader = false});
  final int atom;
  final bool repeatedHeader;
  @override
  List<Object?> get props => [atom, repeatedHeader];
}

class PageLayout extends Equatable {
  const PageLayout(this.items, this.usedHeight);
  final List<Placed> items;
  final double usedHeight;
  @override
  List<Object?> get props => [items, usedHeight];
}

/// Distributes [atoms] over pages.
List<PageLayout> paginate(List<Atom> atoms, PageSpec spec) {
  final pages = <List<Placed>>[[]];
  final used = <double>[0];
  final headerOf = <int, int>{}; // tableId -> atom index of its header
  final headerOnPage = <int>{}; // tableIds whose header is on the current page

  double cap() => pages.length == 1 ? spec.firstCapacity : spec.nextCapacity;

  void newPage() {
    pages.add([]);
    used.add(0);
    headerOnPage.clear();
  }

  void place(int i, {bool repeated = false}) {
    pages.last.add(Placed(i, repeatedHeader: repeated));
    used[used.length - 1] += atoms[i].height;
    final a = atoms[i];
    if (a.isTableHeader && a.tableId != null) headerOnPage.add(a.tableId!);
  }

  for (var i = 0; i < atoms.length; i++) {
    if (atoms[i].isTableHeader && atoms[i].tableId != null) headerOf[atoms[i].tableId!] = i;
  }

  var i = 0;
  while (i < atoms.length) {
    // group = chain of keepWithNext atoms plus the one that ends it
    var j = i;
    var groupH = atoms[i].height;
    while (atoms[j].keepWithNext && j + 1 < atoms.length) {
      j++;
      groupH += atoms[j].height;
    }
    final first = atoms[i];
    // a table row starting a group on a page without its header needs the header repeated
    int? repeat;
    double repeatH = 0;
    if (first.tableId != null && !first.isTableHeader && !headerOnPage.contains(first.tableId) && headerOf.containsKey(first.tableId)) {
      repeat = headerOf[first.tableId!];
      repeatH = atoms[repeat!].height;
    }
    final need = groupH + repeatH;
    final pageEmpty = pages.last.isEmpty;
    if (!pageEmpty && used.last + need > cap() + 0.001) {
      newPage();
      // header repeat is decided again for the new (empty) page
      if (first.tableId != null && !first.isTableHeader && headerOf.containsKey(first.tableId)) {
        repeat = headerOf[first.tableId!];
        repeatH = atoms[repeat!].height;
      } else {
        repeat = null;
      }
    }
    if (repeat != null && !headerOnPage.contains(first.tableId)) place(repeat, repeated: true);
    for (var k = i; k <= j; k++) {
      // a long chain that no longer fits is allowed to flow on (never loops)
      if (k > i && used.last + atoms[k].height > cap() + 0.001 && pages.last.isNotEmpty) {
        newPage();
        final t = atoms[k].tableId;
        if (t != null && !atoms[k].isTableHeader && headerOf.containsKey(t)) place(headerOf[t]!, repeated: true);
      }
      place(k);
    }
    i = j + 1;
  }
  return [for (var p = 0; p < pages.length; p++) PageLayout(pages[p], used[p])];
}
