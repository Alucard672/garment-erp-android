import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/size_matrix.dart';

void main() {
  testWidgets('only existing color and size combinations accept quantity', (
    tester,
  ) async {
    final changes = <int, int>{};
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizeMatrix(
            style: const StyleDetail(
              id: 2,
              code: 'S02',
              name: '测试款',
              skus: [
                Sku(id: 4, color: '雾松绿', size: 'M'),
                Sku(id: 8, color: '米白', size: 'L'),
              ],
            ),
            quantities: const {},
            onChanged: (sku, value) => changes[sku] = value,
          ),
        ),
      ),
    );

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), '18');
    await tester.enterText(fields.at(1), '3');
    expect(changes, {4: 18, 8: 3});
  });
  testWidgets('系统大字下数量矩阵给数字和表头留足高度', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
            child: SizeMatrix(
              style: const StyleDetail(
                id: 2,
                code: 'S02',
                name: '测试款',
                skus: [Sku(id: 7, color: '白', size: 'M')],
              ),
              quantities: const {7: 12345678},
              onChanged: (_, _) {},
            ),
          ),
        ),
      ),
    );
    final table = tester.widget<DataTable>(find.byType(DataTable));
    expect(table.headingRowHeight, greaterThan(35));
    expect(table.dataRowMinHeight, greaterThan(52));
    expect(tester.getSize(find.byType(TextFormField)).width, greaterThan(120));
    expect(find.text('12345678'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('紧凑数量表可横滑到最后一个尺码继续录数', (tester) async {
    final changes = <int, int>{};
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 300,
              child: SizeMatrix(
                compact: true,
                showLineNotes: false,
                style: StyleDetail(
                  id: 2,
                  code: 'S02',
                  name: '多尺码样款',
                  skus: [
                    for (var id = 1; id <= 8; id++)
                      Sku(id: id, color: '白', size: 'S$id'),
                  ],
                ),
                quantities: const {},
                onChanged: (id, quantity) => changes[id] = quantity,
              ),
            ),
          ),
        ),
      ),
    );
    final last = find.descendant(
      of: find.byKey(const ValueKey(8)),
      matching: find.byType(TextFormField),
    );
    expect(last.hitTestable(), findsNothing);
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    final viewport = tester.getRect(find.byType(SingleChildScrollView));
    await tester.dragFrom(
      viewport.topRight + const Offset(-12, 10),
      const Offset(-230, 0),
    );
    await tester.pumpAndSettle();
    expect(scroll.position.pixels, greaterThan(0));
    await tester.ensureVisible(last);
    expect(last.hitTestable(), findsOneWidget);
    await tester.enterText(last, '3');
    expect(changes, {8: 3});
    expect(tester.takeException(), isNull);
  });
}
