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
      );

  @override
  List<Object?> get props => [
        id, employeeId, from, to, createdAt, siteIds, filterNote, attendanceIds, days, wages,
        allowances, ot, total, due, amount, carry,
      ];
}
