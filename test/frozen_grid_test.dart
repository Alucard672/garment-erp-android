import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/record_pages.dart';

void main() {
  testWidgets('订货明细横滑后身份列留在原位，备注行仍与款号对齐', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 700,
            child: SalesGrid(
              frozenColumns: 5,
              compact: true,
              minRowHeight: 44,
              columns: const [
                (title: '序号', width: 40),
                (title: '图片', width: 50),
                (title: '款号', width: 200),
                (title: '颜色', width: 70),
                (title: '尺码', width: 60),
                (title: '数量', width: 150),
                (title: '单价', width: 190),
                (title: '备注', width: 200),
              ],
              rows: [
                for (final id in ['A', 'B'])
                  [
                    Text('序号$id'),
                    const Icon(Icons.image),
                    InkWell(onTap: () => tapped = true, child: Text('款$id')),
                    const Text('红'),
                    Text('M$id'),
                    Text('数量$id'),
                    const Text('120'),
                    Text('备注$id'),
                  ],
              ],
            ),
          ),
        ),
      ),
    );
    final anchor = tester.getCenter(find.text('款B'));
    final qty = tester.getCenter(find.text('数量B'));
    await tester.drag(
      find.byKey(const ValueKey('scrollable-detail-columns')),
      const Offset(-420, 0),
    );
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('款B')), anchor);
    expect(tester.getCenter(find.text('数量B')).dx, lessThan(qty.dx));
    expect(tester.getCenter(find.text('备注B')).dy, anchor.dy);
    expect(find.text('备注B').hitTestable(), findsOneWidget);
    await tester.tap(find.text('款B'));
    expect(tapped, isTrue);
  });
}
