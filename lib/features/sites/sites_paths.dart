import '../../core/routing/routes.dart';

/// Edit / locked-site variants of the sheet URLs (the shared `Routes` builders
/// only know `?siteId=`).
String receiptSheetPath({String? siteId, String? receiptId, bool lock = false}) {
  final q = {if (siteId != null && siteId.isNotEmpty) 'siteId': siteId, 'receiptId': ?receiptId, if (lock) 'lock': '1'};
  return q.isEmpty ? Routes.addReceiptPath : Uri(path: Routes.addReceiptPath, queryParameters: q).toString();
}

String expenseSheetPath({String? siteId, String? expenseId, bool lock = false}) {
  final q = {if (siteId != null && siteId.isNotEmpty) 'siteId': siteId, 'expenseId': ?expenseId, if (lock) 'lock': '1'};
  return q.isEmpty ? Routes.addExpensePath : Uri(path: Routes.addExpensePath, queryParameters: q).toString();
}
