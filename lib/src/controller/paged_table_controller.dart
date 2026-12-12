import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/page_request.dart';
import '../models/page_result.dart';
import 'paged_table_state.dart';

/// Loads one page from the backend.
typedef PageFetcher<T> = Future<PageResult<T>> Function(PageRequest request);

/// Headless controller for a server-side paginated table.
///
/// It owns paging, per-page caching, debounced search, filters and sort, and
/// exposes everything as an immutable [PagedTableState] through
/// [ValueListenable]. It has no dependency on any state-management package,
/// so it can be wrapped by bloc, riverpod, provider or used directly.
///
/// ```dart
/// final controller = PagedTableController<User>(
///   fetcher: (request) => api.users(
///     page: request.page,
///     size: request.pageSize,
///     q: request.search,
///   ),
///   rowKey: (user) => user.id,
/// );
/// ```
class PagedTableController<T> extends ValueNotifier<PagedTableState<T>> {
  /// Creates a controller.
  ///
  /// [rowKey] is needed only for [updateItem]. Searches shorter than
  /// [searchMinLength] characters (but not empty) are ignored, which avoids
  /// hitting the server for every first keystroke.
  PagedTableController({
    required PageFetcher<T> fetcher,
    int pageSize = 20,
    this.cachePages = true,
    this.rowKey,
    this.searchDebounce = const Duration(milliseconds: 500),
    this.searchMinLength = 0,
    String initialSearch = '',
    Map<String, Object> initialFilters = const {},
    TableSort? initialSort,
  })  : _fetcher = fetcher,
        assert(pageSize > 0, 'pageSize must be positive'),
        assert(searchMinLength >= 0),
        super(PagedTableState<T>(
          pageSize: pageSize,
          search: initialSearch.trim(),
          filters: Map.unmodifiable(initialFilters),
          sort: initialSort,
        ));

  PageFetcher<T> _fetcher;

  /// Whether visited pages are kept and shown again without a new request.
  /// The cache is dropped whenever search, filters, sort or page size change.
  final bool cachePages;

  /// Returns a stable identity for a row. Used by [updateItem].
  final Object? Function(T row)? rowKey;

  /// Delay before a typed search is sent. See [setSearch].
  final Duration searchDebounce;

  /// Minimum length of a non-empty search before it is sent.
  final int searchMinLength;

  final Map<int, PageResult<T>> _cache = {};
  Timer? _debounce;
  int _requestId = 0;
  bool _disposed = false;

  /// Replaces the fetcher, for example when the endpoint depends on a
  /// parent widget's input. Clears the cache but does not refetch.
  set fetcher(PageFetcher<T> fetcher) {
    _fetcher = fetcher;
    _cache.clear();
  }

  /// Pages currently cached, for debugging and tests.
  @visibleForTesting
  Iterable<int> get cachedPages => _cache.keys;

  /// Loads the first page if nothing has been loaded yet.
  Future<void> ensureLoaded() async {
    if (value.status == PagedTableStatus.idle) await _load(value.page);
  }

  /// Loads [page]. Pages outside the known range are clamped.
  Future<void> goToPage(int page) {
    final totalPages = value.totalPages;
    var target = page < 1 ? 1 : page;
    if (totalPages != null && target > totalPages) target = totalPages;
    if (totalPages == null && target > value.page && !value.hasMore) {
      return Future.value();
    }
    if (target == value.page && value.status == PagedTableStatus.success) {
      return Future.value();
    }
    return _load(target);
  }

  /// Loads the next page, if there is one.
  Future<void> nextPage() =>
      value.hasMore ? _load(value.page + 1) : Future.value();

  /// Loads the previous page, if there is one.
  Future<void> previousPage() =>
      value.hasPrevious ? _load(value.page - 1) : Future.value();

  /// Refetches the current page.
  ///
  /// By default every cached page is dropped, because a write on the server
  /// can shift rows across pages. Pass `clearCache: false` to drop only the
  /// current one.
  Future<void> refresh({bool clearCache = true}) {
    if (clearCache) {
      _cache.clear();
    } else {
      _cache.remove(value.page);
    }
    return _load(value.page, force: true);
  }

  /// Sets the search text after [searchDebounce]. Call it from
  /// `TextField.onChanged`.
  void setSearch(String text) {
    _debounce?.cancel();
    final search = text.trim();
    if (search.isNotEmpty && search.length < searchMinLength) return;
    _debounce = Timer(searchDebounce, () => _applyQuery(search: search));
  }

  /// Sets the search text immediately. Call it from `TextField.onSubmitted`.
  Future<void> submitSearch(String text) {
    _debounce?.cancel();
    return _applyQuery(search: text.trim());
  }

  /// Sets one filter, or removes it when [filterValue] is null.
  Future<void> setFilter(String id, Object? filterValue) {
    final filters = Map<String, Object>.of(value.filters);
    if (filterValue == null) {
      filters.remove(id);
    } else {
      filters[id] = filterValue;
    }
    return _applyQuery(filters: filters);
  }

  /// Replaces every filter. Null values are dropped.
  Future<void> setFilters(Map<String, Object?> filters) => _applyQuery(
        filters: {
          for (final e in filters.entries)
            if (e.value != null) e.key: e.value!,
        },
      );

  /// Removes every filter, and the search text unless [keepSearch] is true.
  Future<void> clearFilters({bool keepSearch = false}) {
    _debounce?.cancel();
    return _applyQuery(
      filters: const {},
      search: keepSearch ? null : '',
    );
  }

  /// Sets or clears the sort.
  Future<void> setSort(TableSort? sort) => _applyQuery(sort: () => sort);

  /// Cycles a column through ascending, descending and no sort.
  Future<void> toggleSort(String columnId) {
    final current = value.sort;
    final TableSort? next;
    if (current == null || current.columnId != columnId) {
      next = TableSort(columnId);
    } else if (current.ascending) {
      next = current.toggled();
    } else {
      next = null;
    }
    return setSort(next);
  }

  /// Changes the page size and goes back to page 1.
  Future<void> setPageSize(int pageSize) {
    assert(pageSize > 0, 'pageSize must be positive');
    if (pageSize == value.pageSize) return Future.value();
    _cache.clear();
    value = value.copyWith(pageSize: pageSize, page: 1);
    return _load(1, force: true);
  }

  /// Replaces a row, matched by [rowKey], in the current page and in the
  /// cache, without a request. Use it after editing a row in a dialog.
  ///
  /// Returns whether a row was found.
  bool updateItem(T item) {
    final keyOf = rowKey;
    assert(keyOf != null, 'Pass rowKey to the controller to use updateItem');
    if (keyOf == null) return false;
    final key = keyOf(item);

    List<T>? replaced(List<T> rows) {
      final index = rows.indexWhere((r) => keyOf(r) == key);
      if (index == -1) return null;
      return List<T>.of(rows)..[index] = item;
    }

    for (final entry in _cache.entries.toList()) {
      final rows = replaced(entry.value.items);
      if (rows != null) {
        _cache[entry.key] = PageResult<T>(
          items: rows,
          totalCount: entry.value.totalCount,
          hasMore: entry.value.hasMore,
        );
      }
    }
    final rows = replaced(value.items);
    if (rows == null) return false;
    value = value.copyWith(items: rows, status: value.status);
    return true;
  }

  Future<void> _applyQuery({
    String? search,
    Map<String, Object>? filters,
    TableSort? Function()? sort,
  }) {
    final next = value.copyWith(
      search: search,
      filters: filters == null ? null : Map.unmodifiable(filters),
      sort: sort,
      page: 1,
    );
    final changed = next.search != value.search ||
        !mapEquals(next.filters, value.filters) ||
        next.sort != value.sort;
    if (!changed && value.status != PagedTableStatus.idle) {
      return Future.value();
    }
    _cache.clear();
    value = next.copyWith(status: value.status);
    return _load(1, force: true);
  }

  Future<void> _load(int page, {bool force = false}) async {
    if (_disposed) return;
    final cached = cachePages && !force ? _cache[page] : null;
    if (cached != null) {
      _requestId++; // a slower in-flight request must not win
      value = _stateFor(page, cached);
      return;
    }

    final id = ++_requestId;
    value = value.copyWith(status: PagedTableStatus.loading);
    final request = value.request.page == page
        ? value.request
        : PageRequest(
            page: page,
            pageSize: value.pageSize,
            search: value.search,
            filters: value.filters,
            sort: value.sort,
          );

    try {
      final result = await _fetcher(request);
      if (_disposed || id != _requestId) return;

      // Rows were deleted and this page no longer exists: step back.
      if (result.items.isEmpty && page > 1) {
        final total = result.totalCount;
        final last = total == null
            ? page - 1
            : (total == 0 ? 1 : (total + value.pageSize - 1) ~/ value.pageSize);
        if (last < page) {
          await _load(last, force: true);
          return;
        }
      }

      if (cachePages) _cache[page] = result;
      value = _stateFor(page, result);
    } catch (error, stackTrace) {
      if (_disposed || id != _requestId) return;
      value = value.copyWith(
        status: PagedTableStatus.failure,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  PagedTableState<T> _stateFor(int page, PageResult<T> result) {
    final total = result.totalCount;
    final totalPages = total == null
        ? null
        : (total == 0 ? 1 : (total + value.pageSize - 1) ~/ value.pageSize);
    final hasMore = result.hasMore ??
        (totalPages != null
            ? page < totalPages
            : result.items.length >= value.pageSize);
    return value.copyWith(
      status: PagedTableStatus.success,
      items: List.unmodifiable(result.items),
      page: page,
      totalCount: () => total,
      hasMore: hasMore,
    );
  }

  @override
  set value(PagedTableState<T> newValue) {
    if (_disposed) return;
    super.value = newValue;
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    _cache.clear();
    super.dispose();
  }
}
