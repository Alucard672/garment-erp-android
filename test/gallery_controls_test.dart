import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/design_system/gallery/gallery_controls.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/document_list_filters.dart';
import 'package:garment_erp_android/record_pages.dart';

Future<void> _show(WidgetTester tester, Widget sample) => tester.pumpWidget(
  MaterialApp(
    theme: salesTabletTheme,
    home: Scaffold(body: ListView(children: [sample])),
  ),
);

void main() {
  testWidgets('单据筛选示例使用真实控件，可展开和提交明细条件', (tester) async {
    await _show(tester, const GalleryTable());
    final toggle = find.text('销售订货筛选示例');
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    final filter = find.byType(DocumentListFilters);
    Finder action(String label) =>
        find.descendant(of: filter, matching: find.text(label));
    await tester.ensureVisible(action('筛选'));
    await tester.tap(action('筛选'));
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('document-style_code'));
    await tester.enterText(field, '68026');
    await tester.ensureVisible(action('查询'));
    await tester.tap(action('查询'));
    await tester.pumpAndSettle();
    expect(action('筛选 (1)'), findsOneWidget);
    expect(field, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('组合筛选可折叠、取消和移除，保留快捷客户选择', (tester) async {
    await _show(tester, const GalleryTable());
    Future<void> tap(Finder target) async {
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    expect(find.byTooltip('单据状态'), findsNothing);
    await tap(find.byTooltip('客户名称'));
    await tap(find.widgetWithText(PopupMenuItem<String>, '春禾服饰'));
    expect(find.text('共 2 条示例单据'), findsOneWidget);
    await tap(find.text('筛选'));
    await tap(find.byTooltip('单据状态'));
    await tap(find.widgetWithText(PopupMenuItem<String>, '已修改'));
    await tap(find.text('取消'));
    expect(find.text('共 2 条示例单据'), findsOneWidget);
    await tap(find.text('筛选'));
    await tap(find.byTooltip('单据状态'));
    await tap(find.widgetWithText(PopupMenuItem<String>, '已修改'));
    await tap(find.text('查询'));
    expect(find.text('筛选 (1)'), findsOneWidget);
    expect(find.text('共 1 条示例单据'), findsOneWidget);
    await tap(find.byTooltip('移除已修改'));
    expect(find.text('共 2 条示例单据'), findsOneWidget);
    await tap(find.text('清除'));
    expect(find.text('共 3 条示例单据'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('表格对全部结果排序后分页，查询和清除返回第一页', (tester) async {
    await _show(tester, const GalleryTable());
    double row(String code) => tester.getCenter(find.text(code)).dy;
    expect(row('XS-001'), lessThan(row('XS-002')));
    expect(find.byType(SalesListPagination), findsOneWidget);
    expect(find.text('XS-003'), findsNothing);
    await tester.tap(find.byTooltip('下一页'));
    await tester.pumpAndSettle();
    expect(find.text('第 2 / 2 页'), findsOneWidget);
    expect(find.text('XS-003'), findsOneWidget);
    await tester.tap(find.byTooltip('数量：点击正序排列'));
    await tester.pumpAndSettle();
    expect(row('XS-002'), lessThan(row('XS-003')));
    expect(find.text('第 1 / 2 页'), findsOneWidget);
    expect(find.text('XS-001'), findsNothing);
    await tester.tap(find.byTooltip('下一页'));
    await tester.pumpAndSettle();
    expect(find.text('XS-001'), findsOneWidget);
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, '下一页'))
          .onPressed,
      isNull,
    );
    await tester.enterText(find.byType(TextField), 'xs-003');
    await tester.tap(find.text('查询'));
    await tester.pumpAndSettle();
    expect(find.text('XS-001'), findsNothing);
    expect(find.text('¥240.00'), findsOneWidget);
    expect(find.text('共 1 条示例单据'), findsOneWidget);
    expect(find.text('第 1 / 1 页'), findsOneWidget);
    await tester.tap(find.text('清除'));
    await tester.pumpAndSettle();
    expect(row('XS-001'), lessThan(row('XS-002')));
    expect(find.text('第 1 / 2 页'), findsOneWidget);
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, '上一页'))
          .onPressed,
      isNull,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('输入框校验、焦点与按钮加载', (tester) async {
    await _show(tester, const GalleryControls());
    expect(find.text('请输入正整数'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), '4');
    await tester.pumpAndSettle();
    expect(find.text('请输入正整数'), findsNothing);
    await tester.tap(find.text('定位输入框'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byType(TextField).first)
          .focusNode!
          .hasFocus,
      isTrue,
    );
    await tester.tap(find.text('模拟加载'));
    await tester.pump();
    expect(find.text('加载中'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('示例加载完成'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('确认弹窗和抽屉关联真实反馈与重试', (tester) async {
    await _show(tester, const GalleryOverlays());
    await tester.tap(find.text('确认弹窗'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认'));
    await tester.pumpAndSettle();
    expect(find.text('示例设置已保存'), findsOneWidget);
    await tester.tap(find.text('打开抽屉'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(Drawer), matching: find.text('错误')),
    );
    await tester.pumpAndSettle();
    expect(find.text('示例加载失败'), findsOneWidget);
    await tester.tap(find.text('重试'));
    await tester.pump();
    expect(find.text('示例加载失败'), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('示例已就绪'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
