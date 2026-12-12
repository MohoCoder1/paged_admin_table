import 'package:flutter/foundation.dart';

import '../models/page_request.dart';

/// Where the current page is in its lifecycle.
enum PagedTableStatus {
  /// Nothing has been requested yet.
  idle,

  /// A page is being fetched. [PagedTableState.items] may still hold the
  /// previous page so the UI can keep showing it.
  loading,

  /// The current page loaded successfully.
  success,

  /// The last fetch failed. See [PagedTableState.error].
  failure,
}

/// An immutable snapshot of a [PagedTableController].
@immutable
class PagedTableState<T> {
  /// Creates a state snapshot.
  const PagedTableState({
    this.status = PagedTableStatus.idle,
    this.items = const [],
    this.page = 1,
    this.pageSize = 20,
    this.totalCount,
    this.hasMore = false,
    this.search = '',
    this.filters = const {},
    this.sort,
    this.error,
    this.stackTrace,
  });

  /// The lifecycle status.
  final PagedTableStatus status;

  /// Rows of the current page.
  final List<T> items;

  /// The current page, 1-based.
  final int page;

  /// Rows per page.
  final int pageSize;

  /// Total rows across all pages, if the backend reported it.
  final int? totalCount;

  /// Whether a next page exists.
  final bool hasMore;

  /// Applied search text.
  final String search;

  /// Applied filters keyed by filter id.
  final Map<String, Object> filters;

  /// Applied sort.
  final TableSort? sort;

  /// The error of the last failed fetch.
  final Object? error;

  /// The stack trace of [error].
  final StackTrace? stackTrace;

  /// Total number of pages, or null when [totalCount] is unknown.
  int? get totalPages {
    final total = totalCount;
    if (total == null) return null;
    if (total == 0) return 1;
    return (total + pageSize - 1) ~/ pageSize;
  }

  /// Whether a fetch is running.
  bool get isLoading => status == PagedTableStatus.loading;

  /// Whether the last fetch failed.
  bool get hasError => status == PagedTableStatus.failure;

  /// Whether a previous page exists.
  bool get hasPrevious => page > 1;

  /// Whether the table loaded and has no rows.
  bool get isEmpty => status == PagedTableStatus.success && items.isEmpty;

  /// The number of active filters plus one for a search text.
  int get activeQueryCount => filters.length + (search.isEmpty ? 0 : 1);

  /// The request that produced (or will produce) this state.
  PageRequest get request => PageRequest(
        page: page,
        pageSize: pageSize,
        search: search,
        filters: filters,
        sort: sort,
      );

  /// Returns a copy with the given fields replaced.
  ///
  /// [error] and [stackTrace] are cleared unless passed again, because they
  /// only describe the latest failure.
  PagedTableState<T> copyWith({
    PagedTableStatus? status,
    List<T>? items,
    int? page,
    int? pageSize,
    int? Function()? totalCount,
    bool? hasMore,
    String? search,
    Map<String, Object>? filters,
    TableSort? Function()? sort,
    Object? error,
    StackTrace? stackTrace,
  }) {
    return PagedTableState<T>(
      status: status ?? this.status,
      items: items ?? this.items,
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
      totalCount: totalCount != null ? totalCount() : this.totalCount,
      hasMore: hasMore ?? this.hasMore,
      search: search ?? this.search,
      filters: filters ?? this.filters,
      sort: sort != null ? sort() : this.sort,
      error: error,
      stackTrace: stackTrace,
    );
  }
}
