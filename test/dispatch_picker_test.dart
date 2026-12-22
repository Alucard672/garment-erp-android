import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/dispatch_basket.dart';
import 'package:garment_erp_android/dispatch_quantity_pad.dart';
import 'package:garment_erp_android/dispatch_workbench.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/record_pages.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/tablet_filter_panel.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const _employee = LoginResult(
  token: 'local',
  employeeId: 1,
  username: '店员',
  expiresAt: '',
);

Future<DispatchBasket> _open(
  WidgetTester tester, {
  Size size = const Size(844, 580),
  double scale = 1,
  int count = 3,
  int? inProduction,
}) async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final rows = [
    for (int i = 0; i < count; i++)
      DispatchLine(
        orderLineId: i + 1,
        orderId: i < 2 ? 561 : 562,
        orderCode: i < 2 ? 'DH-000561' : 'DH-000562',
        customerId: 2,
        customerName: '青禾衣舍',
        orderDate: '2026-12-12',
        dueDate: '2026-12-17',
        styleCode: '68026',
        styleName: '圆领针织衫',
        color: '燕麦',
        size: i == 0 ? 'M' : 'L',
        quantity: 8,
        sent: 2,
        pending: 6,
        available: i == 1 ? -1 : null,
        inProductionQuantity: i == 1 ? inProduction : null,
        unitPrice: '128.00',
        notes: '',
      ),
  ];
  final api = ErpApi(
    client: MockClient((request) async {
      expect(request.method, 'GET');
      final data = switch (request.url.path) {
        ApiPath.dispatchGroupsList => {
          'count': 1,
          'results': [
            DispatchGroup(
              key: '2',
              title: '青禾衣舍',
              subtitle: '',
              ordered: 8 * count,
              sent: 2 * count,
              pending: 6 * count,
              lineCount: count,
            ).toJson(),
          ],
        },
        ApiPath.dispatchLinesList => {
          'count': count,
          'colors': ['燕麦'],
          'results': rows.map((r) => r.toJson()).toList(),
        },
        _ => throw StateError('unexpected ${request.url}'),
      };
      return http.Response.bytes(utf8.encode(jsonEncode(data)), 200);
    }),
  );
  addTearDown(api.close);
  final basket = DispatchBasket.forEmployee(api, _employee);
  await basket.update((items) => items[3] = (line: rows[2], quantity: 2));
  await tester.pumpWidget(
    MaterialApp(
      theme: salesTabletTheme,
      home: MediaQuery(
        data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
        child: Scaffold(
          body: DispatchWorkbench(
            api: api,
            employee: _employee,
            checkout: (_, _, _) async => null,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('dispatch-customer')));
  await tester.pumpAndSettle();
  if (find.byType(SalesGrid).evaluate().isEmpty) {
    await tester.tap(find.text('青禾衣舍').first);
    await tester.pumpAndSettle();
  }
  return basket;
}

void main() {
  final pad = find.byType(DispatchQuantityPad);
  Finder key(String text) =>
      find.descendant(of: pad, matching: find.text(text)).last;
  final fields = find.descendant(
    of: find.byType(SalesGrid),
    matching: find.byType(TextFormField),
  );
  final input = find.descendant(
    of: fields.first,
    matching: find.byType(TextField),
  );
  final add = find.widgetWithText(TabletAction, '加入配货列表');
  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('登录配货员在客户视图和连续录数时都可见，在产不改变配货上限', (tester) async {
    await _open(tester, inProduction: 108);
    final operator = find.byKey(const ValueKey('dispatch-picker'));
    void checkPicker() {
      expect(
        find.descendant(of: operator, matching: find.text('配货员')).hitTestable(),
        findsOneWidget,
      );
      expect(
        find
            .descendant(of: operator, matching: find.text(_employee.username))
            .hitTestable(),
        findsOneWidget,
      );
    }

    checkPicker();
    expect(find.text('客户 / 批次'), findsNothing);
    expect(find.textContaining('已派工未入库'), findsOneWidget);
    await tap(tester, fields.at(1));
    checkPicker();
    expect(tester.widget<DispatchQuantityPad>(pad).details, '在库 -1 ｜ 在产 108');
    expect(tester.widget<DispatchQuantityPad>(pad).maximum, 6);
    await tap(tester, key('填满待发 6 件'));
    expect(tester.widget<DispatchQuantityPad>(pad).quantity, 6);
    expect(tester.takeException(), isNull);
  });

  testWidgets('连续配货按原单分行录入，超出待发阻止加入，负库存不限制填满，跨单预览按明细替换', (tester) async {
    final basket = await _open(tester);
    await tap(tester, fields.first);
    expect(find.byKey(const ValueKey('dispatch-keyword')), findsNothing);
    expect(tester.widget<DispatchQuantityPad>(pad).title, '68026 · 燕麦 / M');
    expect(tester.widget<DispatchQuantityPad>(pad).details, '在库 —');
    expect(find.text('分享欠单'), findsOneWidget);
    expect(tester.widget<TextField>(input).enableInteractiveSelection, isFalse);
    expect(tester.getSize(fields.first).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(fields.first).width, greaterThanOrEqualTo(48));
    expect(
      tester.widget<SalesGrid>(find.byType(SalesGrid)).rowColors!.first,
      salesTint,
    );
    await tap(tester, key('4'));
    expect(find.text('加入后  2 单 · 6 件'), findsOneWidget);
    await tap(tester, key('下一行'));
    expect(tester.widget<DispatchQuantityPad>(pad).details, '在库 -1');
    await tap(tester, key('9'));
    expect(find.text('超出 3 件'), findsOneWidget);
    expect(tester.widget<TabletAction>(add).onPressed, isNull);
    await tap(tester, key('下一行'));
    expect(tester.widget<DispatchQuantityPad>(pad).subtitle, 'DH-000561');
    await tap(tester, key('填满待发 6 件'));
    expect(find.text('加入后  2 单 · 12 件'), findsOneWidget);
    await tap(tester, key('3'));
    expect(find.text('加入后  2 单 · 9 件'), findsOneWidget);
    await tap(tester, key('下一行'));
    expect(tester.widget<DispatchQuantityPad>(pad).subtitle, 'DH-000562');
    await tap(tester, key('1'));
    expect(find.text('加入后  2 单 · 8 件'), findsOneWidget);
    expect(basket.items[3]?.quantity, 2);
    await tap(tester, key('完成'));
    expect(pad, findsNothing);
    expect(find.byKey(const ValueKey('dispatch-keyword')), findsOneWidget);
    expect(find.text('本次勾选  3 行 · 8 件'), findsOneWidget);
    await tap(tester, find.text('更新配货列表'));
    expect(basket.items.map((id, pick) => MapEntry(id, pick.quantity)), {
      1: 4,
      2: 3,
      3: 1,
    });
    expect(find.text('列表已更新，尚未发货'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('配货键盘跟随当前行滚动，支持手输、取消勾选、清空和返回后保留数量', (tester) async {
    final basket = await _open(tester, count: 12);
    await tap(tester, fields.first);
    await tester.enterText(fields.first, '3');
    await tester.pump();
    expect(tester.widget<DispatchQuantityPad>(pad).quantity, 3);
    await tap(tester, find.byKey(const ValueKey('pick-1')));
    expect(tester.widget<DispatchQuantityPad>(pad).quantity, 0);
    await tap(tester, key('填满待发 6 件'));
    await tap(tester, key('清空'));
    expect(
      tester.widget<Checkbox>(find.byKey(const ValueKey('pick-1'))).value,
      isFalse,
    );
    for (int i = 1; i <= 9; i++) {
      await tap(tester, key('下一行'));
    }
    expect(fields.at(9).hitTestable(), findsOneWidget);
    await tap(tester, key('5'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(pad, findsNothing);
    expect(find.text('本次勾选  1 行 · 5 件'), findsOneWidget);
    expect(basket.items.keys, [3]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('点选数量切换原单，保留分组筛选并可直接从键盘模式更新列表', (tester) async {
    final basket = await _open(tester);
    final keyword = find.byKey(const ValueKey('dispatch-keyword'));
    await tester.enterText(keyword, '青禾');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tap(tester, fields.at(2));
    await tap(tester, key('5'));
    await tap(tester, fields.at(1));
    await tap(tester, key('2'));
    expect(find.text('加入后  2 单 · 7 件'), findsOneWidget);
    await tap(tester, key('收起键盘'));
    expect(tester.widget<TextField>(keyword).controller!.text, '青禾');
    await tap(tester, fields.at(2));
    await tap(tester, key('3'));
    expect(find.text('加入后  2 单 · 5 件'), findsOneWidget);
    await tap(tester, find.text('更新配货列表'));
    expect(pad, findsNothing);
    expect(basket.items[2]?.quantity, 2);
    expect(basket.items[3]?.quantity, 3);
    expect(tester.takeException(), isNull);
  });

  for (final (size, scale) in [
    (const Size(960, 420), 1.0),
    (const Size(960, 640), 1.6),
  ]) {
    testWidgets('配货窗口 $size 字号 $scale 保留原生输入与加减', (tester) async {
      await _open(tester, size: size, scale: scale);
      expect(find.text('配货员').hitTestable(), findsOneWidget);
      expect(find.text(_employee.username).hitTestable(), findsOneWidget);
      await tester.ensureVisible(fields.first);
      await tap(tester, fields.first);
      expect(pad, findsNothing);
      expect(
        tester.widget<TextField>(input).enableInteractiveSelection,
        isTrue,
      );
      await tester.enterText(fields.first, '5');
      await tester.pump();
      expect(find.text('本次勾选  1 行 · 5 件'), findsOneWidget);
      expect(find.byKey(const ValueKey('dispatch-qty-plus-1')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
