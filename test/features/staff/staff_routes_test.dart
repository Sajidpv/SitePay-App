import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sitepay/core/routing/routes.dart';
import 'package:sitepay/features/staff/viewmodel/employee_detail_cubit.dart';

import '../../support/app_harness.dart';
import '../../support/golden_support.dart';

String _loc(WidgetTester t) => GoRouter.of(t.element(find.byType(Scaffold).first)).state.uri.toString();

void main() {
  setUp(freezeWorld);

  test('URL builders', () {
    expect(Routes.staffDetail('e1'), '/staff/e1');
    expect(Routes.staffDetail('e1', tab: 'report'), '/staff/e1?tab=report');
    expect(Routes.staffDetail('a b/c', tab: 'payments'), '/staff/a%20b%2Fc?tab=payments');
    for (final t in EmployeeTab.values) {
      expect(EmployeeTab.parse(t.name), t);
    }
  });

  testWidgets('missing employee → the "employee not found" page (404), with a way back', (t) async {
    await pumpApp(t, location: '/staff/nope');
    expect(_loc(t), startsWith('/not-found/employee'));
    expect(find.text('This employee was not found'), findsOneWidget);
    await t.tap(find.text('Go to Staff'));
    await t.pumpAndSettle();
    expect(_loc(t), '/staff');
    expect(find.text('Total employees'), findsOneWidget);
  });

  testWidgets('missing employee also when the URL has a ?tab', (t) async {
    await pumpDeepLink(t, '/staff/ghost?tab=report');
    expect(find.text('This employee was not found'), findsOneWidget);
  });

  for (final c in const [
    ('/staff/e1', 'Daily wage'),
    ('/staff/e1?tab=overview', 'Daily wage'),
    ('/staff/e1?tab=attendance', 'Attendance history'),
    ('/staff/e1?tab=payments', 'No payments in this period.'),
    ('/staff/e1?tab=report', 'This report is only for Raju.'),
    ('/staff/e1?tab=bogus', 'Daily wage'),
  ]) {
    testWidgets('deep link ${c.$1} opens the right tab', (t) async {
      await pumpDeepLink(t, c.$1);
      expect(find.text(c.$2), findsOneWidget);
      expect(_loc(t), c.$1);
    });
  }

  testWidgets('deep-linked employee: Back goes to the Staff list (nothing to pop)', (t) async {
    await pumpDeepLink(t, '/staff/e2?tab=report');
    await t.tap(find.byTooltip('Back'));
    await t.pumpAndSettle();
    expect(_loc(t), '/staff');
  });

  testWidgets('a tab URL is shared by Staff in the bottom navigation (Staff stays selected on detail pages)', (t) async {
    await pumpApp(t, location: '/staff/e1?tab=payments');
    expect(Routes.tabOf('/staff/e1'), AppTab.staff);
    expect(find.text('Staff'), findsWidgets);
  });

  testWidgets('after deleting, the old URL is a 404 (not a crash)', (t) async {
    final h = await pumpApp(t, location: '/staff');
    h.repo.deleteEmployee('e1');
    await t.pumpAndSettle();
    GoRouter.of(t.element(find.byType(Scaffold).first)).go('/staff/e1');
    await t.pumpAndSettle();
    expect(find.text('This employee was not found'), findsOneWidget);
  });

  testWidgets('employee deleted elsewhere while the page is open → page shows a safe fallback', (t) async {
    final h = await pumpApp(t, location: '/staff/e1');
    h.repo.deleteEmployee('e1');
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('Daily wage'), findsNothing);
  });
}
