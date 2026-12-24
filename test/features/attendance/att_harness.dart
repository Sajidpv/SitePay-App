import 'dart:convert';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sitepay/core/l10n/l10n.dart';
import 'package:sitepay/core/l10n/l10n_registry.dart';
import 'package:sitepay/core/l10n/locale_cubit.dart';
import 'package:sitepay/core/routing/routes.dart';
import 'package:sitepay/core/storage/key_value_store.dart';
import 'package:sitepay/core/theme/app_theme.dart';
import 'package:sitepay/data/repositories/sitepay_repository.dart';
import 'package:sitepay/features/attendance/attendance_routes.dart';

import '../../support/golden_support.dart';

/// The ST dataset (2 active staff Raju ₹800 / Biju ₹700, 3 sites, attendance
/// 14-17 Dec) as a mutable JSON map.
Map<String, dynamic> stJson() => jsonDecode(File('test/fixtures/st_state.json').readAsStringSync()) as Map<String, dynamic>;

Map<String, dynamic> rec(
  String date,
  String emp, {
  String? site,
  double ot = 0,
  String otMode = 'amount',
  double otAmount = 0,
  List<String> allow = const [],
  Map<String, num> amts = const {},
  List<Map<String, Object>> extras = const [],
  String? payoutId,
}) => {
  'id': '${date}_$emp',
  'date': date,
  'employeeId': emp,
  'siteId': site,
  'otHours': ot,
  'otMode': otMode,
  'otAmount': otAmount,
  'allowanceAmounts': amts,
  'extraAllowances': extras,
  'allowanceIds': allow,
  'payoutId': payoutId,
  'wage': payoutId == null ? null : 800,
  'otRateUsed': payoutId == null ? null : 100,
  'otAmountPaid': null,
  'allowanceAmts': <String, num>{},
};

class AttHarness {
  AttHarness(this.repo, this.router, this.store);
  final SitePayRepository repo;
  final GoRouter router;
  final MemoryKeyValueStore store;
}

Future<SitePayRepository> openRepo(Map<String, dynamic> json, {Map<String, String> extra = const {}}) async {
  registerFeatureL10n();
  freezeWorld();
  final store = MemoryKeyValueStore({'sitepay_v1': jsonEncode(json), 'sitepay_setup_done': '1', ...extra});
  return SitePayRepository.open(store, debounce: Duration.zero);
}

/// Pumps the Attendance route inside the real theme / locale with a tiny router
/// (the shared app is not involved, so other features cannot break these tests).
Future<AttHarness> pumpAtt(
  WidgetTester tester, {
  Map<String, dynamic>? json,
  String location = '/attendance',
  bool dark = false,
  AppLang lang = AppLang.en,
  Size size = const Size(390, 844),
  bool reduced = false,
  Map<String, String> extra = const {},
}) async {
  final store = MemoryKeyValueStore({
    'sitepay_v1': jsonEncode(json ?? stJson()),
    'sitepay_setup_done': '1',
    'sitepay_lang': lang.name,
    ...extra,
  });
  registerFeatureL10n();
  freezeWorld();
  final repo = await SitePayRepository.open(store, debounce: Duration.zero);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: location,
    routes: [
      ...attendanceRoutes,
      GoRoute(
        path: Routes.staff,
        builder: (c, s) => const Scaffold(body: Text('STAFF PAGE')),
      ),
      GoRoute(
        path: '/sites/:id',
        builder: (c, s) => Scaffold(body: Text('SITE PAGE ${s.pathParameters['id']}')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => LocaleCubit(store)),
        RepositoryProvider<SitePayRepository>.value(value: repo),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        locale: Locale(lang.name),
        supportedLocales: const [Locale('en'), Locale('ml')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (c, w) => MediaQuery(
          data: MediaQuery.of(c).copyWith(disableAnimations: reduced),
          child: Scaffold(body: w!),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return AttHarness(repo, router, store);
}

/// ST + a richer staff list: Raju (Food preset ₹100), Biju, an inactive "Old Joe",
/// and Flat Aluva put on hold (so it is not offered for new ticks).
Map<String, dynamic> richJson() {
  final j = stJson();
  final emps = j['employees'] as List;
  emps[0]['allowances'] = [
    {'id': 'a1', 'label': 'Food', 'amount': 100},
    {'id': 'a2', 'label': 'Vehicle', 'amount': 50},
  ];
  emps.add({'id': 'e3', 'name': 'Old Joe', 'dailyWage': 500, 'otRate': null, 'allowances': <dynamic>[], 'active': false});
  (j['sites'] as List)[2]['status'] = 'onhold';
  return j;
}

/// Reads one record straight from the repository.
dynamic recOf(SitePayRepository r, String date, String emp) {
  for (final x in r.state.attendance) {
    if (x.date == date && x.employeeId == emp) return x;
  }
  return null;
}

/// A payout row that makes records with `payoutId: id` really "paid" (the
/// sanitizer drops payout ids that point nowhere).
Map<String, dynamic> payoutJson(String id, String emp, List<String> recIds) => {
  'id': id,
  'employeeId': emp,
  'from': '2026-12-01',
  'to': '2026-12-20',
  'createdAt': '2026-12-20',
  'siteIds': <String>[],
  'filterNote': '',
  'attendanceIds': recIds,
  'days': recIds.length,
  'wages': 800,
  'allowances': 0,
  'ot': 0,
  'total': 800,
  'due': 800,
  'amount': 800,
};

/// A shell stand-in: "/" hosts [DailyPromptHost]; the attendance routes are mounted too.
Future<AttHarness> pumpPrompt(
  WidgetTester tester, {
  Map<String, dynamic>? json,
  Map<String, String> extra = const {},
  Size size = const Size(390, 900),
  bool dark = false,
  AppLang lang = AppLang.en,
  bool reduced = false,
  bool setupDone = true,
}) async {
  DailyPromptHost.debugReset();
  final store = MemoryKeyValueStore({
    'sitepay_v1': jsonEncode(json ?? stJson()),
    if (setupDone) 'sitepay_setup_done': '1',
    'sitepay_lang': lang.name,
    ...extra,
  });
  registerFeatureL10n();
  freezeWorld();
  final repo = await SitePayRepository.open(store, debounce: Duration.zero);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (c, s) => const DailyPromptHost(child: Text('HOME'))),
      ...attendanceRoutes,
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(MultiBlocProvider(
    providers: [BlocProvider(create: (_) => LocaleCubit(store)), RepositoryProvider<SitePayRepository>.value(value: repo)],
    child: MaterialApp.router(
      routerConfig: router,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      locale: Locale(lang.name),
      supportedLocales: const [Locale('en'), Locale('ml')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(disableAnimations: reduced), child: Scaffold(body: w!)),
    ),
  ));
  await tester.pumpAndSettle();
  return AttHarness(repo, router, store);
}
