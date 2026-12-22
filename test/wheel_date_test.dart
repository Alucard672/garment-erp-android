import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/wheel_date.dart';

void main() {
  testWidgets('日期弹窗在屏幕内，点选后回填，点外部取消，支持清空', (tester) async {
    final controller = TextEditingController(text: '2024-02-28');
    final changes = <String>[];
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomRight,
            child: SizedBox(
              width: 130,
              child: WheelDateInput(
                label: '日期',
                showFilterLabel: true,
                controller: controller,
                decoration: const InputDecoration(),
                onChanged: changes.add,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tapAt(tester.getCenter(find.text('日期')));
    await tester.pumpAndSettle();
    final picker = find.byType(BusinessCalendar);
    expect(
      tester.getBottomRight(picker).dy,
      lessThan(tester.getTopLeft(find.byType(TextField)).dy),
    );
    await tester.tap(find.text('2024年'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(YearPicker),
        matching: find.textContaining('2025'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('2月'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('11月'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('23'));
    await tester.pumpAndSettle();
    expect(changes, ['2025-11-23']);
    expect(controller.text, '2025-11-23');
    expect(picker, findsNothing);

    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();

    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(controller.text, '2025-11-23');
    await tester.tap(find.byTooltip('清空日期'));
    await tester.pumpAndSettle();
    expect(changes, ['2025-11-23', '']);
    expect(picker, findsNothing);
    await tester.tap(find.byTooltip('选择日期'));
    await tester.pumpAndSettle();
    expect(picker, findsOneWidget);
    await tester.tap(find.text('键盘输入'));
    await tester.pumpAndSettle();
    expect(picker, findsNothing);
    await tester.enterText(find.byType(TextField), '2026-11-22');
    expect(changes.last, '2026-11-22');
  });
}
