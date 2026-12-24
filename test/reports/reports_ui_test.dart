import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/widgets/share_bar.dart';
import 'package:sitepay/features/reports/viewmodel/report_models.dart';

import '../support/app_harness.dart';

void main() {
  const sizes = [Size(360, 780), Size(390, 844)];
  for (final lang in ['en', 'ml']) {
    for (final dark in [false, true]) {
      for (final size in sizes) {
        final tag = '$lang ${dark ? 'dark' : 'light'} ${size.width.toInt()}';
        group('Reports UI [$tag]', () {
          for (final s in ReportSection.values) {
            testWidgets('${s.slug}: renders, no overflow, share row present', (t) async {
              final h = await pumpApp(
                t,
                location: '/reports/${s.slug}',
                size: size,
                extra: {'sitepay_lang': lang, if (dark) 'sitepay_theme': 'dark'},
              );
              expect(t.takeException(), isNull);
              expect(find.byKey(ValueKey('section-${s.slug}')), findsOneWidget);
              expect(find.byKey(const ValueKey('section-chips')), findsOneWidget);
              // scroll to the bottom: the share row is part of every section
              final pdf = find.byType(ShareBar);
              for (var i = 0; i < 30 && pdf.evaluate().isEmpty; i++) {
                await t.drag(find.byKey(const ValueKey('reports-list')), const Offset(0, -400));
                await t.pump();
              }
              expect(t.takeException(), isNull);
              expect(pdf, findsOneWidget, reason: 'share row on ${s.slug}');
              expect(h.crash.state.error, isNull, reason: 'no crash on ${s.slug}');
            });
          }
        });
      }
    }
  }
}
