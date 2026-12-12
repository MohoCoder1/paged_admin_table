import 'package:flutter/foundation.dart';

/// Sort direction for a server-side sort.
enum SortDirection {
  /// Smallest first.
  ascending,

  /// Largest first.
  descending,
}

/// A column sort applied to the query.
@immutable
class TableSort {
  /// Creates a sort on [columnId] in [direction].
  const TableSort(this.columnId, [this.direction = SortDirection.ascending]);

  /// The [TableColumn.id] being sorted.
  final String columnId;

  /// The sort direction.
  final SortDirection direction;

  /// Whether the sort is ascending.
  bool get ascending => direction == SortDirection.ascending;

  /// Returns the same column sorted the other way.
  TableSort toggled() => TableSort(
        columnId,
        ascending ? SortDirection.descending : SortDirection.ascending,
      );

  @override
  bool operator ==(Object other) =>
      other is TableSort &&
      other.columnId == columnId &&
      other.direction == direction;

  @override
  int get hashCode => Object.hash(columnId, direction);

  @override
  String toString() => 'TableSort($columnId, ${direction.name})';
}

/// Everything a backend needs to return one page.
///
/// Pages are 1-based.
@immutable
class PageRequest {
  /// Creates a page request.
  const PageRequest({
    required this.page,
    required this.pageSize,
    this.search = '',
    this.filters = const {},
    this.sort,
  })  : assert(page >= 1, 'page is 1-based'),
        assert(pageSize > 0, 'pageSize must be positive');

  /// The requested page, starting from 1.
  final int page;

  /// Number of rows per page.
  final int pageSize;

  /// The search text, already trimmed. Empty when there is no search.
  final String search;

  /// Active filter values keyed by [TableFilter.id]. Null values are never
  /// included.
  final Map<String, Object> filters;

  /// The active sort, if any.
  final TableSort? sort;

  /// Zero-based offset of the first row, handy for `LIMIT/OFFSET` APIs.
  int get offset => (page - 1) * pageSize;

  /// Whether a search text is set.
  bool get hasSearch => search.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is PageRequest &&
      other.page == page &&
      other.pageSize == pageSize &&
      other.search == search &&
      other.sort == sort &&
      mapEquals(other.filters, filters);

  @override
  int get hashCode => Object.hash(
        page,
        pageSize,
        search,
        sort,
        Object.hashAllUnordered(
          filters.entries.map((e) => Object.hash(e.key, e.value)),
        ),
      );

  @override
  String toString() => 'PageRequest(page: $page, pageSize: $pageSize, '
      'search: "$search", filters: $filters, sort: $sort)';
}
