import 'package:equatable/equatable.dart';

import '../../core/utils/js_compat.dart';

/// A wage payment. It pays ALL the records it covers (`total`) but the money
/// handed over is `amount`; `carry = due - amount` is the balance left (>0) or
/// the advance given (<0). Employee balance = sum of `(total - amount)`.
class Payout extends Equatable {
  const Payout({
    required this.id,
    required this.employeeId,
    required this.from,
    required this.to,
    required this.createdAt,
    this.siteIds = const [],
    this.filterNote = '',
    this.attendanceIds = const [],
    this.days = 0,
    this.wages = 0,
    this.allowances = 0,
    this.ot = 0,
    required this.total,
    required this.due,
    required this.amount,
    required this.carry,
    this.bonus = 0,
    this.bonusNote = '',
    this.bonusSiteId,
  });

  final String id;
  final String employeeId;
  final String from;
  final String to;
  final String createdAt;
  final List<String> siteIds;
  final String filterNote;
  final List<String> attendanceIds;
  final int days;
  final double wages;
  final double allowances;
  final double ot;
  final double total;
  final double due;
  final double amount;
  final double carry;

  /// Bonus / extra handed over on top of [amount]. It is a labour cost of its
  /// own (dated [createdAt]) and never touches the balance: it is neither owed
  /// nor an advance, so nothing is deducted from the next pay.
  final double bonus;
  final String bonusNote;

  /// Site the bonus is a cost of; null = general labour cost.
  final String? bonusSiteId;

  /// All the money handed over: wages + bonus.
  double get paidOut => r2(amount + bonus);

  /// A bonus given on its own: covers no days and pays no wages.
  bool get isBonusOnly => bonus > 0 && days == 0 && total == 0 && amount == 0;

  Map<String, Object?> toJson() => {
        'id': id,
        'employeeId': employeeId,
        'from': from,
        'to': to,
        'createdAt': createdAt,
        'siteIds': siteIds,
        'filterNote': filterNote,
        'attendanceIds': attendanceIds,
        'days': days,
        'wages': jn(wages),
        'allowances': jn(allowances),
        'ot': jn(ot),
        'total': jn(total),
        'due': jn(due),
        'amount': jn(amount),
        'carry': jn(carry),
        // only when there is one, so other payments keep the web app's format
        if (bonus > 0) ...{'bonus': jn(bonus), 'bonusNote': bonusNote, 'bonusSiteId': bonusSiteId},
      };

  factory Payout.fromJson(Map<String, dynamic> j) => Payout(
        id: j['id'] as String,
        employeeId: j['employeeId'] as String,
        from: j['from'] as String,
        to: j['to'] as String,
        createdAt: j['createdAt'] as String,
        siteIds: ((j['siteIds'] as List<dynamic>?) ?? const []).cast<String>(),
        filterNote: (j['filterNote'] as String?) ?? '',
        attendanceIds: ((j['attendanceIds'] as List<dynamic>?) ?? const []).cast<String>(),
        days: ((j['days'] as num?) ?? 0).toInt(),
        wages: ((j['wages'] as num?) ?? 0).toDouble(),
        allowances: ((j['allowances'] as num?) ?? 0).toDouble(),
        ot: ((j['ot'] as num?) ?? 0).toDouble(),
        total: (j['total'] as num).toDouble(),
        due: (j['due'] as num).toDouble(),
        amount: (j['amount'] as num).toDouble(),
        carry: (j['carry'] as num).toDouble(),
        bonus: ((j['bonus'] as num?) ?? 0).toDouble(),
        bonusNote: (j['bonusNote'] as String?) ?? '',
        bonusSiteId: j['bonusSiteId'] as String?,
      );

  Payout withoutBonusSite() => Payout(
        id: id, employeeId: employeeId, from: from, to: to, createdAt: createdAt, siteIds: siteIds, filterNote: filterNote,
        attendanceIds: attendanceIds, days: days, wages: wages, allowances: allowances, ot: ot, total: total, due: due,
        amount: amount, carry: carry, bonus: bonus, bonusNote: bonusNote,
      );

  @override
  List<Object?> get props => [
        id, employeeId, from, to, createdAt, siteIds, filterNote, attendanceIds, days, wages,
        allowances, ot, total, due, amount, carry, bonus, bonusNote, bonusSiteId,
      ];
}
