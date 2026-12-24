import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/share_bar.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../pay/viewmodel/share_cubit.dart';
import '../documents/builders/report_docs.dart';
import '../documents/document_service.dart';
import '../viewmodel/report_models.dart';
import '../viewmodel/report_texts.dart';

/// PDF · Print · WhatsApp · Copy of one report, with a busy state and
/// "Preparing page n of N…" while the PDF is built.
class ReportShareRow extends StatelessWidget {
  const ReportShareRow({super.key, required this.data});
  final ReportData data;

  @override
  Widget build(BuildContext context) {
    final docs = context.read<DocumentCubit>();
    final share = context.read<ShareCubit>();
    final repo = context.read<SitePayRepository>();
    String text() => buildReportText(data, generatedOn: todayStr());
    return BlocBuilder<DocumentCubit, DocumentState>(
      builder: (context, d) => BlocBuilder<ShareCubit, ShareState>(
        builder: (context, s) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ShareBar(
              busy: d.busy || s.busy,
              actions: ShareActions(
                pdf: () => docs.pdf(() => buildReportDoc(data, repo.businessDetails())),
                print: () => docs.print(() => buildReportDoc(data, repo.businessDetails())),
                whatsapp: () => share.whatsApp(text()),
                copy: () => share.copy(text()),
              ),
            ),
            if (d.busy)
              Padding(
                key: const ValueKey('doc-progress'),
                padding: const EdgeInsets.only(top: Space.sm),
                child: Row(
                  children: [
                    const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: Text(
                        d.hasProgress ? context.t('Preparing page {n} of {total}…', {'n': (d.done + 1).clamp(1, d.total), 'total': d.total}) : context.t('Preparing…'),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.sp.muted),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
