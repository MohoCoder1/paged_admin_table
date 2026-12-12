import 'package:flutter/material.dart';

import '../controller/paged_table_controller.dart';
import '../models/paged_table_strings.dart';
import '../models/table_filter.dart';

/// Opens a dialog that edits [filters] and applies them to [controller]
/// only when the user presses apply.
///
/// [PagedTable] calls this from its filter button. Call it yourself when you
/// build a custom toolbar.
Future<void> showPagedTableFilterDialog<T>({
  required BuildContext context,
  required PagedTableController<T> controller,
  required List<TableFilter> filters,
  PagedTableStrings? strings,
}) {
  final texts = strings ?? PagedTableStrings.of(context);
  return showDialog<void>(
    context: context,
    builder: (context) => _FilterDialog<T>(
      controller: controller,
      filters: filters,
      strings: texts,
    ),
  );
}

class _FilterDialog<T> extends StatefulWidget {
  const _FilterDialog({
    required this.controller,
    required this.filters,
    required this.strings,
  });

  final PagedTableController<T> controller;
  final List<TableFilter> filters;
  final PagedTableStrings strings;

  @override
  State<_FilterDialog<T>> createState() => _FilterDialogState<T>();
}

class _FilterDialogState<T> extends State<_FilterDialog<T>> {
  late final Map<String, Object?> _draft =
      Map<String, Object?>.of(widget.controller.value.filters);

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    return AlertDialog(
      title: Text(strings.filters),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final filter in widget.filters)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: KeyedSubtree(
                    key: ValueKey('paged-table-filter-${filter.id}'),
                    child: filter.builder(
                      context,
                      _draft[filter.id],
                      (value) => setState(() => _draft[filter.id] = value),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            widget.controller.clearFilters(keepSearch: true);
            Navigator.of(context).pop();
          },
          child: Text(strings.clearAll),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: () {
            widget.controller.setFilters(_draft);
            Navigator.of(context).pop();
          },
          child: Text(strings.apply),
        ),
      ],
    );
  }
}
