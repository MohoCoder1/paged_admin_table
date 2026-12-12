/// Computes the page buttons to show for [current] of [total] pages.
///
/// The first and last pages are always shown, plus [siblings] pages on each
/// side of [current]. A `null` entry marks a gap that should be drawn as an
/// ellipsis. A gap of exactly one page is filled with that page instead.
///
/// ```dart
/// pageWindow(current: 6, total: 20); // [1, null, 5, 6, 7, null, 20]
/// ```
List<int?> pageWindow({
  required int current,
  required int total,
  int siblings = 1,
}) {
  assert(siblings >= 0);
  if (total <= 0) return const [];
  final page = current.clamp(1, total);
  final pages = <int>{1, total};
  for (var p = page - siblings; p <= page + siblings; p++) {
    if (p >= 1 && p <= total) pages.add(p);
  }
  final sorted = pages.toList()..sort();
  final result = <int?>[];
  for (var i = 0; i < sorted.length; i++) {
    if (i > 0) {
      final gap = sorted[i] - sorted[i - 1];
      if (gap == 2) {
        result.add(sorted[i] - 1);
      } else if (gap > 2) {
        result.add(null);
      }
    }
    result.add(sorted[i]);
  }
  return result;
}
