import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paged_admin_table/paged_admin_table.dart';

import 'fake_backend.dart';

void main() {
  late FakeBackend backend;
  late PagedTableController<Person> controller;

  PagedTableController<Person> make({
    int pageSize = 10,
    bool cache = true,
    int searchMinLength = 0,
  }) =>
      PagedTableController<Person>(
        fetcher: backend.fetch,
        pageSize: pageSize,
        cachePages: cache,
        rowKey: (p) => p.id,
        searchMinLength: searchMinLength,
      );

  setUp(() {
    backend = FakeBackend();
    controller = make();
  });

  tearDown(() => controller.dispose());

  group('paging', () {
    test('loads the first page and computes totals', () async {
      expect(controller.value.status, PagedTableStatus.idle);
      await controller.ensureLoaded();
      final s = controller.value;
      expect(s.status, PagedTableStatus.success);
      expect(s.items.map((p) => p.id), List.generate(10, (i) => i + 1));
      expect(s.totalCount, 45);
      expect(s.totalPages, 5);
      expect(s.hasMore, isTrue);
      expect(s.hasPrevious, isFalse);
    });

    test('ensureLoaded does nothing once loaded', () async {
      await controller.ensureLoaded();
      await controller.ensureLoaded();
      expect(backend.requests, hasLength(1));
    });

    test('next, previous and goToPage', () async {
      await controller.ensureLoaded();
      await controller.nextPage();
      expect(controller.value.page, 2);
      expect(controller.value.items.first.id, 11);
      await controller.goToPage(5);
      expect(controller.value.items.map((p) => p.id), [41, 42, 43, 44, 45]);
      expect(controller.value.hasMore, isFalse);
      await controller.nextPage(); // no-op on last page
      expect(controller.value.page, 5);
      await controller.previousPage();
      expect(controller.value.page, 4);
    });

    test('goToPage clamps to the known range', () async {
      await controller.ensureLoaded();
      await controller.goToPage(99);
      expect(controller.value.page, 5);
      await controller.goToPage(-3);
      expect(controller.value.page, 1);
    });

    test('emits loading while fetching', () async {
      final statuses = <PagedTableStatus>[];
      controller.addListener(() => statuses.add(controller.value.status));
      await controller.ensureLoaded();
      expect(statuses, [PagedTableStatus.loading, PagedTableStatus.success]);
    });

    test('without totalCount, hasMore comes from a full page', () async {
      backend = FakeBackend(count: 20, reportTotal: false);
      controller = make();
      await controller.ensureLoaded();
      expect(controller.value.totalPages, isNull);
      expect(controller.value.hasMore, isTrue);
      await controller.nextPage();
      expect(controller.value.hasMore, isTrue); // page 2 is full
      await controller.nextPage();
      // Page 3 is empty, so the controller steps back to page 2.
      expect(controller.value.page, 2);
    });

    test('explicit PageResult.hasMore wins over inference', () async {
      controller = PagedTableController<Person>(
        fetcher: (r) async => const PageResult(
          items: [Person(1, 'a', 1)],
          hasMore: true,
        ),
        pageSize: 10,
      );
      await controller.ensureLoaded();
      expect(controller.value.hasMore, isTrue);
    });

    test('totalCount of zero gives one empty page', () async {
      backend = FakeBackend(count: 0);
      controller = make();
      await controller.ensureLoaded();
      expect(controller.value.isEmpty, isTrue);
      expect(controller.value.totalPages, 1);
      expect(controller.value.hasMore, isFalse);
    });

    test('setPageSize resets to page 1', () async {
      await controller.ensureLoaded();
      await controller.goToPage(3);
      await controller.setPageSize(25);
      expect(controller.value.page, 1);
      expect(controller.value.items, hasLength(25));
      expect(controller.value.totalPages, 2);
    });
  });

  group('cache', () {
    test('revisiting a page does not refetch', () async {
      await controller.ensureLoaded();
      await controller.nextPage();
      await controller.previousPage();
      expect(backend.requests.map((r) => r.page), [1, 2]);
      expect(controller.value.page, 1);
    });

    test('cache can be disabled', () async {
      controller = make(cache: false);
      await controller.ensureLoaded();
      await controller.nextPage();
      await controller.previousPage();
      expect(backend.requests.map((r) => r.page), [1, 2, 1]);
    });

    test('refresh drops the cache and refetches', () async {
      await controller.ensureLoaded();
      await controller.nextPage();
      backend.rows = [
        for (final p in backend.rows) p.id == 11 ? p.copyWith(name: 'X') : p,
      ];
      await controller.refresh();
      expect(controller.value.items.first.name, 'X');
      expect(controller.cachedPages, [2]);
    });

    test('refresh after deletions steps back to the last page', () async {
      await controller.ensureLoaded();
      await controller.goToPage(5);
      backend.rows = backend.rows.take(18).toList();
      await controller.refresh();
      expect(controller.value.page, 2);
      expect(controller.value.items.map((p) => p.id).last, 18);
    });
  });

  group('query', () {
    test('filters are sent and reset paging and cache', () async {
      await controller.ensureLoaded();
      await controller.goToPage(3);
      await controller.setFilter('minAge', 40);
      expect(controller.value.page, 1);
      expect(backend.requests.last.filters, {'minAge': 40});
      expect(controller.value.items.every((p) => p.age >= 40), isTrue);
      expect(controller.cachedPages, [1]);
      expect(controller.value.activeQueryCount, 1);
    });

    test('setting a filter to null removes it', () async {
      await controller.setFilter('minAge', 40);
      await controller.setFilter('minAge', null);
      expect(controller.value.filters, isEmpty);
      expect(backend.requests.last.filters, isEmpty);
    });

    test('setFilters drops nulls; an unchanged query does not refetch',
        () async {
      await controller.ensureLoaded();
      await controller.setFilters({'minAge': 30, 'x': null});
      expect(controller.value.filters, {'minAge': 30});
      final count = backend.requests.length;
      await controller.setFilters({'minAge': 30});
      expect(backend.requests, hasLength(count));
    });

    test('clearFilters clears search unless keepSearch', () async {
      await controller.submitSearch('1');
      await controller.setFilter('minAge', 30);
      await controller.clearFilters(keepSearch: true);
      expect(controller.value.search, '1');
      expect(controller.value.filters, isEmpty);
      await controller.clearFilters();
      expect(controller.value.search, '');
    });

    test('toggleSort cycles asc, desc, none', () async {
      await controller.toggleSort('age');
      expect(controller.value.sort, const TableSort('age'));
      await controller.toggleSort('age');
      expect(
        controller.value.sort,
        const TableSort('age', SortDirection.descending),
      );
      expect(controller.value.items.first.age, 49);
      await controller.toggleSort('age');
      expect(controller.value.sort, isNull);
      await controller.toggleSort('name');
      await controller.toggleSort('age');
      expect(controller.value.sort, const TableSort('age'));
    });

    test('setSearch is debounced and trims', () {
      fakeAsync((async) {
        controller.setSearch('Pers');
        controller.setSearch('Person 4 ');
        async.elapse(const Duration(milliseconds: 499));
        expect(backend.requests, isEmpty);
        async.elapse(const Duration(milliseconds: 1));
        async.flushMicrotasks();
        expect(backend.requests.single.search, 'Person 4');
        expect(controller.value.search, 'Person 4');
      });
    });

    test('short searches are ignored but empty clears', () {
      fakeAsync((async) {
        controller = make(searchMinLength: 3);
        controller.submitSearch('Person');
        async.flushMicrotasks();
        controller.setSearch('Pe');
        async.elapse(const Duration(seconds: 1));
        expect(controller.value.search, 'Person');
        controller.setSearch('');
        async.elapse(const Duration(seconds: 1));
        expect(controller.value.search, '');
      });
    });

    test('submitSearch cancels a pending debounce', () {
      fakeAsync((async) {
        controller.setSearch('abc');
        controller.submitSearch('Person 1');
        async.elapse(const Duration(seconds: 1));
        expect(backend.requests.map((r) => r.search), ['Person 1']);
      });
    });
  });

  group('races and errors', () {
    test('a stale response does not overwrite a newer one', () async {
      final slow = Completer<PageResult<Person>>();
      final fast = Completer<PageResult<Person>>();
      var call = 0;
      controller = PagedTableController<Person>(
        fetcher: (r) => (++call == 1 ? slow : fast).future,
        pageSize: 10,
      );
      unawaited(controller.ensureLoaded());
      final second = controller.submitSearch('new');
      fast.complete(const PageResult(items: [Person(2, 'new', 1)]));
      await second;
      slow.complete(const PageResult(items: [Person(1, 'old', 1)]));
      await Future<void>.delayed(Duration.zero);
      expect(controller.value.items.single.name, 'new');
    });

    test('a failure is reported and retry recovers', () async {
      backend.failWith = StateError('boom');
      await controller.ensureLoaded();
      expect(controller.value.hasError, isTrue);
      expect(controller.value.error, isA<StateError>());
      backend.failWith = null;
      await controller.refresh();
      expect(controller.value.hasError, isFalse);
      expect(controller.value.error, isNull);
      expect(controller.value.items, hasLength(10));
    });

    test('responses after dispose are ignored', () async {
      backend.delay = const Duration(milliseconds: 10);
      final c = make();
      final future = c.ensureLoaded();
      c.dispose();
      await future; // must not throw "used after dispose"
    });
  });

  group('updateItem', () {
    test('replaces the row in the page and in the cache', () async {
      await controller.ensureLoaded();
      await controller.nextPage();
      await controller.previousPage();
      final updated = controller.value.items[2].copyWith(name: 'Edited');
      expect(controller.updateItem(updated), isTrue);
      expect(controller.value.items[2].name, 'Edited');
      await controller.nextPage();
      await controller.previousPage(); // served from cache
      expect(controller.value.items[2].name, 'Edited');
    });

    test('returns false when the row is not loaded', () async {
      await controller.ensureLoaded();
      expect(controller.updateItem(const Person(999, 'x', 1)), isFalse);
    });
  });
}
