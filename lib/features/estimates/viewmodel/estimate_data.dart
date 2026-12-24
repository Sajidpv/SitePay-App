import 'package:equatable/equatable.dart';

import '../../../core/utils/collections.dart';
import '../../../data/models/estimate.dart';
import '../../../data/models/site.dart';
import '../../../domain/estimates.dart';

/// Totals of an estimate as plain values (domain `estimateTotals`).
class EstTotalsData extends Equatable {
  const EstTotalsData({
    required this.materials,
    required this.unpricedMaterials,
    required this.contractRows,
    required this.unpricedContract,
    required this.hasFixedPrice,
    required this.contract,
    required this.grand,
    required this.hasContract,
  });
  final double materials;
  final int unpricedMaterials;
  final double contractRows;
  final int unpricedContract;
  final bool hasFixedPrice;
  final double contract;
  final double grand;
  final bool hasContract;

  int get unpriced => unpricedMaterials + unpricedContract;

  factory EstTotalsData.of(EstTotals t) => EstTotalsData(
    materials: t.mat,
    unpricedMaterials: t.matUn,
    contractRows: t.contractRows,
    unpricedContract: t.conUn,
    hasFixedPrice: t.hasLump,
    contract: t.contract,
    grand: t.grand,
    hasContract: t.hasContract,
  );

  @override
  List<Object?> get props => [materials, unpricedMaterials, contractRows, unpricedContract, hasFixedPrice, contract, grand, hasContract];
}

/// Everything the estimate document shows (and the PDF renderer prints):
/// the stored [estimate], its [site], the [totals] and whether any row has a
/// price.
///
/// `DOC-HOOK`: the Reports agent renders this model to PDF through
/// [EstimatePdf.handler]; on screen the same object feeds the formal layout
/// and the WhatsApp / Copy text ([buildEstimateText]).
class EstimateData extends Equatable {
  const EstimateData({required this.estimate, required this.site, required this.totals, required this.anyPrice});
  final Estimate estimate;
  final Site? site;
  final EstTotalsData totals;
  final bool anyPrice;

  String get siteName => site?.name ?? '';

  /// File name stem of the PDF (`estimate-EST-0001`).
  String get fileName => 'estimate-${estimate.no.isNotEmpty ? estimate.no : 'quote'}';

  factory EstimateData.of(Estimate e, Site? site) => EstimateData(estimate: e, site: site, totals: EstTotalsData.of(estimateTotals(e)), anyPrice: estAnyPrice(e));

  @override
  List<Object?> get props => [estimate, site, totals, anyPrice];
}

/// WhatsApp / Copy text: identical to the web `estText` (the domain function is
/// golden-tested against the web app in `golden_domain_test`).
String buildEstimateText(EstimateData d) => estText(d.estimate, d.site);

/// DOC-HOOK: set by the Reports agent to render [EstimateData] as a PDF (return
/// false when nothing was produced). Until then the PDF button says so.
class EstimatePdf {
  EstimatePdf._();
  static Future<bool> Function(EstimateData data)? handler;

  /// Print dialog variant of [handler].
  static Future<bool> Function(EstimateData data)? printHandler;
}

/// Newest first: by `createdAt`, later-added first among equals (web `EstimatesScreen`).
List<Estimate> newestFirst(Iterable<Estimate> list) => sortedStable(list.toList().reversed, (a, b) => b.createdAt.compareTo(a.createdAt));

/// Display date of an estimate (date, else created day).
String estimateShownDate(Estimate e) => e.date.isNotEmpty ? e.date : e.createdAt;
