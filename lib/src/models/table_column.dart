import 'package:flutter/widgets.dart';

/// Builds the content of one cell.
typedef CellBuilder<T> = Widget Function(BuildContext context, T row);

/// A column of a [PagedTable].
@immutable
class TableColumn<T> {
  /// Creates a column.
  ///
  /// [width] is the minimum width. Columns with a [flex] share the space left
  /// over when the table is wider than the sum of the widths, so the table
  /// fills its parent and resizes smoothly when, for example, a side menu
  /// collapses.
  const TableColumn({
    required this.id,
    required this.title,
    required this.cellBuilder,
    this.headerBuilder,
    this.width = 160,
    this.flex,
    this.alignment = AlignmentDirectional.centerStart,
    this.sortable = false,
    this.visible = true,
  })  : assert(width > 0),
        assert(flex == null || flex > 0);

  /// A text column that reads its value with [valueOf].
  factory TableColumn.text({
    required String id,
    required String title,
    required String Function(T row) valueOf,
    double width = 160,
    int? flex,
    AlignmentGeometry alignment = AlignmentDirectional.centerStart,
    bool sortable = false,
    bool visible = true,
    int maxLines = 1,
  }) {
    return TableColumn<T>(
      id: id,
      title: title,
      width: width,
      flex: flex,
      alignment: alignment,
      sortable: sortable,
      visible: visible,
      cellBuilder: (context, row) => Text(
        valueOf(row),
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  /// Stable identifier, also used as the sort key sent to the backend.
  final String id;

  /// Header text.
  final String title;

  /// Builds each cell.
  final CellBuilder<T> cellBuilder;

  /// Replaces the default header text.
  final WidgetBuilder? headerBuilder;

  /// Minimum width in logical pixels.
  final double width;

  /// Share of the extra horizontal space, or null for a fixed width.
  final int? flex;

  /// Alignment of header and cells. Directional, so it flips in RTL.
  final AlignmentGeometry alignment;

  /// Whether tapping the header toggles a server-side sort on [id].
  final bool sortable;

  /// Whether the column is shown.
  final bool visible;

  /// Returns a copy with the given fields replaced.
  TableColumn<T> copyWith({
    String? title,
    CellBuilder<T>? cellBuilder,
    WidgetBuilder? headerBuilder,
    double? width,
    int? flex,
    AlignmentGeometry? alignment,
    bool? sortable,
    bool? visible,
  }) {
    return TableColumn<T>(
      id: id,
      title: title ?? this.title,
      cellBuilder: cellBuilder ?? this.cellBuilder,
      headerBuilder: headerBuilder ?? this.headerBuilder,
      width: width ?? this.width,
      flex: flex ?? this.flex,
      alignment: alignment ?? this.alignment,
      sortable: sortable ?? this.sortable,
      visible: visible ?? this.visible,
    );
  }
}

/// Resolves the width of each column for [available] horizontal space.
///
/// Fixed columns get their [TableColumn.width]. When there is space left
/// over it is shared between flex columns in proportion to their flex. When
/// there is not enough space, every column keeps its minimum width and the
/// table scrolls horizontally.
List<double> resolveColumnWidths(
  List<TableColumn<Object?>> columns,
  double available,
) {
  final minTotal = columns.fold<double>(0, (sum, c) => sum + c.width);
  final totalFlex = columns.fold<int>(0, (sum, c) => sum + (c.flex ?? 0));
  final extra = available.isFinite ? available - minTotal : 0.0;
  if (extra <= 0 || totalFlex == 0) {
    return [for (final c in columns) c.width];
  }
  return [
    for (final c in columns)
      c.width + (c.flex == null ? 0 : extra * c.flex! / totalFlex),
  ];
}
