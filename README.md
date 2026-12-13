# paged_admin_table

A server-side paginated data table for Flutter admin panels and dashboards.

Most Flutter tables either load every row into memory or leave the
server round-trip, search, filters and caching to you. `paged_admin_table`
handles that part: you give it one function that turns a `PageRequest` into
a `PageResult`, and it does the rest. It is also RTL-first, with built-in
Persian and Arabic strings and digits.

[![pub package](https://img.shields.io/pub/v/paged_admin_table.svg)](https://pub.dev/packages/paged_admin_table)
[![license: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

![paged_admin_table demo](https://raw.githubusercontent.com/MohoCoder1/paged_admin_table/main/doc/demo.gif)

**[Live demo](https://mohocoder1.github.io/paged_admin_table/)** · **[Article: how it works](https://medium.com/@mohocoder/admin-tables-in-flutter-that-dont-load-your-whole-database-c53f6ff58bd4)**

## Features

- **One fetch function.** `Future<PageResult<T>> Function(PageRequest)`.
  Page, page size, search, filters and sort arrive in one object.
- **Headless controller.** `PagedTableController` is a plain
  `ValueNotifier` with no dependency on bloc, riverpod or provider. Use it
  with any of them or on its own.
- **Page cache.** Visited pages come back instantly. The cache is dropped
  automatically when the query changes.
- **Debounced search** with a minimum length. Persian and Arabic digits typed
  by the user are normalized before they are sent.
- **Filters** with a built-in dialog (`text`, `choice`, `toggle` or a custom
  editor) and removable chips for active filters.
- **Server-side sort** by tapping a header: ascending, descending, none.
- **In-place row updates.** `controller.updateItem(row)` replaces a row
  after an edit without a reload, in the page and in the cache.
- **Race-safe.** A slow response for an old query never overwrites a newer
  one. Results that arrive after `dispose` are ignored.
- **Knows when pages disappear.** If a refresh finds the current page empty
  after deletions, it steps back to the last page that still exists.
- **Virtualized rows** (`ListView.builder`), so large pages stay smooth.
- **Flex columns** fill the available width and resize smoothly, for
  example when a side menu collapses. Narrow screens scroll horizontally.
- **RTL and localization.** Layout follows `Directionality`. English,
  Persian and Arabic strings are built in. Page numbers and counts use
  Persian (`۱۲۳`) or Arabic-Indic (`١٢٣`) digits automatically.
- **Themeable** through a `ThemeExtension`, with defaults taken from your
  `ColorScheme`.
- Works with a known total (numbered pages with ellipses) or without one
  (previous/next only).

## Getting started

```yaml
dependencies:
  paged_admin_table: ^0.1.0
```

```dart
import 'package:paged_admin_table/paged_admin_table.dart';

class UsersPage extends StatefulWidget {
  const UsersPage({super.key});

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  late final controller = PagedTableController<User>(
    pageSize: 20,
    rowKey: (user) => user.id,
    fetcher: (request) async {
      final response = await api.getUsers(
        page: request.page,
        size: request.pageSize,
        q: request.search,
        role: request.filters['role'] as String?,
        sort: request.sort?.columnId,
        desc: request.sort?.ascending == false,
      );
      return PageResult(items: response.items, totalCount: response.total);
    },
  );

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PagedTable<User>(
      controller: controller,
      title: 'Users',
      pageSizeOptions: const [20, 50, 100],
      onRowTap: (user) => openEditor(user),
      filters: [
        TableFilter.choice<String>(
          id: 'role',
          label: 'Role',
          options: const ['admin', 'editor'],
          labelOf: (role) => role,
        ),
      ],
      columns: [
        TableColumn.text(id: 'name', title: 'Name', valueOf: (u) => u.name,
            flex: 1, sortable: true),
        TableColumn.text(id: 'email', title: 'Email', valueOf: (u) => u.email,
            width: 240),
        TableColumn(
          id: 'status',
          title: 'Status',
          width: 120,
          cellBuilder: (context, u) => StatusBadge(u.status),
        ),
      ],
    );
  }
}
```

`PagedTable` needs a bounded height. Put it in a page body, an `Expanded`
or a `SizedBox`.

## The controller

```dart
controller.goToPage(3);
controller.nextPage();
controller.refresh();                 // after a create/delete
controller.updateItem(editedUser);    // after an edit, no reload
controller.setFilter('role', 'admin');
controller.clearFilters();
controller.toggleSort('name');
controller.submitSearch('ali');
```

Its state is an immutable `PagedTableState<T>`: `items`, `page`,
`totalPages`, `hasMore`, `status`, `error`, `search`, `filters`, `sort`.
Listen with `ValueListenableBuilder`, or drive your own UI with it. The
pagination bar is public too: `PagedTablePagination(controller: ...)`.

### With bloc, riverpod and friends

The controller is plain Flutter, so wrapping it is short. For example, to
refresh the table when a bloc reports a change:

```dart
BlocListener<UserEditorCubit, UserEditorState>(
  listener: (context, state) {
    if (state is UserSaved) controller.updateItem(state.user);
    if (state is UserDeleted) controller.refresh();
  },
  child: PagedTable<User>(controller: controller, columns: columns),
);
```

## RTL, Persian and Arabic

Nothing to configure. With `locale: Locale('fa')` and
`GlobalMaterialLocalizations.delegates`, the table is laid out right to left,
uses Persian texts and shows `۱ تا ۲۰ از ۲۳۷`. Override either part:

```dart
PagedTable(
  strings: PagedTableStrings.fa,
  digitStyle: DigitStyle.persian,
  ...
);
```

Helpers are exported for your own cells: `localizeDigits`,
`normalizeDigits` and `TableLocale.resolve(context).digits(value)`.

## Theming

```dart
ThemeData(
  extensions: const [
    PagedTableTheme(
      rowHeight: 48,
      borderRadius: 16,
      stripeColor: Color(0x08000000),
      loadingBlurSigma: 0,
    ),
  ],
);
```

## Comparison

| | paged_admin_table | data_table_2 | trina_grid / pluto_grid | syncfusion datagrid |
|---|---|---|---|---|
| Server-side paging | yes | yes (`AsyncPaginatedDataTable2`) | yes (lazy pagination) | yes |
| Search, filter dialog and chips built in | yes | no | in-grid filters | yes |
| Headless, state-management-free controller | yes | no | no | no |
| Built-in Persian / Arabic strings and digits | yes | no | no | via localization setup |
| Inline cell editing, frozen columns, grouping | no | no | yes | yes |
| License | MIT | BSD-3-Clause | MIT | Syncfusion license (commercial) |

Use a grid package when you need spreadsheet-style editing. Use this one when
you need a fast, clean list screen for an admin panel.

## Example

See [`example/`](example/lib/main.dart): a users screen backed by a fake API,
with filters, sort, in-place editing and a fa / ar / en switch.

## Roadmap

- Row selection with bulk actions
- Column visibility menu
- Optional sticky first column
- Infinite-scroll mode using the same controller
