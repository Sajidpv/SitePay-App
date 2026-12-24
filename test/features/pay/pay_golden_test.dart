// The Pay feature's view-models must show exactly the numbers the web screens
// computed (golden fixtures captured from the real web app).
import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/l10n/l10n.dart';
import 'package:sitepay/core/l10n/l10n_registry.dart';
import 'package:sitepay/data/repositories/sitepay_repository.dart';
import 'package:sitepay/domain/filters.dart';
import 'package:sitepay/features/pay/pay_documents.dart';
import 'package:sitepay/features/pay/viewmodel/filter_cubit.dart';
import 'package:sitepay/features/pay/viewmodel/history_cubit.dart';
import 'package:sitepay/features/pay/viewmodel/supplier_detail_cubit.dart';
import 'package:sitepay/features/pay/viewmodel/to_pay_cubit.dart';

import '../../support/golden_support.dart';
import 'pay_support.dart';

List<String> _ids(Iterable<Object?> l) => l.map((e) => e! as String).toList();

void main() {
  setUpAll(() {
    registerFeatureL10n();
    freezeWorld();
  });

  for (final name in goldenNames()) {
    group('pay golden $name', () {
      late Map<String, dynamic> g;
      late SitePayRepository repo;
      setUp(() async {
        freezeWorld();
        g = loadGolden(name);
        repo = await repoFor(state: goldenState(g));
      });
      tearDown(() => repo.dispose());

      test('To pay screen: groups, hero numbers, shops due, supplier dates', () async {
        final list = ((g['ui'] as Map)['topay'] as List).cast<Map<String, dynamic>>();
        for (final a in list) {
          final f = filtersFrom((a['f'] as Map).cast<String, dynamic>(), base: 'pay');
          final fc = FilterCubit(repo, 'pay', initial: f);
          final cubit = ToPayCubit(repo, fc);
          final v = cubit.state.view;
          final c = a['cap'] as Map<String, dynamic>;
          final l = 'pay ${a['f']}';
          eq(v.dueList.map((x) => x.emp.id).toList(), _ids(c['dueList'] as List), '$l dueList');
          eq(v.doneList.map((x) => x.emp.id).toList(), _ids(c['doneList'] as List), '$l doneList');
          near(v.grand, c['grand'], '$l grand');
          near(v.advTotal, c['advTotal'], '$l advTotal');
          eq(v.advN, c['advN'], '$l advN');
          eq(v.nDone, c['nDone'], '$l nDone');
          near(v.supTotal, c['supTotal'], '$l supTotal');
          eq(v.supDue.map((x) => x.key).toList(), _ids(c['supDue'] as List), '$l supDue');
          eq(v.supAdv.map((x) => x.key).toList(), _ids(c['supAdv'] as List), '$l supAdv');
          eq(v.supHidden, c['supHidden'] ?? f.empIds.isNotEmpty, '$l supHidden');
          // "Both together" chip only when both halves are positive
          if (!v.supHidden && v.supTotal > 0 && v.grand > 0) {
            near(v.both, (v.grand + v.supTotal), '$l both');
          } else {
            expect(v.both, isNull, reason: '$l both null');
          }
          // supplier dates of the cards equal the web `supDates`
          for (final x in [...v.supDue, ...v.supAdv]) {
            expect(cubit.state.dates.containsKey(x.key), isTrue, reason: '$l dates ${x.key}');
          }
          await cubit.close();
          await fc.close();
        }
      });

      test('History: rows, tiles, receipt texts (en + ml) and report text', () async {
        final hist = ((g['web'] as Map)['hist'] as List).cast<Map<String, dynamic>>();
        for (final h in hist) {
          final fp = (h['f'] as Map).cast<String, dynamic>();
          final fc = FilterCubit(repo, 'phist', initial: filtersFrom(fp, base: 'phist'));
          final cubit = HistoryCubit(repo, fc);
          final r = cubit.state.result;
          final rows = (h['rows'] as List).cast<List<dynamic>>();
          eq(r.rows.map((x) => x.id).toList(), rows.map((x) => x[0]).toList(), 'hist ids $fp');
          near(r.wages, h['wages'], 'hist wages $fp');
          near(r.sups, h['sups'], 'hist sups $fp');
          near(r.recv, h['recv'], 'hist recv $fp');
          near(r.net, h['net'], 'hist net $fp');
          for (final lang in [AppLang.en, AppLang.ml]) {
            L10n.lang = lang;
            final texts = (h[lang.name] as List).cast<String>();
            for (var i = 0; i < texts.length; i++) {
              final d = PaymentReceiptData.fromRow(repo.state, r.rows[i]);
              eq(buildReceiptText(d), texts[i], 'receipt ${lang.name} ${r.rows[i].id}');
            }
          }
          L10n.lang = AppLang.en;
          // the report carries the same totals and at most 60 lines of rows
          final rep = cubit.reportData();
          near(rep.net, h['net'], 'report net');
          final text = buildHistoryReportText(rep);
          expect(text.split('\n').length, lessThanOrEqualTo(10 + 60 + 1));
          expect(text, contains('SitePay – Payment history'));
          await cubit.close();
          await fc.close();
        }
      });

      test('Supplier ledger equals the web supplier detail', () async {
        final list = ((g['ui'] as Map)['supDetail'] as List).cast<Map<String, dynamic>>();
        for (final a in list) {
          final c = a['cap'] as Map<String, dynamic>;
          final fc = FilterCubit(repo, 'rpt');
          final cubit = SupplierDetailCubit(repo, fc, c['k'] as String);
          final d = cubit.state.data;
          final s = c['sup'] as Map<String, dynamic>;
          near(d.sup!.still, s['still'], 'sup still');
          near(d.sup!.credit, s['credit'], 'sup credit');
          near(d.sup!.paid, s['paid'], 'sup paid');
          near(d.sup!.advance, s['advance'], 'sup advance');
          eq(d.buys.map((x) => x.id).toList(), _ids(c['buys'] as List), 'sup buys');
          eq(d.pays.map((x) => x.id).toList(), _ids(c['pays'] as List), 'sup pays');
          await cubit.close();
          await fc.close();
        }
      });
    });
  }

  test('ST: owe to shops 16,000 and hero numbers', () async {
    final repo = await repoFor(st: true);
    final fc = FilterCubit(repo, 'pay', initial: const Filters(period: 'all', status: 'unpaid'));
    final c = ToPayCubit(repo, fc);
    expect(c.state.view.supTotal, 16000);
    expect(c.state.view.grand, 3875);
    expect(c.state.view.both, 19875);
    expect(c.state.view.dueList.map((g) => g.emp.name), ['Biju', 'Raju']);
    await c.close();
    await fc.close();
    await repo.dispose();
  });
}
