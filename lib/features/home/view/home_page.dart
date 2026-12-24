import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/storage/key_value_store.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/routing/routes.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_fab.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../core/widgets/staggered_list.dart';
import '../../../core/widgets/toast.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../platform/backup_service.dart';
import '../../../platform/install_service.dart';
import '../viewmodel/home_cubit.dart';
import '../viewmodel/install_cubit.dart';
import '../widgets/add_buttons.dart';
import '../widgets/banners.dart';
import '../widgets/overview_cards.dart';
import '../widgets/summary_card.dart';
import '../widgets/today_card.dart';

/// Home / Overview tab.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (c) => HomeCubit(c.read<SitePayRepository>(), c.read<BackupService>())),
      BlocProvider(create: (c) => InstallCubit(c.read<InstallService>(), c.read<KeyValueStore>())),
    ],
    child: const HomeView(),
  );
}

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<HomeCubit>().state;
    return BlocListener<HomeCubit, HomeState>(
      listenWhen: (a, b) => a.notice != b.notice && b.notice != null,
      listener: (context, s) {
        final n = s.notice!;
        n.error ? AppToast.error(context, t(n.text)) : AppToast.success(context, t(n.text));
      },
      child: PageScaffold.list(
        title: context.t('Home'),
        icon: Icons.home_rounded,
        listKey: const PageStorageKey('home-list'),
        floating: AppFab(
          key: const ValueKey('home-fab'),
          label: context.t('Add'),
          onPressed: () => showFabMenu(context, title: context.t('Add or pay'), choices: [
            FabChoice(key: const ValueKey('fab-receipt'), label: context.t('+ Payment received'), icon: Icons.south_west_rounded, kind: AppButtonKind.moneyIn, onTap: () => context.push(Routes.addReceipt())),
            FabChoice(key: const ValueKey('fab-estimate'), label: context.t('+ Quotation / Estimate'), icon: Icons.request_quote_rounded, kind: AppButtonKind.secondary, onTap: () => context.push(Routes.newEstimate())),
            FabChoice(key: const ValueKey('fab-expense'), label: context.t('+ Expense'), icon: Icons.north_east_rounded, kind: AppButtonKind.moneyOut, onTap: () => context.push(Routes.addExpense())),
            FabChoice(key: const ValueKey('fab-pay-supplier'), label: context.t('+ Pay supplier'), icon: Icons.storefront_rounded, kind: AppButtonKind.moneyOut, onTap: () => context.push(Routes.paySupplier())),
            FabChoice(key: const ValueKey('fab-pay-employee'), label: context.t('+ Pay employee'), icon: Icons.person_rounded, kind: AppButtonKind.moneyOut, onTap: () => context.push(Routes.payEmployee())),
          ]),
        ),
        children: [
          const InstallBanner(),
          const BackupBanner(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [..._cards(st)].expand((w) => [w, const SizedBox(height: Space.lg)]).toList()..removeLast(),
          ),
        ],
      ),
    );
  }

  List<Widget> _cards(HomeState st) {
    var i = 0;
    Widget s(Widget w) => Stagger(index: i++, child: w);
    return [
      if (st.hasSummary) s(const SummaryCard()),
      s(TodayCard(hasStaff: st.hasStaff)),
      s(const HomeActions()),
      if (!st.hasAny) s(const WelcomeCard()) else ...[s(const InsightsCard()), s(const SpendCard()), s(const LabourCard()), s(const SitesSpendCard()), s(const WagesCard())],
    ];
  }
}
