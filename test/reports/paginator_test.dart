import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/features/reports/documents/paginator.dart';

/// A table of [n] rows of height [rowH] after a masthead and a heading.
List<Atom> _doc({required int rows, double rowH = 30, bool footer = false, double masthead = 140}) {
  return [
    Atom(height: masthead, label: 'masthead'),
    const Atom(height: 28, keepWithNext: true, label: 'heading'),
    const Atom(height: 26, keepWithNext: true, tableId: 1, isTableHeader: true, label: 'th'),
    for (var i = 0; i < rows; i++) Atom(height: rowH, tableId: 1, keepWithNext: footer && i == rows - 1, label: 'tr$i'),
    if (footer) const Atom(height: 32, tableId: 1, label: 'tf'),
  ];
}

void main() {
  const spec = PageSpec.a4;

  group('page geometry', () {
    test('A4 at 96 dpi', () {
      expect(spec.width, 794);
      expect(spec.height, 1123);
      expect(spec.contentWidth, 698);
      expect(spec.firstCapacity, 1123 - 44 - 64);
      expect(spec.nextCapacity, spec.firstCapacity - 30);
    });
  });

  group('page count', () {
    test('1 row → 1 page', () => expect(paginate(_doc(rows: 1), spec), hasLength(1)));

    test('30 rows (30px each) → 2 pages', () {
      final p = paginate(_doc(rows: 30), spec);
      expect(p.length, 2);
    });

    test('300 rows → exact count from capacity', () {
      final atoms = _doc(rows: 300);
      final p = paginate(atoms, spec);
      // first page: capacity minus masthead, heading, header
      final firstRows = ((spec.firstCapacity - 140 - 28 - 26) / 30).floor();
      // later pages: header repeated
      final perPage = ((spec.nextCapacity - 26) / 30).floor();
      final rest = 300 - firstRows;
      expect(p.length, 1 + (rest / perPage).ceil());
    });

    test('empty document → one page', () => expect(paginate(const [], spec), hasLength(1)));
  });

  group('rows never split / never overflow', () {
    test('every page fits its capacity (except a single oversize atom)', () {
      for (final n in [1, 7, 30, 61, 300]) {
        final p = paginate(_doc(rows: n, footer: true), spec);
        for (var i = 0; i < p.length; i++) {
          final cap = i == 0 ? spec.firstCapacity : spec.nextCapacity;
          expect(p[i].usedHeight, lessThanOrEqualTo(cap + 0.01), reason: 'rows=$n page ${i + 1}');
        }
      }
    });

    test('every atom is placed exactly once (header repeats are extra)', () {
      final atoms = _doc(rows: 120, footer: true);
      final p = paginate(atoms, spec);
      final placed = [for (final pg in p) for (final it in pg.items) if (!it.repeatedHeader) it.atom];
      expect(placed, [for (var i = 0; i < atoms.length; i++) i]);
    });

    test('rows keep their order across pages', () {
      final atoms = _doc(rows: 200);
      final order = [for (final pg in paginate(atoms, spec)) for (final it in pg.items) if (!it.repeatedHeader) it.atom];
      expect(order, orderedEquals([...order]..sort()));
    });
  });

  group('table header repetition', () {
    test('continuation pages start with the repeated header', () {
      final atoms = _doc(rows: 100);
      final p = paginate(atoms, spec);
      expect(p.length, greaterThan(2));
      expect(p[0].items.where((x) => x.repeatedHeader), isEmpty);
      for (var i = 1; i < p.length; i++) {
        final first = p[i].items.first;
        expect(first.repeatedHeader, isTrue, reason: 'page ${i + 1}');
        expect(atoms[first.atom].isTableHeader, isTrue);
      }
    });

    test('a page that starts with a heading + table header does not repeat it twice', () {
      final atoms = [
        const Atom(height: 1000, label: 'big'),
        const Atom(height: 28, keepWithNext: true, label: 'heading'),
        const Atom(height: 26, keepWithNext: true, tableId: 1, isTableHeader: true, label: 'th'),
        const Atom(height: 30, tableId: 1, label: 'tr'),
      ];
      final p = paginate(atoms, spec);
      expect(p.length, 2);
      expect(p[1].items.map((x) => x.atom), [1, 2, 3]);
      expect(p[1].items.any((x) => x.repeatedHeader), isFalse);
    });

    test('two tables: each repeats only its own header', () {
      final atoms = [
        const Atom(height: 26, keepWithNext: true, tableId: 1, isTableHeader: true),
        for (var i = 0; i < 40; i++) const Atom(height: 30, tableId: 1),
        const Atom(height: 26, keepWithNext: true, tableId: 2, isTableHeader: true),
        for (var i = 0; i < 40; i++) const Atom(height: 30, tableId: 2),
      ];
      final p = paginate(atoms, spec);
      for (var i = 1; i < p.length; i++) {
        final rep = p[i].items.where((x) => x.repeatedHeader).toList();
        expect(rep.length, lessThanOrEqualTo(1));
        for (final r in rep) {
          // the repeated header belongs to the table of the rows that follow
          final nextRow = p[i].items.firstWhere((x) => !x.repeatedHeader && !atoms[x.atom].isTableHeader);
          expect(atoms[r.atom].tableId, atoms[nextRow.atom].tableId);
        }
      }
    });
  });

  group('keep-together chains', () {
    test('heading never ends a page alone', () {
      // fill a page so that only the heading would fit
      final atoms = [
        Atom(height: spec.firstCapacity - 30),
        const Atom(height: 28, keepWithNext: true, label: 'heading'),
        const Atom(height: 60, label: 'paragraph'),
      ];
      final p = paginate(atoms, spec);
      expect(p.length, 2);
      expect(p[0].items.map((x) => x.atom), [0]);
      expect(p[1].items.map((x) => x.atom), [1, 2]);
    });

    test('last row stays with the totals row', () {
      final atoms = [
        Atom(height: spec.firstCapacity - 40),
        const Atom(height: 26, keepWithNext: true, tableId: 1, isTableHeader: true),
        const Atom(height: 30, keepWithNext: true, tableId: 1, label: 'last row'),
        const Atom(height: 32, tableId: 1, label: 'total'),
      ];
      final p = paginate(atoms, spec);
      final lastPage = p.last.items.map((x) => x.atom).toList();
      expect(lastPage, containsAll([2, 3]));
      // never a page that ends with the last data row but not the total
      for (final pg in p) {
        final ids = pg.items.map((x) => x.atom).toList();
        if (ids.contains(2)) expect(ids, contains(3));
      }
    });

    test('an oversize atom is placed alone and the layout terminates', () {
      final atoms = [const Atom(height: 100), const Atom(height: 5000, label: 'huge'), const Atom(height: 100)];
      final p = paginate(atoms, spec);
      expect(p.length, 3);
      expect(p[1].items.single.atom, 1);
    });

    test('chain longer than a page still terminates and keeps order', () {
      final atoms = [for (var i = 0; i < 80; i++) const Atom(height: 30, keepWithNext: true)];
      final p = paginate(atoms, spec);
      final order = [for (final pg in p) for (final it in pg.items) it.atom];
      expect(order, [for (var i = 0; i < 80; i++) i]);
    });
  });
}
