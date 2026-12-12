import 'package:flutter/material.dart';

import '../controller/paged_table_controller.dart';
import '../controller/paged_table_state.dart';
import '../models/paged_table_strings.dart';
import '../theme/paged_table_theme.dart';
import '../utils/digits.dart';
import '../utils/page_window.dart';
import 'table_scope.dart';

/// The pagination bar of [PagedTable]. It can also be used on its own, for
/// example under a custom list driven by the same controller.
///
/// With a known total it shows numbered pages with ellipses and a
/// "21–40 of 135" range. Without one it shows previous/next and the current
/// page number.
class PagedTablePagination<T> extends StatelessWidget {
  /// Creates a pagination bar.
  const PagedTablePagination({
    super.key,
    required this.controller,
    this.pageSizeOptions,
    this.showRefresh = true,
    this.strings,
    this.digitStyle,
    this.siblings = 1,
  });

  /// The controller to drive.
  final PagedTableController<T> controller;

  /// Choices for the rows-per-page selector. Null hides it.
  final List<int>? pageSizeOptions;

  /// Whether to show the refresh button.
  final bool showRefresh;

  /// Texts. Defaults to the ambient locale.
  final PagedTableStrings? strings;

  /// Digit glyphs. Defaults to the ambient locale.
  final DigitStyle? digitStyle;

  /// Pages shown on each side of the current one.
  final int siblings;

  @override
  Widget build(BuildContext context) {
    final locale = TableLocale.resolve(
      context,
      strings: strings,
      digitStyle: digitStyle,
    );
    final theme = PagedTableTheme.of(context);
    return ValueListenableBuilder<PagedTableState<T>>(
      valueListenable: controller,
      builder: (context, state, _) => LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 640;
          return Container(
            color: theme.footerBackgroundColor,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                if (!compact) ...[
                  Expanded(child: _range(context, state, locale)),
                ],
                _pager(context, state, locale, theme, compact),
                if (!compact)
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: _trailing(context, state, locale),
                    ),
                  )
                else ...[
                  const Spacer(),
                  ..._trailing(context, state, locale),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _range(
    BuildContext context,
    PagedTableState<T> state,
    TableLocale locale,
  ) {
    final total = state.totalCount;
    if (total == null || total == 0 || state.items.isEmpty) {
      return const SizedBox.shrink();
    }
    final first = (state.page - 1) * state.pageSize + 1;
    final last = first + state.items.length - 1;
    return Text(
      locale.digits(locale.strings.rangeLabel(first, last, total)),
      style: Theme.of(context).textTheme.bodySmall,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _pager(
    BuildContext context,
    PagedTableState<T> state,
    TableLocale locale,
    PagedTableTheme theme,
    bool compact,
  ) {
    final busy = state.isLoading;
    final canPrev = state.hasPrevious && !busy;
    final canNext = state.hasMore && !busy;
    final totalPages = state.totalPages;

    Widget navButton({
      required bool next,
      required bool enabled,
      required String label,
    }) {
      final icon = Icon(next ? Icons.chevron_right : Icons.chevron_left);
      final onPressed = enabled
          ? (next ? controller.nextPage : controller.previousPage)
          : null;
      if (compact) {
        return IconButton(onPressed: onPressed, icon: icon, tooltip: label);
      }
      return TextButton(
        onPressed: onPressed,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: next
              ? [Text(label), const SizedBox(width: 4), icon]
              : [icon, const SizedBox(width: 4), Text(label)],
        ),
      );
    }

    final List<Widget> middle;
    if (totalPages != null && totalPages > 1 && !compact) {
      middle = [
        for (final page in pageWindow(
          current: state.page,
          total: totalPages,
          siblings: siblings,
        ))
          if (page == null)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Text('…'),
            )
          else
            _PageButton(
              label: locale.digits(page),
              selected: page == state.page,
              onTap: busy || page == state.page
                  ? null
                  : () => controller.goToPage(page),
              theme: theme,
            ),
      ];
    } else {
      final label = totalPages != null && totalPages > 1
          ? '${state.page} / $totalPages'
          : locale.strings.pageLabel(state.page);
      middle = [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(locale.digits(label), style: theme.pageTextStyle),
        ),
      ];
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        navButton(
          next: false,
          enabled: canPrev,
          label: locale.strings.previousPage,
        ),
        ...middle,
        navButton(
          next: true,
          enabled: canNext,
          label: locale.strings.nextPage,
        ),
      ],
    );
  }

  List<Widget> _trailing(
    BuildContext context,
    PagedTableState<T> state,
    TableLocale locale,
  ) {
    final options = pageSizeOptions;
    return [
      if (options != null && options.isNotEmpty)
        Tooltip(
          message: locale.strings.rowsPerPage,
          child: DropdownButton<int>(
            value: options.contains(state.pageSize) ? state.pageSize : null,
            underline: const SizedBox.shrink(),
            items: [
              for (final size in options)
                DropdownMenuItem(value: size, child: Text(locale.digits(size))),
            ],
            onChanged: state.isLoading
                ? null
                : (size) {
                    if (size != null) controller.setPageSize(size);
                  },
          ),
        ),
      if (showRefresh)
        IconButton(
          tooltip: locale.strings.refresh,
          onPressed: state.isLoading ? null : controller.refresh,
          icon: const Icon(Icons.refresh),
        ),
    ];
  }
}

class _PageButton extends StatelessWidget {
  const _PageButton({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.theme,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final PagedTableTheme theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: selected ? theme.selectedPageColor : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            child: Center(
              widthFactor: 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  label,
                  style: selected
                      ? theme.selectedPageTextStyle
                      : theme.pageTextStyle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
