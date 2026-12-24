import 'package:equatable/equatable.dart';

import '../../core/utils/copy.dart';
import '../../core/utils/js_compat.dart';

class ExtraAllowance extends Equatable {
  const ExtraAllowance({required this.label, required this.amount});
  final String label;
  final double amount;

  ExtraAllowance copyWith({String? label, double? amount}) =>
      ExtraAllowance(label: label ?? this.label, amount: amount ?? this.amount);
  Map<String, Object?> toJson() => {'label': label, 'amount': jn(amount)};
  factory ExtraAllowance.fromJson(Map<String, dynamic> j) =>
      ExtraAllowance(label: j['label'] as String, amount: (j['amount'] as num).toDouble());

  @override
  List<Object?> get props => [label, amount];
}

/// One "Present" mark: an employee on a date (id = `<date>_<employeeId>`).
/// Paid records carry a snapshot (`wage`, `otRateUsed`, `otAmountPaid`,
/// `allowanceAmts`) taken when the payout was made.
class AttendanceRecord extends Equatable {
  const AttendanceRecord({
    required this.id,
    required this.date,
    required this.employeeId,
    this.siteId,
    this.otHours = 0,
    this.otMode = 'hours',
    this.otAmount = 0,
    this.allowanceAmounts = const {},
    this.extraAllowances = const [],
    this.allowanceIds = const [],
    this.payoutId,
    this.wage,
    this.otRateUsed,
    this.otAmountPaid,
    this.allowanceAmts = const {},
  });

  /// New record exactly like the web `newAttRec` (otMode defaults to `amount`).
  factory AttendanceRecord.create(String date, String empId, String? siteId) => AttendanceRecord(
        id: '${date}_$empId',
        date: date,
        employeeId: empId,
        siteId: (siteId == null || siteId.isEmpty) ? null : siteId,
        otMode: 'amount',
      );

  final String id;
  final String date;
  final String employeeId;
  final String? siteId;
  final double otHours;

  /// `hours` | `amount`
  final String otMode;
  final double otAmount;

  /// Per-day override of an employee allowance amount (unpaid records).
  final Map<String, double> allowanceAmounts;
  final List<ExtraAllowance> extraAllowances;
  final List<String> allowanceIds;
  final String? payoutId;
  final double? wage;
  final double? otRateUsed;
  final double? otAmountPaid;

  /// Allowance amounts frozen at payment time.
  final Map<String, double> allowanceAmts;

  bool get isPaid => payoutId != null && payoutId!.isNotEmpty;

  AttendanceRecord copyWith({
    Object? siteId = keep,
    double? otHours,
    String? otMode,
    double? otAmount,
    Map<String, double>? allowanceAmounts,
    List<ExtraAllowance>? extraAllowances,
    List<String>? allowanceIds,
    Object? payoutId = keep,
    Object? wage = keep,
    Object? otRateUsed = keep,
    Object? otAmountPaid = keep,
    Map<String, double>? allowanceAmts,
  }) =>
      AttendanceRecord(
        id: id,
        date: date,
        employeeId: employeeId,
        siteId: siteId == keep ? this.siteId : siteId as String?,
        otHours: otHours ?? this.otHours,
        otMode: otMode ?? this.otMode,
        otAmount: otAmount ?? this.otAmount,
        allowanceAmounts: allowanceAmounts ?? this.allowanceAmounts,
        extraAllowances: extraAllowances ?? this.extraAllowances,
        allowanceIds: allowanceIds ?? this.allowanceIds,
        payoutId: payoutId == keep ? this.payoutId : payoutId as String?,
        wage: wage == keep ? this.wage : wage as double?,
        otRateUsed: otRateUsed == keep ? this.otRateUsed : otRateUsed as double?,
        otAmountPaid: otAmountPaid == keep ? this.otAmountPaid : otAmountPaid as double?,
        allowanceAmts: allowanceAmts ?? this.allowanceAmts,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'date': date,
        'employeeId': employeeId,
        'siteId': siteId,
        'otHours': jn(otHours),
        'otMode': otMode,
        'otAmount': jn(otAmount),
        'allowanceAmounts': allowanceAmounts.map((k, v) => MapEntry(k, jn(v))),
        'extraAllowances': extraAllowances.map((e) => e.toJson()).toList(),
        'allowanceIds': allowanceIds,
        'payoutId': payoutId,
        'wage': jnn(wage),
        'otRateUsed': jnn(otRateUsed),
        'otAmountPaid': jnn(otAmountPaid),
        'allowanceAmts': allowanceAmts.map((k, v) => MapEntry(k, jn(v))),
      };

  factory AttendanceRecord.fromJson(Map<String, dynamic> j) => AttendanceRecord(
        id: j['id'] as String,
        date: j['date'] as String,
        employeeId: j['employeeId'] as String,
        siteId: j['siteId'] as String?,
        otHours: ((j['otHours'] as num?) ?? 0).toDouble(),
        otMode: (j['otMode'] as String?) ?? 'hours',
        otAmount: ((j['otAmount'] as num?) ?? 0).toDouble(),
        allowanceAmounts: _numMap(j['allowanceAmounts']),
        extraAllowances: ((j['extraAllowances'] as List<dynamic>?) ?? const [])
            .map((e) => ExtraAllowance.fromJson(e as Map<String, dynamic>))
            .toList(),
        allowanceIds: ((j['allowanceIds'] as List<dynamic>?) ?? const []).cast<String>(),
        payoutId: j['payoutId'] as String?,
        wage: (j['wage'] as num?)?.toDouble(),
        otRateUsed: (j['otRateUsed'] as num?)?.toDouble(),
        otAmountPaid: (j['otAmountPaid'] as num?)?.toDouble(),
        allowanceAmts: _numMap(j['allowanceAmts']),
      );

  static Map<String, double> _numMap(Object? o) => o is Map<String, dynamic>
      ? o.map((k, v) => MapEntry(k, (v as num).toDouble()))
      : const <String, double>{};

  @override
  List<Object?> get props => [
        id, date, employeeId, siteId, otHours, otMode, otAmount, allowanceAmounts, extraAllowances,
        allowanceIds, payoutId, wage, otRateUsed, otAmountPaid, allowanceAmts,
      ];
}

/// An explicit "Absent" mark (no money attached). One per employee + date.
class Leave extends Equatable {
  const Leave({required this.id, required this.employeeId, required this.date, required this.createdAt});

  /// web `leaveId(date, empId)`
  static String idFor(String date, String empId) => 'lv_${date}_$empId';

  final String id;
  final String employeeId;
  final String date;
  final String createdAt;

  Map<String, Object?> toJson() => {'id': id, 'employeeId': employeeId, 'date': date, 'createdAt': createdAt};
  factory Leave.fromJson(Map<String, dynamic> j) => Leave(
      id: j['id'] as String, employeeId: j['employeeId'] as String, date: j['date'] as String, createdAt: j['createdAt'] as String);

  @override
  List<Object?> get props => [id, employeeId, date, createdAt];
}
