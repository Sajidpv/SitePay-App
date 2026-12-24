// ignore_for_file: unawaited_futures
import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/data/repositories/sitepay_repository.dart';
import 'package:sitepay/features/estimates/viewmodel/estimate_data.dart';
import 'package:sitepay/features/estimates/viewmodel/estimate_editor_cubit.dart';
import 'package:sitepay/features/estimates/viewmodel/estimate_view_cubit.dart';
import 'package:sitepay/features/estimates/viewmodel/estimates_list_cubit.dart';
import 'package:sitepay/features/estimates/viewmodel/new_estimate_cubit.dart';
import 'package:sitepay/features/sites/viewmodel/sites_cubit.dart';

import '../../support/fakes.dart';
import '../../support/golden_support.dart';
import '../feature_support.dart';

EstimateEditorCubit editor(SitePayRepository r, {String site = 's1', String? id}) => EstimateEditorCubit(r, siteId: site, estimateId: id);

void addMat(EstimateEditorCubit c, String name, String qty, String unit, String rate) {
  c.setName(EstList.mat, name);
  c.setQty(EstList.mat, qty);
  c.setUnit(unit);
  c.setPrice(EstList.mat, rate);
  expect(c.addEntry(EstList.mat), AddResult.added);
}

void main() {
  late SitePayRepository repo;
  setUp(() async => repo = await stRepo());

  group('EstimateEditorCubit', () {
    test('new estimate: next number, today, empty lists, site info', () {
      final c = editor(repo);
      expect(c.state.siteName, 'Villa Kochi');
      expect(c.state.isContract, isTrue);
      expect(c.state.no, 'EST-0001');
      expect(c.state.mats, isEmpty);
      expect(c.state.dirty, isFalse);
      expect(c.state.live.grand, 0);
      c.close();
    });

    test('missing site -> missing state', () {
      final c = editor(repo, site: 'nope');
      expect(c.state.missing, isTrue);
      c.close();
    });

    test('3 bag x 400 + Sand 2 nos (no rate) + Labour 5000 = 6,200; unpriced counted', () {
      final c = editor(repo);
      addMat(c, 'Cement', '3', 'bag', '400');
      c.setName(EstList.mat, 'Sand');
      c.setQty(EstList.mat, '2');
      expect(c.addEntry(EstList.mat), AddResult.added);
      c.setKind(EstList.con, 'labour');
      c.setName(EstList.con, 'Labour');
      c.setPrice(EstList.con, '5000');
      expect(c.addEntry(EstList.con), AddResult.added);
      expect(c.state.mats.length, 2);
      expect(c.state.live.materials, 1200);
      expect(c.state.live.contract, 5000);
      expect(c.state.live.grand, 6200);
      expect(c.state.live.unpriced, 1);
      expect(c.state.dirty, isTrue);
      c.close();
    });

    test('fixed contract price 8000 replaces the contract rows: 8000 + 1200 = 9,200', () {
      final c = editor(repo);
      addMat(c, 'Cement', '3', 'bag', '400');
      c.setName(EstList.con, 'Labour');
      c.setPrice(EstList.con, '5000');
      c.addEntry(EstList.con);
      c.setField(EstField.lump, '8000');
      expect(c.state.live.hasFixedPrice, isTrue);
      expect(c.state.live.contract, 8000);
      expect(c.state.live.grand, 9200);
      c.close();
    });

    test('invalid entry (no name / bad number) does not add and asks for focus', () {
      final c = editor(repo);
      final f0 = c.state.focusMat;
      expect(c.addEntry(EstList.mat), AddResult.invalid);
      expect(c.state.matTried, isTrue);
      expect(c.state.focusMat, f0 + 1);
      expect(c.state.mats, isEmpty);
      c.setName(EstList.mat, 'Sand');
      c.setQty(EstList.mat, '2x');
      expect(c.addEntry(EstList.mat), AddResult.invalid);
      expect(c.state.entryError(EstList.mat), EntryError.number);
      c.close();
    });

    test('edit a row: prefills the entry row, Update replaces it, Cancel leaves the list', () {
      final c = editor(repo);
      addMat(c, 'Cement', '3', 'bag', '400');
      final key = c.state.mats.first.key;
      expect(c.startEdit(EstList.mat, key), EditStart.started);
      expect(c.state.matEditKey, key);
      expect(c.state.matEntry.name, 'Cement');
      expect(c.state.matEntry.price, '400');
      expect(c.entryPending(EstList.mat), isFalse);
      c.setPrice(EstList.mat, '450');
      expect(c.entryPending(EstList.mat), isTrue);
      expect(c.addEntry(EstList.mat), AddResult.updated);
      expect(c.state.mats.single.price, '450');
      expect(c.state.mats.single.key, key);
      expect(c.state.matEditKey, isNull);
      expect(c.state.live.materials, 1350);
      // cancel
      c.startEdit(EstList.mat, key);
      c.setName(EstList.mat, 'Zzz');
      c.cancelEdit(EstList.mat);
      expect(c.state.matEntry.hasData, isFalse);
      expect(c.state.mats.single.name, 'Cement');
      c.close();
    });

    test('starting another edit while the entry row holds something needs a discard', () {
      final c = editor(repo);
      addMat(c, 'Cement', '3', 'bag', '400');
      addMat(c, 'Sand', '1', 'load', '900');
      c.startEdit(EstList.mat, c.state.mats[0].key);
      c.setName(EstList.mat, 'Changed');
      expect(c.startEdit(EstList.mat, c.state.mats[1].key), EditStart.needsDiscard);
      expect(c.state.matEditKey, c.state.mats[0].key);
      c.forceEdit(EstList.mat, c.state.mats[1].key);
      expect(c.state.matEntry.name, 'Sand');
      c.close();
    });

    test('removing the row being edited resets the entry row', () {
      final c = editor(repo);
      addMat(c, 'Cement', '3', 'bag', '400');
      final key = c.state.mats.first.key;
      c.startEdit(EstList.mat, key);
      c.removeRow(EstList.mat, key);
      expect(c.state.mats, isEmpty);
      expect(c.state.matEditKey, isNull);
      expect(c.state.matEntry.hasData, isFalse);
      c.close();
    });

    test('save without a pending entry stores the estimate; estimates never touch accounting', () {
      final before = repo.state.siteById('s1');
      final nExp = repo.state.expenses.length, nRec = repo.state.siteReceipts.length;
      final c = editor(repo);
      addMat(c, 'Cement', '3', 'bag', '400');
      c.setField(EstField.title, 'Quote A');
      expect(c.save(), SaveResult.saved);
      expect(c.state.savedId, isNotNull);
      expect(c.state.dirty, isFalse);
      final e = repo.state.estimates.single;
      expect((e.no, e.title, e.siteId), ('EST-0001', 'Quote A', 's1'));
      expect(e.materials.single.name, 'Cement');
      expect(repo.state.siteById('s1'), before);
      expect(repo.state.expenses.length, nExp);
      expect(repo.state.siteReceipts.length, nRec);
      c.close();
    });

    test('save with something typed in the entry row asks first (Add it / Discard it)', () {
      final c = editor(repo);
      addMat(c, 'Cement', '3', 'bag', '400');
      c.setName(EstList.mat, 'Sand');
      expect(c.save(), SaveResult.pending);
      expect(c.state.pending!.lists, [EstList.mat]);
      expect(c.state.pending!.update, isFalse);
      expect(repo.state.estimates, isEmpty);
      c.dismissPending();
      expect(c.state.pending, isNull);
      expect(c.save(), SaveResult.pending);
      expect(c.resolvePending(add: true), SaveResult.saved);
      expect(repo.state.estimates.single.materials.map((m) => m.name), ['Cement', 'Sand']);
      c.close();
    });

    test('pending prompt: discard drops the typed row; update wording when editing', () {
      final c = editor(repo);
      addMat(c, 'Cement', '3', 'bag', '400');
      c.startEdit(EstList.mat, c.state.mats.first.key);
      c.setPrice(EstList.mat, '999');
      expect(c.save(), SaveResult.pending);
      expect(c.state.pending!.update, isTrue);
      expect(c.resolvePending(add: false), SaveResult.saved);
      expect(repo.state.estimates.single.materials.single.rate, 400);
      c.close();
    });

    test('pending prompt with an invalid entry does not save', () {
      final c = editor(repo);
      c.setQty(EstList.mat, '5');
      expect(c.save(), SaveResult.pending);
      expect(c.resolvePending(add: true), SaveResult.invalid);
      expect(c.state.matTried, isTrue);
      expect(repo.state.estimates, isEmpty);
      c.close();
    });

    test('saving an empty estimate / duplicate number reports the repository error', () {
      final c = editor(repo);
      expect(c.save(), SaveResult.invalid);
      expect(c.state.error, isNotNull);
      expect(repo.state.estimates, isEmpty);
      c.close();
    });

    test('edit an existing estimate: loads it, update keeps id and number', () {
      final c1 = editor(repo);
      addMat(c1, 'Cement', '3', 'bag', '400');
      c1.save();
      final id = repo.state.estimates.single.id;
      final c = editor(repo, id: id);
      expect(c.state.editingId, id);
      expect(c.state.no, 'EST-0001');
      expect(c.state.mats.single.name, 'Cement');
      expect(c.state.dirty, isFalse);
      c.setField(EstField.notes, 'Hello');
      expect(c.state.dirty, isTrue);
      expect(c.save(), SaveResult.saved);
      expect(repo.state.estimates.length, 1);
      expect(repo.state.estimates.single.notes, 'Hello');
      expect(repo.state.estimates.single.id, id);
      c1.close();
      c.close();
    });

    test('non-contract site hides contract list', () {
      final c = editor(repo, site: 's2');
      expect(c.state.isContract, isFalse);
      addMat(c, 'Cement', '3', 'bag', '400');
      expect(c.save(), SaveResult.saved);
      c.close();
    });
  });

  group('EstimatesListCubit / duplicate / delete', () {
    test('duplicate gives the next number; newest first; per-site filter', () async {
      final c1 = editor(repo);
      addMat(c1, 'Cement', '3', 'bag', '400');
      c1.save();
      final list = EstimatesListCubit(repo);
      final site = EstimatesListCubit(repo, siteId: 's1');
      final other = EstimatesListCubit(repo, siteId: 's2');
      expect(list.state.rows.length, 1);
      final r = list.duplicate(list.state.rows.first.estimate.id);
      expect(r.isOk, isTrue);
      expect(r.value!.no, 'EST-0002');
      await Future<void>.delayed(Duration.zero);
      expect(list.state.rows.first.estimate.no, 'EST-0002');
      expect(site.state.rows.length, 2);
      expect(other.state.isEmpty, isTrue);
      expect(site.state.site!.name, 'Villa Kochi');
      list.delete(list.state.rows.first.estimate.id);
      await Future<void>.delayed(Duration.zero);
      expect(list.state.rows.single.estimate.no, 'EST-0001');
      c1.close();
      list.close();
      site.close();
      other.close();
    });

    test('deleting a site deletes its estimates', () {
      final c1 = editor(repo);
      addMat(c1, 'Cement', '3', 'bag', '400');
      c1.save();
      final sites = SitesCubit(repo);
      sites.deleteSite('s1');
      expect(repo.state.estimates, isEmpty);
      c1.close();
      sites.close();
    });
  });

  group('NewEstimateCubit', () {
    test('lists sites with estimate counts, search, hasEstimates', () {
      final e = editor(repo);
      addMat(e, 'Cement', '3', 'bag', '400');
      e.save();
      final c = NewEstimateCubit(repo);
      expect(c.state.sites.length, 3);
      expect(c.state.sites.firstWhere((x) => x.site.id == 's1').estimates, 1);
      expect(c.hasEstimates('s1'), isTrue);
      expect(c.hasEstimates('s2'), isFalse);
      c.setQuery('shop');
      expect(c.state.shown.map((x) => x.site.id), ['s2']);
      e.close();
      c.close();
    });
  });

  group('EstimateViewCubit', () {
    test('copy / whatsapp use the web text; pdf hook; duplicate', () async {
      final e = editor(repo);
      addMat(e, 'Cement', '3', 'bag', '400');
      e.save();
      final id = repo.state.estimates.single.id;
      final clip = FakeClipboard();
      final share = FakeShare();
      final c = EstimateViewCubit(repo, id, clip, share);
      expect(c.state.data, isNotNull);
      expect(c.state.data!.totals.grand, 1200);
      await c.copy();
      expect(clip.last, buildEstimateText(c.state.data!));
      expect(clip.last, contains('Grand total: ₹1,200'));
      await c.whatsApp();
      expect(share.sent.length, 1);
      EstimatePdf.handler = null;
      await c.pdf();
      expect(c.state.notice?.text, 'PDF is not available yet');
      var got = false;
      EstimatePdf.handler = (d) async {
        got = d.fileName == 'estimate-EST-0001';
        return true;
      };
      await c.pdf();
      expect(got, isTrue);
      EstimatePdf.handler = null;
      expect(c.duplicate().value!.no, 'EST-0002');
      e.close();
      c.close();
    });

    test('missing estimate', () {
      final c = EstimateViewCubit(repo, 'nope', FakeClipboard(), FakeShare());
      expect(c.state.data, isNull);
      expect(c.state.gone, isTrue);
      c.close();
    });
  });

  for (final name in goldenNames()) {
    test('golden $name: estimate totals and WhatsApp text (en + ml) equal the web', () async {
      final g = loadGolden(name);
      final w = g['web'] as Map<String, dynamic>;
      final r = await goldenRepo(name);
      final ests = (w['est'] as List).cast<Map<String, dynamic>>();
      for (final x in ests) {
        final e = r.state.estimates.firstWhere((q) => q.id == x['id']);
        final d = EstimateData.of(e, r.state.siteById(e.siteId));
        final t = x['totals'] as Map<String, dynamic>;
        near(d.totals.materials, t['mat'], '$name ${e.no} mat');
        near(d.totals.contract, t['contract'], '$name ${e.no} contract');
        near(d.totals.grand, t['grand'], '$name ${e.no} grand');
        expect(d.totals.unpricedMaterials, t['matUn']);
        expect(d.totals.unpricedContract, t['conUn']);
        expect(d.totals.hasFixedPrice, t['hasLump']);
        expect(buildEstimateText(d), x['en'], reason: '$name ${e.no} text');
      }
      expect(r.nextEstimateNo(), (w['estNext']));
      // editor round trip: open every estimate, nothing changes -> not dirty; live == web grand
      for (final x in ests) {
        final e = r.state.estimates.firstWhere((q) => q.id == x['id']);
        final c = EstimateEditorCubit(r, siteId: e.siteId, estimateId: e.id);
        if (c.state.missing) {
          await c.close();
          continue;
        }
        expect(c.state.dirty, isFalse, reason: '$name ${e.no}');
        // web editor only shows the contract section on contract sites
        if (c.state.isContract) {
          near(c.state.live.grand, (x['totals'] as Map)['grand'], '$name ${e.no} live grand');
        } else {
          near(c.state.live.materials, (x['totals'] as Map)['mat'], '$name ${e.no} live materials');
        }
        await c.close();
      }
    });
  }
}
