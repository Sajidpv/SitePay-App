import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/app_state.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/calc.dart';
import '../../../domain/history.dart';
import '../pay_documents.dart';

/// One day covered by a wage payout (detail sheet list).
class PayDay extends Equatable {
  const PayDay(this.date, this.total);
  final String date;
  final double total;
  @override
  List<Object?> get props => [date, total];
}

class PayRowState extends Equatable {
  const PayRowState({required this.row, required this.days, required this.canOpenSite, required this.canOpenEmployee, this.bonusSite = ''});
  final HistRow row;
  final List<PayDay> days;
  final bool canOpenSite;
  final bool canOpenEmployee;

  /// Name of the site the bonus is a cost of ('' = general).
  final String bonusSite;
  @override
  List<Object?> get props => [row.id, days, canOpenSite, canOpenEmployee, bonusSite];
}

/// Detail of one history row (sheet): its figures, the days of a wage payout
/// and what can be opened from it.
class PayRowCubit extends Cubit<PayRowState> {
  PayRowCubit(this._repo, HistRow row) : super(_make(_repo.state, row));

  final SitePayRepository _repo;

  static PayRowState _make(AppState s, HistRow x) {
    var days = <PayDay>[];
    if (x.kind == HistKind.wage) {
      final books = Books(s);
      final recs = s.attendance.where((r) => r.payoutId == x.payout!.id).toList()..sort((a, b) => a.date.compareTo(b.date));
      days = [for (final r in recs) PayDay(r.date, books.calc(r).total)];
    }
    return PayRowState(
      row: x,
      days: days,
      canOpenSite: x.kind == HistKind.recv && x.receipt!.siteId.isNotEmpty && s.sites.any((e) => e.id == x.receipt!.siteId),
      canOpenEmployee: x.kind == HistKind.wage && x.emp != null,
      bonusSite: s.siteById(x.payout?.bonusSiteId ?? '')?.name ?? '',
    );
  }

  /// Receipt data (strings are built when the share button is used).
  PaymentReceiptData receipt() => PaymentReceiptData.fromRow(_repo.state, state.row);
}
