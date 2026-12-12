import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paged_admin_table/paged_admin_table.dart';
import 'package:paged_admin_table_example/main.dart';

void main() {
  testWidgets('demo loads, edits a row in place and switches language',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const DemoApp());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('کاربران'), findsOneWidget);
    expect(find.text('۱ تا ۱۵ از ۲۳۷'), findsOneWidget);

    await tester.tap(find.text('user1@example.com'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('بیننده').last);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    final firstRole = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Chip),
    );
    expect(
      tester
          .widget<Text>(
              find.descendant(of: firstRole.first, matching: find.byType(Text)))
          .data,
      'بیننده',
    );

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('Users'), findsOneWidget);
    expect(find.text('1–15 of 237'), findsOneWidget);
    expect(find.byType(PagedTable<User>), findsOneWidget);
  });
}
