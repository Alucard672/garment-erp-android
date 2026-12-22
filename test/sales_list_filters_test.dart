import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/order_fulfillment.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/workspace_pages.dart';
import 'package:http/http.dart' as http;
import 'support/legacy_document_client.dart';
import 'support/order_dispatch_host.dart';

const _employee = LoginResult(
  token: 'test',
  employeeId: 1,
  username: 'staff',
  expiresAt: '2026-12-01',
);

void main() {
  testWidgets('OPPO 横屏批次和明细切换时选中态反转且宽度稳定，保留各视图表格布局', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(960, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final api = ErpApi(
      client: legacyDocumentClient(
        (_) async => http.Response('{"count":0,"results":[]}', 200),
      ),
    );
    addTearDown(api.close);
    for (final section in [
      SalesSection.orders,
      SalesSection.fulfillment,
      SalesSection.returns,
      SalesSection.receipt,
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: salesTabletTheme,
          home: SalesShell(
            key: ValueKey(section),
            section: section,
            onNavigate: (_) {},
            onScan: null,
            onLogout: null,
            child: section == SalesSection.fulfillment
                ? OrderFulfillment(api: api, employee: _employee)
                : WorkspacePages(
                    section: section,
                    api: api,
                    employee: _employee,
                    onNewOrder: () {},
                  ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      const modes = ['批次查询', '明细查询'];
      final tabs = find.widgetWithText(SegmentedButton<bool>, modes.first);
      final initialSize = tester.getSize(tabs);
      for (final mode in modes) {
        await tester.tap(find.text(mode));
        await tester.pumpAndSettle();
        expect(tester.getSize(tabs), initialSize);
        for (final label in modes) {
          final tab = find.text(label);
          final surface = tester
              .element(tab)
              .findAncestorWidgetOfExactType<Material>()!;
          final text = tester.renderObject<RenderParagraph>(tab).text;
          final selected = label == mode;
          expect(surface.color, selected ? salesPrimary : salesPaper);
          expect(text.style?.color, selected ? salesPaper : salesPrimary);
        }
        final table = find.byType(Table);
        final rect = tester.getRect(table);
        expect(
          rect.right,
          section == SalesSection.orders && mode == '批次查询'
              ? greaterThan(960)
              : lessThanOrEqualTo(960),
          reason: '${section.label} $mode',
        );
        expect(
          find
              .descendant(
                of: table,
                matching: section == SalesSection.returns
                    ? find.textContaining('退货单')
                    : find.text('批次'),
              )
              .hitTestable(),
          findsOneWidget,
        );
        expect(find.text('筛选').hitTestable(), findsOneWidget);
        expect(find.text('取消'), findsNothing);
        expect(find.byKey(const ValueKey('document-notes')), findsNothing);
        expect(
          tester.getCenter(find.byKey(const ValueKey('list-keyword'))).dy,
          closeTo(tester.getCenter(find.text('查询')).dy, 10),
        );
        expect(rect.top, lessThan(185));
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('批次与明细各自保留筛选和页码，明细逐行保留色码和备注', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 550));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final requests = <Uri>[];
    final order = OrderRead(
      id: 1,
      code: 'DH-123456',
      customerName: '门店客户',
      dueDate: '2026-11-20',
      confirmedAt: '2026-11-18',
      lines: [
        for (final (id, size) in [(1, 'M'), (2, 'L')])
          OrderLineRead(
            id: id,
            skuId: id,
            styleCode: 'A0001',
            styleName: '纯色针织',
            color: '红',
            size: size,
            quantity: id + 2,
            unitPrice: '23.00',
            sent: 0,
            notes: '保留 $size 样品',
          ),
      ],
    );
    final api = ErpApi(
      client: legacyDocumentClient((request) async {
        requests.add(request.url);
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'count': 27,
              'next': request.url.queryParameters['page'] == '1'
                  ? '/page-2'
                  : null,
              'results': [order.toJson()],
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
          body: WorkspacePages(
            section: SalesSection.orders,
            api: api,
            employee: _employee,
            onNewOrder: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final keyword = find.byKey(const ValueKey('list-keyword'));
    await tester.enterText(keyword, 'A0001');
    await tester.tap(find.text('查询'));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters['search'], 'A0001');
    await tester.tap(find.text('明细查询'));
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(keyword).controller!.text, isEmpty);
    await tester.enterText(keyword, '针织');
    await tester.tap(find.text('查询'));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters['search'], '针织');
    expect(find.text('DH-123456'), findsNWidgets(2));
    expect(
      find.descendant(of: find.byType(Table), matching: find.text('尺码')),
      findsOneWidget,
    );
    expect(find.text('M'), findsOneWidget);
    expect(find.text('L'), findsOneWidget);
    await tester.tap(find.text('全部列'));
    await tester.pumpAndSettle();
    expect(find.text('保留 L 样品'), findsOneWidget);
    final priceHeader = find.descendant(
      of: find.byType(Table),
      matching: find.text('单价'),
    );
    expect(
      tester.getTopRight(find.text('¥23').first).dx,
      closeTo(tester.getTopRight(priceHeader).dx, 1),
    );
    final sizeHeader = find.descendant(
      of: find.byType(Table),
      matching: find.text('尺码'),
    );
    expect(
      tester.getTopLeft(find.text('M')).dx,
      closeTo(tester.getTopLeft(sizeHeader).dx, 1),
    );
    expect(find.text('共 27 张单据 · 本页 2 行明细'), findsOneWidget);
    await tester.tap(find.text('下一页'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('批次查询'));
    await tester.pumpAndSettle();
    expect(find.text('DH-123456'), findsOneWidget);
    expect(tester.widget<TextField>(keyword).controller!.text, 'A0001');
    expect(requests.last.queryParameters, {
      'search': 'A0001',
      'page': '1',
      'is_void': 'false',
    });
    await tester.tap(find.text('明细查询'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(keyword).controller!.text, '针织');
    expect(requests.last.queryParameters, {
      'search': '针织',
      'page': '2',
      'is_void': 'false',
    });
    expect(find.text('第 2 / 2 页'), findsOneWidget);
  });

  testWidgets('小横屏保留查询区、可滚动表格与固定分页', (tester) async {
    final orders = [
      for (var id = 1; id <= 20; id++)
        OrderRead(
          id: id,
          code: 'SO-$id',
          customerName: '测试客户',
          dueDate: '2026-11-20',
          confirmedAt: '2026-11-18',
          lines: const [],
        ).toJson(),
    ];
    final api = ErpApi(
      client: legacyDocumentClient(
        (_) async => http.Response.bytes(
          utf8.encode(jsonEncode({'count': orders.length, 'results': orders})),
          200,
        ),
      ),
    );
    addTearDown(api.close);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(997, 420);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: SalesShell(
          section: SalesSection.orders,
          onNavigate: (_) {},
          onScan: null,
          onLogout: null,
          child: WorkspacePages(
            section: SalesSection.orders,
            api: api,
            employee: _employee,
            onNewOrder: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final bottomScroll = find.byWidgetPredicate(
      (w) =>
          w is Scrollbar &&
          w.scrollbarOrientation == ScrollbarOrientation.bottom,
    );
    expect(bottomScroll, findsOneWidget);
    expect(find.text('SO-1').hitTestable(), findsOneWidget);
    await tester.tap(find.text('全部列'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('取消冻结客户及左侧列'));
    await tester.pumpAndSettle();
    final grid = tester.renderObject<RenderTable>(find.byType(Table));
    final footer = find.text('共 20 张单据');
    expect(grid.columns, 16);
    final header = find.byType(Table);
    double columnX(String label) => tester
        .getTopLeft(
          find.descendant(of: header, matching: find.text(label)).first,
        )
        .dx;
    expect(find.text('分享'), findsNothing);
    expect(find.text('改动'), findsNothing);
    expect(columnX('编号+客户'), lessThan(columnX('操作')));
    expect(columnX('交货日期'), greaterThan(columnX('订货日期')));
    expect(columnX('交货日期'), lessThan(columnX('编号+客户')));
    expect(grid.localToGlobal(grid.getRowBox(0).topRight).dx, greaterThan(997));
    expect(find.byKey(const ValueKey('list-keyword')), findsOneWidget);
    expect(find.widgetWithText(TextField, '全部客户'), findsOneWidget);
    final footerY = tester.getTopLeft(footer).dy;
    await tester.drag(find.text('SO-1'), const Offset(0, -155));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(footer).dy, footerY);
    final scrollbar = tester.widget<Scrollbar>(
      find.byWidgetPredicate(
        (w) =>
            w is Scrollbar &&
            w.scrollbarOrientation == ScrollbarOrientation.bottom,
      ),
    );
    expect(scrollbar.thumbVisibility, isTrue);
    final scroll = scrollbar.controller!;
    expect(scroll.position.maxScrollExtent, greaterThan(0));
    final firstColumnX = tester.getTopLeft(find.text('SO-10')).dx;
    final viewport = tester.getRect(find.byWidget(scrollbar));
    await tester.dragFrom(viewport.center, const Offset(-320, 0));
    await tester.pumpAndSettle();
    expect(scroll.offset, greaterThan(0));
    expect(tester.getTopLeft(find.text('SO-10')).dx, lessThan(firstColumnX));
    expect(tester.getTopLeft(footer).dy, footerY);
    final rowBeforeSwitch = tester.getTopLeft(find.text('SO-10'));
    await tester.tap(find.text('明细查询'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('批次查询'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('SO-10')), rowBeforeSwitch);
    expect(tester.takeException(), isNull);
  });

  testWidgets('订货按客户、店员、订单类型和发货状态查询，清除后恢复正常单', (tester) async {
    final requests = <Uri>[];
    final api = ErpApi(
      client: legacyDocumentClient((request) async {
        requests.add(request.url);
        final items = switch (request.url.path) {
          '/api/v1/customers/' => [
            {'id': 12, 'code': 'C-12', 'name': '样衣客户', 'active': true},
          ],
          '/api/v1/staff/clerks/' => [
            {'id': 15, 'username': 'clerk', 'name': '张店员', 'is_active': true},
          ],
          _ => [],
        };
        return http.Response.bytes(
          utf8.encode(jsonEncode({'count': items.length, 'results': items})),
          200,
        );
      }),
    );
    addTearDown(api.close);
    await tester.binding.setSurfaceSize(const Size(1024, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: WorkspacePages(
            api: api,
            employee: _employee,
            section: SalesSection.orders,
            onNewOrder: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('list-keyword')), 'SO-');
    await tester.pumpAndSettle(const Duration(milliseconds: 360));
    final customerField = find.widgetWithText(TextField, '全部客户');
    await tester.tap(customerField);
    await tester.enterText(customerField, 'C-12');
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    expect(requests.last.queryParameters['search'], 'C-12');
    tester.view.viewInsets = FakeViewPadding(
      bottom: 400 * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(customerField).controller!.text, 'C-12');
    expect(find.text('样衣客户').hitTestable(), findsOneWidget);
    await tester.tap(find.text('样衣客户'));
    await tester.pumpAndSettle();
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    await tester.tap(find.text('筛选'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('展开店员'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('张店员'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('订单类型'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PopupMenuItem<String>, '样品单'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('发货状态'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PopupMenuItem<String>, '部分发货'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('查询'));
    await tester.pumpAndSettle();
    expect(requests.last.path, ApiPath.ordersList);
    expect(requests.last.queryParameters, {
      'search': 'SO-',
      'is_void': 'false',
      'customer_id': '12',
      'clerk_id': '15',
      'status': 'partial',
      'order_type': 'sample',
      'page': '1',
    });
    await tester.tap(find.byTooltip('单据状态'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PopupMenuItem<String>, '已停用'));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters['is_void'], 'true');
    expect(find.text('没有匹配记录'), findsOneWidget);
    await tester.tap(find.byTooltip('单据状态'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PopupMenuItem<String>, '全部'));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters, isNot(contains('is_void')));
    await tester.tap(find.text('清除'));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters, {'page': '1', 'is_void': 'false'});
    expect(find.textContaining('暂无已确认订单'), findsOneWidget);
    expect(find.text('SO-'), findsNothing);
  });

  testWidgets('退货列表按客户筛选，批次及明细显示退货类型', (tester) async {
    final requests = <Uri>[];
    final returns = [
      for (final (id, code, name) in [
        (1, 'TH-000001', '衣架'),
        (2, 'TH-000002', '布袋'),
      ])
        {
          'id': id,
          'code': code,
          'customer_id': 12,
          'customer_name': '样衣客户',
          'warehouse_name': '成品仓',
          'posted_by_name': id == 1 ? '张三' : '李四',
          'posted_at': '2026-11-17',
          if (id == 2) 'return_type': 'repair',
          'amount': id == 1 ? '30.00' : '20.00',
          'lines': [
            {
              'style_name': name,
              'quantity': id == 1 ? 3 : 2,
              'unit_price': '10.00',
            },
          ],
        },
    ];
    final api = ErpApi(
      client: legacyDocumentClient((request) async {
        requests.add(request.url);
        for (final item in returns) {
          if (request.url.path ==
              ApiPath.salesReturnsRetrieve(item['id']! as int)) {
            return http.Response.bytes(utf8.encode(jsonEncode(item)), 200);
          }
        }
        final items = switch (request.url.path) {
          ApiPath.customersList => [
            {'id': 12, 'code': 'C-12', 'name': '样衣客户', 'active': true},
          ],
          ApiPath.salesReturnsList => returns,
          _ => [],
        };
        return http.Response.bytes(
          utf8.encode(jsonEncode({'count': items.length, 'results': items})),
          200,
        );
      }),
    );
    addTearDown(api.close);
    await tester.binding.setSurfaceSize(const Size(1024, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: WorkspacePages(
            api: api,
            employee: _employee,
            section: SalesSection.returns,
            onNewOrder: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(requests.single.path, ApiPath.salesReturnsList);
    for (final label in ['退货金额 / 件数', '退货 3 件', '¥30.00', '张三', '开退货单']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('已保存'), findsNWidgets(2));
    expect(find.text('历史退货申请'), findsNothing);
    expect(find.text('退货类型'), findsOneWidget);
    expect(find.text('返货'), findsOneWidget);
    expect(find.text('返修'), findsOneWidget);
    expect(find.text('退货日期从'), findsNothing);
    await tester.tap(find.text('筛选'));
    await tester.pumpAndSettle();
    expect(find.text('退货日期从'), findsOneWidget);
    expect(find.text('全部经手人'), findsOneWidget);
    await tester.tap(find.byTooltip('展开客户'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, '样衣客户'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('查询'));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters['customer_id'], '12');
    expect(requests.last.queryParameters, {'customer_id': '12', 'page': '1'});
    expect(find.text('筛选 (1)'), findsOneWidget);
    await tester.tap(find.text('详情').first);
    await tester.pumpAndSettle();
    expect(requests.last.path, ApiPath.salesReturnsRetrieve(1));
    expect(find.text('特殊货品'), findsOneWidget);
    expect(find.text('衣架'), findsOneWidget);
    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('明细查询'));
    await tester.pumpAndSettle();
    expect(find.text('退货类型'), findsOneWidget);
    expect(find.text('返修'), findsOneWidget);
    await tester.tap(find.text('布袋'));
    await tester.pumpAndSettle();
    expect(requests.last.path, ApiPath.salesReturnsRetrieve(2));
    expect(find.text('退货单 TH-000002'), findsOneWidget);
    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('批次查询'));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters['customer_id'], '12');
  });

  testWidgets('销售开单明细将款号和颜色一起提交，切换批次后不带明细条件', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 620));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final requests = <Uri>[];
    final api = ErpApi(
      client: legacyDocumentClient((request) async {
        requests.add(request.url);
        return http.Response('{"count":0,"results":[]}', 200);
      }),
    );
    addTearDown(api.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: OrderFulfillment(api: api, employee: _employee),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('明细查询'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('筛选'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('document-style_code')),
      'KN01',
    );
    await tester.enterText(find.byKey(const ValueKey('document-color')), '雾蓝');
    await tester.tap(find.text('查询'));
    await tester.pumpAndSettle();
    expect(requests.last.path, ApiPath.shipmentsList);
    expect(requests.last.queryParameters, {
      'is_void': 'false',
      'style_code': 'KN01',
      'color': '雾蓝',
      'page': '1',
    });
    await tester.tap(find.text('批次查询'));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters, {'is_void': 'false', 'page': '1'});
  });

  testWidgets('待发和全部订货切换保留搜索，销售单只有共有筛选', (tester) async {
    final requests = <Uri>[];
    final api = ErpApi(
      client: legacyDocumentClient((request) async {
        requests.add(request.url);
        return http.Response('{"count":0,"results":[]}', 200);
      }),
    );
    addTearDown(api.close);
    await tester.binding.setSurfaceSize(const Size(800, 640));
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
    await tester.enterText(find.byKey(const ValueKey('list-keyword')), '客户名');
    await tester.pumpAndSettle(const Duration(milliseconds: 360));
    expect(requests.last.queryParameters, {
      'search': '客户名',
      'pending': 'false',
      'page': '1',
    });
    await tester.tap(find.byTooltip('订单范围'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('待发订单').last);
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters, {
      'search': '客户名',
      'pending': 'true',
      'page': '1',
    });
    expect(find.text('客户名'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('暂无销售单。'), findsOneWidget);
    expect(find.text('全部客户'), findsOneWidget);
    await tester.tap(find.text('筛选'));
    await tester.pumpAndSettle();
    expect(find.text('全部店员'), findsOneWidget);
    await tester.tap(find.byTooltip('选择日期从'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('键盘输入'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('日期从')), '2026/11/17');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('查询'));
    await tester.tap(find.text('查询'));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters, {
      'is_void': 'false',
      'date_from': '2026-11-17',
      'page': '1',
    });
    await tester.tap(find.text('筛选 (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('选择日期至'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('键盘输入'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('日期至')), '2026-11-16');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('查询'));
    await tester.tap(find.text('查询'));
    await tester.pumpAndSettle();
    expect(find.text('截止日期不能早于起始日期'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('日期至')), '2026-11-17');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('查询'));
    await tester.tap(find.text('查询'));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters, {
      'is_void': 'false',
      'date_from': '2026-11-17',
      'date_to': '2026-11-17',
      'page': '1',
    });
    expect(find.text('配货列表'), findsNothing);
  });
  testWidgets('销售批次和明细在系统大字下完整显示日期、单号与金额', (tester) async {
    await tester.runAsync(() async {
      final fonts = FontLoader('Noto Sans SC')
        ..addFont(rootBundle.load('assets/fonts/NotoSansSC-VF.ttf'));
      await fonts.load();
    });
    const shipment = ShipmentRead(
      id: 6,
      code: 'XS-000006',
      orderCode: '',
      customer: '客户',
      warehouseName: '成衣仓',
      quantity: 1,
      businessDate: '2026-11-23',
      postedAt: '2026-11-23T11:00:00+08:00',
      grossAmount: '1234.50',
      lines: [
        ShipmentLineRead(
          id: 1,
          styleCode: 'A0001',
          styleName: '针织上衣',
          color: '红',
          size: 'M',
          unitPrice: '1234.50',
          quantity: 1,
          returnable: 1,
        ),
      ],
    );
    final api = ErpApi(
      client: legacyDocumentClient(
        (_) async => http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'count': 1,
              'results': [shipment.toJson()],
            }),
          ),
          200,
        ),
      ),
    );
    addTearDown(api.close);
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.45)),
          child: child!,
        ),
        home: Scaffold(
          body: OrderFulfillment(api: api, employee: _employee),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final mode in ['批次查询', '明细查询']) {
      await tester.tap(find.text(mode));
      await tester.pumpAndSettle();
      for (final value in ['2026-11-23', 'XS-000006', '¥1234.50']) {
        final texts = find.descendant(
          of: find.byType(Table),
          matching: find.text(value),
        );
        expect(texts, findsWidgets);
        for (final item in tester.renderObjectList<RenderParagraph>(texts)) {
          expect(item.didExceedMaxLines, isFalse, reason: '$mode · $value');
        }
      }
    }
  });
}
