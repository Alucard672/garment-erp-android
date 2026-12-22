import 'production_access_fixture.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart' as td;
import 'package:garment_erp_android/tablet_filter_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/record_pages.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/design_system/templates/sale_entry_toolbar.dart';
import 'package:garment_erp_android/dispatch_basket.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/order_fulfillment.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/style_details.dart';
import 'package:garment_erp_android/workspace_pages.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/legacy_document_client.dart';
import 'support/order_dispatch_host.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const _employee = LoginResult(
  token: 'test',
  employeeId: 1,
  username: 'staff',
  expiresAt: '2026-12-01',
  defaultWarehouse: WarehouseRead(id: 4, code: 'A', name: '卡美澜'),
);

http.Response _records(List<Map<String, dynamic>> items) => http.Response.bytes(
  utf8.encode(jsonEncode({'count': items.length, 'results': items})),
  200,
);

const _shippingOrder = OrderRead(
  id: 3,
  code: 'SO-3',
  customerName: '测试客户',
  dueDate: '2026-12-01',
  confirmedAt: '2026-11-17T08:00:00Z',
  lines: [
    OrderLineRead(
      id: 5,
      skuId: 1,
      styleCode: 'A0001',
      styleName: '毛衣',
      color: '红色',
      size: 'S',
      quantity: 5,
      sent: 2,
      unitPrice: '22.00',
    ),
  ],
);

void main() {
  for (final priceOnly in [false, true]) {
    testWidgets('按订货销售单从详情编辑${priceOnly ? '单价' : '数量'}，无效输入被拦，重试复用原请求', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const line = ShipmentLineRead(
        id: 44,
        orderLineId: 5,
        styleCode: 'A0001',
        styleName: '毛衣',
        color: '红色',
        size: 'S',
        unitPrice: '19.50',
        quantity: 1,
        returnable: 1,
      );
      final sale = ShipmentRead(
        id: 7,
        code: 'XS-7',
        orderId: 3,
        orderCode: 'SO-3',
        customer: '客户',
        warehouseName: '仓库',
        quantity: 1,
        postedAt: '2026-11-28T01:00:00Z',
        lines: [line],
        isDirect: false,
        canEditOrderLines: true,
        canEditOrderLinePrices: priceOnly ? true : null,
        canEditNotes: true,
      );
      final posts = <Map<String, dynamic>>[];
      final api = ErpApi(
        client: MockClient((request) async {
          Object result;
          if (request.url.path == ApiPath.ordersRetrieve(3)) {
            result = _shippingOrder.toJson();
          } else {
            expect(
              request.url.path,
              ApiPath.shipmentsReviseOrderLinesCreate(7),
            );
            expect(request.method, 'POST');
            posts.add(jsonDecode(request.body) as Map<String, dynamic>);
            if (posts.length == 1) return http.Response('{}', 503);
            if (posts.length == 2) return http.Response('{}', 401);
            result = {...sale.toJson(), 'id': 9, 'is_modified': true};
          }
          return http.Response.bytes(utf8.encode(jsonEncode(result)), 200);
        }),
      );
      addTearDown(api.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: salesTabletTheme,
          home: SalesShell(
            section: SalesSection.fulfillment,
            onNavigate: (_) {},
            onScan: null,
            onLogout: null,
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () => showShipmentDetails(
                  context,
                  sale,
                  api: api,
                  token: 'test',
                  employee: _employee,
                ),
                child: const Text('查看单据'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('查看单据'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('编辑'));
      await tester.pumpAndSettle();
      final toolbar = find.byType(SaleEntryToolbar);
      Finder action(String text) =>
          find.descendant(of: toolbar, matching: find.text(text));
      final title = action('编辑销售单 · XS-7');
      expect(action('编辑中'), findsOneWidget);
      expect(action('更多'), findsNothing);
      final back = tester.getCenter(action('返回'));
      final save = tester.getCenter(action('保存'));
      expect(tester.getCenter(title).dy, closeTo(save.dy, 1));
      expect(back.dy, closeTo(save.dy, 1));
      expect(back.dx, lessThan(save.dx));
      expect(find.text('往来管理').hitTestable(), findsOneWidget);
      final qty = find.byKey(const ValueKey('revision-qty-5'));
      final price = find.byKey(const ValueKey('revision-price-5'));
      if (priceOnly) {
        expect(tester.widget<TextFormField>(price).initialValue, '19.50');
        await tester.enterText(price, '1.234');
      } else {
        expect(price, findsNothing);
        await tester.enterText(qty, '5');
      }
      await tester.pump();
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(priceOnly ? '成交单价无效' : '最多可发 4 件'),
        findsOneWidget,
      );
      expect(posts, isEmpty);
      await tester.enterText(
        priceOnly ? price : qty,
        priceOnly ? '21.23' : '3',
      );
      await tester.pump();
      expect(find.text(priceOnly ? '¥21.23' : '¥58.50'), findsOneWidget);
      await tester.pump();
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(action('待核对'), findsOneWidget);
      await tester.tap(find.text('重试保存'));
      await tester.pumpAndSettle();
      expect(action('待核对'), findsOneWidget);
      expect(posts.last, posts.first);
      await tester.tap(find.text('重试保存'));
      await tester.pumpAndSettle();
      expect(posts, hasLength(3));
      expect(posts.last, posts.first);
      expect(posts.first['lines'].single['order_line_id'], 5);
      expect(posts.first['lines'].single['quantity'], priceOnly ? 1 : 3);
      expect(
        posts.first['lines'].single['unit_price'],
        priceOnly ? '21.23' : null,
      );
      expect(find.text('销售单 XS-7'), findsOneWidget);
      expect(find.text('已修改'), findsOneWidget);
    });
  }

  for (final direct in [true, false]) {
    testWidgets('${direct ? '销售单' : '订货单'}详情分开停用和编辑，窄屏大字可换行并取消停用', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1024, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final api = ErpApi(client: MockClient((_) => fail('取消停用不应发请求')));
      addTearDown(api.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: salesTabletTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: withProduction(context, child),
          ),
          home: const Scaffold(),
        ),
      );
      final context = tester.element(find.byType(Scaffold));
      if (direct) {
        showShipmentDetails(
          context,
          const ShipmentRead(
            id: 7,
            code: 'XS-7',
            orderCode: 'DH-5',
            customer: '客户',
            customerCode: 'C-5',
            warehouseName: '仓库',
            quantity: 1,
            postedAt: '2026-11-28T01:00:00Z',
            lines: [],
            isDirect: true,
            canEdit: true,
            canEditNotes: true,
            canCopy: true,
          ),
          api: api,
          token: _employee.token,
          employee: _employee,
        );
      } else {
        showOrderDetails(
          context,
          OrderRead.fromJson({
            ..._shippingOrder.toJson(),
            'customer_code': 'C-5',
            'can_edit': true,
            'can_void': true,
            'can_copy': true,
            'can_edit_notes': true,
          }),
          api: api,
          employee: _employee,
        );
      }
      await tester.pumpAndSettle();
      final left = tester.getCenter(find.text('停用')).dx;
      final right = tester.getCenter(find.text('编辑')).dx;
      expect(left, lessThan(tester.getCenter(find.text('打印')).dx));
      expect(find.text('微信分享'), direct ? findsOneWidget : findsNothing);
      expect(right, greaterThan(tester.getCenter(find.text('复制')).dx));
      await tester.binding.setSurfaceSize(const Size(430, 760));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (final label in [
        '停用',
        direct ? '操作记录' : '导出工艺单',
        '打印',
        if (direct) '微信分享',
        '复制',
        if (!direct) '修改备注',
        '编辑',
      ]) {
        expect(find.text(label).hitTestable(), findsOneWidget);
      }
      await tester.tap(find.text('停用'));
      await tester.pumpAndSettle();
      expect(find.text('确认停用'), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(find.text('编辑').hitTestable(), findsOneWidget);
    });
  }

  testWidgets('按订货发货可编辑备注，操作记录展示经办人和变更前后值', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const sale = ShipmentRead(
      id: 7,
      code: 'XS-7',
      orderCode: 'DH-5',
      customer: '客户',
      warehouseName: '仓库',
      quantity: 1,
      postedAt: '2026-11-28T01:00:00Z',
      lines: [],
      isDirect: false,
      canEdit: false,
      canEditNotes: true,
    );
    final reads = <String>[];
    var available = false;
    final api = ErpApi(
      client: MockClient((request) async {
        reads.add(request.url.path);
        if (!available) return http.Response('{}', 500);
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'events': [
                {
                  'occurred_at': '2026-11-28T02:30:00Z',
                  'actor': '员工甲',
                  'action': '修改备注',
                  'details': ['整单备注：原备注 → 新备注'],
                },
              ],
            }),
          ),
          200,
        );
      }),
    );
    addTearDown(api.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showShipmentDetails(
                context,
                sale,
                api: api,
                token: 'test',
                employee: _employee,
              ),
              child: const Text('查看单据'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('查看单据'));
    await tester.pumpAndSettle();
    expect(reads, isEmpty);
    expect(find.text('停用'), findsNothing);
    expect(find.text('复制'), findsNothing);
    expect(find.text('编辑'), findsNothing);
    await tester.tap(find.text('编辑备注'));
    await tester.pumpAndSettle();
    expect(find.text('修改备注 · XS-7'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('操作记录'));
    await tester.pumpAndSettle();
    expect(find.text('重试'), findsOneWidget);
    available = true;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(reads, [
      ApiPath.shipmentsHistoryRetrieve(7),
      ApiPath.shipmentsHistoryRetrieve(7),
    ]);
    for (final text in [
      '操作记录 · XS-7',
      '员工甲',
      '2026-11-28 10:30:00',
      '整单备注：原备注 → 新备注',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
  });

  testWidgets('配货入口只出现在销售订货，打开后可继续选货', (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    await tester.binding.setSurfaceSize(const Size(1024, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final requests = <String>[];
    final api = ErpApi(
      client: MockClient((request) async {
        requests.add(request.url.path);
        return _records([]);
      }),
    );
    addTearDown(api.close);
    const line = DispatchLine(
      orderLineId: 5,
      orderId: 3,
      orderCode: 'SO-3',
      customerId: 1,
      customerName: '测试客户',
      orderDate: '2026-11-17',
      dueDate: '2026-12-01',
      styleCode: 'A0001',
      styleName: '毛衣',
      color: '红色',
      size: 'S',
      quantity: 5,
      sent: 2,
      pending: 3,
      unitPrice: '22.00',
      notes: '',
    );
    final basket = DispatchBasket.forEmployee(api, _employee);
    await basket.update((items) => items[5] = (line: line, quantity: 2));
    for (final page in [
      WorkspacePages(
        api: api,
        employee: _employee,
        section: SalesSection.orders,
        onNewOrder: () {},
      ),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: salesTabletTheme,
          home: SalesShell(
            section: SalesSection.orders,
            onNavigate: (_) {},
            onScan: null,
            onLogout: null,
            child: page,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('配货列表'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, '配货列表'), findsOneWidget);
      expect(find.text('往来管理').hitTestable(), findsOneWidget);
      expect(find.byKey(const ValueKey('dispatch-keyword')), findsNothing);
      expect(find.byKey(const ValueKey('ship-3')), findsOneWidget);
      expect(find.textContaining('SO-3'), findsNothing);
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      expect(find.text('配货列表'), findsOneWidget);
      expect(find.byKey(const ValueKey('ship-3')), findsNothing);
      final groupReads = requests
          .where((p) => p == ApiPath.dispatchGroupsList)
          .length;
      await tester.tap(find.text('配货列表'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('继续选货'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('dispatch-keyword')), findsOneWidget);
      expect(find.text('往来管理').hitTestable(), findsOneWidget);
      expect(
        requests.where((p) => p == ApiPath.dispatchGroupsList).length,
        greaterThan(groupReads),
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('配货列表'), findsOneWidget);
      expect(find.byKey(const ValueKey('dispatch-keyword')), findsNothing);
      expect(find.byKey(const ValueKey('ship-3')), findsNothing);
    }
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: OrderFulfillment(api: api, employee: _employee),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final label in ['销售单', '按订货发货', '配货列表']) {
      expect(find.text(label), findsNothing);
    }
  });

  testWidgets('订货与发货行按实际履约状态区分，付款方式不改变底色', (tester) async {
    var shipmentQueries = 0;
    final order = _shippingOrder.toJson();
    final line = _shippingOrder.lines.single.toJson();
    final api = ErpApi(
      client: MockClient((request) async {
        if (request.url.path.startsWith('/api/v1/shipments/')) {
          if (request.url.path == ApiPath.shipmentsList) shipmentQueries++;
          final shipments = [
            for (final (id, payment) in [
              (1, 'unpaid'),
              (2, 'cash'),
              (3, ''),
              (4, ''),
            ])
              ShipmentRead(
                id: id,
                code: 'SH-$id',
                isVoid: id == 4,
                isModified: id >= 3,
                hasSharedVersion: id == 3,
                orderCode: 'SO-$id',
                customer: '客户 $id',
                warehouseName: '发货仓',
                quantity: 2,
                postedAt: '2026-11-17T08:00:00Z',
                paymentMethod: PaymentMethod.fromCode(payment),
                lines: const [],
              ).toJson(),
          ];
          return request.url.path.endsWith("/1/")
              ? http.Response.bytes(
                  utf8.encode(jsonEncode(shipments.first)),
                  200,
                )
              : _records(shipments);
        }
        return _records([
          for (final (id, sent, payment) in [
            (1, 0, 'unpaid'),
            (2, 2, 'unpaid'),
            (3, 5, 'unpaid'),
          ])
            {
              ...order,
              'id': id,
              'code': 'SO-$id',
              'payment_method': payment,
              'lines': [
                {...line, 'sent': sent},
              ],
            },
        ]);
      }),
    );
    addTearDown(api.close);
    await tester.binding.setSurfaceSize(const Size(1024, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: OrderDispatchHost(api: api, employee: _employee),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('从订货进入发货'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('按单查询'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('订单范围'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('全部订单').last);
    await tester.pumpAndSettle();

    expect(find.text('订 5 件 · 待发 3 件'), findsOneWidget);
    await tester.tap(find.byTooltip('切换到明细表格'));
    await tester.pumpAndSettle();
    List<Color?> rowColors() {
      final sections = tester
          .widgetList<Table>(find.byType(Table))
          .map(
            (table) => [
              for (final row in table.children.skip(1))
                (row.decoration! as BoxDecoration).color,
            ],
          )
          .toList();
      for (final section in sections.skip(1)) {
        expect(section, sections.first, reason: '冻结区域和滚动区域的同一行底色应相同');
      }
      return sections.first;
    }

    Finder labelInGrid(String label) =>
        find.descendant(of: find.byType(Table), matching: find.text(label));

    expect(labelInGrid('待发货'), findsOneWidget);
    expect(labelInGrid('部分发货'), findsOneWidget);
    expect(labelInGrid('已发齐'), findsOneWidget);
    expect(labelInGrid('¥110.00'), findsNWidgets(3));
    expect(labelInGrid('未付'), findsNWidgets(3));
    final orderColors = rowColors().toSet();
    expect(orderColors, hasLength(3));
    expect(
      tester.getTopLeft(find.text('SO-2')).dy -
          tester.getTopLeft(find.text('SO-1')).dy,
      lessThan(60),
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(labelInGrid('数量'), findsOneWidget);
    expect(labelInGrid('已保存'), findsNWidgets(2));
    expect(labelInGrid('已停用'), findsOneWidget);
    expect(labelInGrid('已修改'), findsOneWidget);
    expect(labelInGrid('改'), findsNWidgets(2));
    expect(
      tester.widget<Text>(labelInGrid('改').first).style?.color,
      salesErrorInk,
    );
    expect(find.byIcon(td.TIcons.logo_wechat_stroke_filled), findsOneWidget);
    expect(labelInGrid('未分享'), findsNWidgets(3));
    expect(labelInGrid('现金'), findsOneWidget);
    expect(labelInGrid('未付'), findsOneWidget);
    final shipmentColors = rowColors();
    expect(shipmentColors.take(3).toSet(), {
      SalesDocumentStatus.posted.surface,
    });
    expect(shipmentColors.last, salesDisabledRow);
    expect(orderColors.intersection(shipmentColors.toSet()), isEmpty);

    await tester.binding.setSurfaceSize(const Size(720, 640));
    await tester.pumpAndSettle();
    final beforeDetail = shipmentQueries;
    await tester.tap(find.text('SH-1'));
    await tester.pumpAndSettle();
    expect(find.text('销售单 SH-1'), findsOneWidget);
    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
    expect(find.text('SH-1'), findsOneWidget);
    expect(shipmentQueries, beforeDetail);
  });

  testWidgets('订货单详情按款号分表，尺码横排且保留每格明细', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const order = OrderRead(
      id: 3,
      code: 'SO-3',
      customerName: '测试客户',
      dueDate: '2026-12-01',
      confirmedAt: '2026-11-17T08:00:00Z',
      lines: [
        OrderLineRead(
          id: 1,
          skuId: 1,
          styleCode: 'A0001',
          styleName: '毛衣',
          color: '红色',
          size: 'S',
          quantity: 5,
          sent: 2,
          unitPrice: '22.00',
          notes: '单独装箱',
        ),
        OrderLineRead(
          id: 2,
          skuId: 2,
          styleCode: 'A0001',
          styleName: '毛衣',
          color: '红色',
          size: 'M',
          quantity: 2,
          sent: 0,
          unitPrice: '23.00',
        ),
        OrderLineRead(
          id: 3,
          skuId: 3,
          styleCode: 'A0001',
          styleName: '毛衣',
          color: '白色',
          size: 'S',
          quantity: 4,
          sent: 0,
          unitPrice: '22.00',
        ),
        OrderLineRead(
          id: 4,
          skuId: 4,
          styleCode: 'A0002',
          styleName: '针织衫',
          color: '蓝色',
          size: 'L',
          quantity: 6,
          sent: 0,
          unitPrice: '30.00',
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showOrderDetails(context, order),
              child: const Text('打开订货单'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开订货单'));
    await tester.pumpAndSettle();
    final small = find.text('S');
    final medium = find.text('M');
    expect(tester.getTopLeft(small).dy, tester.getTopLeft(medium).dy);
    expect(tester.getTopLeft(small).dx, lessThan(tester.getTopLeft(medium).dx));
    expect(find.text('红色'), findsOneWidget);
    expect(find.text('白色'), findsOneWidget);
    expect(find.text('订货 5 · 待发 3'), findsOneWidget);
    expect(find.text('¥23'), findsOneWidget);
    expect(find.text('单独装箱'), findsOneWidget);
    expect(find.text('—'), findsWidgets);
    expect(find.text('A0002  针织衫'), findsOneWidget);
    expect(find.text('L'), findsOneWidget);
  });

  testWidgets('loads confirmed orders from the API with an empty database', (
    tester,
  ) async {
    final requested = <Uri>[];
    final api = ErpApi(
      client: legacyDocumentClient((request) async {
        requested.add(request.url);
        expect(request.headers['Authorization'], 'Bearer test');
        return http.Response(
          '{"count":0,"next":null,"previous":null,"results":[]}',
          200,
        );
      }),
    );
    addTearDown(api.close);
    await tester.binding.setSurfaceSize(const Size(1280, 752));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: OrderDispatchHost(
          api: api,
          employee: const LoginResult(
            token: 'test',
            employeeId: 1,
            username: 'staff',
            expiresAt: '2026-12-01',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(requested.single.path, '/api/v1/shipments/');
    expect(requested.single.queryParameters['is_void'], 'false');
    expect(find.text('暂无销售单。'), findsOneWidget);
    expect(find.text('销售单'), findsNothing);
    await tester.tap(find.text('从订货进入发货'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('按单查询'));
    await tester.pumpAndSettle();
    expect(requested.last.path, '/api/v1/orders/');
    expect(requested.last.queryParameters['pending'], 'false');
    expect(find.text('自由开单'), findsNothing);
    expect(find.text('开单发货'), findsNothing);
    expect(find.textContaining('暂无已确认订货单'), findsOneWidget);

    await tester.tap(find.byTooltip('订单范围'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('待发订单').last);
    await tester.pumpAndSettle();
    expect(requested.last.queryParameters['pending'], 'true');

    expect(find.text('订货发货'), findsOneWidget);
    await tester.tap(find.text('选订货单'));
    await tester.pumpAndSettle();
    expect(find.text('选择待发订货单'), findsOneWidget);
    expect(requested.last.queryParameters['pending'], 'true');
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('暂无销售单。'), findsOneWidget);
  });

  testWidgets('销售单直接开单，按订货发货仍可分批发货并保留重试请求', (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    final requested = <http.Request>[];
    final shipments = <Map<String, dynamic>>[];
    var direct = false;
    const stock = -2;
    final api = ErpApi(
      client: legacyDocumentClient((request) async {
        requested.add(request);
        if (request.url.path == '/api/v1/staff/clerks/') {
          return _records([
            {'id': 7, 'username': 'clerk', 'name': '李制单'},
          ]);
        }
        final savedSale = {
          'id': 9,
          'code': 'SH-9',
          'order_code': _shippingOrder.code,
          'customer': _shippingOrder.customerName,
          'warehouse_name': '卡美澜',
          'quantity': 3,
          'posted_at': '2026-11-17T08:00:00Z',
          'lines': [
            {
              'id': 10,
              'style_id': 12,
              'style_code': 'A0001',
              'style_name': '毛衣',
              'color': '红色',
              'size': 'S',
              'quantity': 3,
              'returnable': 3,
              'unit_price': '22.00',
            },
          ],
          'clerk_name': '李制单',
          'receivable_amount': '66.00',
        };
        return switch (request.url.path) {
          '/api/v1/shipments/' => _records([
            if (shipments.length > 1) savedSale,
          ]),
          '/api/v1/shipments/9/' => http.Response.bytes(
            utf8.encode(jsonEncode(savedSale)),
            200,
          ),
          '/api/v1/orders/' => _records([_shippingOrder.toJson()]),
          '/api/v1/orders/3/' => http.Response.bytes(
            utf8.encode(jsonEncode(_shippingOrder.toJson())),
            200,
          ),
          '/api/v1/orders/3/availability/' => () {
            expect(request.url.queryParameters['warehouse_id'], '4');
            return http.Response(
              '{"lines":[{"order_line_id":5,"available":$stock}]}',
              200,
            );
          }(),
          '/api/v1/orders/3/ship/' => () {
            shipments.add(jsonDecode(request.body) as Map<String, dynamic>);
            if (shipments.length == 1) {
              throw http.ClientException('lost response');
            }
            return http.Response('{"id":9,"code":"SH-9"}', 201);
          }(),
          '/api/v1/styles/12/images/style_image/' => http.Response('', 404),
          _ => throw StateError('Unexpected request: ${request.url}'),
        };
      }),
    );
    addTearDown(api.close);
    await tester.binding.setSurfaceSize(const Size(1280, 752));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: SalesShell(
          section: SalesSection.orders,
          onNavigate: (_) {},
          onScan: null,
          onLogout: null,
          child: OrderDispatchHost(
            api: api,
            employee: _employee,
            onOpenDirectShipment: () => direct = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('开单'));
    await tester.pumpAndSettle();
    expect(find.text('新增发货'), findsNothing);
    expect(direct, isTrue);
    await tester.tap(find.text('从订货进入发货'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('选订货单'));
    await tester.pumpAndSettle();
    expect(requested.last.url.queryParameters['pending'], 'true');
    await tester.tap(find.text('SO-3').hitTestable());
    await tester.pumpAndSettle();
    expect(
      requested.where(
        (request) => request.url.path == ApiPath.ordersRetrieve(3),
      ),
      hasLength(1),
    );
    expect(find.text('默认发货仓库'), findsOneWidget);
    expect(find.text('往来管理').hitTestable(), findsOneWidget);
    expect(find.text('卡美澜'), findsOneWidget);
    expect(find.text('选择出库仓库'), findsNothing);
    expect(
      tester
          .widget<TabletAction>(find.widgetWithText(TabletAction, '按待发数量填满'))
          .onPressed,
      isNotNull,
    );
    final submit = find.widgetWithText(TabletAction, '确认发货');
    expect(tester.widget<TabletAction>(submit).onPressed, isNull);
    expect(requested.any((request) => request.method == 'POST'), isFalse);

    await tester.tap(find.text('默认当前操作员'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('李制单'));
    await tester.pumpAndSettle();
    expect(find.text('李制单'), findsOneWidget);
    await tester.tap(find.byTooltip('恢复默认店员'));
    await tester.pumpAndSettle();
    expect(find.text('默认当前操作员'), findsOneWidget);
    await tester.tap(find.text('默认当前操作员'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('李制单'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('按待发数量填满'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('付款方式'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('微信').last);
    await tester.pumpAndSettle();
    final paidField = find.widgetWithText(TextFormField, '实收（元）');
    final goodsGrid = tester.widget<SalesGrid>(find.byType(SalesGrid).last);
    await tester.enterText(paidField, '12.50');
    await tester.pumpAndSettle();
    expect(
      tester.widget<SalesGrid>(find.byType(SalesGrid).last),
      same(goodsGrid),
    );
    expect(find.text('本单欠款  ¥53.50'), findsOneWidget);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    await tester.tap(find.text('返回修改'));
    await tester.pumpAndSettle();
    expect(shipments, isEmpty);
    expect(find.text('本单欠款  ¥53.50'), findsOneWidget);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(td.TDialog), matching: find.text('确认发货')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('重试确认发货'));
    await tester.pumpAndSettle();
    expect(shipments, hasLength(2));
    expect(shipments.last, shipments.first);
    expect(shipments.last['clerk_id'], 7);
    expect(shipments.last['warehouse_id'], 4);
    expect(shipments.last['use_default_warehouse'], isTrue);
    expect(shipments.last['paid_amount'], '12.50');
    expect(shipments.last['payment_method'], 'wechat');
    expect(shipments.last['lines'], contains(containsPair('quantity', 3)));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('SH-9'), findsOneWidget);
    expect(find.text('数量'), findsOneWidget);
    expect(find.text('¥66.00'), findsOneWidget);

    await tester.tap(find.text('SH-9'));
    await tester.pumpAndSettle();
    final facts = find
        .ancestor(of: find.text('发货时欠款'), matching: find.byType(Wrap))
        .first;
    expect(
      find.descendant(
        of: find
            .ancestor(of: find.text('发货仓库').last, matching: find.byType(Wrap))
            .first,
        matching: find.text('李制单'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: facts, matching: find.text('¥66.00')),
      findsOneWidget,
    );
    expect(find.text('收付款'), findsOneWidget);
    expect(
      find.descendant(of: facts, matching: find.text('李制单')),
      findsNothing,
    );
    expect(find.byType(StylePhoto), findsOneWidget);
  });
}
