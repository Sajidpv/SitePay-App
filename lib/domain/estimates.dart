/// Estimate (quotation) maths and text (web `estTotals`, `estNext`, `estText`).
/// Estimates never take part in any accounting figure.
library;

import '../core/l10n/l10n.dart';
import '../core/utils/js_compat.dart';
import '../core/utils/number_format.dart';
import '../data/models/estimate.dart';
import '../data/models/site.dart';

class EstTotals {
  const EstTotals({
    required this.mat,
    required this.matUn,
    required this.contractRows,
    required this.conUn,
    required this.hasLump,
    required this.contract,
    required this.grand,
    required this.hasContract,
  });
  final double mat;

  /// Material rows without a price.
  final int matUn;
  final double contractRows;

  /// Contract rows without a price (0 when a fixed price is set).
  final int conUn;
  final bool hasLump;
  final double contract;
  final double grand;
  final bool hasContract;
}

/// Only rows that have a price are added; the rest are listed but not counted.
EstTotals estTotals({
  required List<EstMaterial> materials,
  required List<EstContractItem> contractItems,
  double? contractLump,
}) {
  var mat = 0.0, rows = 0.0;
  var matUn = 0, conUn = 0;
  for (final m in materials) {
    final a = m.amount;
    if (a == null) {
      matUn++;
    } else {
      mat += a;
    }
  }
  for (final c in contractItems) {
    if (c.amount == null) {
      conUn++;
    } else {
      rows += c.amount!;
    }
  }
  final hasLump = contractLump != null;
  final contract = r2(hasLump ? contractLump : rows);
  return EstTotals(
    mat: r2(mat),
    matUn: matUn,
    contractRows: r2(rows),
    conUn: hasLump ? 0 : conUn,
    hasLump: hasLump,
    contract: contract,
    grand: r2(mat + contract),
    hasContract: contractItems.isNotEmpty || hasLump,
  );
}

EstTotals estimateTotals(Estimate e) =>
    estTotals(materials: e.materials, contractItems: e.contractItems, contractLump: e.contractLump);

bool estAnyPrice(Estimate e) =>
    e.materials.any((m) => m.amount != null) || e.contractLump != null || e.contractItems.any((c) => c.amount != null);

final RegExp _estNoRe = RegExp(r'^EST-(\d{1,9})$', caseSensitive: false);

/// Next estimate number: `EST-0001`, `EST-0002`, ... (max existing + 1).
String estNext(Iterable<Estimate> list) {
  var m = 0;
  for (final e in list) {
    final x = _estNoRe.firstMatch(e.no);
    if (x != null) {
      final n = int.parse(x.group(1)!);
      if (n > m) m = n;
    }
  }
  return 'EST-${(m + 1).toString().padLeft(4, '0')}';
}

String unpricedText(int n) => n == 1
    ? t('1 item has no price yet and is not added to the total.')
    : t('{n} items have no price yet and are not added to the total.', {'n': n});

const List<String> estUnits = ['nos', 'kg', 'bag', 'ton', 'm', 'sq ft', 'cu ft', 'load', 'litre', 'box'];
const Map<String, String> estKindLabelEn = {'labour': 'Labour charge', 'work': 'Work item', 'other': 'Other'};

String unitLabel(String u) => estUnits.contains(u) ? t(u) : u;
String estKindLabel(String k) => t(estKindLabelEn[k] ?? 'Other');

/// Plain text of an estimate (WhatsApp / Copy).
String estText(Estimate e, Site? site) {
  final T = estimateTotals(e);
  final L = <String>[];
  L.add((e.title.isNotEmpty ? e.title : t('Estimate')) + (e.no.isNotEmpty ? ' · ${e.no}' : ''));
  if (e.date.isNotEmpty) L.add(t('Date: {v}', {'v': fmtDate(e.date)}));
  if (e.preparedBy.isNotEmpty) L.add(t('Prepared by: {v}', {'v': e.preparedBy}));
  if (e.phone.isNotEmpty) L.add(t('Phone: {v}', {'v': e.phone}));
  L.add(t('Site: {v}', {'v': site != null ? site.name : ''}));
  if (e.clientName.isNotEmpty) L.add(t('Client: {v}', {'v': e.clientName}));
  if (e.clientPhone.isNotEmpty) L.add(t('Client phone: {v}', {'v': e.clientPhone}));
  if (e.materials.isNotEmpty) {
    L.add('');
    L.add('${t('Materials')}:');
    for (var i = 0; i < e.materials.length; i++) {
      final m = e.materials[i];
      final a = m.amount;
      L.add('${i + 1}. ${m.name}'
          '${m.qty != null ? ' – ${estQty(m.qty!)}${m.unit.isNotEmpty ? ' ${unitLabel(m.unit)}' : ''}' : ''}'
          '${m.rate != null ? ' × ${estMoney(m.rate!)}' : ''}'
          '${a != null ? ' = ${estMoney(a)}' : ''}');
    }
    if (e.materials.any((m) => m.amount != null)) L.add('${t('Materials total')}: ${estMoney(T.mat)}');
  }
  if (T.hasContract) {
    L.add('');
    L.add('${t('Contract estimate')}:');
    for (var i = 0; i < e.contractItems.length; i++) {
      final c = e.contractItems[i];
      L.add('${i + 1}. ${estKindLabel(c.kind)} – ${c.name}'
          '${c.qty != null ? ' (${estQty(c.qty!)})' : ''}'
          '${c.amount != null ? ': ${estMoney(c.amount!)}' : ''}');
    }
    if (T.hasLump) {
      L.add('${t('Contract total (fixed price)')}: ${estMoney(T.contract)}');
    } else if (e.contractItems.any((c) => c.amount != null)) {
      L.add('${t('Contract total')}: ${estMoney(T.contract)}');
    }
  }
  final any = estAnyPrice(e);
  if (any) {
    L.add('');
    L.add('${t('Grand total')}: ${estMoney(T.grand)}');
  }
  if (T.matUn + T.conUn > 0 && any) L.add(unpricedText(T.matUn + T.conUn));
  if (e.notes.isNotEmpty) {
    L.add('');
    L.add('${t('Notes / terms')}:');
    L.add(e.notes);
  }
  return L.join('\n');
}
