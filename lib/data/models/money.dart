import 'package:equatable/equatable.dart';

import '../../core/utils/copy.dart';
import '../../core/utils/js_compat.dart';

/// Expense categories (web `EXP_CAT_EN`).
class ExpCat {
  ExpCat._();
  static const List<String> keys = ['material', 'vehicle', 'utility', 'rent', 'other'];
  static const Map<String, String> labelEn = {
    'material': 'Material',
    'vehicle': 'Vehicle',
    'utility': 'Utility',
    'rent': 'Rent',
    'other': 'Other',
  };
}

class Expense extends Equatable {
  const Expense({
    required this.id,
    this.siteId,
    this.category = 'other',
    required this.amount,
    required this.date,
    this.note = '',
    this.billable = false,
    this.supplier = '',
    this.payMode = 'cash',
  });

  final String id;
  final String? siteId;
  final String category;
  final double amount;
  final String date;
  final String note;

  /// "To recover" from the client.
  final bool billable;
  final String supplier;

  /// `cash` | `credit` (credit needs a supplier)
  final String payMode;

  bool get isCredit => payMode == 'credit';

  Expense copyWith({
    Object? siteId = keep,
    String? category,
    double? amount,
    String? date,
    String? note,
    bool? billable,
    String? supplier,
    String? payMode,
  }) =>
      Expense(
        id: id,
        siteId: siteId == keep ? this.siteId : siteId as String?,
        category: category ?? this.category,
        amount: amount ?? this.amount,
        date: date ?? this.date,
        note: note ?? this.note,
        billable: billable ?? this.billable,
        supplier: supplier ?? this.supplier,
        payMode: payMode ?? this.payMode,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'siteId': siteId,
        'category': category,
        'amount': jn(amount),
        'date': date,
        'note': note,
        'billable': billable,
        'supplier': supplier,
        'payMode': payMode,
      };

  factory Expense.fromJson(Map<String, dynamic> j) => Expense(
        id: j['id'] as String,
        siteId: j['siteId'] as String?,
        category: (j['category'] as String?) ?? 'other',
        amount: (j['amount'] as num).toDouble(),
        date: j['date'] as String,
        note: (j['note'] as String?) ?? '',
        billable: j['billable'] == true,
        supplier: (j['supplier'] as String?) ?? '',
        payMode: (j['payMode'] as String?) ?? 'cash',
      );

  @override
  List<Object?> get props => [id, siteId, category, amount, date, note, billable, supplier, payMode];
}

/// Money received from a client for a site. `kind`: `contract` | `extra`
/// (extra = refund of billable expenses).
class SiteReceipt extends Equatable {
  const SiteReceipt({
    required this.id,
    required this.siteId,
    required this.amount,
    required this.date,
    this.note = '',
    this.kind = 'contract',
  });

  final String id;
  final String siteId;
  final double amount;
  final String date;
  final String note;
  final String kind;

  bool get isExtra => kind == 'extra';

  SiteReceipt copyWith({double? amount, String? date, String? note, String? kind}) => SiteReceipt(
        id: id,
        siteId: siteId,
        amount: amount ?? this.amount,
        date: date ?? this.date,
        note: note ?? this.note,
        kind: kind ?? this.kind,
      );

  Map<String, Object?> toJson() =>
      {'id': id, 'siteId': siteId, 'amount': jn(amount), 'date': date, 'note': note, 'kind': kind};

  factory SiteReceipt.fromJson(Map<String, dynamic> j) => SiteReceipt(
        id: j['id'] as String,
        siteId: j['siteId'] as String,
        amount: (j['amount'] as num).toDouble(),
        date: j['date'] as String,
        note: (j['note'] as String?) ?? '',
        kind: j['kind'] == 'extra' ? 'extra' : 'contract',
      );

  @override
  List<Object?> get props => [id, siteId, amount, date, note, kind];
}

/// A payment made to a shop / supplier.
class SupplierPayment extends Equatable {
  const SupplierPayment({
    required this.id,
    required this.supplier,
    required this.amount,
    required this.date,
    this.note = '',
  });

  final String id;
  final String supplier;
  final double amount;
  final String date;
  final String note;

  SupplierPayment copyWith({double? amount, String? date, String? note}) => SupplierPayment(
        id: id,
        supplier: supplier,
        amount: amount ?? this.amount,
        date: date ?? this.date,
        note: note ?? this.note,
      );

  Map<String, Object?> toJson() =>
      {'id': id, 'supplier': supplier, 'amount': jn(amount), 'date': date, 'note': note};

  factory SupplierPayment.fromJson(Map<String, dynamic> j) => SupplierPayment(
        id: j['id'] as String,
        supplier: j['supplier'] as String,
        amount: (j['amount'] as num).toDouble(),
        date: j['date'] as String,
        note: (j['note'] as String?) ?? '',
      );

  @override
  List<Object?> get props => [id, supplier, amount, date, note];
}
