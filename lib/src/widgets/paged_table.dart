import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../controller/paged_table_controller.dart';
import '../controller/paged_table_state.dart';
import '../models/paged_table_strings.dart';
import '../models/page_request.dart';
import '../models/table_column.dart';
import '../models/table_filter.dart';
import '../theme/paged_table_theme.dart';
import '../utils/digits.dart';
import 'filter_dialog.dart';
import 'paged_table_pagination.dart';
import 'table_scope.dart';

/// Builds the view shown when the last fetch failed.
typedef TableErrorBuilder = Widget Function(
  BuildContext context,
  Object error,
  VoidCallback retry,
);

/// Builds a replacement for the pagination bar.
typedef TableFooterBuilder<T> = Widget Function(
  BuildContext context,
  PagedTableController<T> controller,
  PagedTableState<T> state,
);

/// A server-side paginated table for admin panels: toolbar with title,
/// debounced search and filters, active filter chips, sortable headers,
/// virtualized rows and a pagination bar.
///
/// All state lives in [controller]. The table needs a bounded height, so put
/// it inside an `Expanded`, a `SizedBox` or a page body.
///
/// RTL works out of the box: alignment, icons and layout follow the ambient
/// [Directionality], and numbers follow [digitStyle].
class PagedTable<T> extends StatefulWidget {
  /// Creates a paginated table.
  const PagedTable({
    super.key,
    required this.controller,
    required this.columns,
    this.title,
    this.actions = const [],
    this.filters = const [],
    this.showSearch = true,
    this.showToolbar = true,
    this.onRowTap,
    this.emptyBuilder,
    this.errorBuilder,
    this.footerBuilder,
    this.pageSizeOptions,
    this.strings,
    this.digitStyle,
  });

  /// Holds paging, search, filter and sort state.
  final PagedTableController<T> controller;

  /// The columns. Hidden columns ([TableColumn.visible] false) are skipped.
  final List<TableColumn<T>> columns;

  /// Toolbar title.
  final String? title;

  /// Widgets at the end of the toolbar, such as an "Add" button.
  final List<Widget> actions;

  /// Filters for the filter dialog. The filter button is hidden when empty.
  final List<TableFilter> filters;

  /// Whether the toolbar shows a search field.
  final bool showSearch;

  /// Whether to show the toolbar at all.
  final bool showToolbar;

  /// Called when a row is tapped. Rows are not tappable when null.
  final ValueChanged<T>? onRowTap;

  /// Replaces the default "no data" view.
  final WidgetBuilder? emptyBuilder;

  /// Replaces the default error view.
  final TableErrorBuilder? errorBuilder;

  /// Replaces the default pagination bar.
  final TableFooterBuilder<T>? footerBuilder;

  /// Choices for the rows-per-page selector. Null hides it.
  final List<int>? pageSizeOptions;

  /// Texts. Defaults to built-in strings for the ambient locale.
  final PagedTableStrings? strings;

  /// Digit glyphs for page numbers and counts. Defaults to the ambient
  /// locale (Persian digits for `fa`, Arabic-Indic for `ar`).
  final DigitStyle? digitStyle;

  @override
  State<PagedTable<T>> createState() => _PagedTableState<T>();
}

class _PagedTableState<T> extends State<PagedTable<T>> {
  late final TextEditingController _search =
      TextEditingController(text: widget.controller.value.search);
  final ScrollController _horizontal = ScrollController();
  final ScrollController _vertical = ScrollController();
  late String _appliedSearch = widget.controller.value.search;

  @override
  void initState() {
    super.initState();
    _attach(widget.controller);
  }

  @override
  void didUpdateWidget(PagedTable<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_syncSearch);
      _attach(widget.controller);
      _search.text = widget.controller.value.search;
    }
  }

  void _attach(PagedTableController<T> controller) {
    controller.addListener(_syncSearch);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) controller.ensureLoaded();
    });
  }

  /// Keeps the field in step when the search is changed from outside, e.g.
  /// by "clear all", without fighting the user while they type.
  void _syncSearch() {
    final search = widget.controller.value.search;
    if (search == _appliedSearch) return;
    _appliedSearch = search;
    if (normalizeDigits(_search.text.trim()) != search) _search.text = search;
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncSearch);
    _search.dispose();
    _horizontal.dispose();
    _vertical.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = PagedTableTheme.of(context);
    final locale = TableLocale.resolve(
      context,
      strings: widget.strings,
      digitStyle: widget.digitStyle,
    );
    final radius = BorderRadius.circular(theme.borderRadius ?? 12);

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: theme.borderColor!),
        borderRadius: radius,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: ValueListenableBuilder<PagedTableState<T>>(
          valueListenable: widget.controller,
          builder: (context, state, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.showToolbar) _toolbar(context, state, locale, theme),
              if (state.filters.isNotEmpty) _chips(context, state, locale),
              Expanded(child: _body(context, state, locale, theme)),
              Divider(height: 1, thickness: 1, color: theme.borderColor),
              widget.footerBuilder?.call(context, widget.controller, state) ??
                  PagedTablePagination<T>(
                    controller: widget.controller,
                    pageSizeOptions: widget.pageSizeOptions,
                    strings: locale.strings,
                    digitStyle: locale.digitStyle,
                  ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _toolbar(
    BuildContext context,
    PagedTableState<T> state,
    TableLocale locale,
    PagedTableTheme theme,
  ) {
    final title = widget.title;
    final search = widget.showSearch ? _searchField(locale) : null;
    final filterButton =
        widget.filters.isEmpty ? null : _filterButton(context, state, locale);

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 600;
        final titleText = title == null
            ? null
            : Text(
                locale.digits(title),
                style: theme.titleTextStyle,
                overflow: TextOverflow.ellipsis,
              );
        final tools = [
          if (filterButton != null) filterButton,
          ...widget.actions,
        ];
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (titleText != null || tools.isNotEmpty)
                      Row(
                        children: [
                          Expanded(child: titleText ?? const SizedBox()),
                          ...tools,
                        ],
                      ),
                    if (search != null) ...[
                      const SizedBox(height: 8),
                      search,
                    ],
                  ],
                )
              : Row(
                  children: [
                    Expanded(flex: 3, child: titleText ?? const SizedBox()),
                    if (search != null)
                      Flexible(
                        flex: 2,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 360),
                          child: search,
                        ),
                      ),
                    for (final tool in tools) ...[
                      const SizedBox(width: 8),
                      tool,
                    ],
                  ],
                ),
        );
      },
    );
  }

  Widget _searchField(TableLocale locale) {
    return SizedBox(
      height: 44,
      child: TextField(
        controller: _search,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          isDense: true,
          hintText: locale.strings.search,
          prefixIcon: const Icon(Icons.search, size: 20),
          border: const OutlineInputBorder(),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        onChanged: (text) => widget.controller.setSearch(normalizeDigits(text)),
        onSubmitted: (text) =>
            widget.controller.submitSearch(normalizeDigits(text)),
      ),
    );
  }

  Widget _filterButton(
    BuildContext context,
    PagedTableState<T> state,
    TableLocale locale,
  ) {
    final count = state.filters.length;
    return IconButton(
      tooltip: locale.strings.filters,
      onPressed: () => showPagedTableFilterDialog<T>(
        context: context,
        controller: widget.controller,
        filters: widget.filters,
        strings: locale.strings,
      ),
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text(locale.digits(count)),
        child: const Icon(Icons.filter_list),
      ),
    );
  }

  Widget _chips(
    BuildContext context,
    PagedTableState<T> state,
    TableLocale locale,
  ) {
    final byId = {for (final f in widget.filters) f.id: f};
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final entry in state.filters.entries)
            InputChip(
              label: Text(
                locale.digits(
                  byId[entry.key] == null
                      ? '${entry.key}: ${entry.value}'
                      : '${byId[entry.key]!.label}: '
                          '${byId[entry.key]!.describeValue(entry.value)}',
                ),
              ),
              onDeleted: () => widget.controller.setFilter(entry.key, null),
            ),
          TextButton(
            onPressed: () => widget.controller.clearFilters(keepSearch: true),
            child: Text(locale.strings.clearAll),
          ),
        ],
      ),
    );
  }

  Widget _body(
    BuildContext context,
    PagedTableState<T> state,
    TableLocale locale,
    PagedTableTheme theme,
  ) {
    if (state.hasError) {
      void retry() => widget.controller.refresh(clearCache: false);
      return widget.errorBuilder?.call(context, state.error!, retry) ??
          _ErrorView(error: state.error!, retry: retry, locale: locale);
    }
    final firstLoad = state.items.isEmpty &&
        (state.isLoading || state.status == PagedTableStatus.idle);
    if (firstLoad) {
      return const Center(child: CircularProgressIndicator());
    }

    final columns = widget.columns.where((c) => c.visible).toList();
    return LayoutBuilder(
      builder: (context, constraints) {
        final widths = resolveColumnWidths(columns, constraints.maxWidth);
        final tableWidth = widths.fold<double>(0, (a, b) => a + b);
        final width = tableWidth < constraints.maxWidth
            ? constraints.maxWidth
            : tableWidth;
        final blur = state.isLoading ? (theme.loadingBlurSigma ?? 0) : 0.0;

        Widget rows = state.isEmpty
            ? (widget.emptyBuilder?.call(context) ??
                Center(child: Text(locale.strings.noData)))
            : Scrollbar(
                controller: _vertical,
                child: ListView.builder(
                  controller: _vertical,
                  itemExtent: theme.rowHeight,
                  itemCount: state.items.length,
                  itemBuilder: (context, index) => _row(
                    context,
                    state.items[index],
                    index,
                    columns,
                    widths,
                    theme,
                  ),
                ),
              );
        if (blur > 0) {
          rows = ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            child: rows,
          );
        }

        return Scrollbar(
          controller: _horizontal,
          notificationPredicate: (n) => n.metrics.axis == Axis.horizontal,
          child: SingleChildScrollView(
            controller: _horizontal,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: width,
              child: Column(
                children: [
                  _header(context, state, columns, widths, theme),
                  Divider(height: 1, thickness: 1, color: theme.borderColor),
                  SizedBox(
                    height: 2,
                    child: state.isLoading
                        ? const LinearProgressIndicator(minHeight: 2)
                        : null,
                  ),
                  Expanded(
                    child:
                        AbsorbPointer(absorbing: state.isLoading, child: rows),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _header(
    BuildContext context,
    PagedTableState<T> state,
    List<TableColumn<T>> columns,
    List<double> widths,
    PagedTableTheme theme,
  ) {
    return Container(
      height: theme.headerHeight,
      color: theme.headerBackgroundColor,
      child: Row(
        children: [
          for (var i = 0; i < columns.length; i++)
            _headerCell(context, state, columns[i], widths[i], theme),
        ],
      ),
    );
  }

  Widget _headerCell(
    BuildContext context,
    PagedTableState<T> state,
    TableColumn<T> column,
    double width,
    PagedTableTheme theme,
  ) {
    final sort = state.sort;
    final sorted = sort != null && sort.columnId == column.id;
    Widget label = column.headerBuilder?.call(context) ??
        Text(
          column.title,
          style: theme.headerTextStyle,
          overflow: TextOverflow.ellipsis,
        );
    if (column.sortable) {
      label = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: label),
          const SizedBox(width: 4),
          Icon(
            !sorted
                ? Icons.unfold_more
                : (sort.direction == SortDirection.ascending
                    ? Icons.arrow_upward
                    : Icons.arrow_downward),
            size: 16,
          ),
        ],
      );
    }
    Widget cell = Container(
      width: width,
      padding: theme.cellPadding,
      alignment: column.alignment,
      child: label,
    );
    if (column.sortable) {
      cell = Semantics(
        button: true,
        child: InkWell(
          key: ValueKey('paged-table-sort-${column.id}'),
          onTap: state.isLoading
              ? null
              : () => widget.controller.toggleSort(column.id),
          child: cell,
        ),
      );
    }
    return cell;
  }

  Widget _row(
    BuildContext context,
    T row,
    int index,
    List<TableColumn<T>> columns,
    List<double> widths,
    PagedTableTheme theme,
  ) {
    final stripe = theme.stripeColor;
    Widget content = Row(
      children: [
        for (var i = 0; i < columns.length; i++)
          Container(
            width: widths[i],
            padding: theme.cellPadding,
            alignment: columns[i].alignment,
            child: columns[i].cellBuilder(context, row),
          ),
      ],
    );
    final onTap = widget.onRowTap;
    if (onTap != null) {
      content = InkWell(
        onTap: () => onTap(row),
        hoverColor: theme.hoverColor,
        child: content,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: stripe != null && index.isOdd ? stripe : null,
        border: Border(bottom: BorderSide(color: theme.borderColor!)),
      ),
      child: DefaultTextStyle.merge(
        style: theme.cellTextStyle,
        child: Material(type: MaterialType.transparency, child: content),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.error,
    required this.retry,
    required this.locale,
  });

  final Object error;
  final VoidCallback retry;
  final TableLocale locale;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
            const SizedBox(height: 12),
            Text(locale.strings.loadFailed, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 16),
            FilledButton.tonalIcon(
              onPressed: retry,
              icon: const Icon(Icons.refresh),
              label: Text(locale.strings.retry),
            ),
          ],
        ),
      ),
    );
  }
}
