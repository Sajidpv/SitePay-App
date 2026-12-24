import 'package:equatable/equatable.dart';

import 'attendance.dart';
import 'employee.dart';
import 'estimate.dart';
import 'money.dart';
import 'payout.dart';
import 'site.dart';

/// The whole persisted state (localStorage key `sitepay_v1`).
/// Immutable: every mutation builds a new instance via [copyWith].
class AppState extends Equatable {
  const AppState({
    this.version = 1,
    this.sites = const [],
    this.siteReceipts = const [],
    this.employees = const [],
    this.attendance = const [],
    this.leaves = const [],
    this.payouts = const [],
    this.expenses = const [],
    this.supplierPayments = const [],
    this.estimates = const [],
  });

  static const AppState empty = AppState();

  final int version;
  final List<Site> sites;
  final List<SiteReceipt> siteReceipts;
  final List<Employee> employees;
  final List<AttendanceRecord> attendance;
  final List<Leave> leaves;
  final List<Payout> payouts;
  final List<Expense> expenses;
  final List<SupplierPayment> supplierPayments;
  final List<Estimate> estimates;

  AppState copyWith({
    List<Site>? sites,
    List<SiteReceipt>? siteReceipts,
    List<Employee>? employees,
    List<AttendanceRecord>? attendance,
    List<Leave>? leaves,
    List<Payout>? payouts,
    List<Expense>? expenses,
    List<SupplierPayment>? supplierPayments,
    List<Estimate>? estimates,
  }) =>
      AppState(
        version: version,
        sites: sites ?? this.sites,
        siteReceipts: siteReceipts ?? this.siteReceipts,
        employees: employees ?? this.employees,
        attendance: attendance ?? this.attendance,
        leaves: leaves ?? this.leaves,
        payouts: payouts ?? this.payouts,
        expenses: expenses ?? this.expenses,
        supplierPayments: supplierPayments ?? this.supplierPayments,
        estimates: estimates ?? this.estimates,
      );

  Site? siteById(String? id) {
    if (id == null) return null;
    for (final s in sites) {
      if (s.id == id) return s;
    }
    return null;
  }

  Employee? employeeById(String? id) {
    if (id == null) return null;
    for (final e in employees) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// web `hasLeave(s, empId, date)`
  bool hasLeave(String empId, String date) => leaves.any((l) => l.employeeId == empId && l.date == date);

  /// Key order matches the web `emptyState()` / sanitiser output.
  Map<String, Object?> toJson() => {
        'version': version,
        'sites': sites.map((e) => e.toJson()).toList(),
        'siteReceipts': siteReceipts.map((e) => e.toJson()).toList(),
        'employees': employees.map((e) => e.toJson()).toList(),
        'attendance': attendance.map((e) => e.toJson()).toList(),
        'leaves': leaves.map((e) => e.toJson()).toList(),
        'payouts': payouts.map((e) => e.toJson()).toList(),
        'expenses': expenses.map((e) => e.toJson()).toList(),
        'supplierPayments': supplierPayments.map((e) => e.toJson()).toList(),
        'estimates': estimates.map((e) => e.toJson()).toList(),
      };

  /// Trusting parse of already-sanitised JSON (use `sanitizeState` for
  /// anything coming from outside).
  factory AppState.fromJson(Map<String, dynamic> j) {
    List<T> l<T>(String k, T Function(Map<String, dynamic>) f) =>
        ((j[k] as List<dynamic>?) ?? const []).map((e) => f(e as Map<String, dynamic>)).toList();
    return AppState(
      version: ((j['version'] as num?) ?? 1).toInt(),
      sites: l('sites', Site.fromJson),
      siteReceipts: l('siteReceipts', SiteReceipt.fromJson),
      employees: l('employees', Employee.fromJson),
      attendance: l('attendance', AttendanceRecord.fromJson),
      leaves: l('leaves', Leave.fromJson),
      payouts: l('payouts', Payout.fromJson),
      expenses: l('expenses', Expense.fromJson),
      supplierPayments: l('supplierPayments', SupplierPayment.fromJson),
      estimates: l('estimates', Estimate.fromJson),
    );
  }

  @override
  List<Object?> get props => [
        version, sites, siteReceipts, employees, attendance, leaves, payouts, expenses,
        supplierPayments, estimates,
      ];
}
