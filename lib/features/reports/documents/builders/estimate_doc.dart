import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/amount_words.dart';
import '../../../../core/utils/number_format.dart';
import '../../../../domain/estimates.dart';
import '../../../estimates/viewmodel/estimate_data.dart';
import '../../../../data/models/business_details.dart';
import '../doc_model.dart';
import '../doc_number.dart';
import 'common.dart';

/// QUOTATION / ESTIMATE: client, site, materials, contract items, totals,
/// amount in words, notes / terms and signatures.
DocModel buildEstimateDoc(EstimateData d, BusinessDetails business, {String? today}) {
  final e = d.estimate;
  final T = d.totals;
  final date = estimateShownDate(e);
  final number = e.no.isNotEmpty ? e.no : docNumber('EST', date, e.id);

  final blocks = <DocBlock>[
    DocParties([
      DocField(t('Client'), joinNonEmpty([e.clientName, e.clientPhone], '\n')),
      DocField(t('Site'), d.siteName),
      DocField(t('Prepared by'), joinNonEmpty([e.preparedBy, e.phone.isNotEmpty ? t('Phone: {v}', {'v': e.phone}) : null], '\n')),
    ], columns: 3),
    if (e.materials.isNotEmpty) ...[
      DocHeading(t('Materials')),
      DocTable(
        columns: [
          const DocColumn('#', flex: .45),
          DocColumn(t('Item'), flex: 3.6),
          DocColumn(t('Qty'), flex: 1.3, align: DocAlign.right),
          DocColumn(t('Rate'), flex: 1.3, align: DocAlign.right),
          DocColumn(t('Amount'), flex: 1.5, align: DocAlign.right),
        ],
        rows: [
          for (var i = 0; i < e.materials.length; i++)
            [
              DocCell('${i + 1}', tone: DocTone.muted),
              DocCell(e.materials[i].name),
              DocCell(e.materials[i].qty == null ? '—' : '${estQty(e.materials[i].qty!)}${e.materials[i].unit.isNotEmpty ? ' ${unitLabel(e.materials[i].unit)}' : ''}'),
              DocCell(e.materials[i].rate == null ? '—' : estMoney(e.materials[i].rate!)),
              DocCell(e.materials[i].amount == null ? '—' : estMoney(e.materials[i].amount!), bold: e.materials[i].amount != null),
            ],
        ],
        footer: e.materials.any((m) => m.amount != null) ? [const DocCell(''), DocCell(t('Materials total'), bold: true), const DocCell(''), const DocCell(''), DocCell(estMoney(T.materials), bold: true)] : null,
      ),
    ],
    if (T.hasContract) ...[
      DocHeading(t('Contract estimate')),
      DocTable(
        columns: [
          const DocColumn('#', flex: .45),
          DocColumn(t('Type'), flex: 1.4),
          DocColumn(t('Description'), flex: 3.2),
          DocColumn(t('Qty'), flex: 1, align: DocAlign.right),
          DocColumn(t('Amount'), flex: 1.6, align: DocAlign.right),
        ],
        rows: [
          for (var i = 0; i < e.contractItems.length; i++)
            [
              DocCell('${i + 1}', tone: DocTone.muted),
              DocCell(estKindLabel(e.contractItems[i].kind), tone: DocTone.muted),
              DocCell(e.contractItems[i].name),
              DocCell(e.contractItems[i].qty == null ? '—' : estQty(e.contractItems[i].qty!)),
              DocCell(e.contractItems[i].amount == null ? '—' : estMoney(e.contractItems[i].amount!), bold: e.contractItems[i].amount != null),
            ],
        ],
        footer: T.hasFixedPrice || e.contractItems.any((c) => c.amount != null)
            ? [const DocCell(''), const DocCell(''), DocCell(T.hasFixedPrice ? t('Contract total (fixed price)') : t('Contract total'), bold: true), const DocCell(''), DocCell(estMoney(T.contract), bold: true)]
            : null,
      ),
    ],
    if (d.anyPrice) ...[
      DocTotals([
        if (e.materials.any((m) => m.amount != null)) DocField(t('Materials total'), estMoney(T.materials)),
        if (T.hasContract) DocField(T.hasFixedPrice ? t('Contract total (fixed price)') : t('Contract total'), estMoney(T.contract)),
        DocField(t('Grand total'), estMoney(T.grand), bold: true),
      ]),
      DocAmountWords(t('Amount in words'), amountInWords(T.grand)),
    ],
    if (T.unpriced > 0 && d.anyPrice) DocParagraph(unpricedText(T.unpriced), tone: DocTone.muted),
    if (e.notes.trim().isNotEmpty) DocNotes(t('Notes / terms'), e.notes.split('\n').where((x) => x.trim().isNotEmpty).toList()),
    DocSignatures([t('Prepared by'), t('Accepted by (client)')], names: [e.preparedBy, e.clientName]),
  ];

  return makeDoc(
    kind: 'quotation',
    title: e.title.isNotEmpty ? e.title : t('Estimate'),
    number: number,
    date: date,
    business: business,
    blocks: blocks,
    fileStem: d.fileName,
    today: today,
  );
}
