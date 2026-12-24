import 'package:collection/collection.dart';

/// Stable sort (JS `Array#sort` is stable; Dart's `List.sort` is not).
List<T> sortedStable<T>(Iterable<T> items, int Function(T a, T b) compare) {
  final l = items.toList();
  mergeSort<T>(l, compare: compare);
  return l;
}

/// Compare numbers like `a - b` in a JS comparator: returns -1/0/1.
int cmpNum(num a, num b) => a < b ? -1 : (a > b ? 1 : 0);

/// Insertion-ordered "group by" helper.
Map<K, List<V>> groupInOrder<K, V>(Iterable<V> items, K Function(V) key) {
  final m = <K, List<V>>{};
  for (final x in items) {
    (m[key(x)] ??= <V>[]).add(x);
  }
  return m;
}
