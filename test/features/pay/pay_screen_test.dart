import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sitepay/core/widgets/app_button.dart';
import 'package:sitepay/domain/inputs.dart';
import 'package:sitepay/domain/suppliers.dart';
import 'package:sitepay/domain/wages.dart';

import '../../support/app_harness.dart';
import '../../support/golden_support.dart';
import 'pay_support.dart';

String _loc(WidgetTester t) => GoRouter.of(t.element(find.byType(Scaffold).first)).state.uri.toString();

Future<void> toTop(WidgetTester t) async {
  await t.drag(find.byType(Scrollable).first, const Offset(0, 6000));
  await t.pumpAndSettle();
}

/// Scrolls [f] into view: down the page, then sideways inside a chip row.
Future<void> show(WidgetTester t, Finder f) async {
  if (f.evaluate().isEmpty) await toTop(t);
  await t.scrollUntilVisible(f, 250, scrollable: find.byType(Scrollable).first);
  await t.ensureVisible(f);
  await t.pumpAndSettle();
}

/// Taps [f] after scrolling it into view.
Future<void> tapShown(WidgetTester t, Finder f) async {
  await show(t, f);
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> typeInto(WidgetTester t, Finder f, String text) async {
  await t.enterText(f, text);
  await t.pump();
}

/// Opens an empty app with one 1,100 day and goes to /pay.
Future<Harness> payWithOneDay(WidgetTester t, {Size size = const Size(390, 844), Map<String, String> extra = const {}}) async {
  final h = await pumpApp(t, seeded: false, size: size, extra: extra);
  final e = h.repo.addEmployee(const EmployeeInput(name: 'Raju', wage: '1100')).value!;
  h.repo.toggleAttendance(empId: e.id, date: '2026-12-19');
  GoRouter.of(t.element(find.byType(Scaffold).first)).go('/pay');
  await t.pumpAndSettle();
  return h;
}

void main() {
  setUp(freezeWorld);

  group('To pay screen', () {
    testWidgets('ST numbers: hero, both together, cards, shop card', (t) async {
      await pumpApp(t, location: '/pay');
      expect(find.text('Wages to pay'), findsOneWidget);
      expect(find.text('₹3,875'), findsWidgets);
      expect(find.text('2 people to pay'), findsOneWidget);
      expect(find.text('₹16,000'), findsWidgets);
      expect(find.text('1 shop to pay'), findsOneWidget);
      expect(find.text('Both together ₹19,875'), findsOneWidget);
      expect(find.text('Advances given'), findsOneWidget);
      expect(find.text('Done'), findsWidgets);
      await show(t, find.text('Biju'));
      expect(find.byKey(const ValueKey('to-pay-e2')), findsOneWidget);
      expect(t.widget<Text>(find.byKey(const ValueKey('to-pay-e2'))).data, '₹2,275');
      expect(t.widget<Text>(find.byKey(const ValueKey('to-pay-e1'))).data, '₹1,600');
      expect(find.text('Pay ₹2,275'), findsOneWidget);
      expect(find.text('Pay part…'), findsWidgets);
      await show(t, find.byKey(const ValueKey('sup-card-sharma traders')));
      expect(find.text('Sharma Traders'), findsOneWidget);
      expect(find.text('Oldest unpaid: 12 Dec 2026'), findsOneWidget);
      expect(find.text('Last purchase: 12 Dec 2026'), findsOneWidget);
      expect(find.text('Pay ₹16,000'), findsOneWidget);
      expect(find.text('Ledger'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('period pills, search, sort, breakdown, filters', (t) async {
      await pumpApp(t, location: '/pay');
      // This month is the default; "Other…" shows the range
      expect(find.byKey(const ValueKey('period-range')), findsOneWidget);
      expect(t.widget<Text>(find.byKey(const ValueKey('period-range'))).data, '1 Dec 2026 – 31 Dec 2026');
      await t.tap(find.byKey(const ValueKey('pill-lastmonth')));
      await t.pumpAndSettle();
      expect(t.widget<Text>(find.byKey(const ValueKey('period-range'))).data, '1 Nov 2026 – 30 Nov 2026');
      expect(find.text('0 people to pay'), findsOneWidget);
      await show(t, find.text('Nothing matches these filters'));
      await toTop(t);
      await show(t, find.byKey(const ValueKey('pill-all')));
      await t.tap(find.byKey(const ValueKey('pill-all')));
      await t.pumpAndSettle();
      expect(t.widget<Text>(find.byKey(const ValueKey('period-range'))).data, 'All dates');
      // sort chips appear with 2+ people
      await show(t, find.text('Most due first'));
      await t.tap(find.text('Name A–Z'));
      await t.pumpAndSettle();
      // breakdown of Biju: wages 2,100 + OT 175
      await tapShown(t, find.byKey(const ValueKey('breakdown-e2')));
      expect(find.text('Hide breakdown'), findsOneWidget);
      expect(find.text('₹2,100'), findsOneWidget);
      expect(find.text('OT (2 h)'), findsOneWidget);
      expect(find.text('₹175'), findsOneWidget);
      await tapShown(t, find.byKey(const ValueKey('breakdown-e2')));
      expect(find.text('Show breakdown'), findsWidgets);
    });

    testWidgets('search hides shops that do not match; staff filter hides shops with a note', (t) async {
      await pumpApp(t, location: '/pay');
      await show(t, find.byKey(const ValueKey('pill-all')));
      await t.tap(find.byKey(const ValueKey('pill-all')));
      await t.pumpAndSettle();
      final search = find.byType(TextField).first;
      await t.enterText(search, 'zzz');
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();
      await show(t, find.text('No shop matches your search.'));
      expect(find.text('Nothing matches these filters'), findsOneWidget);
      await toTop(t);
      await t.enterText(search, '');
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();
      expect(find.text('No shop matches your search.'), findsNothing);
      // staff filter: pick Raju
      await show(t, find.textContaining('Staff: All'));
      await t.tap(find.textContaining('Staff: All'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('staff-e1')));
      await t.pumpAndSettle();
      await t.tap(find.text('Done').last);
      await t.pumpAndSettle();
      await toTop(t);
      expect(find.text('Hidden by staff filter'), findsOneWidget);
      await show(t, find.text('Shop dues are not linked to staff, so they are hidden while a staff filter is on.'));
      expect(find.byKey(const ValueKey('sup-card-sharma traders')), findsNothing);
      // clear: site filter keeps shops with a note
      await toTop(t);
      await t.tap(find.text('Clear all'));
      await t.pumpAndSettle();
      expect(find.text('Hidden by staff filter'), findsNothing);
      await show(t, find.textContaining('Site: All'));
      await t.tap(find.textContaining('Site: All'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('site-s2')));
      await t.pumpAndSettle();
      await t.tap(find.text('Done').last);
      await t.pumpAndSettle();
      await show(t, find.text('Shop dues are for all sites together; the site filter does not change them.'));
      expect(find.byKey(const ValueKey('sup-card-sharma traders')), findsOneWidget);
    });
  });

  group('Pay dialog', () {
    testWidgets('full payment: confirm text, record, Done group, hero updates', (t) async {
      final h = await payWithOneDay(t);
      await tapShown(t, find.text('Pay ₹1,100'));
      expect(find.text('Mark as paid?'), findsOneWidget);
      expect(find.text('Total due'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('pay-submit')));
      await t.pumpAndSettle();
      expect(find.text('Pay Raju ₹1,100.'), findsOneWidget);
      expect(find.text('This clears everything due.'), findsOneWidget);
      expect(find.text('This only records the payment here; it does not transfer money.'), findsOneWidget);
      await t.tap(find.text('Mark paid').last);
      await t.pumpAndSettle();
      expect(h.repo.state.payouts.single.amount, 1100);
      expect(h.repo.state.payouts.single.carry, 0);
      expect(find.text('Mark as paid?'), findsNothing);
      await show(t, find.byKey(const ValueKey('done-header')));
      expect(find.text('Done (1)'), findsOneWidget);
      expect(find.text('Everyone is paid up for this period.'), findsOneWidget);
    });

    testWidgets('partial 600 of 1,100 leaves 500; card turns "Partly paid"', (t) async {
      final h = await payWithOneDay(t);
      await tapShown(t, find.text('Pay part…'));
      expect(t.widget<TextField>(find.byKey(const ValueKey('pay-amount'))).controller!.text, '');
      await typeInto(t, find.byKey(const ValueKey('pay-amount')), '600');
      expect(find.text('Balance ₹500 will stay due'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('pay-submit')));
      await t.pumpAndSettle();
      expect(find.text('₹500 will stay due to Raju.'), findsOneWidget);
      await t.tap(find.text('Mark paid').last);
      await t.pumpAndSettle();
      expect(h.repo.state.payouts.single.carry, 500);
      expect(balanceMap(h.repo.state).values.single, 500);
      await show(t, find.text('Partly paid'));
      expect(t.widget<Text>(find.byKey(ValueKey('to-pay-${h.repo.state.employees.single.id}'))).data, '₹500');
      expect(find.text('Pay ₹500'), findsOneWidget);
    });

    testWidgets('extra 1,500 on 1,100 becomes an advance of 400', (t) async {
      final h = await payWithOneDay(t);
      await tapShown(t, find.text('Pay part…'));
      await typeInto(t, find.byKey(const ValueKey('pay-amount')), '1500');
      expect(find.text('Extra ₹400 will be deducted from next pay'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('pay-submit')));
      await t.pumpAndSettle();
      expect(find.text('₹400 extra will be kept as advance and deducted from the next payment.'), findsOneWidget);
      await t.tap(find.text('Mark paid').last);
      await t.pumpAndSettle();
      expect(balanceMap(h.repo.state).values.single, -400);
      await toTop(t);
      expect(find.text('Advances given'), findsOneWidget);
      expect(find.text('1 person'), findsOneWidget);
      await show(t, find.byKey(const ValueKey('done-header')));
      await t.tap(find.byKey(const ValueKey('done-header')));
      await t.pumpAndSettle();
      expect(find.text('Paid this period'), findsOneWidget);
      expect(find.text('₹1,500'), findsOneWidget);
    });

    testWidgets('invalid amount shows the web message and records nothing; Cancel closes', (t) async {
      final h = await payWithOneDay(t);
      await tapShown(t, find.text('Pay part…'));
      await t.tap(find.byKey(const ValueKey('pay-submit')));
      await t.pumpAndSettle();
      expect(find.text('Enter an amount more than 0 (up to 1,000,000,000).'), findsOneWidget);
      expect(h.repo.state.payouts, isEmpty);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(find.text('Mark as paid?'), findsNothing);
    });

    testWidgets('Full chip restores the full amount', (t) async {
      await payWithOneDay(t);
      await tapShown(t, find.text('Pay part…'));
      await typeInto(t, find.byKey(const ValueKey('pay-amount')), '5');
      await t.tap(find.byKey(const ValueKey('chip-full')));
      await t.pumpAndSettle();
      expect(t.widget<TextField>(find.byKey(const ValueKey('pay-amount'))).controller!.text, '1100');
      expect(find.text('Fully paid'), findsOneWidget);
    });

    testWidgets('Undo from the history restores the unpaid day', (t) async {
      final h = await payWithOneDay(t);
      h.repo.markPaid(groupOf(h.repo, h.repo.state.employees.single.id), 600);
      GoRouter.of(t.element(find.byType(Scaffold).first)).go('/pay/history');
      await t.pumpAndSettle();
      await tapShown(t, find.byKey(ValueKey('hist-row-w${h.repo.state.payouts.single.id}')));
      expect(find.text('−₹600'), findsWidgets);
      await tapShown(t, find.byKey(const ValueKey('undo-payment')));
      expect(find.text('Undo payment?'), findsOneWidget);
      expect(find.text('The balance of Raju goes back to what it was before this payment.'), findsOneWidget);
      await t.tap(find.text('Undo payment').last);
      await t.pumpAndSettle();
      expect(h.repo.state.payouts, isEmpty);
      expect(h.repo.state.attendance.single.isPaid, isFalse);
      expect(find.byKey(const ValueKey('undo-payment')), findsNothing);
    });
  });

  group('Shops and suppliers', () {
    testWidgets('Pay ₹16,000 opens the prefilled form; partial then extra → advance group', (t) async {
      final h = await pumpApp(t, location: '/pay');
      await tapShown(t, find.text('Pay ₹16,000'));
      expect(_loc(t), startsWith('/add/pay-supplier'));
      expect(find.text('Sharma Traders'), findsWidgets);
      expect(t.widget<TextField>(find.byKey(const ValueKey('sup-amount'))).controller!.text, '16000');
      expect(find.text('Still to pay'), findsWidgets);
      await typeInto(t, find.byKey(const ValueKey('sup-amount')), '6000');
      expect(find.text('Still to pay ₹10,000 after this'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('sup-save')));
      await t.pumpAndSettle();
      expect(find.text('Record ₹6,000 paid to Sharma Traders?'), findsOneWidget);
      expect(find.text('Still to pay Sharma Traders after this: ₹10,000.'), findsOneWidget);
      await t.tap(find.text('Record payment'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('sup-save')), findsNothing, reason: 'the sheet closed');
      expect(supplierLedger(h.repo.state).firstWhere((x) => x.key == 'sharma traders').still, 10000);
      // pay 12,000 more → 2,000 advance
      await tapShown(t, find.text('Pay ₹10,000'));
      await typeInto(t, find.byKey(const ValueKey('sup-amount')), '12000');
      expect(find.text('Extra ₹2,000 will be kept as advance'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('sup-save')));
      await t.pumpAndSettle();
      expect(find.text('This is ₹2,000 more than you owe Sharma Traders. The extra ₹2,000 will show as Advance paid.'), findsOneWidget);
      await t.tap(find.text('Record payment'));
      await t.pumpAndSettle();
      expect(supplierLedger(h.repo.state).firstWhere((x) => x.key == 'sharma traders').advance, 2000);
      await show(t, find.byKey(const ValueKey('adv-header')));
      expect(find.text('Advance given to shops (1)'), findsOneWidget);
      expect(find.text('No supplier dues'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('adv-header')));
      await t.pumpAndSettle();
      expect(find.text('Paid ₹23,000 of ₹21,000 bought on credit'), findsOneWidget);
      expect(find.text('Pay supplier'), findsWidgets);
    });

    testWidgets('picker form: existing, new supplier, validation, nothing due', (t) async {
      final h = await pumpApp(t, location: '/add/pay-supplier');
      expect(find.text('Select supplier'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('sup-save')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('sup-error')), findsOneWidget);
      expect(t.widget<Text>(find.byKey(const ValueKey('sup-error'))).data, 'Enter the shop / supplier name.');
      await t.tap(find.byType(DropdownButtonFormField<String>));
      await t.pumpAndSettle();
      await t.tap(find.text('Nair Hardware').last);
      await t.pumpAndSettle();
      expect(find.text('Nothing due to Nair Hardware'), findsOneWidget);
      await t.tap(find.byType(DropdownButtonFormField<String>));
      await t.pumpAndSettle();
      await t.tap(find.text('+ New supplier').last);
      await t.pumpAndSettle();
      await typeInto(t, find.byKey(const ValueKey('sup-new')), 'Fresh Cement');
      await typeInto(t, find.byKey(const ValueKey('sup-amount')), '2500');
      expect(find.text('Nothing due to Fresh Cement'), findsOneWidget);
      await typeInto(t, find.byKey(const ValueKey('sup-note')), 'advance');
      await t.tap(find.byKey(const ValueKey('sup-save')));
      await t.pumpAndSettle();
      await t.tap(find.text('Record payment'));
      await t.pumpAndSettle();
      final p = h.repo.state.supplierPayments.last;
      expect((p.supplier, p.amount, p.note), ('Fresh Cement', 2500, 'advance'));
    });

    testWidgets('Ledger opens /pay/supplier/:name with figures; edit and delete a payment; unknown supplier → not found', (t) async {
      final h = await pumpApp(t, location: '/pay');
      await tapShown(t, find.text('Ledger'));
      expect(_loc(t), '/pay/supplier/Sharma%20Traders');
      expect(find.text('Bought on credit'), findsOneWidget);
      expect(find.text('₹21,000'), findsWidgets);
      expect(find.text('Paid so far'), findsOneWidget);
      expect(find.text('₹16,000'), findsWidgets);
      expect(t.widget<Text>(find.byKey(const ValueKey('buys-total'))).data, '₹21,000');
      expect(t.widget<Text>(find.byKey(const ValueKey('pays-total'))).data, '₹5,000');
      await tapShown(t, find.byKey(const ValueKey('sup-pay-row-p1')));
      expect(find.text('Edit payment to supplier'), findsOneWidget);
      await typeInto(t, find.byKey(const ValueKey('sup-amount')), '6000');
      await t.tap(find.byKey(const ValueKey('sup-save')));
      await t.pumpAndSettle();
      expect(find.text('Save changes to this payment?'), findsOneWidget);
      await t.tap(find.text('Save changes'));
      await t.pumpAndSettle();
      expect(h.repo.state.supplierPayments.single.amount, 6000);
      expect(find.byKey(const ValueKey('sup-save')), findsNothing, reason: 'back on the ledger');
      expect(_loc(t), '/pay/supplier/Sharma%20Traders');
      await tapShown(t, find.byKey(const ValueKey('sup-pay-row-p1')));
      await t.tap(find.byKey(const ValueKey('sup-delete')));
      await t.pumpAndSettle();
      expect(find.text('Delete this payment?'), findsOneWidget);
      await t.tap(find.text('Delete payment'));
      await t.pumpAndSettle();
      expect(h.repo.state.supplierPayments, isEmpty);
      expect(find.text('No payments in this period.'), findsOneWidget);
      GoRouter.of(t.element(find.byType(Scaffold).first)).go('/pay/supplier/Ghost');
      await t.pumpAndSettle();
      expect(_loc(t), startsWith('/not-found/supplier'));
    });
  });

  group('Pay employee sheet', () {
    testWidgets('pick → due summary → Next → amount → record', (t) async {
      final h = await pumpApp(t, location: '/add/pay-employee');
      expect(find.text('Pay employee'), findsOneWidget);
      expect(find.byKey(const ValueKey('pay-emp-summary')), findsNothing);
      expect(t.widget<AppButton>(find.byKey(const ValueKey('pay-next'))).onPressed, isNull);
      await t.tap(find.byType(DropdownButtonFormField<String>));
      await t.pumpAndSettle();
      await t.tap(find.text('Biju').last);
      await t.pumpAndSettle();
      expect(find.text('Still to pay'), findsOneWidget);
      expect(find.text('₹2,275'), findsOneWidget);
      expect(find.text('3 days · ₹2,275'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('pay-next')));
      await t.pumpAndSettle();
      expect(find.text('Mark as paid?'), findsOneWidget);
      expect(t.widget<TextField>(find.byKey(const ValueKey('pay-amount'))).controller!.text, '2275');
      await t.tap(find.byKey(const ValueKey('pay-submit')));
      await t.pumpAndSettle();
      expect(find.text('Filters: All unpaid days'), findsOneWidget);
      await t.tap(find.text('Mark paid').last);
      await t.pumpAndSettle();
      expect(h.repo.state.payouts.single.employeeId, 'e2');
      expect(_loc(t), '/pay');
    });

    testWidgets('nothing due: advance note; link preselects the employee', (t) async {
      final h = await pumpApp(t, seeded: false, location: '/');
      final e = h.repo.addEmployee(const EmployeeInput(name: 'Idle', wage: '500')).value!;
      GoRouter.of(t.element(find.byType(Scaffold).first)).go('/add/pay-employee?employeeId=${e.id}');
      await t.pumpAndSettle();
      expect(find.text('Nothing due to Idle'), findsOneWidget);
      expect(find.text('Anything you pay now will be kept as advance.'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('pay-next')));
      await t.pumpAndSettle();
      await typeInto(t, find.byKey(const ValueKey('pay-amount')), '200');
      await t.tap(find.byKey(const ValueKey('pay-submit')));
      await t.pumpAndSettle();
      await t.tap(find.text('Mark paid').last);
      await t.pumpAndSettle();
      expect(balanceMap(h.repo.state)[e.id], -200);
    });
  });
}
