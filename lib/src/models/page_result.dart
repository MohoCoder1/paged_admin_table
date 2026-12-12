import 'package:flutter/foundation.dart';

/// One page of rows returned by the backend.
///
/// Give [totalCount] when the API knows it: the table then shows numbered
/// pages. Without it the table falls back to previous/next navigation and
/// uses [hasMore] (or, if that is null too, whether the page came back full).
@immutable
class PageResult<T> {
  /// Creates a page result.
  const PageResult({required this.items, this.totalCount, this.hasMore})
      : assert(totalCount == null || totalCount >= 0);

  /// An empty page.
  const PageResult.empty()
      : items = const [],
        totalCount = 0,
        hasMore = false;

  /// The rows of this page.
  final List<T> items;

  /// Total number of rows across all pages, if known.
  final int? totalCount;

  /// Whether more pages exist, if the API says so explicitly.
  final bool? hasMore;
}
