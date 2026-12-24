// The app boots on an in-memory store, shows Home with the real numbers,
// language switching works, unknown URLs show the 404 page.
import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/l10n/l10n.dart';

import 'support/app_harness.dart';

void main() {
  testWidgets('boots and shows the ST numbers from the repository', (tester) async {
    await pumpApp(tester);
    expect(find.text('₹59,000'), findsWidgets); // received
    expect(find.text('₹32,875'), findsWidgets); // spent
    expect(find.text('₹16,000'), findsWidgets); // owe to shops
    expect(find.bySemanticsLabel(RegExp('2 not marked')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('3 to pay')), findsOneWidget);
  });

  testWidgets('language toggle switches to Malayalam and the choice is stored', (tester) async {
    final h = await pumpApp(tester);
    await tester.tap(find.text('മലയാളം').first);
    await tester.pumpAndSettle();
    expect(h.store.getString('sitepay_lang'), 'ml');
    expect(find.text('ഹാജർ'), findsWidgets);
    L10n.lang = AppLang.en;
  });

  testWidgets('empty store boots with zero counts and the welcome card', (tester) async {
    await pumpApp(tester, seeded: false);
    expect(find.text('Your overview will appear here'), findsOneWidget);
    expect(find.text('Go to Sites'), findsOneWidget);
  });

  testWidgets('unknown URL -> 404 page with a way home', (tester) async {
    await pumpDeepLink(tester, '/nope/never');
    expect(find.text('404'), findsOneWidget);
    expect(find.text('/nope/never'), findsOneWidget);
    await tester.tap(find.text('Go to Home'));
    await tester.pumpAndSettle();
    expect(find.text('₹59,000'), findsWidgets);
  });

  testWidgets('every feature route resolves (placeholder pages)', (tester) async {
    for (final path in ['/attendance', '/sites', '/estimates', '/staff', '/pay', '/reports', '/more', '/setup']) {
      await pumpDeepLink(tester, path);
      expect(find.text('404'), findsNothing, reason: path);
    }
  });
}
