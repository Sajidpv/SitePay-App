/// Date helpers: identical to the web `dstr/todayStr/parseDate/addDays/dateOk`.
/// All dates are local-calendar `YYYY-MM-DD` strings.
library;

/// Injectable clock so tests (and golden fixtures) can pin "today".
class AppClock {
  AppClock._();

  /// Override in tests: `AppClock.now = () => DateTime(2026, 12, 20, 10);`
  static DateTime Function() now = DateTime.now;
}

String pad2(int n) => n.toString().padLeft(2, '0');

String dstr(DateTime d) => '${d.year}-${pad2(d.month)}-${pad2(d.day)}';

/// Local-time "today" as `YYYY-MM-DD`.
String todayStr() => dstr(AppClock.now());

/// Parses `YYYY-MM-DD` like the web `parseDate` (local midnight).
/// Invalid input yields an "invalid" marker via [parseDateOrNull].
DateTime parseDate(String s) {
  final p = s.split('-').map((e) => int.tryParse(e) ?? 0).toList();
  while (p.length < 3) {
    p.add(0);
  }
  return DateTime(p[0], p[1], p[2]);
}

String addDays(String s, int n) {
  final d = parseDate(s);
  return dstr(DateTime(d.year, d.month, d.day + n));
}

/// JS `Date#getDay()`: Sunday = 0 ... Saturday = 6.
int jsWeekday(DateTime d) => d.weekday % 7;

final RegExp _dateRe = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// A real calendar date YYYY-MM-DD (year 2000-2100; 2026-02-30 is rejected).
bool dateOk(Object? x) {
  if (x is! String || !_dateRe.hasMatch(x)) return false;
  final y = int.parse(x.substring(0, 4));
  final m = int.parse(x.substring(5, 7));
  final d = int.parse(x.substring(8, 10));
  if (y < 2000 || y > 2100 || m < 1 || m > 12 || d < 1 || d > 31) return false;
  final dt = DateTime(y, m, d);
  return dt.year == y && dt.month == m && dt.day == d;
}
