import 'package:flutter/widgets.dart';

/// User-facing texts of [PagedTable].
///
/// English, Persian and Arabic are built in. Pass your own instance, or use
/// [PagedTableStrings.of] to pick one from the ambient [Locale].
@immutable
class PagedTableStrings {
  /// Creates a set of strings.
  const PagedTableStrings({
    required this.search,
    required this.filters,
    required this.apply,
    required this.clearAll,
    required this.cancel,
    required this.retry,
    required this.refresh,
    required this.noData,
    required this.loadFailed,
    required this.previousPage,
    required this.nextPage,
    required this.pageLabel,
    required this.rangeLabel,
    required this.rowsPerPage,
  });

  /// English.
  static const en = PagedTableStrings(
    search: 'Search',
    filters: 'Filters',
    apply: 'Apply',
    clearAll: 'Clear all',
    cancel: 'Cancel',
    retry: 'Retry',
    refresh: 'Refresh',
    noData: 'No data to display',
    loadFailed: 'Could not load data',
    previousPage: 'Previous',
    nextPage: 'Next',
    pageLabel: _enPage,
    rangeLabel: _enRange,
    rowsPerPage: 'Rows per page',
  );

  /// Persian.
  static const fa = PagedTableStrings(
    search: 'جستجو',
    filters: 'فیلترها',
    apply: 'اعمال',
    clearAll: 'حذف همه',
    cancel: 'انصراف',
    retry: 'تلاش دوباره',
    refresh: 'بارگذاری مجدد',
    noData: 'داده‌ای برای نمایش وجود ندارد',
    loadFailed: 'بارگذاری اطلاعات انجام نشد',
    previousPage: 'قبلی',
    nextPage: 'بعدی',
    pageLabel: _faPage,
    rangeLabel: _faRange,
    rowsPerPage: 'تعداد در صفحه',
  );

  /// Arabic.
  static const ar = PagedTableStrings(
    search: 'بحث',
    filters: 'عوامل التصفية',
    apply: 'تطبيق',
    clearAll: 'مسح الكل',
    cancel: 'إلغاء',
    retry: 'إعادة المحاولة',
    refresh: 'تحديث',
    noData: 'لا توجد بيانات لعرضها',
    loadFailed: 'تعذر تحميل البيانات',
    previousPage: 'السابق',
    nextPage: 'التالي',
    pageLabel: _arPage,
    rangeLabel: _arRange,
    rowsPerPage: 'عدد الصفوف',
  );

  /// Picks built-in strings for the ambient locale, falling back to English.
  static PagedTableStrings of(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    return switch (locale?.languageCode) {
      'fa' => fa,
      'ar' => ar,
      _ => en,
    };
  }

  /// Search field hint.
  final String search;

  /// Filter button tooltip and dialog title.
  final String filters;

  /// Filter dialog apply button.
  final String apply;

  /// Clears every filter.
  final String clearAll;

  /// Filter dialog cancel button.
  final String cancel;

  /// Error view retry button.
  final String retry;

  /// Refresh button tooltip.
  final String refresh;

  /// Shown when a page has no rows.
  final String noData;

  /// Error view title.
  final String loadFailed;

  /// Previous page button.
  final String previousPage;

  /// Next page button.
  final String nextPage;

  /// "Page 3" when the total is unknown.
  final String Function(int page) pageLabel;

  /// "21–40 of 135".
  final String Function(int first, int last, int total) rangeLabel;

  /// Page size selector label.
  final String rowsPerPage;
}

String _enPage(int page) => 'Page $page';
String _faPage(int page) => 'صفحه $page';
String _arPage(int page) => 'صفحة $page';
String _enRange(int first, int last, int total) => '$first–$last of $total';
String _faRange(int first, int last, int total) => '$first تا $last از $total';
String _arRange(int first, int last, int total) => '$first–$last من $total';
