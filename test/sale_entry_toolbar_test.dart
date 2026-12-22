import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/design_system/templates/sale_entry_toolbar.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/tablet_filter_panel.dart';

void main() {
  testWidgets('销售开单工具栏共用基线，独立按钮的上下留白也能点中', (tester) async {
    final tapped = <String>[];
    Future<void> show(double width, double scale) async {
      final tools = [
        for (final label in ['特殊货品', '粘贴', '图片选款', '复制', '挂单', '历史记录'])
          TabletAction(label, onPressed: () => tapped.add(label)),
      ];
      await tester.pumpWidget(
        MaterialApp(
          theme: salesTabletTheme,
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: MediaQuery(
                  data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                  child: SaleEntryToolbar(
                    title: '销售单',
                    editing: false,
                    save: TabletAction.documentSave(
                      '保存',
                      onPressed: () => tapped.add('保存'),
                    ),
                    back: TabletAction('返回', onPressed: () => tapped.add('返回')),
                    tools: tools,
                    priorityTool: tools[3],
                    more: [
                      TabletAction('保存草稿', onPressed: () => tapped.add('草稿')),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    await tester.binding.setSurfaceSize(const Size(960, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await show(856, 1);
    final save = find.widgetWithText(TabletAction, '保存');
    final second = find.widgetWithText(TextButton, '特殊货品');
    final rect = tester.getRect(save);
    final next = tester.getRect(second);
    expect(rect.height, kMinInteractiveDimension);
    expect(rect.width, greaterThanOrEqualTo(kMinInteractiveDimension));
    expect(
      tester
          .getSize(find.descendant(of: save, matching: find.byType(Material)))
          .height,
      40,
    );
    expect(rect.left, greaterThan(next.right));
    expect(rect.right, 844);
    expect(rect.top, next.top);
    expect(tester.getCenter(find.text('销售单')).dy, rect.center.dy);
    await tester.tapAt(Offset(rect.center.dx, rect.top + 1));
    await tester.tapAt(Offset(next.center.dx, next.bottom - 1));
    expect(tapped, ['保存', '特殊货品']);

    await show(390, 1.6);
    expect(find.text('复制').hitTestable(), findsOneWidget);
    expect(find.text('历史记录'), findsNothing);
    await tester.tap(find.text('更多'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('历史记录'));
    await tester.pumpAndSettle();
    expect(tapped.last, '历史记录');
    expect(tester.takeException(), isNull);
  });
}
