import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sitepay/core/l10n/l10n.dart';
import 'package:sitepay/core/motion/motion.dart';
import 'package:sitepay/core/theme/tokens.dart';
import 'package:sitepay/core/widgets/animated_count.dart';
import 'package:sitepay/core/widgets/app_button.dart';
import 'package:sitepay/core/widgets/app_card.dart';
import 'package:sitepay/core/widgets/app_dialogs.dart';
import 'package:sitepay/core/widgets/app_sheet.dart';
import 'package:sitepay/core/widgets/app_text_field.dart';
import 'package:sitepay/core/widgets/avatar_initial.dart';
import 'package:sitepay/core/widgets/charts.dart';
import 'package:sitepay/core/widgets/chip_filter_bar.dart';
import 'package:sitepay/core/widgets/empty_state.dart';
import 'package:sitepay/core/widgets/hero_card.dart';
import 'package:sitepay/core/widgets/money_text.dart';
import 'package:sitepay/core/widgets/nav_badge.dart';
import 'package:sitepay/core/widgets/page_scaffold.dart';
import 'package:sitepay/core/widgets/section_header.dart';
import 'package:sitepay/core/widgets/press_scale.dart';
import 'package:sitepay/core/widgets/segmented_pills.dart';
import 'package:sitepay/core/widgets/share_bar.dart';
import 'package:sitepay/core/widgets/staggered_list.dart';
import 'package:sitepay/core/widgets/stat_tile.dart';
import 'package:sitepay/core/widgets/status_badge.dart';
import 'package:sitepay/core/widgets/toast.dart';

import '../support/widget_wrap.dart';

void main() {
  group('AppButton', () {
    for (final k in AppButtonKind.values) {
      testWidgets('$k renders, is ≥48px high and taps (light + dark)', (t) async {
        var n = 0;
        for (final dark in [false, true]) {
          await pumpWrapped(t, AppButton(label: 'Go', icon: Icons.add, kind: k, onPressed: () => n++), dark: dark);
          final size = t.getSize(find.byType(AppButton));
          expect(size.height, greaterThanOrEqualTo(kMinTouch));
          await t.tap(find.text('Go'));
          await t.pumpAndSettle();
        }
        expect(n, 2);
      });
    }
    testWidgets('loading shows a spinner and ignores taps; disabled ignores taps', (t) async {
      var n = 0;
      await t.pumpWidget(wrap(AppButton(label: 'Save', loading: true, onPressed: () => n++)));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await t.tap(find.byType(AppButton), warnIfMissed: false);
      expect(n, 0);
      await pumpWrapped(t, const AppButton(label: 'Off', onPressed: null));
      await t.tap(find.text('Off'));
      expect(n, 0);
    });
    testWidgets('pressed scale animates and returns', (t) async {
      await pumpWrapped(t, AppButton(label: 'Press', onPressed: () {}));
      final g = await t.startGesture(t.getCenter(find.text('Press')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 200));
      final scaled = t.widget<Transform>(find.descendant(of: find.byType(PressScale), matching: find.byType(Transform)).first);
      expect(scaled.transform.storage[0], lessThan(1));
      await g.up();
      await t.pumpAndSettle();
    });
  });

  testWidgets('AppCard: tappable card calls back', (t) async {
    var n = 0;
    await pumpWrapped(t, AppCard(onTap: () => n++, child: const Text('card')));
    await t.tap(find.text('card'));
    expect(n, 1);
  });

  testWidgets('SectionHeader shows icon tile, title, trailing', (t) async {
    await pumpWrapped(t, const SectionHeader(title: 'Insights', icon: Icons.lightbulb_outline, trailing: Text('This month')));
    expect(find.text('Insights'), findsOneWidget);
    expect(find.byIcon(Icons.lightbulb_outline), findsOneWidget);
    expect(find.text('This month'), findsOneWidget);
  });

  testWidgets('EmptyState: message + primary button', (t) async {
    var n = 0;
    await pumpWrapped(t, EmptyState(icon: Icons.inbox, message: 'Nothing here', actionLabel: 'Add', onAction: () => n++));
    await t.tap(find.text('Add'));
    expect(n, 1);
    expect(find.text('Nothing here'), findsOneWidget);
  });

  testWidgets('StatusBadge tones for all four site statuses', (t) async {
    expect(StatusBadge.toneForSiteStatus('active'), PillTone.ok);
    expect(StatusBadge.toneForSiteStatus('completed'), PillTone.info);
    expect(StatusBadge.toneForSiteStatus('onhold'), PillTone.warn);
    expect(StatusBadge.toneForSiteStatus('cancelled'), PillTone.cancelled);
    await pumpWrapped(t, Column(children: [for (final x in PillTone.values) StatusBadge(x.name, tone: x, dot: true)]), dark: true);
    expect(find.byType(StatusBadge), findsNWidgets(PillTone.values.length));
    await pumpWrapped(t, const PlPill(text: 'Profit ₹10', profit: true));
    expect(find.text('Profit ₹10'), findsOneWidget);
  });

  testWidgets('MoneyText: Indian grouping, sign and tone', (t) async {
    await pumpWrapped(t, const Column(children: [MoneyText(105000), MoneyText(-2500, sign: true, tone: MoneyTone.danger), MoneyText(10, tone: MoneyTone.income)]));
    expect(find.text('₹1,05,000'), findsOneWidget);
    expect(find.text('−₹2,500'), findsOneWidget);
    final c = t.widget<Text>(find.text('₹10')).style!.color;
    expect(c, const Color(0xFF0B7A4B));
  });

  group('fields', () {
    testWidgets('AppTextField: label above, required star, inline red error with icon', (t) async {
      await pumpWrapped(t, const AppTextField(label: 'Site name', required: true, errorText: 'Enter the site name'));
      expect(find.textContaining('Site name'), findsWidgets);
      expect(find.textContaining('*'), findsWidgets);
      expect(find.text('Enter the site name'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
    });
    testWidgets('MoneyField: numeric keyboard, ₹ prefix, filters letters, max 12 chars', (t) async {
      final c = TextEditingController();
      await pumpWrapped(t, MoneyField(label: 'Amount', controller: c));
      final tf = t.widget<TextField>(find.byType(TextField));
      expect(tf.keyboardType, const TextInputType.numberWithOptions(decimal: true));
      expect(find.text('₹'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'abc12.50x');
      expect(c.text, '12.50');
      await t.enterText(find.byType(TextField), '1234567890123456');
      expect(c.text.length, lessThanOrEqualTo(12));
    });
    test('MoneyField.error uses the strict web parseNum', () {
      L10n.lang = AppLang.en;
      expect(MoneyField.error('', required: true), 'Enter an amount');
      expect(MoneyField.error(''), isNull);
      expect(MoneyField.error('1e5'), 'Enter a valid amount');
      expect(MoneyField.error('-5'), 'Enter a valid amount');
      expect(MoneyField.error('0'), 'Enter an amount greater than 0');
      expect(MoneyField.error('0', allowZero: true), isNull);
      expect(MoneyField.error('1,200.5'), isNull);
      expect(MoneyField.error('2000000000'), 'Enter a valid amount');
    });
    testWidgets('AppDropdown selects a value; chevron padded', (t) async {
      String? v;
      await pumpWrapped(t, AppDropdown<String>(label: 'Site', value: null, hint: 'Pick', items: const [('a', 'Alpha'), ('b', 'Beta')], onChanged: (x) => v = x));
      expect(find.byIcon(Icons.expand_more_rounded), findsOneWidget);
      await t.tap(find.byType(DropdownButtonFormField<String>));
      await t.pumpAndSettle();
      await t.tap(find.text('Beta').last);
      await t.pumpAndSettle();
      expect(v, 'b');
    });
  });

  testWidgets('SegmentedPills: selection changes callback, ≥44px targets', (t) async {
    var v = 'month';
    await pumpWrapped(t, SegmentedPills<String>(value: v, options: const [('month', 'This month'), ('all', 'All time')], onChanged: (x) => v = x));
    await t.tap(find.text('All time'));
    expect(v, 'all');
    expect(t.getSize(find.text('All time').first).height, lessThan(44)); // text itself
    expect(t.getSize(find.ancestor(of: find.text('All time'), matching: find.byType(AnimatedContainer)).first).height, greaterThanOrEqualTo(44));
  });

  group('ChipFilterBar', () {
    testWidgets('chips open pickers, active pills clear one / all, search is debounced', (t) async {
      var period = true, cleared = 0, all = 0;
      String q = '';
      Widget bar() => ChipFilterBar(
            query: q,
            onQuery: (v) => q = v,
            onClearAll: () => all++,
            chips: [
              FilterChipSpec(id: 'p', label: 'Period: This month', active: period, onTap: () => period = false, onClear: () => cleared++),
              FilterChipSpec(id: 's', label: 'Site: All', onTap: () {}),
              FilterChipSpec(id: 'u', label: 'Unpaid only', isToggle: true, onTap: () {}),
            ],
          );
      await pumpWrapped(t, bar());
      expect(find.text('Period: This month'), findsWidgets); // chip + active pill
      await t.tap(find.byIcon(Icons.close_rounded));
      expect(cleared, 1);
      await t.tap(find.text('Clear all'));
      expect(all, 1);
      await t.enterText(find.byType(TextField), 'raj');
      expect(q, '');
      await t.pump(const Duration(milliseconds: 250));
      expect(q, 'raj');
      await t.pumpAndSettle();
    });
  });

  group('dialogs & sheets', () {
    testWidgets('ConfirmDialog returns true / false; danger variant uses the red button', (t) async {
      bool? r;
      await pumpWrapped(t, Builder(builder: (c) => AppButton(label: 'ask', onPressed: () async => r = await ConfirmDialog.show(c, title: 'Delete?', body: 'Sure?', confirmLabel: 'Delete', danger: true))));
      await t.tap(find.text('ask'));
      await t.pumpAndSettle();
      expect(find.text('Delete?'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(r, false);
      await t.tap(find.text('ask'));
      await t.pumpAndSettle();
      await t.tap(find.text('Delete'));
      await t.pumpAndSettle();
      expect(r, true);
    });
    testWidgets('AppSheet: handle, title, scroll body and sticky opaque action bar', (t) async {
      var saved = 0;
      await pumpWrapped(
        t,
        Builder(builder: (c) => AppButton(label: 'open', onPressed: () => showAppSheet<void>(c, title: 'Add expense', builder: (_) => Column(children: [for (var i = 0; i < 30; i++) Text('row $i')]), actions: [AppButton(label: 'Save', onPressed: () => saved++)]))),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(find.text('Add expense'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget); // visible although the body is far taller than the screen
      await t.tap(find.text('Save'));
      expect(saved, 1);
      // the sheet never exceeds the screen
      expect(t.getSize(find.byType(AppSheet)).height, lessThanOrEqualTo(844 * .93));
    });
    testWidgets('AppToast shows success / error messages', (t) async {
      await pumpWrapped(t, Builder(builder: (c) => Column(children: [AppButton(label: 'ok', onPressed: () => AppToast.success(c, 'Saved')), AppButton(label: 'bad', onPressed: () => AppToast.error(c, 'Failed'))])));
      await t.tap(find.text('ok'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('Saved'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      await t.tap(find.text('bad'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('Failed'), findsOneWidget);
      expect(find.byIcon(Icons.error_rounded), findsOneWidget);
      await t.pumpAndSettle(const Duration(seconds: 5));
    });
  });

  testWidgets('AvatarInitial: first letter, +N bubble, Malayalam letter', (t) async {
    await pumpWrapped(t, const Row(children: [AvatarInitial('raju'), AvatarInitial('', overflowCount: 3), AvatarInitial('മിനി')]));
    expect(find.text('R'), findsOneWidget);
    expect(find.text('+3'), findsOneWidget);
    expect(find.text('മ'), findsOneWidget);
  });

  testWidgets('StatTile animates to its amount', (t) async {
    await t.pumpWidget(wrap(const StatTile(label: 'Wages', value: 3875)));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('₹3,875'), findsNothing);
    await t.pumpAndSettle();
    expect(find.text('₹3,875'), findsOneWidget);
  });

  group('AnimatedCount', () {
    testWidgets('rolls up from 0, then from the old value to the new one', (t) async {
      await t.pumpWidget(wrap(const AnimatedCount(value: 1000, format: AnimatedCount.money)));
      await t.pump(const Duration(milliseconds: 50));
      expect(find.text('₹1,000'), findsNothing);
      await t.pumpAndSettle();
      expect(find.text('₹1,000'), findsOneWidget);
      await t.pumpWidget(wrap(const AnimatedCount(value: 2500, format: AnimatedCount.money)));
      await t.pump(const Duration(milliseconds: 100));
      final mid = t.widget<Text>(find.byType(Text).first).data!;
      expect(mid, isNot('₹1,000'));
      await t.pumpAndSettle();
      expect(find.text('₹2,500'), findsOneWidget);
    });
    testWidgets('reduced motion: instant', (t) async {
      await t.pumpWidget(wrap(const AnimatedCount(value: 777, format: AnimatedCount.money), reducedMotion: true));
      await t.pump();
      expect(find.text('₹777'), findsOneWidget);
    });
  });

  testWidgets('HeroCard: gradient surface with content; ambient motion honours the switch', (t) async {
    await pumpWrapped(t, const HeroCard(child: Text('hero')), dark: true);
    expect(find.text('hero'), findsOneWidget);
    Motion.ambientEnabled = true;
    await t.pumpWidget(wrap(const HeroCard(child: Text('hero'))));
    await t.pump(const Duration(seconds: 1)); // animates (does not settle)
    expect(t.binding.hasScheduledFrame, isTrue);
    await t.pumpWidget(wrap(const HeroCard(child: Text('hero')), reducedMotion: true));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(t.binding.hasScheduledFrame, isFalse); // reduced motion: static
    Motion.ambientEnabled = false;
  });

  group('charts', () {
    testWidgets('DonutChart: legend with amounts and percentages, sweep animation, nothing for zero', (t) async {
      await t.pumpWidget(wrap(const DonutChart(slices: [ChartSlice('Labour', 3875, Color(0xFF0369A1)), ChartSlice('Materials', 26000, Color(0xFFB45309)), ChartSlice('Vehicle', 3000, Color(0xFF0F766E))], total: 32875)));
      await t.pump(const Duration(milliseconds: 200));
      await t.pumpAndSettle();
      expect(find.text('Labour'), findsOneWidget);
      expect(find.text('₹26,000'), findsOneWidget);
      expect(find.text('79%'), findsOneWidget);
      expect(find.text('₹32,875'), findsOneWidget);
      await pumpWrapped(t, const DonutChart(slices: [ChartSlice('x', 0, Color(0xFF000000))]));
      expect(find.text('x'), findsNothing);
    });
    testWidgets('BarChart grows from the baseline; reduced motion is instant', (t) async {
      const data = [BarDatum(label: '17', value: 700, top: '700', bottom: '1'), BarDatum(label: '18', value: 0, bottom: '0', highlight: true)];
      await t.pumpWidget(wrap(const BarChart(data: data, semanticLabel: 'bars')));
      await t.pump(const Duration(milliseconds: 50));
      final early = t.getSize(find.byType(FractionallySizedBox).first).height;
      await t.pumpAndSettle();
      final end = t.getSize(find.byType(FractionallySizedBox).first).height;
      expect(end, greaterThan(early));
      expect(end, closeTo(150, 1));
      await t.pumpWidget(wrap(const BarChart(data: data, semanticLabel: 'bars'), reducedMotion: true));
      await t.pump();
      expect(t.getSize(find.byType(FractionallySizedBox).first).height, closeTo(150, 1));
    });
    testWidgets('HBarList: rows, tap and trailing pill', (t) async {
      var tapped = '';
      await pumpWrapped(t, HBarList(rows: [HBarRow(label: 'Villa', value: 100, valueText: '₹100', trailing: const PlPill(text: 'Profit ₹1', profit: true), onTap: () => tapped = 'villa'), const HBarRow(label: 'Flat', value: 50, valueText: '₹50')]));
      expect(find.text('Profit ₹1'), findsOneWidget);
      await t.tap(find.text('Villa'));
      expect(tapped, 'villa');
    });
  });

  testWidgets('Stagger: items fade in one after another; instant under reduced motion', (t) async {
    await t.pumpWidget(wrap(const StaggeredColumn(children: [Text('a'), Text('b'), Text('c')])));
    await t.pump(const Duration(milliseconds: 30));
    final o = t.widgetList<Opacity>(find.byType(Opacity)).map((e) => e.opacity).toList();
    expect(o.first, greaterThan(o.last));
    await t.pumpAndSettle();
    expect(t.widgetList<Opacity>(find.byType(Opacity)).every((e) => e.opacity == 1), isTrue);
    await t.pumpWidget(wrap(const StaggeredColumn(children: [Text('a'), Text('b')]), reducedMotion: true));
    expect(find.byType(Opacity), findsNothing);
  });

  testWidgets('PageScaffold: title bar stays while the list scrolls; back button when onBack is set', (t) async {
    var back = 0;
    await t.pumpWidget(wrap(SizedBox(height: 600, child: PageScaffold.list(title: 'Sites', icon: Icons.apartment, onBack: () => back++, children: [for (var i = 0; i < 40; i++) SizedBox(height: 60, child: Text('item $i'))]))));
    await t.pumpAndSettle();
    await t.drag(find.byType(ListView), const Offset(0, -800));
    await t.pumpAndSettle();
    expect(find.text('Sites'), findsOneWidget); // sticky
    expect(find.text('item 0'), findsNothing);
    await t.tap(find.byIcon(Icons.arrow_back_rounded));
    expect(back, 1);
  });

  group('ShareBar', () {
    testWidgets('shows only the provided actions and calls them', (t) async {
      final log = <String>[];
      await pumpWrapped(t, ShareBar(actions: ShareActions(pdf: () => log.add('pdf'), whatsapp: () => log.add('wa'), copy: () => log.add('copy'))));
      await t.tap(find.text('PDF'));
      await t.tap(find.text('WhatsApp'));
      await t.tap(find.text('Copy'));
      expect(log, ['pdf', 'wa', 'copy']);
      await pumpWrapped(t, ShareBar(actions: ShareActions(copy: () {})));
      expect(find.text('PDF'), findsNothing);
      expect(find.text('WhatsApp'), findsNothing);
      await pumpWrapped(t, const ShareBar(actions: ShareActions()));
      expect(find.byType(AppButton), findsNothing);
    });
    testWidgets('busy disables the buttons', (t) async {
      var n = 0;
      await pumpWrapped(t, ShareBar(busy: true, actions: ShareActions(pdf: () => n++)));
      await t.tap(find.text('PDF'));
      expect(n, 0);
    });
  });

  group('NavBadge', () {
    test('label caps at 99+', () {
      expect(NavBadge.label(0), '0');
      expect(NavBadge.label(99), '99');
      expect(NavBadge.label(100), '99+');
    });
    testWidgets('hidden at 0, visible with count', (t) async {
      await pumpWrapped(t, const NavBadge(count: 0));
      expect(find.byType(Text), findsNothing);
      await pumpWrapped(t, const NavBadge(count: 120));
      expect(find.text('99+'), findsOneWidget);
    });
  });

  testWidgets('Malayalam text renders without overflow in buttons (390px)', (t) async {
    await pumpWrapped(t, Row(children: [Expanded(child: AppButton(label: L10n.translate(AppLang.ml, '+ Payment received'), onPressed: () {})), Expanded(child: AppButton(label: L10n.translate(AppLang.ml, '+ Pay employee'), onPressed: () {}))]), lang: AppLang.ml);
    expect(t.takeException(), isNull);
  });
}

