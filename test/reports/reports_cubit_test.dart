import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/data/repositories/sitepay_repository.dart';
import 'package:sitepay/features/pay/viewmodel/filter_cubit.dart';
import 'package:sitepay/features/reports/viewmodel/report_models.dart';
import 'package:sitepay/features/reports/viewmodel/reports_cubit.dart';

import '../features/feature_support.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 5));

void main() {
  late SitePayRepository repo;
  late FilterCubit filters;
  late ReportsCubit cubit;

  setUp(() async {
    repo = await stRepo();
    filters = FilterCubit(repo, 'rpt');
    cubit = ReportsCubit(repo, filters, today: () => '2026-12-20');
  });
  tearDown(() async {
    await cubit.close();
    await filters.close();
  });

  group('ReportsCubit', () {
    test('starts on Overview with data', () {
      expect(cubit.state.section, ReportSection.overview);
      expect(cubit.state.data, isA<OverviewReport>());
      expect(cubit.state.rangeValid, isTrue);
    });

    blocTest<ReportsCubit, ReportsState>(
      'setSection switches the data type for every section',
      build: () => cubit,
      act: (c) {
        for (final s in ReportSection.values.skip(1)) {
          c.setSection(s);
        }
      },
      verify: (c) => expect(c.state.data, isA<WeeklyReport>()),
      expect: () => hasLength(ReportSection.values.length - 1),
    );

    test('every section computes without throwing and has the right type', () {
      final types = <ReportSection, Type>{
        ReportSection.overview: OverviewReport,
        ReportSection.labour: LabourReport,
        ReportSection.materials: MaterialsReport,
        ReportSection.suppliers: SuppliersReport,
        ReportSection.profitLoss: ProfitLossReport,
        ReportSection.weekly: WeeklyReport,
      };
      for (final e in types.entries) {
        cubit.setSection(e.key);
        expect(cubit.state.data.runtimeType, e.value, reason: e.key.slug);
      }
    });

    test('same section → no new emit', () {
      final before = cubit.state;
      cubit.setSection(ReportSection.overview);
      expect(identical(cubit.state, before), isTrue);
    });

    test('filters survive switching sections; payBy / supplier reset (web behaviour)', () async {
      filters.apply(filters.state.filters.copyWith(siteIds: ['s1'], payBy: 'credit', supKeys: ['x']));
      await settle();
      cubit.setSection(ReportSection.labour);
      await settle();
      expect(cubit.state.filters.siteIds, ['s1']);
      expect(cubit.state.filters.payBy, 'all');
      expect(cubit.state.filters.supKeys, isEmpty);
    });

    test('changing a filter recomputes', () async {
      cubit.setSection(ReportSection.labour);
      final all = (cubit.state.data! as LabourReport).data.tot.total;
      filters.apply(filters.state.filters.copyWith(siteIds: [repo.state.sites.first.id]));
      await settle();
      final one = (cubit.state.data! as LabourReport).data.tot.total;
      expect(one, lessThanOrEqualTo(all));
      expect(cubit.state.filters.siteIds, hasLength(1));
    });

    test('repository change (new expense) recomputes materials', () async {
      cubit.setSection(ReportSection.materials);
      final before = (cubit.state.data! as MaterialsReport).data.tot.total;
      expect(before, greaterThan(0));
      final e = repo.state.expenses.first;
      repo.deleteExpense(e.id);
      await settle();
      expect((cubit.state.data! as MaterialsReport).data.tot.total, lessThan(before));
    });

    test('grouping and sort', () {
      cubit.setSection(ReportSection.labour);
      cubit.setWorkGroup('site');
      expect(cubit.state.workGroup, 'site');
      expect((cubit.state.data! as LabourReport).group, 'site');
      cubit.setSection(ReportSection.materials);
      cubit.setExpGroup('supplier');
      expect((cubit.state.data! as MaterialsReport).group, 'supplier');
      cubit.setSection(ReportSection.overview);
      cubit.setSort('best');
      final rows = (cubit.state.data! as OverviewReport).rows;
      for (var i = 1; i < rows.length; i++) {
        expect(rows[i - 1].profit, greaterThanOrEqualTo(rows[i].profit));
      }
      cubit.setSort('worst');
      final w = (cubit.state.data! as OverviewReport).rows;
      for (var i = 1; i < w.length; i++) {
        expect(w[i - 1].profit, lessThanOrEqualTo(w[i].profit));
      }
    });

    test('custom range with reversed dates → rangeValid false (except weekly)', () async {
      filters.apply(filters.state.filters.copyWith(period: 'custom', from: '2026-12-10', to: '2026-12-01'));
      await settle();
      cubit.setSection(ReportSection.labour);
      expect(cubit.state.rangeValid, isFalse);
      expect(cubit.state.data, isNull);
      cubit.setSection(ReportSection.weekly);
      expect(cubit.state.data, isA<WeeklyReport>());
    });

    test('deep link: section + filters + group + sort', () {
      cubit.applyRoute(ReportSection.labour, {'site': 's1', 'from': '2026-12-01', 'to': '2026-12-20', 'group': 'site'});
      expect(cubit.state.section, ReportSection.labour);
      expect(cubit.state.filters.siteIds, ['s1']);
      expect(cubit.state.filters.period, 'custom');
      expect(cubit.state.filters.from, '2026-12-01');
      expect(cubit.state.workGroup, 'site');
      cubit.applyRoute(ReportSection.overview, {'sort': 'name'});
      expect(cubit.state.sort, 'name');
      // no filter keys → filters stay
      expect(cubit.state.filters.siteIds, ['s1']);
    });

    test('drill-down labour (employee / site / day) and weekly → labour', () async {
      cubit.setSection(ReportSection.labour);
      final row = (cubit.state.data! as LabourReport).data.rows.first;
      cubit.drillLabour(row);
      await settle();
      expect(cubit.state.filters.empIds, [row.key]);
      cubit.setWorkGroup('day');
      cubit.setSection(ReportSection.labour);
      final dayRow = (cubit.state.data! as LabourReport).data.rows.first;
      cubit.drillLabour(dayRow);
      await settle();
      expect(cubit.state.filters.period, 'custom');
      expect(cubit.state.filters.from, dayRow.key);
      expect(cubit.state.filters.to, dayRow.key);

      filters.apply(filters.state.filters.copyWith(period: 'all', from: '', to: '', empIds: const []));
      cubit.setSection(ReportSection.weekly);
      final w = (cubit.state.data! as WeeklyReport).weeks.first;
      expect(cubit.drillWeek(w), ReportSection.labour);
      expect(cubit.state.section, ReportSection.labour);
      expect(cubit.state.filters.from, w.range.from);
      expect(cubit.state.filters.to, w.range.to);
    });

    test('drill-down materials by category / month', () async {
      cubit.setSection(ReportSection.materials);
      cubit.setExpGroup('cat');
      final r = (cubit.state.data! as MaterialsReport).data.rows.first;
      cubit.drillMaterials(r);
      await settle();
      expect(cubit.state.filters.catIds, [r.key]);
      cubit.setExpGroup('month');
      filters.apply(filters.state.filters.copyWith(catIds: const []));
      await settle();
      final m = (cubit.state.data! as MaterialsReport).data.rows.first;
      cubit.drillMaterials(m);
      await settle();
      expect(cubit.state.filters.from, '${m.key}-01');
      expect(cubit.state.filters.to.startsWith(m.key), isTrue);
    });
  });

  group('ReportLink.filtersOf', () {
    test('no filter keys → null', () => expect(ReportLink.filtersOf({'group': 'emp'}), isNull));
    test('lists, status, paidBy, custom dates', () {
      final f = ReportLink.filtersOf({'site': 'a,b', 'staff': 'e1', 'emp': 'e2', 'cat': 'c1', 'status': 'unpaid', 'paidBy': 'cash', 'from': '2026-01-01', 'to': '2026-01-31'})!;
      expect(f.siteIds, ['a', 'b']);
      expect(f.empIds, ['e1', 'e2']);
      expect(f.catIds, ['c1']);
      expect(f.status, 'unpaid');
      expect(f.payBy, 'cash');
      expect(f.period, 'custom');
    });
    test('garbage is ignored', () {
      final f = ReportLink.filtersOf({'period': 'nonsense', 'status': 'zzz', 'paidBy': 'zzz', 'site': 'a'})!;
      expect(f.period, 'all');
      expect(f.status, 'all');
      expect(f.payBy, 'all');
      expect(f.from, '');
    });
    test('named period keeps no dates', () {
      final f = ReportLink.filtersOf({'period': 'month', 'from': '2026-01-01'})!;
      expect(f.period, 'month');
      expect(f.from, '');
    });
  });

  group('section slugs', () {
    test('round trip and aliases', () {
      for (final s in ReportSection.values) {
        expect(ReportSection.fromSlug(s.slug), s);
      }
      expect(ReportSection.fromSlug('nope'), isNull);
    });
  });
}
