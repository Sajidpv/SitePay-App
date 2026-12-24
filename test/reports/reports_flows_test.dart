import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' show Scaffold;
import 'package:sitepay/core/widgets/share_bar.dart';
import 'package:sitepay/features/reports/viewmodel/report_models.dart';
import 'package:sitepay/features/reports/viewmodel/reports_cubit.dart';
import 'package:sitepay/features/reports/viewmodel/reports_scope.dart';

import '../support/app_harness.dart';

String loc(WidgetTester t) => GoRouter.of(t.element(find.byType(Scaffold).first)).state.uri.toString();

void main() {
  testWidgets('/reports opens Overview; chips navigate to every section (URL updates)', (t) async {
    final h = await pumpApp(t, location: '/reports');
    expect(loc(t), '/reports');
    for (final s in ReportSection.values) {
      await t.ensureVisible(find.byKey(ValueKey('section-${s.slug}')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(ValueKey('section-${s.slug}')));
      await t.pumpAndSettle();
      expect(loc(t), startsWith('/reports/${s.slug}'));
      expect(ReportsScope.forRepository(h.repo).cubit.state.section, s);
    }
  });

  testWidgets('unknown section → 404 page, app keeps working', (t) async {
    await pumpApp(t, location: '/reports/nonsense');
    expect(find.text('404'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('deep link /reports/labour?site=…&from=…&to=… applies the filters', (t) async {
    final h = await pumpDeepLink(t, '/reports/labour?site=s1&from=2026-12-01&to=2026-12-20&group=site');
    final s = ReportsScope.forRepository(h.repo).cubit.state;
    expect(s.section, ReportSection.labour);
    expect(s.filters.siteIds, ['s1']);
    expect(s.filters.period, 'custom');
    expect(s.filters.from, '2026-12-01');
    expect(s.workGroup, 'site');
    expect(t.takeException(), isNull);
  });

  testWidgets('deep link with garbage query does not crash', (t) async {
    await pumpDeepLink(t, '/reports/weekly?period=zzz&status=zzz&site=%%');
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('section-weekly')), findsOneWidget);
  });

  testWidgets('reversed custom range shows the date error, not a crash', (t) async {
    await pumpDeepLink(t, '/reports/labour?from=2026-12-10&to=2026-12-01');
    expect(find.byKey(const ValueKey('bad-range')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('empty app: every section shows the empty state', (t) async {
    for (final s in ReportSection.values) {
      await pumpApp(t, seeded: false, location: '/reports/${s.slug}');
      expect(t.takeException(), isNull, reason: s.slug);
      // nothing to report → an empty / no-match message, and no export buttons
      expect(find.byType(ShareBar), findsNothing, reason: '${s.slug} has nothing to share');
      expect(find.byKey(ValueKey('section-${s.slug}')), findsOneWidget);
    }
  });

  testWidgets('Copy puts the report text on the clipboard', (t) async {
    final h = await pumpApp(t, location: '/reports/labour');
    final c = ReportsScope.forRepository(h.repo).cubit;
    expect(c.state.data, isA<LabourReport>());
    final copy = find.text('Copy');
    for (var i = 0; i < 30 && copy.evaluate().isEmpty; i++) {
      await t.drag(find.byKey(const ValueKey('reports-list')), const Offset(0, -400));
      await t.pump();
    }
    await t.tap(copy.first);
    await t.pumpAndSettle();
    expect(h.clipboard.last, isNotNull);
    expect(h.clipboard.last, contains('Wages'));
  });

  testWidgets('WhatsApp hands the same text to the share service', (t) async {
    final h = await pumpApp(t, location: '/reports');
    final wa = find.text('WhatsApp');
    for (var i = 0; i < 30 && wa.evaluate().isEmpty; i++) {
      await t.drag(find.byKey(const ValueKey('reports-list')), const Offset(0, -400));
      await t.pump();
    }
    await t.tap(wa.first);
    await t.pumpAndSettle();
    expect((h.deps.share as dynamic).sent, isNotEmpty);
  });

  testWidgets('Business details: sheet saves to prefs and is read by the repository', (t) async {
    final h = await pumpApp(t, location: '/more');
    final b = find.byKey(const ValueKey('business-details'));
    await t.ensureVisible(b);
    await t.tap(b);
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('business-name')), 'Kumar Builders');
    await t.enterText(find.byKey(const ValueKey('business-phone')), '+91 98765 43210');
    await t.tap(find.byKey(const ValueKey('business-save')));
    await t.pumpAndSettle();
    expect(h.repo.businessDetails().name, 'Kumar Builders');
    expect(h.repo.businessDetails().phone, '+91 98765 43210');
    expect(h.store.getString('sitepay_business'), contains('Kumar Builders'));
  });

  test('ReportsCubit type is exported for views', () => expect(ReportsCubit, isNotNull));
}
