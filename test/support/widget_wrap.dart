import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sitepay/core/l10n/l10n.dart';
import 'package:sitepay/core/l10n/l10n_registry.dart';
import 'package:sitepay/core/l10n/locale_cubit.dart';
import 'package:sitepay/core/storage/key_value_store.dart';
import 'package:sitepay/core/theme/app_theme.dart';

/// Wraps [child] in the real theme + a LocaleCubit (needed by `context.t`).
Widget wrap(Widget child, {bool dark = false, AppLang lang = AppLang.en, bool reducedMotion = false, double width = 390}) {
  registerFeatureL10n();
  final store = MemoryKeyValueStore({'sitepay_lang': lang.name});
  return BlocProvider(
    create: (_) => LocaleCubit(store),
    child: MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      locale: Locale(lang.name),
      supportedLocales: const [Locale('en'), Locale('ml')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(disableAnimations: reducedMotion), child: w!),
      home: Scaffold(body: Center(child: SizedBox(width: width, child: SingleChildScrollView(child: child)))),
    ),
  );
}

Future<void> pumpWrapped(WidgetTester t, Widget child, {bool dark = false, AppLang lang = AppLang.en, bool reducedMotion = false, double width = 390}) async {
  await t.pumpWidget(wrap(child, dark: dark, lang: lang, reducedMotion: reducedMotion, width: width));
  await t.pumpAndSettle();
}
