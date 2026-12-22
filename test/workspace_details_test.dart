import 'production_access_fixture.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/record_pages.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/tablet_filter_panel.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/workspace_pages.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  testWidgets('新增成衣入库在右侧工作区录入并保留导航、离开确认和保存结果', (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    await tester.binding.setSurfaceSize(const Size(960, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final submission = Completer<http.Response>();
    Map<String, dynamic>? submitted;
    final api = ErpApi(
      client: MockClient((request) async {
        if (request.url.path == ApiPath.garmentPayablesCapabilitiesRetrieve) {
          return _response({
            'can_view': true,
            'can_pay': true,
            'can_reverse': true,
          });
        }
        if (request.url.path == ApiPath.suppliersList) {
          return _response({
            'count': 1,
            'results': [
              {'id': 4, 'code': 'CJ04', 'name': '青禾纺织'},
            ],
          });
        }
        if (request.method == 'POST') {
          expect(request.url.path, ApiPath.receiptsCreate);
          submitted = jsonDecode(request.body) as Map<String, dynamic>;
          return submission.future;
        }
        if (request.url.path == ApiPath.warehousesList) {
          return _response({
            'count': 1,
            'results': [
              {'id': 3, 'code': 'S3', 'name': '成衣仓'},
            ],
          });
        }
        const style = {'id': 8, 'code': '68026', 'name': '圆领针织衫'};
        if (request.url.path == ApiPath.stylesList) {
          return _response({
            'count': 1,
            'results': [style],
          });
        }
        if (request.url.path == ApiPath.stylesRetrieve(8)) {
          return _response({
            ...style,
            'skus': [
              {'id': 81, 'color': '燕麦', 'size': 'M'},
            ],
          });
        }
        return _response({'count': 0, 'results': []});
      }),
    );
    addTearDown(api.close);
    final workspace = GlobalKey<WorkspaceDetailsState>();
    var section = SalesSection.receipt;
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: StatefulBuilder(
          builder: (context, update) => SalesShell(
            workspaceKey: workspace,
            section: section,
            onNavigate: (next) async {
              if (next == section ||
                  !await workspace.currentState!.closeEditor()) {
                return;
              }
              update(() => section = next);
            },
            onScan: null,
            onLogout: null,
            child: WorkspacePages(
              key: ValueKey(section),
              section: section,
              api: api,
              employee: const LoginResult(
                token: 'test',
                employeeId: 1,
                username: 'staff',
                expiresAt: '2099-01-01',
              ),
              onNewOrder: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final newReceipt = find.text('新增采购入库');
    final addLine = find.text('新增入库明细');
    final partners = find.text('往来管理');
    Finder input(String label) => find
        .byWidgetPredicate(
          (widget) =>
              widget is TextField && widget.decoration?.hintText == label,
        )
        .first;

    await tester.tap(newReceipt);
    await tester.pumpAndSettle();
    expect(partners.hitTestable(), findsOneWidget);
    expect(find.text('采购订货'), findsNothing);
    expect(find.text('操作').hitTestable(), findsOneWidget);
    expect(
      tester.getTopLeft(addLine).dx,
      greaterThan(tester.getTopLeft(partners).dx),
    );
    await tester.enterText(input('请输入'), '未保存的来源单号');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('放弃未保存的修改？'), findsOneWidget);
    await tester.tap(find.text('继续编辑'));
    await tester.pumpAndSettle();
    expect(find.text('未保存的来源单号'), findsOneWidget);
    await tester.tap(partners);
    await tester.pumpAndSettle();
    expect(section, SalesSection.receipt);
    await tester.tap(find.text('放弃修改'));
    await tester.pumpAndSettle();
    expect(section, SalesSection.customers);
    expect(addLine, findsNothing);

    await tester.tap(find.text('采购管理'));
    await tester.pumpAndSettle();
    await tester.tap(newReceipt);
    await tester.pumpAndSettle();
    await tester.tap(find.text('返回'));
    await tester.pumpAndSettle();
    expect(addLine, findsNothing);
    expect(newReceipt.hitTestable(), findsOneWidget);

    await tester.tap(newReceipt);
    await tester.pumpAndSettle();
    await tester.tap(find.text('选择厂家'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('青禾纺织'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('选择入库仓库'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('成衣仓'));
    await tester.pumpAndSettle();
    await tester.enterText(input('请输入'), 'RK-000561');
    await tester.tap(addLine);
    await tester.pumpAndSettle();
    await tester.tap(find.text('圆领针织衫'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('燕麦 / M'));
    await tester.pumpAndSettle();
    await tester.enterText(input('入库件数'), '2');
    await tester.tap(find.text('确认入库'));
    await tester.pumpAndSettle();
    expect(submitted, isNull);
    expect(find.text('请填写采购单价'), findsOneWidget);
    await tester.enterText(input('采购单价'), '19.80');
    await tester.pumpAndSettle();
    if (find.byTooltip('收起键盘').evaluate().isNotEmpty) {
      await tester.tap(find.byTooltip('收起键盘'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('付清'));
    await tester.pumpAndSettle();
    final paid = find.byKey(const ValueKey('receipt-paid-amount'));
    expect(tester.widget<TextField>(paid).controller!.text, '39.60');
    await tester.enterText(paid, '40');
    await tester.tap(find.text('确认入库'));
    await tester.pumpAndSettle();
    expect(submitted, isNull);
    expect(find.text('本次实付不能超过入库合计。'), findsOneWidget);
    await tester.enterText(paid, '10');
    await tester.tap(find.text('确认入库'));
    await tester.pumpAndSettle();
    expect(submitted, isNull);
    expect(find.text('请选择付款方式。'), findsOneWidget);
    await tester.tap(find.text('微信'));
    await tester.pumpAndSettle();
    expect(find.text('¥29.60'), findsOneWidget);
    await tester.tap(find.text('确认入库'));
    await tester.pumpAndSettle();
    expect(submitted?['supplier_id'], 4);
    expect(submitted?['paid_amount'], '10.00');
    expect(submitted?['payment_method'], 'wechat');
    expect(submitted?['warehouse_id'], 3);
    expect(submitted?['source_ref'], 'RK-000561');
    expect(submitted?['lines'], [
      {'sku_id': 81, 'quantity': 2, 'unit_price': '19.80', 'notes': ''},
    ]);
    await tester.tap(partners);
    await tester.pump();
    expect(section, SalesSection.receipt);
    expect(addLine, findsOneWidget);
    submission.complete(http.Response('{"id":91,"code":"QA-RK"}', 201));
    await tester.pumpAndSettle();
    expect(addLine, findsNothing);
    expect(newReceipt.hitTestable(), findsOneWidget);
    expect(find.text('已保存。'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (section, title) in [
    (SalesSection.customers, '新增客户'),
    (SalesSection.receipt, '新增采购入库'),
    (SalesSection.returns, '开退货单'),
  ]) {
    testWidgets('$title在同一路由的右侧工作区保留导航', (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
      await tester.binding.setSurfaceSize(const Size(960, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final api = ErpApi(
        client: MockClient(
          (_) async => http.Response(
            '{"count":0,"results":[]}',
            200,
            headers: {'x-can-create': 'true'},
          ),
        ),
      );
      addTearDown(api.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: salesTabletTheme,
          home: SalesShell(
            section: section,
            onNavigate: (_) {},
            onScan: null,
            onLogout: null,
            child: WorkspacePages(
              section: section,
              api: api,
              employee: const LoginResult(
                token: 'test',
                employeeId: 1,
                username: 'staff',
                expiresAt: '2099-01-01',
              ),
              onNewOrder: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final navigation = find.text('货品管理');
      final entry = find.text(title);
      final shellRoute = ModalRoute.of(tester.element(navigation));

      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(navigation.hitTestable(), findsOneWidget);
      expect(ModalRoute.of(tester.element(entry)), same(shellRoute));
      expect(
        tester.getTopLeft(entry).dx,
        greaterThan(tester.getTopRight(navigation).dx),
      );
      if (section == SalesSection.customers) {
        expect(find.text('取消'), findsNothing);
        expect(
          tester.getCenter(find.text('返回')).dx,
          lessThan(tester.getCenter(find.text('保存')).dx),
        );
      }
      await tester.tap(find.text('返回'));
      await tester.pumpAndSettle();
      expect(entry.hitTestable(), findsOneWidget);
      expect(navigation.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('退货单列表的权限提示可展开请求 ID 并重新检查', (tester) async {
    const requestId = '6a36be2edee24eeea8e2f2034fe809ff';
    var allowed = false;
    final api = ErpApi(
      client: MockClient((request) async {
        if (request.url.path.startsWith(ApiPath.salesReturnsList) && !allowed) {
          return http.Response(
            '{"detail":"Permission denied."}',
            403,
            headers: {'x-request-id': requestId},
          );
        }
        return http.Response('{"count":0,"results":[]}', 200);
      }),
    );
    addTearDown(api.close);
    await tester.binding.setSurfaceSize(const Size(1000, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WorkspacePages(
            section: SalesSection.returns,
            api: api,
            employee: const LoginResult(
              token: 'test',
              employeeId: 1,
              username: 'staff',
              expiresAt: '',
            ),
            onNewOrder: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    expect(find.text('暂无查看权限'), findsOneWidget);
    expect(find.text('请联系管理员开通「退货单列表」的查看权限。'), findsOneWidget);
    expect(find.text(requestId), findsNothing);
    expect(find.text('重试'), findsNothing);
    await tester.tap(find.text('请求 ID'));
    await tester.pumpAndSettle();
    expect(find.text(requestId), findsOneWidget);
    allowed = true;
    await tester.tap(find.text('重新检查'));
    await tester.pumpAndSettle();
    expect(find.text('暂无销售退货单。'), findsOneWidget);
    expect(find.text('暂无查看权限'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('宽明细表的错误和重试始终留在可见工作区', (tester) async {
    var offline = true;
    final api = ErpApi(
      client: MockClient(
        (_) async => http.Response(
          offline ? '{}' : '{"count":0,"results":[]}',
          offline ? 503 : 200,
        ),
      ),
    );
    addTearDown(api.close);
    await tester.binding.setSurfaceSize(const Size(880, 460));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.45)),
          child: child!,
        ),
        home: Scaffold(
          body: WorkspacePages(
            section: SalesSection.receipt,
            api: api,
            employee: const LoginResult(
              token: 'test',
              employeeId: 1,
              username: 'staff',
              expiresAt: '',
            ),
            onNewOrder: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('明细查询'));
    await tester.pumpAndSettle();
    final retry = find.text('重试');
    await tester.ensureVisible(retry);
    expect(retry.hitTestable(), findsOneWidget);
    expect(tester.getCenter(retry).dx, closeTo(440, 20));
    offline = false;
    await tester.tap(retry);
    await tester.pumpAndSettle();
    final empty = find.textContaining('暂无采购入库');
    await tester.ensureVisible(empty);
    expect(empty.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('长单大字滚动时单号和操作留在原位，按钮边缘可点', (tester) async {
    await tester.binding.setSurfaceSize(const Size(780, 400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var edits = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: DocumentDetailPage(
            title: '销售单 XS-001',
            status: '已保存',
            close: () {},
            actions: TabletAction('编辑', onPressed: () => edits++),
            children: [
              for (var i = 1; i <= 40; i++)
                SizedBox(height: 40, child: Text('明细 $i')),
            ],
          ),
        ),
      ),
    );
    final edit = find.widgetWithText(TabletAction, '编辑');
    final rect = tester.getRect(edit);
    final title = tester.getRect(find.text('销售单 XS-001'));
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(tester.getRect(edit), rect);
    expect(tester.getRect(find.text('销售单 XS-001')), title);
    expect(rect.height, greaterThanOrEqualTo(kMinInteractiveDimension));
    await tester.tapAt(Offset(rect.center.dx, rect.top + 1));
    expect(edits, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('单据详情铺满工作区并保留左侧导航', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var section = SalesSection.orders;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, update) {
            return SalesShell(
              section: section,
              onNavigate: (selected) => update(() => section = selected),
              onScan: null,
              onLogout: null,
              child: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showRecordDetail(
                    context,
                    title: '订货单 SO-3',
                    expandInWorkspace: true,
                    child: const Text('单据明细'),
                  ),
                  child: const Text('展开单据'),
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('展开单据'));
    await tester.pumpAndSettle();
    expect(find.text('订货单 SO-3'), findsOneWidget);
    expect(find.text('单据明细'), findsOneWidget);
    expect(find.text('销售开单'), findsOneWidget);
    expect(find.text('展开单据'), findsNothing);
    expect(tester.getSize(find.byType(ListView).last).width, greaterThan(950));
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    expect(find.text('单据明细'), findsNothing);
    expect(find.text('展开单据'), findsOneWidget);
    await tester.tap(find.text('展开单据'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('首页'));
    await tester.pumpAndSettle();
    expect(find.text('单据明细'), findsNothing);
    expect(find.byTooltip('返回'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('点员工行打开工作区详情并返回原搜索，编辑仍受权限控制', (tester) async {
    final api = ErpApi(
      client: MockClient(
        (request) async => http.Response(
          jsonEncode(
            request.url.path == ApiPath.staffOptionsRetrieve
                ? {'can_create': false, 'assignable_positions': []}
                : {
                    'count': 1,
                    'results': [
                      {
                        'id': 9,
                        'username': 'staff09',
                        'name': '阿青',
                        'is_active': false,
                      },
                    ],
                  },
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    );
    addTearDown(api.close);
    await tester.binding.setSurfaceSize(const Size(960, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: WorkspaceDetails(
            section: SalesSection.staff,
            child: WorkspacePages(
              section: SalesSection.staff,
              api: api,
              employee: const LoginResult(
                token: 'test',
                employeeId: 1,
                username: 'staff',
                expiresAt: '',
              ),
              onNewOrder: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final keyword = find.byKey(const ValueKey('list-keyword'));
    await tester.enterText(keyword, 'staff09');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.text('阿青'));
    await tester.pumpAndSettle();
    expect(find.text('员工详情'), findsOneWidget);
    expect(find.text('停用'), findsOneWidget);
    expect(find.text('编辑员工'), findsNothing);
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(keyword).controller!.text, 'staff09');
    expect(find.text('阿青'), findsOneWidget);
  });

  testWidgets('生产跟单的批次和明细行都能打开详情并保留视图', (tester) async {
    final api = ErpApi(
      client: MockClient(
        (request) async => request.url.path == ApiPath.productionFollowUpsList
            ? http.Response('{"count":0,"results":[]}', 200)
            : request.url.path ==
                  ApiPath.productionFollowUpsCapabilitiesRetrieve
            ? http.Response('{"can_create":false,"can_complete":false}', 200)
            : http.Response(
                jsonEncode({
                  'count': 1,
                  'results': [
                    {
                      'id': 1,
                      'order_code': 'SO-801',
                      'style_code': 'A008',
                      'color': '白色',
                      'size': 'M',
                      'note': '已完成袖口缝合',
                      'author': '王师傅',
                      'recorded_at': '2026-11-23T08:40:00+08:00',
                      'line_notes': '请复核袖口',
                    },
                  ],
                }),
                200,
                headers: {'content-type': 'application/json; charset=utf-8'},
              ),
      ),
    );
    addTearDown(api.close);
    await tester.binding.setSurfaceSize(const Size(1080, 590));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        builder: withProduction,
        home: Scaffold(
          body: WorkspaceDetails(
            section: SalesSection.production,
            child: WorkspacePages(
              section: SalesSection.production,
              api: api,
              employee: const LoginResult(
                token: 'test',
                employeeId: 1,
                username: 'staff',
                expiresAt: '',
              ),
              onNewOrder: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('生产进度'), findsOneWidget);
    expect(find.text('新增跟单任务'), findsNothing);
    await tester.tap(find.text('协同分析'));
    await tester.pumpAndSettle();
    expect(find.text('订货需求'), findsOneWidget);
    await tester.tap(find.text('跟单分析'));
    await tester.pumpAndSettle();
    expect(find.text('逾期任务'), findsOneWidget);
    await tester.tap(find.text('生产进度'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('跟单记录'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SO-801'));
    await tester.pumpAndSettle();
    expect(find.text('跟单详情'), findsOneWidget);
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('明细查询'));
    await tester.pumpAndSettle();
    expect(find.text('商品状态'), findsOneWidget);
    expect(find.text('数量'), findsNothing);
    await tester.tap(find.text('已完成袖口缝合'));
    await tester.pumpAndSettle();
    expect(find.text('请复核袖口'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('颜色 / 尺码'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

http.Response _response(Map<String, dynamic> data) =>
    http.Response.bytes(utf8.encode(jsonEncode(data)), 200);
