import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/list_filter_fields.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/sales_fields.dart';
import 'package:garment_erp_android/search_picker.dart';

void main() {
  testWidgets('紧凑单头的长标签保持字号，编辑时描边跟随实际输入焦点', (tester) async {
    const field = ValueKey('amount');
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.25)),
            child: const SizedBox(
              width: 210,
              child: InlineSalesFields(
                labelWidth: 48,
                height: 32,
                child: SalesFieldSurface(
                  label: '收款金额（元）',
                  child: TextField(
                    key: field,
                    decoration: InputDecoration.collapsed(hintText: '0.00'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final label = find.text('收款金额\n（元）');
    expect(tester.widget<Text>(label).style!.fontSize, TabletUi.caption);
    expect(tester.getSize(label).height, lessThanOrEqualTo(32));
    final frame = find.ancestor(
      of: find.byKey(field),
      matching: find.byWidgetPredicate(
        (w) => w is Material && w.shape is RoundedRectangleBorder,
      ),
    );
    await tester.tap(find.byKey(field));
    await tester.pump();
    final shape =
        tester.widget<Material>(frame.first).shape! as RoundedRectangleBorder;
    expect(shape.side.color, salesPrimary);
    expect(tester.takeException(), isNull);
  });
  testWidgets('可从字段标题展开枚举与档案并识别当前勾选项', (tester) async {
    String? selected = '张三';
    var opened = 0;
    String? status;
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: SizedBox(
            width: 180,
            child: StatefulBuilder(
              builder: (context, setState) => Column(
                children: [
                  ListFilterSelect<String>(
                    label: '单据状态',
                    value: status,
                    valueText: status ?? '全部',
                    options: const {'全部': '全部', '已停用': '已停用'},
                    onSelected: (v) => setState(() => status = v),
                  ),
                  ListFilterLookup<String>(
                    label: '客户',
                    allLabel: '全部客户',
                    value: selected,
                    name: (v) => v,
                    code: (v) => v == '张三' ? 'C001' : 'C002',
                    load: (_, _) async {
                      opened++;
                      return (items: ['张三', '李四'], hasNext: false);
                    },
                    onSelected: (v) => setState(() => selected = v),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('单据状态'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    await tester.tap(find.text('已停用'));
    await tester.pumpAndSettle();
    expect(status, '已停用');

    await tester.tap(find.text('客户'));
    await tester.pumpAndSettle();
    expect(opened, 1);
    final checked = find.widgetWithText(MenuItemButton, 'C001');
    expect(
      find.descendant(of: checked, matching: find.byIcon(Icons.check_rounded)),
      findsOneWidget,
    );
    await tester.tap(find.text('李四'));
    await tester.pumpAndSettle();
    expect(selected, '李四');
  });
  testWidgets('一条搜索结果只显示一次名称，横屏键盘出现后可清除并选择', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 480);
    addTearDown(tester.view.reset);
    final queries = <String>[];
    String? picked;
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                picked = await showDialog<String>(
                  context: context,
                  builder: (_) => SearchPicker<String>(
                    title: '选择供应商',
                    hint: '输入名称',
                    label: (item) => item,
                    code: (item) => item,
                    load: (query, _) async {
                      queries.add(query);
                      return (
                        items: [query.isEmpty ? '云杉' : '云朵'],
                        hasNext: false,
                      );
                    },
                  ),
                );
              },
              child: const Text('打开'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(find.text('云杉'), findsOneWidget);
    expect(find.text('上一页'), findsNothing);
    expect(
      tester.getTopLeft(find.text('取消')).dy -
          tester.getBottomLeft(find.text('云杉')).dy,
      lessThan(80),
    );
    await tester.enterText(find.byType(TextField), '云朵');
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.viewInsets = const FakeViewPadding(bottom: 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('查询'));
    await tester.pumpAndSettle();
    expect(find.text('云朵').hitTestable(), findsWidgets);
    expect(queries, ['', '云朵']);
    await tester.tap(
      find.descendant(
        of: find.byType(SearchPicker<String>),
        matching: find.text('清除'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('云杉'));
    await tester.pumpAndSettle();
    expect(picked, '云杉');
    expect(queries, ['', '云朵', '']);
    expect(tester.takeException(), isNull);
  });
}
