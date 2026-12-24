import '../../../core/l10n/l10n.dart';
import '../../../core/utils/number_format.dart';
import '../../../data/models/money.dart';
import '../../../data/models/site.dart';
import '../../../domain/filters.dart';
import '../../../domain/suppliers.dart';

/// Confirm-dialog wording of the site pages (web strings, English keys).
class SiteTexts {
  SiteTexts._();

  static String deleteReceiptMain(SiteReceipt r, Site site) => t('{amt} received on {date}{note} will be deleted from "{name}".', {
    'amt': inr(r.amount),
    'date': fmtDate(r.date),
    'note': r.note.isNotEmpty ? ' (${r.note})' : '',
    'name': site.name,
  });

  static String deleteReceiptDetail(SiteReceipt r) =>
      '${r.isExtra ? t('"To recover" goes up by this amount.') : t('The contract balance / profit changes accordingly.')} ${t('This cannot be undone.')}';

  static String deleteExpenseMain(Expense x, Site site) => t('{cat} {amt} on {date}{note} will be deleted from "{name}".', {
    'cat': catLabel(x.category),
    'amt': inr(x.amount),
    'date': fmtDate(x.date),
    'note': x.note.isNotEmpty ? ' (${x.note})' : '',
    'name': site.name,
  });

  static String deleteExpenseDetail(Expense x) =>
      '${x.billable ? t('Site cost and "To recover" drop accordingly.') : t('Site cost drops accordingly.')}'
      '${expPay(x) == 'credit' ? ' ${t('This was bought on credit from {sup}, so what you owe {sup} goes down by {amt}.', {'sup': x.supplier, 'amt': inr(x.amount)})}' : ''}'
      ' ${t('This cannot be undone.')}';

  static String toggleTitle(Expense x) => x.billable ? t('Change to Our cost?') : t('Change to Recover?');
  static String toggleLabel(Expense x) => x.billable ? t('Change to Our cost') : t('Change to Recover');
  static String toggleMain(Expense x) => x.billable
      ? t('{cat} {amt} ({date}) will be marked as Our cost.', {'cat': catLabel(x.category), 'amt': inr(x.amount), 'date': fmtDate(x.date)})
      : t('{cat} {amt} ({date}) will be marked as Recover (charged to the client).', {'cat': catLabel(x.category), 'amt': inr(x.amount), 'date': fmtDate(x.date)});
  static String toggleDetail(Expense x) => x.billable ? t('"To recover" goes down by this amount.') : t('"To recover" goes up by this amount until the client pays it back.');

  static String reopenBody(Site s) => t('"{name}" will be set back to Active and can take new attendance again.', {'name': s.name});
}
