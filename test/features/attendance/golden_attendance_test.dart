// Golden numbers captured from the running web app must equal what the
// Attendance Bloc shows (day view, calendar, nav badge).
import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/domain/home.dart';
import 'package:sitepay/features/attendance/viewmodel/attendance_bloc.dart';

import '../../support/golden_support.dart';
import 'att_harness.dart';

String _hex(int c) => '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
List<String> _ids(Iterable<Object?> l) => l.map((e) => e! as String).toList();

void main() {
  setUpAll(freezeWorld);
  for (final name in goldenNames()) {
    group('attendance golden $name', () {
      late Map<String, dynamic> g;
      setUpAll(() {
        freezeWorld();
        g = loadGolden(name);
      });

      Future<AttendanceBloc> open({String? date, bool calendar = false}) async {
        final san = (g['web'] as Map<String, dynamic>)['san'] as Map<String, dynamic>;
        final repo = await openRepo(san);
        addTearDown(repo.dispose);
        final bloc = AttendanceBloc(repo, date: date, calendar: calendar);
        addTearDown(bloc.close);
        return bloc;
      }

      Future<void> send(AttendanceBloc b, AttendanceEvent e) async {
        b.add(e);
        await pumpEventQueue();
      }

      test('day view equals web', () async {
        final list = ((g['ui'] as Map<String, dynamic>)['att'] as List).cast<Map<String, dynamic>>();
        for (final a in list) {
          final f = (a['f'] as Map).cast<String, dynamic>();
          final bloc = await open(date: a['date'] as String);
          if (f['show'] != null) await send(bloc, AttShowChanged(f['show'] as String));
          if (f['q'] != null) await send(bloc, AttQueryChanged(f['q'] as String));
          if (f['siteIds'] != null) await send(bloc, AttSiteFilterChanged((f['siteIds'] as List).cast<String>()));
          final v = bloc.state.day;
          final c = a['cap'] as Map<String, dynamic>;
          final l = '${a['date']} $f';
          expect(bloc.state.date, a['date']);
          expect(v.emps.map((e) => e.id).toList(), _ids(c['emps'] as List), reason: 'emps $l');
          expect(v.allEmps.map((e) => e.id).toList(), _ids(c['allEmps'] as List), reason: 'allEmps $l');
          expect(v.nAbsent, c['nAbsent'], reason: 'nAbsent $l');
          expect(v.nUnmarked, c['nUnmarked'], reason: 'nUnmarked $l');
          expect(v.dayTotal, closeTo((c['dayTotal'] as num).toDouble(), 0.005), reason: 'dayTotal $l');
          expect(v.activeCount, c['activeCount'], reason: 'activeCount $l');
          expect(v.recs.length, c['nRecs'], reason: 'nRecs $l');
        }
      });

      test('calendar equals web', () async {
        final list = ((g['ui'] as Map<String, dynamic>)['cal'] as List).cast<Map<String, dynamic>>();
        for (final a in list) {
          final c = a['cap'] as Map<String, dynamic>;
          final f = (a['f'] as Map).cast<String, dynamic>();
          final y = c['y'] as int;
          final m = (c['m'] as int) + 1;
          final bloc = await open(date: '$y-${m.toString().padLeft(2, '0')}-01', calendar: true);
          if (f['siteIds'] != null) await send(bloc, AttCalSitesChanged((f['siteIds'] as List).cast<String>()));
          if (f['empIds'] != null) await send(bloc, AttCalStaffChanged((f['empIds'] as List).cast<String>()));
          final v = bloc.state.calendar;
          final l = 'cal $y-$m $f';
          final cells = (c['cells'] as List).cast<List<dynamic>>();
          expect(v.cells.length, cells.length, reason: '$l cells');
          for (var i = 0; i < cells.length; i++) {
            expect(v.cells[i].ds, cells[i][0], reason: '$l ds');
            expect(v.cells[i].n, cells[i][1], reason: '$l n ${cells[i][0]}');
            expect(v.cells[i].inMonth, cells[i][2], reason: '$l inMonth ${cells[i][0]}');
            expect(v.cells[i].sites, _ids(cells[i][3] as List), reason: '$l sites ${cells[i][0]}');
          }
          final mo = c['month'] as Map<String, dynamic>;
          expect(v.n, mo['n'], reason: '$l month n');
          expect(v.amt, closeTo((mo['amt'] as num).toDouble(), 0.005), reason: '$l month amt');
          expect(v.used, _ids(mo['used'] as List), reason: '$l used');
          expect({for (final e in v.colorOf.entries) e.key: _hex(e.value)}, (c['colorOf'] as Map).cast<String, dynamic>(), reason: '$l colors');
        }
      });

      test('nav badge: not-marked count equals the day view for today', () async {
        final n = ((g['ui'] as Map<String, dynamic>)['nav'] as Map<String, dynamic>)['unmarked'];
        final bloc = await open();
        expect(navBadges(bloc.state.app).unmarked, n);
        expect(bloc.state.day.nUnmarked, n);
      });
    });
  }
}
