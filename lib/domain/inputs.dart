/// Form inputs + validation, identical to the web forms (`checkSite`,
/// `checkEmp`, receipt / expense / supplier-payment / estimate saves).
/// Money fields arrive as raw text and are parsed with the strict [parseNum].
library;

import '../core/constants/limits.dart';
import '../core/utils/dates.dart';
import '../core/utils/js_compat.dart';
import '../core/utils/number_format.dart';
import '../core/utils/result.dart';
import '../data/models/employee.dart';
import '../data/models/estimate.dart';
import '../data/models/site.dart';
import 'estimates.dart';

class SiteInput {
  const SiteInput({
    required this.name,
    this.type = 'contract',
    this.amount = '',
    this.materialIncluded = true,
    this.clientName = '',
    this.clientPhone = '',
    this.location = '',
  });
  final String name;

  /// `contract` | `normal`
  final String type;

  /// Contract amount text (contract sites only).
  final String amount;

  /// Materials included in the contract price? (stored false for normal sites)
  final bool materialIncluded;
  final String clientName;
  final String clientPhone;
  final String location;
}

/// web `checkSite`: returns `(name, contractAmount)` or an error.
Result<({String name, double? ca})> checkSite(String name, String type, String amt) {
  final n = jsTrim(name);
  if (n.isEmpty) return const Result.fail('Site name is required.');
  double? ca;
  if (type == 'contract') {
    final v = parseNum(amt);
    if (!(v > 0)) return const Result.fail('Enter a contract amount greater than 0.');
    ca = r2(v);
  }
  return Result.ok((name: n, ca: ca));
}

class AllowanceInput {
  const AllowanceInput({required this.id, required this.label, required this.amount});
  final String id;
  final String label;
  final String amount;
}

class EmployeeInput {
  const EmployeeInput({
    required this.name,
    required this.wage,
    this.ot = '',
    this.allowances = const [],
    this.active = true,
    this.role = '',
    this.phone = '',
    this.leftOn = '',
    this.leftNote = '',
  });
  final String name;
  final String wage;
  final String ot;
  final List<AllowanceInput> allowances;
  final bool active;
  final String role;
  final String phone;
  final String leftOn;
  final String leftNote;
}

/// web `checkEmp` + the extra fields of the employee form.
Result<EmployeeData> checkEmployee(EmployeeInput i) {
  final n = jsTrim(i.name);
  final w = parseNum(i.wage);
  if (n.isEmpty) return const Result.fail('Name is required.');
  if (!(w > 0)) return const Result.fail('Daily wage must be greater than 0.');
  double? otRate;
  if (jsTrim(i.ot) != '') {
    final o = parseNum(i.ot);
    if (!(o > 0)) return const Result.fail('OT rate must be greater than 0 (or leave empty).');
    otRate = r2(o);
  }
  final list = <Allowance>[];
  for (final a in i.allowances) {
    final amt = parseNum(a.amount);
    if (jsTrim(a.label).isEmpty) return const Result.fail('Every allowance needs a label.');
    if (!(amt > 0)) return Result.fail('Allowance "{label}" needs an amount greater than 0.', {'label': jsTrim(a.label)});
    list.add(Allowance(id: a.id, label: jsTrim(a.label), amount: r2(amt)));
  }
  final active = i.active;
  return Result.ok(EmployeeData(
    name: n,
    dailyWage: r2(w),
    otRate: otRate,
    allowances: list,
    active: active,
    role: _cut(jsTrim(i.role), 60),
    phone: _cut(jsTrim(i.phone), 30),
    leftOn: active ? '' : i.leftOn,
    leftNote: active ? '' : _cut(jsTrim(i.leftNote), 300),
  ));
}

String _cut(String s, int n) => s.length > n ? s.substring(0, n) : s;

/// Validated employee fields (merge into an [Employee] with `copyWith`).
class EmployeeData {
  const EmployeeData({
    required this.name,
    required this.dailyWage,
    required this.otRate,
    required this.allowances,
    required this.active,
    required this.role,
    required this.phone,
    required this.leftOn,
    required this.leftNote,
  });
  final String name;
  final double dailyWage;
  final double? otRate;
  final List<Allowance> allowances;
  final bool active;
  final String role;
  final String phone;
  final String leftOn;
  final String leftNote;
}

class ReceiptInput {
  const ReceiptInput({this.siteId = '', this.amount = '', this.date = '', this.note = '', this.kind = 'contract'});
  final String siteId;
  final String amount;
  final String date;
  final String note;

  /// `contract` | `extra`
  final String kind;
}

class ExpenseInput {
  const ExpenseInput({
    this.siteId,
    this.category = 'material',
    this.amount = '',
    this.date = '',
    this.note = '',
    this.billable,
    this.supplier = '',
    this.payMode = 'cash',
  });
  final String? siteId;
  final String category;
  final String amount;
  final String date;
  final String note;

  /// null = the default for the category/site (`defaultBillable`).
  final bool? billable;
  final String supplier;

  /// `cash` | `credit`
  final String payMode;
}

class SupplierPaymentInput {
  const SupplierPaymentInput({this.supplier = '', this.amount = '', this.date = '', this.note = ''});
  final String supplier;
  final String amount;
  final String date;
  final String note;
}

/// Site status change.
class SiteStatusInput {
  const SiteStatusInput({required this.status, required this.date, this.reason = ''});
  final String status;
  final String date;
  final String reason;
}

// ------------------------------------------------------------- Estimates ----

/// A material row as typed (numbers are text, like the web editor).
class EstMaterialDraft {
  const EstMaterialDraft({this.name = '', this.qty = '', this.unit = 'nos', this.rate = ''});
  final String name;
  final String qty;
  final String unit;
  final String rate;
}

class EstContractDraft {
  const EstContractDraft({this.kind = 'labour', this.name = '', this.qty = '', this.amount = ''});
  final String kind;
  final String name;
  final String qty;
  final String amount;
}

/// The estimate editor's whole form as typed.
class EstimateDraft {
  const EstimateDraft({
    this.title = '',
    this.no = '',
    this.date = '',
    this.by = '',
    this.phone = '',
    this.clientName = '',
    this.clientPhone = '',
    this.notes = '',
    this.lump = '',
    this.mats = const [],
    this.cons = const [],
  });
  final String title;
  final String no;
  final String date;
  final String by;
  final String phone;
  final String clientName;
  final String clientPhone;
  final String notes;

  /// Fixed contract price text (contract sites only).
  final String lump;
  final List<EstMaterialDraft> mats;
  final List<EstContractDraft> cons;
}

/// web `numVal`: parsed number or null.
double? numVal(String v) {
  final x = parseNum(v);
  return x.isNaN ? null : x;
}

/// web `numBad`: text that is not empty but not a plain number.
bool numBad(String v) => jsTrim(v) != '' && parseNum(v).isNaN;

/// web `hasData(row)`: any field typed.
bool rowHasData(String name, String qty, String priceOrAmount) =>
    jsTrim(name).isNotEmpty || jsTrim(qty).isNotEmpty || jsTrim(priceOrAmount).isNotEmpty;

/// Live totals from what is typed so far (bad numbers count as empty).
EstTotals draftTotals(EstimateDraft d, {required bool isContract}) => estTotals(
      materials: d.mats.map((m) => EstMaterial(name: m.name, qty: numVal(m.qty), rate: numVal(m.rate))).toList(),
      contractItems: isContract ? d.cons.map((c) => EstContractItem(name: c.name, amount: numVal(c.amount))).toList() : const [],
      contractLump: isContract ? numVal(d.lump) : null,
    );

/// Validate and build the estimate to save (web `EstimateEditor.save`).
/// [existing] = the estimate being edited (keeps id / createdAt);
/// [allEstimates] = every saved estimate (for numbering and the 200 cap).
Result<Estimate> buildEstimate(
  EstimateDraft d, {
  required Site site,
  Estimate? existing,
  required List<Estimate> allEstimates,
  required String newId,
}) {
  final isContract = site.isContract;
  if (!dateOk(d.date)) return const Result.fail('Pick a date.');
  final mats = d.mats.where((m) => rowHasData(m.name, m.qty, m.rate)).toList();
  final cons = isContract ? d.cons.where((c) => rowHasData(c.name, c.qty, c.amount)).toList() : <EstContractDraft>[];
  if (mats.length + cons.length == 0) return const Result.fail('Add at least one item.');
  if (mats.any((r) => jsTrim(r.name).isEmpty) || cons.any((r) => jsTrim(r.name).isEmpty)) {
    return const Result.fail('Every row needs an item name.');
  }
  if (mats.any((m) => numBad(m.qty) || numBad(m.rate)) || cons.any((c) => numBad(c.qty) || numBad(c.amount)) || (isContract && numBad(d.lump))) {
    return const Result.fail('Quantity and money must be plain numbers (digits and one decimal point).');
  }
  if (existing == null && allEstimates.length >= Limits.estMax) {
    return const Result.fail('You already have 200 saved estimates. Delete some old ones first.');
  }
  final no = _cut(jsTrim(d.no), 30);
  return Result.ok(Estimate(
    id: existing != null ? existing.id : newId,
    siteId: site.id,
    no: no.isNotEmpty ? no : estNext(allEstimates),
    title: _cut(jsTrim(d.title), 80),
    date: d.date,
    preparedBy: _cut(jsTrim(d.by), 80),
    phone: _cut(jsTrim(d.phone), 20),
    clientName: _cut(jsTrim(d.clientName), 80),
    clientPhone: _cut(jsTrim(d.clientPhone), 20),
    notes: _cut(jsTrim(d.notes), 2000),
    materials: mats
        .map((m) => EstMaterial(name: _cut(jsTrim(m.name), 100), qty: numVal(m.qty), unit: _cut(jsTrim(m.unit), 20), rate: numVal(m.rate)))
        .toList(),
    contractItems: cons
        .map((c) => EstContractItem(kind: c.kind, name: _cut(jsTrim(c.name), 100), qty: numVal(c.qty), amount: numVal(c.amount)))
        .toList(),
    contractLump: isContract ? numVal(d.lump) : null,
    createdAt: existing != null ? (existing.createdAt.isNotEmpty ? existing.createdAt : todayStr()) : todayStr(),
  ));
}
