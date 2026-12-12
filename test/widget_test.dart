import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paged_admin_table/paged_admin_table.dart';

import 'fake_backend.dart';

void main() {
  late FakeBackend backend;
  late PagedTableController<Person> controller;

  final columns = [
    TableColumn<Person>.text(id: 'id', title: 'ID', valueOf: (p) => '${p.id}'),
    TableColumn<Person>.text(
      id: 'name',
      title: 'Name',
      valueOf: (p) => p.name,
      flex: 1,
    ),
    TableColumn<Person>.text(
      id: 'age',
      title: 'Age',
      valueOf: (p) => '${p.age}',
      sortable: true,
    ),
  ];

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    List<TableFilter> filters = const [],
    ValueChanged<Person>? onRowTap,
    Size size = const Size(1200, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('fa')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(
          body: PagedTable<Person>(
            controller: controller,
            columns: columns,
            title: 'People',
            filters: filters,
            onRowTap: onRowTap,
            pageSizeOptions: const [10, 25],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle(); // first frame schedules the load
  }

  Finder inPager(String text) => find.descendant(
        of: find.byType(PagedTablePagination<Person>),
        matching: find.text(text),
      );
  Finder inRows(String text) => find.descendant(
        of: find.byType(ListView),
        matching: find.text(text),
      );

  setUp(() {
    backend = FakeBackend();
    controller = PagedTableController<Person>(
      fetcher: backend.fetch,
      pageSize: 10,
      rowKey: (p) => p.id,
    );
  });

  tearDown(() => controller.dispose());

  testWidgets('loads and shows the first page with numbered pages',
      (tester) async {
    await pump(tester);
    expect(find.text('People'), findsOneWidget);
    expect(find.text('Person 1'), findsOneWidget);
    expect(find.text('Person 10'), findsOneWidget);
    expect(find.text('Person 11'), findsNothing);
    expect(find.text('1–10 of 45'), findsOneWidget);
    expect(inPager('5'), findsOneWidget); // last page button
  });

  testWidgets('page buttons and next navigate', (tester) async {
    await pump(tester);
    await tester.tap(inPager('2'));
    await tester.pumpAndSettle();
    expect(find.text('Person 11'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Person 21'), findsOneWidget);
    expect(controller.value.page, 3);
    // Window is now 1 2 3 4 5 (one-page gaps are filled).
    await tester.tap(inPager('5'));
    await tester.pumpAndSettle();
    expect(find.text('Person 45'), findsOneWidget);
  });

  testWidgets('tapping a sortable header sorts on the server', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('paged-table-sort-age')));
    await tester.pumpAndSettle();
    expect(backend.requests.last.sort, const TableSort('age'));
    expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
  });

  testWidgets('typing searches after the debounce', (tester) async {
    await pump(tester);
    await tester.enterText(find.byType(TextField), 'Person 4');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(backend.requests.last.search, 'Person 4');
    expect(inRows('Person 4'), findsOneWidget);
    expect(inRows('Person 1'), findsNothing);
  });

  testWidgets('filter dialog applies filters and shows a chip', (tester) async {
    await pump(
      tester,
      filters: [
        TableFilter.choice<int>(
          id: 'minAge',
          label: 'Min age',
          options: const [30, 40],
          labelOf: (v) => '$v+',
        ),
      ],
    );
    await tester.tap(find.byIcon(Icons.filter_list));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('40+').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(backend.requests.last.filters, {'minAge': 40});
    expect(find.text('Min age: 40+'), findsOneWidget);

    await tester.tap(
      find.descendant(of: find.byType(InputChip), matching: find.byType(Icon)),
    );
    await tester.pumpAndSettle();
    expect(controller.value.filters, isEmpty);
    expect(find.text('Min age: 40+'), findsNothing);
  });

  testWidgets('empty result shows the empty view', (tester) async {
    backend.rows = [];
    await pump(tester);
    expect(find.text('No data to display'), findsOneWidget);
  });

  testWidgets('error view retries', (tester) async {
    backend.failWith = Exception('offline');
    await pump(tester);
    expect(find.text('Could not load data'), findsOneWidget);
    backend.failWith = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Person 1'), findsOneWidget);
  });

  testWidgets('row tap reports the row', (tester) async {
    Person? tapped;
    await pump(tester, onRowTap: (p) => tapped = p);
    await tester.tap(find.text('Person 3'));
    expect(tapped?.id, 3);
  });

  testWidgets('Persian locale: RTL, Persian strings and digits',
      (tester) async {
    await pump(tester, locale: const Locale('fa'));
    expect(find.text('بعدی'), findsOneWidget);
    expect(find.text('۱ تا ۱۰ از ۴۵'), findsOneWidget);
    expect(inPager('۵'), findsOneWidget);

    // The first column starts at the right edge in RTL.
    final id = tester.getTopRight(find.text('ID'));
    final name = tester.getTopRight(find.text('Name'));
    expect(id.dx, greaterThan(name.dx));
  });

  testWidgets('narrow layout still works', (tester) async {
    await pump(tester, size: const Size(400, 800));
    expect(find.text('Person 1'), findsOneWidget);
    expect(find.text('1 / 5'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('page size selector reloads', (tester) async {
    await pump(tester);
    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('25').last);
    await tester.pumpAndSettle();
    expect(controller.value.pageSize, 25);
    expect(find.text('1–25 of 45'), findsOneWidget);
  });
}
