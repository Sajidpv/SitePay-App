import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/amount_words.dart';
import '../../../../core/utils/number_format.dart';
import '../../../../domain/history.dart';
import '../../../../domain/wages.dart';
import '../../../pay/pay_documents.dart';
import '../../../../data/models/business_details.dart';
import '../doc_model.dart';
import '../doc_number.dart';
import 'common.dart';

/// One-page compact receipt / voucher: wage payment receipt, supplier payment
/// voucher or "Receipt" for money received from a client.
DocModel buildReceiptDoc(PaymentReceiptData d, BusinessDetails business, {String? today}) {
  final r = d.row;
  final date = d.date;
  late final String title, prefix, kind, paid, receivedBy;
  switch (d.kind) {
    case HistKind.wage:
      title = t('Payment receipt');
      prefix = 'WPR';
      kind = 'wage-receipt';
      receivedBy = r.name;
    case HistKind.sup:
      title = t('Payment voucher');
      prefix = 'SPV';
      kind = 'supplier-voucher';
      receivedBy = r.name;
    case HistKind.recv:
      title = t('Receipt');
      prefix = 'RCP';
      kind = 'client-receipt';
      receivedBy = '';
  }
  paid = inr(d.amount);
  final p = r.payout;
  final parties = <DocField>[
    DocField(switch (d.kind) {
      HistKind.wage => t('Paid to (employee)'),
      HistKind.sup => t('Paid to (supplier)'),
      HistKind.recv => t('Received from'),
    }, d.kind == HistKind.recv ? (d.clientName.isNotEmpty ? d.clientName : r.name) : r.name),
    if (d.kind == HistKind.recv) DocField(t('Site'), r.name),
    DocField(t('Type'), d.typeLabel()),
    if (d.kind == HistKind.wage && p != null && !p.isBonusOnly) DocField(t('Period'), '${fmtDate(p.from)} – ${fmtDate(p.to)}\n${dayText(p.days)}'),
  ];
  final lines = <DocField>[];
  if (d.kind == HistKind.wage && p != null && !p.isBonusOnly) {
    if (p.due != p.total) lines.add(DocField(t('Wages for the period'), inr(p.total)));
    lines.add(DocField(t('Total due'), inr(p.due)));
    if (p.bonus > 0) lines.add(DocField(t('Wages paid'), inr(p.amount)));
  }
  if (p != null && p.bonus > 0) lines.add(DocField(p.bonusNote.isEmpty ? t('Bonus') : '${t('Bonus')} (${p.bonusNote})', inr(p.bonus)));
  lines.add(DocField(d.amountLabel(), paid, bold: true));
  if (d.kind == HistKind.wage && p != null && !p.isBonusOnly) {
    lines.add(
      DocField(
        p.carry > 0
            ? t('Balance left')
            : p.carry < 0
            ? t('Extra paid (advance)')
            : t('Balance'),
        p.carry == 0 ? t('Fully paid') : inr(p.carry.abs()),
        tone: p.carry > 0 ? DocTone.warn : DocTone.normal,
      ),
    );
  }
  if (d.kind == HistKind.sup && d.supStill != null) {
    final s = d.supStill!, a = d.supAdvance ?? 0;
    lines.add(
      DocField(
        s > 0
            ? t('Still to pay now')
            : a > 0
            ? t('Advance paid')
            : t('Balance'),
        s > 0
            ? inr(s)
            : a > 0
            ? inr(a)
            : t('Settled'),
        tone: s > 0 ? DocTone.warn : DocTone.normal,
      ),
    );
  }
  if (d.kind == HistKind.recv && d.contractValue != null) {
    lines.add(DocField(t('Contract value'), inr(d.contractValue!)));
    lines.add(DocField(t('Contract balance after this receipt'), inr(d.contractBalanceAfter ?? 0), tone: (d.contractBalanceAfter ?? 0) > 0 ? DocTone.warn : DocTone.normal));
  }
  // the amount paid/received is the bold line; the lines after it are plain
  final totals = [for (final l in lines) l];
  return makeDoc(
    kind: kind,
    title: title,
    number: docNumber(prefix, date, r.id),
    date: date,
    business: business,
    compact: true,
    today: d.generatedOn,
    fileStem: '${kind == 'wage-receipt' ? 'receipt' : kind == 'supplier-voucher' ? 'voucher' : 'receipt'}-${safeFileName(r.name)}',
    blocks: [
      DocParties(parties, columns: 2),
      DocTotals(totals),
      DocAmountWords(t('Amount in words'), amountInWords(d.amount)),
      if (d.note.isNotEmpty) DocNotes(t('Note'), [d.note]),
      DocSignatures(
        d.kind == HistKind.recv ? [t('Received by'), t('Client signature')] : [t('Paid by'), t('Received by')],
        names: d.kind == HistKind.recv ? [business.name, d.clientName] : ['', receivedBy],
      ),
    ],
  );
}
