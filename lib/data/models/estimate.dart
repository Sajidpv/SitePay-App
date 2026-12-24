import 'package:equatable/equatable.dart';

import '../../core/utils/js_compat.dart';

/// A material row of an estimate (`other` is UI-only and never persisted).
class EstMaterial extends Equatable {
  const EstMaterial({required this.name, this.qty, this.unit = '', this.rate});
  final String name;
  final double? qty;
  final String unit;
  final double? rate;

  /// web `estAmt`: qty x rate (r2) when both are present, else null.
  double? get amount => (rate != null && qty != null) ? r2(qty! * rate!) : null;

  Map<String, Object?> toJson() => {'name': name, 'qty': jnn(qty), 'unit': unit, 'rate': jnn(rate)};
  factory EstMaterial.fromJson(Map<String, dynamic> j) => EstMaterial(
      name: j['name'] as String,
      qty: (j['qty'] as num?)?.toDouble(),
      unit: (j['unit'] as String?) ?? '',
      rate: (j['rate'] as num?)?.toDouble());

  @override
  List<Object?> get props => [name, qty, unit, rate];
}

/// A contract row: kind `labour` | `work` | `other`.
class EstContractItem extends Equatable {
  const EstContractItem({this.kind = 'other', required this.name, this.qty, this.amount});
  final String kind;
  final String name;
  final double? qty;
  final double? amount;

  Map<String, Object?> toJson() => {'kind': kind, 'name': name, 'qty': jnn(qty), 'amount': jnn(amount)};
  factory EstContractItem.fromJson(Map<String, dynamic> j) => EstContractItem(
      kind: (j['kind'] as String?) ?? 'other',
      name: j['name'] as String,
      qty: (j['qty'] as num?)?.toDouble(),
      amount: (j['amount'] as num?)?.toDouble());

  @override
  List<Object?> get props => [kind, name, qty, amount];
}

class Estimate extends Equatable {
  const Estimate({
    required this.id,
    required this.siteId,
    this.no = '',
    this.title = '',
    this.date = '',
    this.preparedBy = '',
    this.phone = '',
    this.clientName = '',
    this.clientPhone = '',
    this.notes = '',
    this.materials = const [],
    this.contractItems = const [],
    this.contractLump,
    this.createdAt = '',
  });

  final String id;
  final String siteId;
  final String no;
  final String title;
  final String date;
  final String preparedBy;
  final String phone;
  final String clientName;
  final String clientPhone;
  final String notes;
  final List<EstMaterial> materials;
  final List<EstContractItem> contractItems;

  /// Fixed contract price that overrides the sum of contract rows.
  final double? contractLump;
  final String createdAt;

  Estimate copyWith({
    String? id,
    String? no,
    String? date,
    String? createdAt,
    List<EstMaterial>? materials,
    List<EstContractItem>? contractItems,
  }) =>
      Estimate(
        id: id ?? this.id,
        siteId: siteId,
        no: no ?? this.no,
        title: title,
        date: date ?? this.date,
        preparedBy: preparedBy,
        phone: phone,
        clientName: clientName,
        clientPhone: clientPhone,
        notes: notes,
        materials: materials ?? this.materials,
        contractItems: contractItems ?? this.contractItems,
        contractLump: contractLump,
        createdAt: createdAt ?? this.createdAt,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'siteId': siteId,
        'no': no,
        'title': title,
        'date': date,
        'preparedBy': preparedBy,
        'phone': phone,
        'clientName': clientName,
        'clientPhone': clientPhone,
        'notes': notes,
        'materials': materials.map((m) => m.toJson()).toList(),
        'contractItems': contractItems.map((m) => m.toJson()).toList(),
        'contractLump': jnn(contractLump),
        'createdAt': createdAt,
      };

  factory Estimate.fromJson(Map<String, dynamic> j) => Estimate(
        id: j['id'] as String,
        siteId: j['siteId'] as String,
        no: (j['no'] as String?) ?? '',
        title: (j['title'] as String?) ?? '',
        date: (j['date'] as String?) ?? '',
        preparedBy: (j['preparedBy'] as String?) ?? '',
        phone: (j['phone'] as String?) ?? '',
        clientName: (j['clientName'] as String?) ?? '',
        clientPhone: (j['clientPhone'] as String?) ?? '',
        notes: (j['notes'] as String?) ?? '',
        materials: ((j['materials'] as List<dynamic>?) ?? const [])
            .map((e) => EstMaterial.fromJson(e as Map<String, dynamic>))
            .toList(),
        contractItems: ((j['contractItems'] as List<dynamic>?) ?? const [])
            .map((e) => EstContractItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        contractLump: (j['contractLump'] as num?)?.toDouble(),
        createdAt: (j['createdAt'] as String?) ?? '',
      );

  @override
  List<Object?> get props => [
        id, siteId, no, title, date, preparedBy, phone, clientName, clientPhone, notes, materials,
        contractItems, contractLump, createdAt,
      ];
}
