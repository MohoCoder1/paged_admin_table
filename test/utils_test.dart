import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paged_admin_table/paged_admin_table.dart';

void main() {
  group('digits', () {
    test('localizes to every style', () {
      expect(localizeDigits('Page 1290', DigitStyle.persian), 'Page ۱۲۹۰');
      expect(localizeDigits('Page 1290', DigitStyle.arabic), 'Page ١٢٩٠');
      expect(localizeDigits('۱۲ و ٣٤', DigitStyle.latin), '12 و 34');
    });

    test('normalizeDigits converts user input to Latin', () {
      expect(normalizeDigits('۰۹۱۲'), '0912');
    });

    test('forLanguage', () {
      expect(DigitStyle.forLanguage('fa'), DigitStyle.persian);
      expect(DigitStyle.forLanguage('ar'), DigitStyle.arabic);
      expect(DigitStyle.forLanguage('en'), DigitStyle.latin);
    });
  });

  group('pageWindow', () {
    test('small totals show every page', () {
      expect(pageWindow(current: 2, total: 4), [1, 2, 3, 4]);
      expect(pageWindow(current: 1, total: 1), [1]);
      expect(pageWindow(current: 1, total: 0), isEmpty);
    });

    test('gaps become null, one-page gaps are filled', () {
      expect(pageWindow(current: 6, total: 20), [1, null, 5, 6, 7, null, 20]);
      expect(pageWindow(current: 3, total: 20), [1, 2, 3, 4, null, 20]);
      expect(pageWindow(current: 20, total: 20), [1, null, 19, 20]);
    });

    test('siblings widen the window and current is clamped', () {
      expect(
        pageWindow(current: 10, total: 20, siblings: 2),
        [1, null, 8, 9, 10, 11, 12, null, 20],
      );
      expect(pageWindow(current: 50, total: 5), [1, null, 4, 5]);
    });
  });

  group('resolveColumnWidths', () {
    Widget cell(BuildContext c, Object? r) => const SizedBox();
    final columns = <TableColumn<Object?>>[
      TableColumn(id: 'a', title: 'A', cellBuilder: cell, width: 100),
      TableColumn(id: 'b', title: 'B', cellBuilder: cell, width: 100, flex: 1),
      TableColumn(id: 'c', title: 'C', cellBuilder: cell, width: 100, flex: 3),
    ];

    test('extra space goes to flex columns by ratio', () {
      expect(resolveColumnWidths(columns, 700), [100, 200, 400]);
    });

    test('not enough space keeps minimum widths', () {
      expect(resolveColumnWidths(columns, 200), [100, 100, 100]);
      expect(resolveColumnWidths(columns, double.infinity), [100, 100, 100]);
    });
  });

  test('PageRequest equality and offset', () {
    const a = PageRequest(page: 3, pageSize: 20, filters: {'x': 1});
    const b = PageRequest(page: 3, pageSize: 20, filters: {'x': 1});
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a.offset, 40);
  });
}
