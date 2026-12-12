import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Visual settings for [PagedTable], registered as a [ThemeExtension].
///
/// ```dart
/// MaterialApp(
///   theme: ThemeData(
///     extensions: const [PagedTableTheme(rowHeight: 48)],
///   ),
/// );
/// ```
///
/// Every null field falls back to a value derived from the ambient
/// [ColorScheme] and [TextTheme], so the table looks right without any
/// configuration.
@immutable
class PagedTableTheme extends ThemeExtension<PagedTableTheme> {
  /// Creates a table theme.
  const PagedTableTheme({
    this.borderColor,
    this.borderRadius,
    this.headerBackgroundColor,
    this.headerTextStyle,
    this.cellTextStyle,
    this.titleTextStyle,
    this.headerHeight,
    this.rowHeight,
    this.cellPadding,
    this.hoverColor,
    this.stripeColor,
    this.footerBackgroundColor,
    this.selectedPageColor,
    this.selectedPageTextStyle,
    this.pageTextStyle,
    this.loadingBlurSigma,
  });

  /// Outer border and row divider color.
  final Color? borderColor;

  /// Outer corner radius.
  final double? borderRadius;

  /// Header row background.
  final Color? headerBackgroundColor;

  /// Header cell text.
  final TextStyle? headerTextStyle;

  /// Default text style for cells.
  final TextStyle? cellTextStyle;

  /// Toolbar title text.
  final TextStyle? titleTextStyle;

  /// Height of the header row.
  final double? headerHeight;

  /// Height of each data row.
  final double? rowHeight;

  /// Padding inside each cell.
  final EdgeInsetsGeometry? cellPadding;

  /// Row color under the pointer, when rows are tappable.
  final Color? hoverColor;

  /// Background of every other row. Null disables striping.
  final Color? stripeColor;

  /// Pagination bar background.
  final Color? footerBackgroundColor;

  /// Background of the current page button.
  final Color? selectedPageColor;

  /// Text of the current page button.
  final TextStyle? selectedPageTextStyle;

  /// Text of the other page buttons.
  final TextStyle? pageTextStyle;

  /// Blur applied to the rows while a page loads. 0 disables it.
  final double? loadingBlurSigma;

  /// The theme registered on [context], with every null field resolved.
  static PagedTableTheme of(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    final defaults = PagedTableTheme(
      borderColor: scheme.outlineVariant,
      borderRadius: 12,
      headerBackgroundColor: scheme.surfaceContainerLow,
      headerTextStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      cellTextStyle: text.bodyMedium,
      titleTextStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      headerHeight: 52,
      rowHeight: 52,
      cellPadding: const EdgeInsets.symmetric(horizontal: 12),
      hoverColor: scheme.primary.withValues(alpha: 0.04),
      footerBackgroundColor: scheme.surfaceContainerLowest,
      selectedPageColor: scheme.primaryContainer,
      selectedPageTextStyle: text.labelLarge?.copyWith(
        color: scheme.onPrimaryContainer,
        fontWeight: FontWeight.w700,
      ),
      pageTextStyle: text.labelLarge,
      loadingBlurSigma: 3,
    );
    final custom = theme.extension<PagedTableTheme>();
    return custom == null ? defaults : defaults._merge(custom);
  }

  PagedTableTheme _merge(PagedTableTheme o) => PagedTableTheme(
        borderColor: o.borderColor ?? borderColor,
        borderRadius: o.borderRadius ?? borderRadius,
        headerBackgroundColor: o.headerBackgroundColor ?? headerBackgroundColor,
        headerTextStyle:
            headerTextStyle?.merge(o.headerTextStyle) ?? o.headerTextStyle,
        cellTextStyle: cellTextStyle?.merge(o.cellTextStyle) ?? o.cellTextStyle,
        titleTextStyle:
            titleTextStyle?.merge(o.titleTextStyle) ?? o.titleTextStyle,
        headerHeight: o.headerHeight ?? headerHeight,
        rowHeight: o.rowHeight ?? rowHeight,
        cellPadding: o.cellPadding ?? cellPadding,
        hoverColor: o.hoverColor ?? hoverColor,
        stripeColor: o.stripeColor ?? stripeColor,
        footerBackgroundColor: o.footerBackgroundColor ?? footerBackgroundColor,
        selectedPageColor: o.selectedPageColor ?? selectedPageColor,
        selectedPageTextStyle:
            selectedPageTextStyle?.merge(o.selectedPageTextStyle) ??
                o.selectedPageTextStyle,
        pageTextStyle: pageTextStyle?.merge(o.pageTextStyle) ?? o.pageTextStyle,
        loadingBlurSigma: o.loadingBlurSigma ?? loadingBlurSigma,
      );

  @override
  PagedTableTheme copyWith({
    Color? borderColor,
    double? borderRadius,
    Color? headerBackgroundColor,
    TextStyle? headerTextStyle,
    TextStyle? cellTextStyle,
    TextStyle? titleTextStyle,
    double? headerHeight,
    double? rowHeight,
    EdgeInsetsGeometry? cellPadding,
    Color? hoverColor,
    Color? stripeColor,
    Color? footerBackgroundColor,
    Color? selectedPageColor,
    TextStyle? selectedPageTextStyle,
    TextStyle? pageTextStyle,
    double? loadingBlurSigma,
  }) {
    return PagedTableTheme(
      borderColor: borderColor ?? this.borderColor,
      borderRadius: borderRadius ?? this.borderRadius,
      headerBackgroundColor:
          headerBackgroundColor ?? this.headerBackgroundColor,
      headerTextStyle: headerTextStyle ?? this.headerTextStyle,
      cellTextStyle: cellTextStyle ?? this.cellTextStyle,
      titleTextStyle: titleTextStyle ?? this.titleTextStyle,
      headerHeight: headerHeight ?? this.headerHeight,
      rowHeight: rowHeight ?? this.rowHeight,
      cellPadding: cellPadding ?? this.cellPadding,
      hoverColor: hoverColor ?? this.hoverColor,
      stripeColor: stripeColor ?? this.stripeColor,
      footerBackgroundColor:
          footerBackgroundColor ?? this.footerBackgroundColor,
      selectedPageColor: selectedPageColor ?? this.selectedPageColor,
      selectedPageTextStyle:
          selectedPageTextStyle ?? this.selectedPageTextStyle,
      pageTextStyle: pageTextStyle ?? this.pageTextStyle,
      loadingBlurSigma: loadingBlurSigma ?? this.loadingBlurSigma,
    );
  }

  @override
  PagedTableTheme lerp(PagedTableTheme? other, double t) {
    if (other == null) return this;
    return PagedTableTheme(
      borderColor: Color.lerp(borderColor, other.borderColor, t),
      borderRadius: lerpDouble(borderRadius, other.borderRadius, t),
      headerBackgroundColor:
          Color.lerp(headerBackgroundColor, other.headerBackgroundColor, t),
      headerTextStyle:
          TextStyle.lerp(headerTextStyle, other.headerTextStyle, t),
      cellTextStyle: TextStyle.lerp(cellTextStyle, other.cellTextStyle, t),
      titleTextStyle: TextStyle.lerp(titleTextStyle, other.titleTextStyle, t),
      headerHeight: lerpDouble(headerHeight, other.headerHeight, t),
      rowHeight: lerpDouble(rowHeight, other.rowHeight, t),
      cellPadding: EdgeInsetsGeometry.lerp(cellPadding, other.cellPadding, t),
      hoverColor: Color.lerp(hoverColor, other.hoverColor, t),
      stripeColor: Color.lerp(stripeColor, other.stripeColor, t),
      footerBackgroundColor:
          Color.lerp(footerBackgroundColor, other.footerBackgroundColor, t),
      selectedPageColor:
          Color.lerp(selectedPageColor, other.selectedPageColor, t),
      selectedPageTextStyle:
          TextStyle.lerp(selectedPageTextStyle, other.selectedPageTextStyle, t),
      pageTextStyle: TextStyle.lerp(pageTextStyle, other.pageTextStyle, t),
      loadingBlurSigma: lerpDouble(loadingBlurSigma, other.loadingBlurSigma, t),
    );
  }
}
