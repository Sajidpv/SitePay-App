import 'package:equatable/equatable.dart';

import '../../core/utils/copy.dart';
import '../../core/utils/js_compat.dart';

class Allowance extends Equatable {
  const Allowance({required this.id, required this.label, required this.amount});
  final String id;
  final String label;
  final double amount;

  Map<String, Object?> toJson() => {'id': id, 'label': label, 'amount': jn(amount)};
  factory Allowance.fromJson(Map<String, dynamic> j) =>
      Allowance(id: j['id'] as String, label: j['label'] as String, amount: (j['amount'] as num).toDouble());

  @override
  List<Object?> get props => [id, label, amount];
}

class Employee extends Equatable {
  const Employee({
    required this.id,
    required this.name,
    required this.dailyWage,
    this.role = '',
    this.phone = '',
    this.active = true,
    this.otRate,
    this.allowances = const [],
    this.leftOn = '',
    this.leftNote = '',
  });

  final String id;
  final String name;
  final String role;
  final String phone;
  final bool active;
  final double dailyWage;

  /// OT rate per hour; null => dailyWage / 8.
  final double? otRate;
  final List<Allowance> allowances;
  final String leftOn;
  final String leftNote;

  /// web `effOt(e)`
  double get effOt => otRate ?? dailyWage / 8;

  Allowance? allowance(String id) {
    for (final a in allowances) {
      if (a.id == id) return a;
    }
    return null;
  }

  Employee copyWith({
    String? name,
    String? role,
    String? phone,
    bool? active,
    double? dailyWage,
    Object? otRate = keep,
    List<Allowance>? allowances,
    String? leftOn,
    String? leftNote,
  }) =>
      Employee(
        id: id,
        name: name ?? this.name,
        role: role ?? this.role,
        phone: phone ?? this.phone,
        active: active ?? this.active,
        dailyWage: dailyWage ?? this.dailyWage,
        otRate: otRate == keep ? this.otRate : otRate as double?,
        allowances: allowances ?? this.allowances,
        leftOn: leftOn ?? this.leftOn,
        leftNote: leftNote ?? this.leftNote,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'role': role,
        'phone': phone,
        'active': active,
        'dailyWage': jn(dailyWage),
        'otRate': jnn(otRate),
        'allowances': allowances.map((a) => a.toJson()).toList(),
        'leftOn': leftOn,
        'leftNote': leftNote,
      };

  factory Employee.fromJson(Map<String, dynamic> j) => Employee(
        id: j['id'] as String,
        name: j['name'] as String,
        role: (j['role'] as String?) ?? '',
        phone: (j['phone'] as String?) ?? '',
        active: j['active'] != false,
        dailyWage: (j['dailyWage'] as num).toDouble(),
        otRate: (j['otRate'] as num?)?.toDouble(),
        allowances: ((j['allowances'] as List<dynamic>?) ?? const [])
            .map((e) => Allowance.fromJson(e as Map<String, dynamic>))
            .toList(),
        leftOn: (j['leftOn'] as String?) ?? '',
        leftNote: (j['leftNote'] as String?) ?? '',
      );

  @override
  List<Object?> get props => [id, name, role, phone, active, dailyWage, otRate, allowances, leftOn, leftNote];
}
