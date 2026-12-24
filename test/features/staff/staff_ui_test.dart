import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sitepay/core/widgets/app_button.dart';
import 'package:sitepay/core/widgets/app_dialogs.dart';
import 'package:sitepay/data/repositories/sitepay_repository.dart';
import 'package:sitepay/domain/filters.dart';
import 'package:sitepay/features/staff/viewmodel/employee_report.dart';
import 'package:sitepay/features/staff/widgets/employee_form_sheet.dart';
import 'package:sitepay/features/staff/widgets/employee_report_hooks.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';
import '../../support/golden_support.dart';
import 'staff_support.dart';

String _loc(WidgetTester t) => GoRouter.of(t.element(find.byType(Scaffold).first)).state.uri.toString();

Finder _tile(String id, String text) => find.descendant(of: find.byKey(ValueKey('tile-$id')), matching: find.text(text));
const _tall = Size(390, 1500);

Finder _formField(int i) => find.descendant(of: find.byType(EmployeeFormSheet), matching: find.byType(TextField)).at(i);
Finder _inDialog(String text) => find.descendant(of: find.byType(ConfirmDialog), matching: find.text(text));

Future<void> _tapTab(WidgetTester t, String tab) async {
  await t.tap(find.byKey(ValueKey('tab-$tab')));
  await t.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(f, 250, scrollable: find.byType(Scrollable).first);
  await t.pumpAndSettle();
}

void main() {
  setUp(freezeWorld);

  group('Staff tab', () {
    testWidgets('summary tiles, rows and badges show the domain numbers (ST)', (t) async {
      await pumpApp(t, location: '/staff', size: _tall);
      expect(_tile('total', '2'), findsOneWidget);
      expect(_tile('today', '0'), findsOneWidget);
      expect(_tile('active', '2'), findsOneWidget);
      expect(_tile('inactive', '0'), findsOneWidget);
      expect(_tile('wages', '₹3,875'), findsOneWidget);
      expect(_tile('advance', '₹0'), findsOneWidget);
      // rows: Biju first (name order), amounts to pay
      expect(find.text('Biju'), findsOneWidget);
      expect(find.text('₹700 / day'), findsOneWidget);
      expect(find.text('₹2,275'), findsOneWidget);
      expect(find.text('Raju'), findsOneWidget);
      expect(find.text('₹800 / day'), findsOneWidget);
      expect(find.text('₹1,600'), findsOneWidget);
      expect(find.text('Active'), findsNWidgets(3), reason: 'tile label + 2 row badges');
      expect(t.getTopLeft(find.text('Biju')).dy, lessThan(t.getTopLeft(find.text('Raju')).dy));
      expect(t.takeException(), isNull);
    });

    testWidgets('search, status pills and "Clear filters"', (t) async {
      await pumpApp(t, location: '/staff', size: _tall);
      await t.enterText(find.byType(TextField).first, 'ra');
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();
      expect(find.text('Raju'), findsOneWidget);
      expect(find.text('Biju'), findsNothing);
      await t.tap(find.byKey(const ValueKey('show-inactive')));
      await t.pumpAndSettle();
      expect(find.text('Nothing matches these filters'), findsOneWidget);
      await t.tap(find.text('Clear filters'));
      await t.pumpAndSettle();
      expect(find.text('Raju'), findsOneWidget);
      expect(find.text('Biju'), findsOneWidget);
    });

    testWidgets('inactive staff stay listed after active ones with an Inactive badge; filters work', (t) async {
      final h = await pumpApp(t, location: '/staff', raw: await richRaw(), size: _tall);
      expect(h.repo.state.employeeById('e1')!.active, isFalse);
      expect(_tile('inactive', '1'), findsOneWidget);
      expect(_tile('active', '1'), findsOneWidget);
      expect(find.text('Inactive'), findsNWidgets(2), reason: 'tile label + badge');
      expect(t.getTopLeft(find.text('Biju')).dy, lessThan(t.getTopLeft(find.text('Raju')).dy));
      expect(find.text('Mason · 98470 12345'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('show-active')));
      await t.pumpAndSettle();
      expect(find.text('Raju'), findsNothing);
      await t.tap(find.byKey(const ValueKey('show-inactive')));
      await t.pumpAndSettle();
      expect(find.text('Biju'), findsNothing);
      expect(find.text('Raju'), findsOneWidget);
      // Raju: ₹650 balance still owed shows on his row
      expect(find.text('₹650'), findsOneWidget);
    });

    testWidgets('empty state: no employees → message + add button; Report disabled', (t) async {
      await pumpApp(t, seeded: false, location: '/staff');
      expect(find.text('No employees yet.'), findsOneWidget);
      expect(find.text('Total employees'), findsNothing);
      final report = t.widget<AppButton>(find.byKey(const ValueKey('employee-report')));
      expect(report.onPressed, isNull);
    });

    testWidgets('Report button → searchable picker → Report tab of that employee; Back returns to the list', (t) async {
      await pumpApp(t, location: '/staff');
      await t.tap(find.byKey(const ValueKey('employee-report')));
      await t.pumpAndSettle();
      expect(find.text('Choose an employee to see only their report.'), findsOneWidget);
      await t.enterText(find.byType(TextField).last, 'bi');
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('pick-e1')), findsNothing);
      await t.tap(find.byKey(const ValueKey('pick-e2')));
      await t.pumpAndSettle();
      expect(_loc(t), '/staff/e2?tab=report');
      expect(find.text('This report is only for Biju.'), findsOneWidget);
      await t.tap(find.byTooltip('Back'));
      await t.pumpAndSettle();
      expect(_loc(t), '/staff');
    });

    testWidgets('picker: nothing matches the search', (t) async {
      await pumpApp(t, location: '/staff');
      await t.tap(find.byKey(const ValueKey('employee-report')));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).last, 'qqq');
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();
      expect(find.text('Nothing matches this search'), findsOneWidget);
    });
  });

  group('Employee form', () {
    Future<void> openAdd(WidgetTester t) async {
      await t.tap(find.byKey(const ValueKey('add-employee')));
      await t.pumpAndSettle();
    }

    testWidgets('add: validation messages, strict wage, then saved', (t) async {
      final h = await pumpApp(t, location: '/staff');
      await openAdd(t);
      expect(find.text('Save'), findsOneWidget);
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(find.text('Name is required.'), findsOneWidget);
      await t.enterText(find.byKey(const ValueKey('emp-name')), 'Anil Kumar');
      await t.pumpAndSettle();
      expect(find.text('Name is required.'), findsNothing, reason: 'typing clears the error');
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(find.text('Daily wage must be greater than 0.'), findsOneWidget);
      // letters are blocked by the amount field, a second dot is rejected by parseNum
      await t.enterText(_formField(3), '1.2.3');
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(find.text('Daily wage must be greater than 0.'), findsOneWidget);
      await t.enterText(_formField(3), '12abc');
      await t.pump();
      expect((t.widget<TextField>(_formField(3)).controller!.text), '12', reason: 'letters filtered out');
      await t.enterText(_formField(3), '650');
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(find.text('Save'), findsNothing, reason: 'sheet closed');
      final e = h.repo.state.employees.last;
      expect((e.name, e.dailyWage, e.active, e.otRate), ('Anil Kumar', 650, true, null));
      expect(find.text('Anil Kumar'), findsOneWidget);
      expect(_tile('total', '3'), findsOneWidget);
    });

    testWidgets('OT hint is wage / 8; allowances: + Food disables itself, + Other adds rows, ✕ removes', (t) async {
      await pumpApp(t, location: '/staff');
      await openAdd(t);
      expect(find.text('wage / 8'), findsOneWidget);
      await t.enterText(_formField(3), '800');
      await t.pumpAndSettle();
      expect(find.text('100'), findsOneWidget);
      await t.tap(find.text('+ Food'));
      await t.pumpAndSettle();
      expect(find.text('Food'), findsOneWidget);
      await t.tap(find.text('+ Food'));
      await t.pumpAndSettle();
      expect(find.text('Food'), findsOneWidget, reason: 'one Food row only');
      await t.tap(find.text('+ Other'));
      await t.pumpAndSettle();
      expect(find.byTooltip('Remove'), findsNWidgets(2));
      await t.tap(find.byTooltip('Remove').first);
      await t.pumpAndSettle();
      expect(find.byTooltip('Remove'), findsNWidgets(1));
      // the remaining blank "Other" needs a label
      await t.enterText(find.byKey(const ValueKey('emp-name')), 'Sunil');
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(find.text('Every allowance needs a label.'), findsOneWidget);
    });

    testWidgets('same name asks first (Add anyway / Cancel)', (t) async {
      final h = await pumpApp(t, location: '/staff');
      await openAdd(t);
      await t.enterText(find.byKey(const ValueKey('emp-name')), ' raju ');
      await t.enterText(_formField(3), '500');
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(find.text('Same name exists'), findsOneWidget);
      expect(find.text('Check the Staff list first if this might be the same person.'), findsOneWidget);
      await t.tap(find.text('Cancel').last);
      await t.pumpAndSettle();
      expect(h.repo.state.employees.length, 2);
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      await t.tap(find.text('Add anyway'));
      await t.pumpAndSettle();
      expect(h.repo.state.employees.length, 3);
      expect(h.repo.state.employees.last.name, 'raju');
    });

    testWidgets('Active switch: turning it off reveals "Left on" + note', (t) async {
      final h = await pumpApp(t, location: '/staff');
      await openAdd(t);
      expect(find.text('Left on'), findsNothing);
      await t.tap(find.byType(Switch));
      await t.pumpAndSettle();
      expect(find.text('Left on'), findsOneWidget);
      expect(find.text('20 Dec 2026'), findsOneWidget);
      expect(find.text('Hidden from Attendance; still in Staff and Pay.'), findsOneWidget);
      await t.enterText(find.byKey(const ValueKey('emp-name')), 'Old hand');
      await t.enterText(_formField(3), '500');
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      final e = h.repo.state.employees.last;
      expect((e.active, e.leftOn), (false, '2026-12-20'));
    });
  });

  group('Employee page', () {
    testWidgets('header + 4 tabs; tab pills change the URL but are not a back level', (t) async {
      await pumpApp(t, location: '/staff', size: _tall);
      await t.tap(find.text('Raju'));
      await t.pumpAndSettle();
      expect(_loc(t), '/staff/e1');
      expect(find.text('Daily wage'), findsOneWidget);
      await _tapTab(t, 'attendance');
      expect(_loc(t), '/staff/e1?tab=attendance');
      expect(find.text('Attendance history'), findsOneWidget);
      await _tapTab(t, 'payments');
      expect(_loc(t), '/staff/e1?tab=payments');
      expect(find.text('No payments in this period.'), findsOneWidget);
      await _tapTab(t, 'report');
      expect(_loc(t), '/staff/e1?tab=report');
      expect(find.text('Employee report – Raju'), findsOneWidget);
      await _tapTab(t, 'overview');
      expect(_loc(t), '/staff/e1');
      await t.tap(find.byTooltip('Back'));
      await t.pumpAndSettle();
      expect(_loc(t), '/staff', reason: 'one Back leaves the employee, whatever tabs were visited');
    });

    testWidgets('Overview: rates, allowances, left note, tiles, per-site bars', (t) async {
      await pumpApp(t, location: '/staff/e1', raw: await richRaw());
      expect(find.text('Raju'), findsOneWidget);
      expect(find.text('Mason · 98470 12345'), findsOneWidget);
      expect(find.text('Inactive'), findsOneWidget);
      expect(find.text('₹800'), findsOneWidget);
      expect(find.text('₹100'), findsOneWidget, reason: 'OT rate = wage / 8');
      expect(find.text('Food ₹50'), findsOneWidget);
      expect(find.text('Left 19 Dec 2026 · Went home'), findsOneWidget);
      expect(_tile('days', '2'), findsOneWidget);
      expect(_tile('earned', '₹1,650'), findsOneWidget);
      expect(_tile('paid', '₹1,000'), findsOneWidget);
      expect(_tile('balance', '₹650'), findsOneWidget);
      expect(find.text('Balance owed'), findsOneWidget);
      expect(_tile('topay', '₹650'), findsOneWidget);
      expect(find.text('Make active'), findsOneWidget);
      expect(find.text('Make inactive'), findsNothing);
      await _scrollTo(t, find.text('Open full report'));
      expect(find.text('1 day · ₹850'), findsOneWidget);
      expect(find.text('1 day · ₹800'), findsOneWidget);
    });

    testWidgets('Overview: "Open full report" switches to the Report tab', (t) async {
      await pumpApp(t, location: '/staff/e2');
      await _scrollTo(t, find.text('Open full report'));
      await t.tap(find.text('Open full report'));
      await t.pumpAndSettle();
      expect(_loc(t), '/staff/e2?tab=report');
    });

    testWidgets('advance shows as "Advance" with its amount', (t) async {
      final repo = await repoOf();
      repo.markPaid(allUnpaidGroupOf(repo, 'e1'), 2000); // 1,600 due → ₹400 extra
      final h = await pumpApp(t, location: '/staff/e1', raw: _raw(repo));
      expect(h.repo.state.payouts.length, 1);
      expect(find.text('Advance'), findsOneWidget);
      expect(_tile('balance', '₹400'), findsOneWidget);
      expect(_tile('topay', '₹0'), findsOneWidget);
    });

    testWidgets('Make inactive: confirm → badge + button flip, history stays; Make active again', (t) async {
      final h = await pumpApp(t, location: '/staff/e1');
      await t.tap(find.text('Make inactive'));
      await t.pumpAndSettle();
      expect(find.text('Make Raju inactive?'), findsOneWidget);
      expect(find.textContaining('₹1,600 unpaid is still visible and payable'), findsOneWidget);
      await t.tap(_inDialog('Cancel'));
      await t.pumpAndSettle();
      expect(h.repo.state.employeeById('e1')!.active, isTrue);
      await t.tap(find.text('Make inactive'));
      await t.pumpAndSettle();
      await t.tap(_inDialog('Make inactive'));
      await t.pumpAndSettle();
      final e = h.repo.state.employeeById('e1')!;
      expect((e.active, e.leftOn), (false, '2026-12-20'));
      expect(h.repo.state.attendance.where((a) => a.employeeId == 'e1').length, 2);
      expect(find.text('Inactive'), findsOneWidget);
      expect(find.text('Make active'), findsOneWidget);
      expect(find.text('Left 20 Dec 2026'), findsOneWidget);
      await t.tap(find.text('Make active'));
      await t.pumpAndSettle();
      expect(find.text('Reactivate Raju?'), findsOneWidget);
      await t.tap(_inDialog('Reactivate'));
      await t.pumpAndSettle();
      expect(h.repo.state.employeeById('e1')!.active, isTrue);
      expect(find.text('Left 20 Dec 2026'), findsNothing);
    });

    testWidgets('Delete: confirm text lists records + unpaid wages; cascade; back on the list', (t) async {
      final h = await pumpApp(t, location: '/staff', size: _tall);
      await t.tap(find.text('Raju'));
      await t.pumpAndSettle();
      await t.tap(find.text('Delete'));
      await t.pumpAndSettle();
      expect(find.text('Delete Raju?'), findsOneWidget);
      expect(find.textContaining('"Raju" will be deleted together with 2 attendance records and 0 payments.'), findsOneWidget);
      expect(find.textContaining('₹1,600 wages still to pay to Raju will no longer be tracked.'), findsOneWidget);
      await t.tap(_inDialog('Cancel'));
      await t.pumpAndSettle();
      expect(h.repo.state.employees.length, 2);
      await t.tap(find.text('Delete'));
      await t.pumpAndSettle();
      await t.tap(_inDialog('Delete employee'));
      await t.pumpAndSettle();
      expect(_loc(t), '/staff');
      expect(h.repo.state.employees.map((e) => e.id), ['e2']);
      expect(h.repo.state.attendance.where((a) => a.employeeId == 'e1'), isEmpty);
      expect(find.text('Raju'), findsNothing);
      expect(_tile('total', '1'), findsOneWidget);
      expect(_tile('wages', '₹2,275'), findsOneWidget);
    });

    testWidgets('Edit opens the form pre-filled and saves changes', (t) async {
      final h = await pumpApp(t, location: '/staff/e1');
      await t.tap(find.text('Edit'));
      await t.pumpAndSettle();
      expect(find.text('Edit employee'), findsOneWidget);
      expect(t.widget<TextField>(find.byKey(const ValueKey('emp-name'))).controller!.text, 'Raju');
      expect(t.widget<TextField>(_formField(3)).controller!.text, '800');
      await t.enterText(_formField(3), '900');
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(h.repo.state.employeeById('e1')!.dailyWage, 900);
      expect(find.text('₹900'), findsOneWidget);
      expect(_tile('earned', '₹1,800'), findsOneWidget, reason: 'unpaid days follow the new rate');
    });

    testWidgets('Attendance tab: day lines, absent list, counts, show more, tap → /attendance?date=', (t) async {
      await pumpApp(t, location: '/staff/e2?tab=attendance', raw: await richRaw());
      expect(_tile('days', '43'), findsOneWidget);
      expect(_tile('absent', '2'), findsOneWidget);
      expect(find.text('Showing 30 of 43'), findsOneWidget);
      expect(find.text('17 Dec 2026 · Flat Aluva'), findsOneWidget);
      expect(find.text('Wage ₹700 · OT ₹175'), findsOneWidget);
      await _scrollTo(t, find.text('Show more'));
      await t.tap(find.text('Show more'));
      await t.pumpAndSettle();
      expect(find.text('Showing 43 of 43'), findsOneWidget);
      await _scrollTo(t, find.text('Absent days'));
      expect(find.text('Absent'), findsNWidgets(2));
      expect(find.text('Sat, 19 Dec 2026'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('leave-lv_2026-12-18_e2')));
      await t.pumpAndSettle();
      expect(_loc(t), startsWith('/attendance?date=2026-12-18'));
    });

    testWidgets('Attendance tab: tapping a day opens that date; paid badge + allowance in the line (Raju)', (t) async {
      await pumpApp(t, location: '/staff/e1?tab=attendance', raw: await richRaw());
      expect(find.text('Paid'), findsNWidgets(2));
      expect(find.text('Wage ₹800 · Food ₹50'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('day-2026-12-14_e1')));
      await t.pumpAndSettle();
      expect(_loc(t), '/attendance?date=2026-12-14');
    });

    testWidgets('Attendance tab empty states', (t) async {
      await pumpApp(t, location: '/staff/e1?tab=attendance');
      await t.tap(find.byKey(const ValueKey('period-lastmonth')));
      await t.pumpAndSettle();
      expect(find.text('No work recorded in this period.'), findsOneWidget);
      final repo = await repoOf();
      repo.addEmployee(const EmployeeInputForTest().make('Newbie', '500'));
      await pumpApp(t, location: '/staff/${repo.state.employees.last.id}?tab=attendance', raw: _raw(repo));
      expect(find.text('No attendance yet.'), findsOneWidget);
    });

    testWidgets('Payments tab: payment card, Undo with confirmation restores the days', (t) async {
      final h = await pumpApp(t, location: '/staff/e1?tab=payments', raw: await richRaw());
      expect(_tile('paid', '₹1,000'), findsOneWidget);
      expect(_tile('balance', '₹650'), findsOneWidget);
      expect(find.text('Paid ₹1,000'), findsOneWidget);
      expect(find.text('14 Dec 2026 – 16 Dec 2026 · 2 days'), findsOneWidget);
      expect(find.text('Balance left ₹650'), findsOneWidget);
      final id = h.repo.state.payouts.single.id;
      await t.tap(find.byKey(ValueKey('undo-$id')));
      await t.pumpAndSettle();
      expect(find.text('Undo payment?'), findsOneWidget);
      expect(find.textContaining('The payment of ₹1,000 to Raju (14 Dec 2026 – 16 Dec 2026, 2 days) will be removed from history.'), findsOneWidget);
      expect(find.text('The balance of Raju goes back to what it was before this payment.'), findsOneWidget);
      await t.tap(_inDialog('Cancel'));
      await t.pumpAndSettle();
      expect(h.repo.state.payouts.length, 1);
      await t.tap(find.byKey(ValueKey('undo-$id')));
      await t.pumpAndSettle();
      await t.tap(_inDialog('Undo payment'));
      await t.pumpAndSettle();
      expect(h.repo.state.payouts, isEmpty);
      expect(h.repo.state.attendance.where((a) => a.employeeId == 'e1' && a.isPaid), isEmpty);
      expect(find.text('No payments in this period.'), findsOneWidget);
      expect(_tile('balance', '₹0'), findsOneWidget);
      expect(_tile('topay', '₹1,650'), findsOneWidget);
    });

    testWidgets('Report tab: tiles, tables, share row (WhatsApp / Copy / PDF hook)', (t) async {
      final h = await pumpApp(t, location: '/staff/e2?tab=report');
      expect(find.text('Employee report – Biju'), findsOneWidget);
      expect(find.text('Generated 20 Dec 2026'), findsOneWidget);
      expect(_tile('days', '3'), findsOneWidget);
      expect(_tile('earned', '₹2,275'), findsOneWidget);
      expect(_tile('wages', '₹2,100'), findsOneWidget);
      expect(_tile('allow', '₹0'), findsOneWidget);
      expect(_tile('ot', '₹175'), findsOneWidget);
      expect(_tile('paid', '₹0'), findsOneWidget);
      expect(_tile('balance', '₹0'), findsOneWidget);
      expect(_tile('topay', '₹2,275'), findsOneWidget);
      await _scrollTo(t, find.text('PDF'));
      expect(find.text('Villa Kochi'), findsWidgets);
      final d = EmployeeReportData.of(h.repo.state, h.repo.state.employeeById('e2')!, const Filters());
      final text = buildEmployeeReportText(d);
      await t.tap(find.text('WhatsApp'));
      await t.pumpAndSettle();
      expect((h.deps.share as FakeShare).sent, [text]);
      await t.tap(find.text('Copy'));
      await t.pumpAndSettle();
      expect(h.clipboard.last, text);
      expect(find.text('Copied'), findsOneWidget);
      // PDF: no renderer installed yet
      await t.tap(find.text('PDF'));
      await t.pumpAndSettle();
      expect(find.text('Could not create PDF'), findsOneWidget);
      EmployeeReportData? got;
      EmployeeReportHooks.pdf = (c, data) async => got = data;
      addTearDown(() => EmployeeReportHooks.pdf = null);
      await t.tap(find.text('PDF'));
      await t.pumpAndSettle();
      expect(got?.employee.id, 'e2');
      expect(buildEmployeeReportText(got!), text);
    });

    testWidgets('Report tab: payments table shows "Extra" for advances', (t) async {
      final repo = await repoOf();
      repo.markPaid(allUnpaidGroupOf(repo, 'e1'), 2000);
      await pumpApp(t, location: '/staff/e1?tab=report', raw: _raw(repo));
      await _scrollTo(t, find.text('PDF'));
      expect(find.text('Extra ₹400'), findsWidgets);
      expect(find.text('Advance'), findsWidgets);
    });

    testWidgets('Period filter: quick chips, range line, Other… sheet incl. custom range', (t) async {
      await pumpApp(t, location: '/staff/e1');
      expect(find.byKey(const ValueKey('period-range')), findsOneWidget);
      expect(t.widget<Text>(find.byKey(const ValueKey('period-range'))).data, 'All dates');
      await t.tap(find.byKey(const ValueKey('period-month')));
      await t.pumpAndSettle();
      expect(t.widget<Text>(find.byKey(const ValueKey('period-range'))).data, '1 Dec 2026 – 31 Dec 2026');
      expect(_tile('days', '2'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('period-lastmonth')));
      await t.pumpAndSettle();
      expect(t.widget<Text>(find.byKey(const ValueKey('period-range'))).data, '1 Nov 2026 – 30 Nov 2026');
      expect(_tile('days', '0'), findsOneWidget);
      expect(_tile('topay', '₹1,600'), findsOneWidget, reason: 'to pay is not by period');
      expect(find.text('Balance and Wages to pay now are always up to today, not by period.'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('period-other')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('sheet-period-lastweek')));
      await t.pumpAndSettle();
      expect(t.widget<Text>(find.byKey(const ValueKey('period-range'))).data, '7 Dec 2026 – 13 Dec 2026');
      expect(find.text('Last week'), findsOneWidget, reason: 'the Other chip shows the chosen period');
      await t.tap(find.byKey(const ValueKey('period-other')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('sheet-period-custom')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('custom-from')), findsOneWidget);
      expect(find.byKey(const ValueKey('custom-to')), findsOneWidget);
      await t.tap(find.text('Close'));
      await t.pumpAndSettle();
      expect(t.widget<Text>(find.byKey(const ValueKey('period-range'))).data, '14 Dec 2026 – 20 Dec 2026');
      expect(_tile('days', '2'), findsOneWidget);
    });

    testWidgets('period stays when the tab changes', (t) async {
      await pumpApp(t, location: '/staff/e1');
      await t.tap(find.byKey(const ValueKey('period-lastmonth')));
      await t.pumpAndSettle();
      await _tapTab(t, 'attendance');
      expect(t.widget<Text>(find.byKey(const ValueKey('period-range'))).data, '1 Nov 2026 – 30 Nov 2026');
      expect(_tile('days', '0'), findsOneWidget);
    });
  });

  group('layout / themes / languages / motion', () {
    final pages = ['/staff', '/staff/e2', '/staff/e1?tab=attendance', '/staff/e1?tab=payments', '/staff/e2?tab=report', '/staff/e1?tab=report'];
    for (final size in const [Size(360, 740), Size(390, 844)]) {
      for (final dark in [false, true]) {
        for (final ml in [false, true]) {
          testWidgets('no overflow: ${size.width.toInt()}px ${dark ? 'dark' : 'light'} ${ml ? 'ml' : 'en'}', (t) async {
            final raw = await richRaw();
            for (final p in pages) {
              await pumpApp(t, location: p, raw: raw, size: size, extra: {'sitepay_lang': ml ? 'ml' : 'en', 'sitepay_theme': dark ? 'dark' : 'light'});
              expect(t.takeException(), isNull, reason: p);
              expect(find.byType(Scaffold), findsWidgets);
              // every AppButton is a ≥ 48 dp target
              for (final b in t.widgetList<AppButton>(find.byType(AppButton))) {
                final s = t.getSize(find.byWidget(b));
                expect(s.height, greaterThanOrEqualTo(48), reason: '$p ${b.label}');
              }
            }
          });
        }
      }
    }

    testWidgets('forms and dialogs fit 360 px in Malayalam, dark', (t) async {
      await pumpApp(t, location: '/staff/e1', size: const Size(360, 740), extra: {'sitepay_lang': 'ml', 'sitepay_theme': 'dark'});
      await t.tap(find.byType(AppButton).at(0)); // Edit
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.ensureVisible(find.byType(Switch));
      await t.tap(find.byType(Switch));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('Left on'), findsNothing, reason: 'Malayalam label');
      await t.tap(find.byType(AppButton).last);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });

    testWidgets('Malayalam labels on the Staff tab and tabs', (t) async {
      await pumpApp(t, location: '/staff/e2', extra: {'sitepay_lang': 'ml'});
      expect(find.text('Overview'), findsNothing);
      expect(find.text('Make inactive'), findsNothing);
      expect(find.text('Edit'), findsNothing);
      await pumpApp(t, location: '/staff', extra: {'sitepay_lang': 'ml'});
      expect(find.text('Total employees'), findsNothing);
      expect(find.text('Wages to pay'), findsNothing);
    });

    testWidgets('reduced motion: values and tab content appear immediately', (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pumpApp(t, location: '/staff/e2');
      expect(_tile('earned', '₹2,275'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('tab-report')));
      await t.pump();
      await t.pump();
      expect(find.text('Employee report – Biju'), findsOneWidget);
      expect(find.text('Open full report'), findsNothing, reason: 'old tab gone at once (no cross-fade)');
    });

    testWidgets('tab content cross-fades (both tabs mounted mid-transition)', (t) async {
      await pumpApp(t, location: '/staff/e2');
      await t.tap(find.byKey(const ValueKey('tab-payments')));
      await t.pump(const Duration(milliseconds: 60));
      expect(find.text('Open full report'), findsOneWidget, reason: 'old content still fading out');
      expect(find.text('Wages to pay now'), findsWidgets);
      await t.pumpAndSettle();
      expect(find.text('Open full report'), findsNothing);
    });
  });
}

String _raw(SitePayRepository repo) => jsonEncode(repo.state.toJson());
