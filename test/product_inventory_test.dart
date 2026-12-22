import 'package:garment_erp_android/record_pages.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/tablet_filter_panel.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/workspace_pages.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  testWidgets('货品、库存和流水默认单行查询，窄横屏放大字后仍可展开和清除', (tester) async {
    final api = ErpApi(
      client: MockClient(
        (request) async => http.Response.bytes(
          utf8.encode(
            jsonEncode({'count': 0, 'results': [], 'permissions': []}),
          ),
          200,
        ),
      ),
    );
    addTearDown(api.close);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    Future<void> tap(Finder target) async {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    for (final compact in [false, true]) {
      tester.view.physicalSize = compact
          ? const Size(800, 420)
          : const Size(960, 640);
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(compact),
          theme: salesTabletTheme,
          home: MediaQuery(
            data: MediaQueryData(
              size: tester.view.physicalSize,
              textScaler: TextScaler.linear(compact ? 1.6 : 1),
            ),
            child: SalesShell(
              section: SalesSection.products,
              onNavigate: (_) {},
              onScan: null,
              onLogout: null,
              child: WorkspacePages(
                section: SalesSection.products,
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
      for (final (tab, action) in [
        ('货品查询', '批量选款'),
        ('当前库存', '清除'),
        ('库存流水', '选仓库搜索'),
      ]) {
        await tap(find.text(tab));
        final keyword = find.byKey(const ValueKey('list-keyword'));
        expect(keyword.hitTestable(), findsOneWidget);
        if (!compact) {
          final box = find.ancestor(
            of: keyword,
            matching: find.byType(CompactFilterBox),
          );
          expect(
            tester.getCenter(find.text(action)).dy,
            closeTo(tester.getCenter(box).dy, 1),
          );
        }
        if (tab == '库存流水') continue;
        expect(find.text('查询').hitTestable(), findsOneWidget);
        final trigger = find.widgetWithText(TabletAction, '筛选');
        expect(tester.getSize(trigger).height, greaterThanOrEqualTo(48));
        expect(find.text('上架日期从'), findsNothing);
        await tap(trigger);
        expect(find.text('上架日期从'), findsOneWidget);
        if (compact) {
          expect(find.text('清除').hitTestable(), findsOneWidget);
          expect(find.text('查询').hitTestable(), findsOneWidget);
          expect(
            tester.getSize(find.widgetWithText(TabletAction, '查询')).height,
            greaterThanOrEqualTo(48),
          );
          final before = tester.getCenter(find.text('查询'));
          await tester.drag(find.text('上架日期从'), const Offset(0, -180));
          await tester.pumpAndSettle();
          expect(tester.getCenter(find.text('查询')), before);
        }
        await tap(find.text('清除'));
        expect(find.text('上架日期从'), findsNothing);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('货品查询按权限提供新增录入，保存后刷新当前列表', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);

    final catalogRequests = <Uri>[];
    final creates = <Map<String, dynamic>>[];
    final api = ErpApi(
      client: MockClient((request) async {
        http.Response response(Object data, [int status = 200]) =>
            http.Response.bytes(utf8.encode(jsonEncode(data)), status);
        if (request.url.path == ApiPath.authCapabilitiesRetrieve) {
          return response({
            'permissions': [
              'product.view_style',
              if (request.headers['authorization'] == 'Bearer creator')
                'product.add_style',
            ],
          });
        }
        if (request.url.path == ApiPath.stylesCatalogList) {
          catalogRequests.add(request.url);
          return response({
            'count': creates.length,
            'results': [
              if (creates.isNotEmpty)
                {
                  'id': 5,
                  'code': creates.single['code'],
                  'name': creates.single['name'],
                  'active': true,
                  'has_style_image': false,
                },
            ],
          });
        }
        if (request.url.path == ApiPath.stylesCreate &&
            request.method == 'POST') {
          creates.add(jsonDecode(request.body) as Map<String, dynamic>);
          return response({'id': 5}, 201);
        }
        return response({'detail': 'Unexpected request'}, 404);
      }),
    );
    addTearDown(api.close);

    Future<void> open(String token) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: salesTabletTheme,
          home: Scaffold(
            body: WorkspacePages(
              section: SalesSection.products,
              api: api,
              employee: LoginResult(
                token: token,
                employeeId: 1,
                username: 'tester',
                expiresAt: '2027-01-01',
              ),
              onNewOrder: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await open('reader');
    expect(find.text('新增货品'), findsNothing);
    await open('creator');
    await tester.enterText(find.byKey(const ValueKey('list-keyword')), '新款');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    final beforeCreate = catalogRequests.length;
    await tester.tap(find.text('新增货品'));
    await tester.pumpAndSettle();
    final fields = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(fields.at(0), 'A-005');
    await tester.enterText(fields.at(1), '新款');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(creates, isEmpty);
    expect(find.text('请选择款式分类'), findsOneWidget);
    final kind = find.byType(DropdownButtonFormField<String>);
    await tester.ensureVisible(kind);
    await tester.tap(kind);
    await tester.pumpAndSettle();
    await tester.tap(find.text('设计款').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(creates.single['code'], 'A-005');
    expect(creates.single['style_kind'], 'design');
    expect(catalogRequests, hasLength(beforeCreate + 1));
    expect(catalogRequests.last.queryParameters['search'], '新款');
    expect(find.text('A-005'), findsOneWidget);

    await tester.tap(find.text('当前库存'));
    await tester.pumpAndSettle();
    expect(find.text('新增货品'), findsNothing);
    await open('reader');
    await tester.tap(find.text('货品查询'));
    await tester.pumpAndSettle();
    expect(find.text('新增货品'), findsNothing);
  });

  test('同款色码共用在途缩略图，区分账号且失败后可重试', () async {
    var requests = 0;
    var fail = true;
    final first = Completer<void>();
    final api = ErpApi(
      client: MockClient((_) async {
        requests++;
        await first.future;
        return http.Response.bytes([1], fail ? 503 : 200);
      }),
    );
    addTearDown(api.close);
    Future<void> read(String token) => expectLater(
      api.styleImage(token, 1, kind: 'style_image', thumbnail: true),
      throwsA(isA<ApiFailure>()),
    );
    final pending = [read('a'), read('a'), read('b')];
    await Future<void>.delayed(Duration.zero);
    final count = requests;
    first.complete();
    await Future.wait(pending);
    fail = false;
    expect(count, 2);
    expect(await api.styleImage('a', 1, kind: 'style_image', thumbnail: true), [
      1,
    ]);
  });
  testWidgets('款式档案支持图片放大并显示颜色尺码、其他字段和尺寸表', (tester) async {
    final images = <bool>[];
    final movements = <Uri>[];
    var failOriginal = true;
    const item = {
      'id': 1,
      'code': 'A0001',
      'name': '毛衣',
      'has_style_image': true,
    };
    final api = ErpApi(
      client: MockClient((request) async {
        final path = request.url.path;
        if (path == ApiPath.stockMovementsList) {
          movements.add(request.url);
          return http.Response('{"count":0,"results":[]}', 200);
        }
        if (path.endsWith('/images/style_image/')) {
          expect(request.headers['authorization'], 'Bearer test');
          if (request.headers['accept'] == 'image/jpeg') {
            return http.Response('Not Acceptable', 406);
          }
          images.add(request.url.queryParameters['thumbnail'] == 'true');
          if (!images.last && failOriginal) {
            failOriginal = false;
            return http.Response('unavailable', 503);
          }
          return http.Response.bytes(
            base64Decode(
              'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
            ),
            200,
            headers: {'content-type': 'image/png'},
          );
        }
        final result = path == '/api/v1/styles/catalog/'
            ? {
                'count': 2,
                'results': [
                  {...item, 'active': true},
                  {
                    'id': 2,
                    'code': 'A0002',
                    'name': '无图款',
                    'has_style_image': false,
                    'active': true,
                  },
                ],
              }
            : {
                ...item,
                'skus': [
                  {
                    'id': 3,
                    'color': '红色',
                    'size': 'S',
                    'wholesale_price': '98.00',
                  },
                ],
                'specification': {
                  'bom': [
                    {
                      'material_id': 4,
                      'material_code': 'Y01',
                      'material_name': '生产用纱线',
                      'unit': 'kg',
                      'quantity': '0.5',
                    },
                  ],
                  'measurements': [],
                  'care_label': {},
                  'profile': {
                    'design_code': 'DS01',
                    'year': 2027,
                    'attributes': [
                      {'attribute': 'season', 'entry_id': 1, 'label': '春'},
                    ],
                  },
                  'has_style_image': true,
                  'size_table': [
                    {
                      'point_id': 1,
                      'point': '衣长',
                      'values': [
                        {
                          'size_id': 1,
                          'size': 'S',
                          'before_wash': '60.00',
                          'after_wash': '59.00',
                        },
                      ],
                    },
                  ],
                },
              };
        return http.Response(
          jsonEncode(result),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    addTearDown(api.close);
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: WorkspacePages(
            section: SalesSection.products,
            api: api,
            employee: const LoginResult(
              token: 'test',
              employeeId: 1,
              username: 'staff',
              expiresAt: '2026-12-01',
            ),
            onNewOrder: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('货品查询'));
    await tester.pumpAndSettle();
    expect(images, [true]);
    await tester.tap(find.byTooltip('放大 A0001 款式图'));
    await tester.pumpAndSettle();
    expect(find.text('原图加载失败，点击重试'), findsOneWidget);
    await tester.tap(find.text('原图加载失败，点击重试'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(images, [true, false, false]);
    await tester.tap(find.byTooltip('关闭大图'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('图片').first);
    await tester.pumpAndSettle();
    expect(images, [true, false, false, true]);
    await tester.tap(find.byTooltip('放大 A0001 款式图'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(images.last, false);
    await tester.tap(find.byTooltip('关闭大图'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('毛衣'));
    await tester.pumpAndSettle();
    expect(find.text('基础资料'), findsOneWidget);
    expect(find.text('DS01'), findsNothing);
    expect(find.text('春'), findsOneWidget);
    expect(find.text('2027'), findsOneWidget);
    for (final label in [
      '设计款号',
      '供应商款号',
      '性别',
      '单位',
      '样衣',
      '来源',
      '包装袋',
      '起订量',
      '生产周期（天）',
    ]) {
      expect(find.text(label), findsNothing);
    }
    expect(find.text('生产用纱线'), findsNothing);
    await tester.tap(find.text('颜色尺码'));
    await tester.pumpAndSettle();
    expect(find.text('红色'), findsOneWidget);
    expect(find.text('¥98.00'), findsOneWidget);
    await tester.tap(find.text('红色'));
    await tester.pumpAndSettle();
    expect(movements.single.queryParameters, {'sku_id': '3', 'page': '1'});
    final ledger = find.byType(Dialog);
    expect(ledger, findsOneWidget);
    expect(
      find.descendant(of: ledger, matching: find.text('暂无库存流水。')),
      findsOneWidget,
    );
    await tester.enterText(
      find.descendant(
        of: ledger,
        matching: find.byKey(const ValueKey('list-keyword')),
      ),
      'XS-01',
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(movements.last.queryParameters, {
      'sku_id': '3',
      'search': 'XS-01',
      'page': '1',
    });
    await tester.tap(
      find.descendant(of: ledger, matching: find.byTooltip('关闭')),
    );
    await tester.pumpAndSettle();
    expect(find.text('¥98.00').hitTestable(), findsOneWidget);
    await tester.tap(find.text('尺寸表'));
    await tester.pumpAndSettle();
    expect(find.text('尺寸表（cm）'), findsOneWidget);
    expect(find.text('衣长'), findsOneWidget);
    expect(find.text('60.00'), findsOneWidget);
    expect(find.text('59.00'), findsOneWidget);
  });

  testWidgets('商品管理可切换到分仓库存并按颜色查询', (tester) async {
    final requests = <Uri>[];
    Completer<void>? stockRefresh;
    final api = ErpApi(
      client: MockClient((request) async {
        if (request.url.path == ApiPath.authCapabilitiesRetrieve) {
          return http.Response('{"permissions":["product.view_style"]}', 200);
        }
        if (request.url.path.contains('/images/')) {
          return http.Response('', 404);
        }
        requests.add(request.url);
        if (request.url.path == '/api/v1/stock/styles/' &&
            stockRefresh != null) {
          await stockRefresh.future;
        }
        final results = request.url.path == '/api/v1/stock/styles/'
            ? [
                {
                  'style_id': 7,
                  'style_code': 'A01',
                  'style_name': '圆领',
                  'quantity': 27,
                },
                if (request.url.queryParameters.keys.every((key) => {'page', 'ordering', 'sales_only'}.contains(key)))
                  for (final (id, qty) in [(8, 0), (9, -2)])
                    {
                      'style_id': id,
                      'style_code': 'A0$id',
                      'style_name': '开衫',
                      'quantity': qty,
                    },
              ]
            : request.url.path == '/api/v1/stock/'
            ? [
                {
                  'warehouse': '门店仓',
                  'warehouse_id': 3,
                  'sku_id': 17,
                  'style_code': 'A01',
                  'style_name': '圆领',
                  'color': '米白',
                  'size': 'M',
                  'quantity': 27,
                },
              ]
            : request.url.path == '/api/v1/stock-movements/'
            ? [
                {
                  'id': 90,
                  'warehouse_name': '门店仓',
                  'style_code': 'A01',
                  'color': '米白',
                  'size': 'M',
                  'movement_type': '入库',
                  'source_ref': 'RK-0090',
                  'recorded_at': '2026-11-18T06:00:00Z',
                  'quantity': 27,
                },
                for (final (id, ref, quantity) in [
                  (91, 'XS-0091-R1', 1),
                  (92, 'XS-0091-R2', -2),
                ])
                  {
                    'id': id,
                    'warehouse_name': '门店仓',
                    'style_code': 'A01',
                    'color': '米白',
                    'size': 'M',
                    'movement_type': quantity > 0 ? '销售冲回' : '销售出库',
                    'source_ref': ref,
                    'source_document_code': 'XS-0091',
                    'recorded_at': '2026-11-18T08:00:00Z',
                    'quantity': quantity,
                  },
              ]
            : request.url.path == '/api/v1/warehouses/'
            ? [
                {'id': 3, 'name': '门店仓', 'code': 'WH3'},
              ]
            : request.url.path == '/api/v1/style-dictionary/'
            ? [
                {'id': 9, 'kind': 'color', 'active': true, 'label': '蓝'},
              ]
            : [];
        return http.Response(
          jsonEncode({'count': results.length, 'results': results}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    addTearDown(api.close);
    await tester.binding.setSurfaceSize(const Size(1280, 752));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: WorkspacePages(
            section: SalesSection.products,
            api: api,
            employee: const LoginResult(
              token: 'test',
              employeeId: 1,
              username: 'staff',
              expiresAt: '2026-12-01',
            ),
            onNewOrder: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(requests.single.path, '/api/v1/styles/catalog/');
    expect(requests.last.path, '/api/v1/styles/catalog/');
    expect(find.text('货品查询'), findsOneWidget);
    expect(find.text('商品管理'), findsNothing);
    expect(find.text('0 条记录'), findsOneWidget);
    final keywordBox = find.ancestor(
      of: find.byKey(const ValueKey('list-keyword')),
      matching: find.byType(CompactFilterBox),
    );
    final statusBox = find.ancestor(
      of: find.text('商品状态'),
      matching: find.byType(CompactFilterBox),
    );
    expect(
      find.descendant(of: keywordBox, matching: find.text('关键词')),
      findsOneWidget,
    );
    expect(tester.getSize(keywordBox).height, TabletUi.filterHeight);
    expect(tester.getRect(statusBox).top, tester.getRect(keywordBox).top);
    expect(tester.getRect(statusBox).bottom, tester.getRect(keywordBox).bottom);
    expect(
      tester.getTopLeft(find.widgetWithText(InkWell, '货品查询')).dx,
      tester.getTopLeft(keywordBox).dx,
    );
    await tester.tap(find.text('当前库存'));
    await tester.pumpAndSettle();
    expect(find.text('商品管理'), findsNothing);
    expect(requests.last.path, '/api/v1/stock/styles/');
    expect(find.text('27'), findsOneWidget);
    expect(find.text('全部仓库 · 全部颜色'), findsOneWidget);
    expect(find.byTooltip('展开颜色'), findsOneWidget);
    expect(find.byKey(const ValueKey('style_code')), findsNothing);
    await tester.tap(find.text('筛选'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('list-keyword')), '米白');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters['search'], '米白');
    expect(find.byType(InputDecorator), findsNWidgets(3));
    expect(find.byTooltip('展开门店 / 仓库'), findsOneWidget);
    expect(find.byTooltip('展开颜色'), findsOneWidget);
    await tester.tap(find.byTooltip('展开门店 / 仓库'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, '门店仓'));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters['warehouse_id'], '3');
    expect(find.text('门店仓 · 全部颜色'), findsOneWidget);
    await tester.tap(find.byTooltip('展开颜色'));
    await tester.pumpAndSettle();
    expect(requests.last.path, '/api/v1/style-dictionary/');
    expect(requests.last.queryParameters['kind'], 'color');
    await tester.tap(find.text('蓝'));
    await tester.pumpAndSettle();
    expect(find.text('颜色待查询'), findsOneWidget);
    expect(find.text('门店仓 · 全部颜色'), findsOneWidget);
    await tester.tap(find.text('筛选 (1)'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('style_code')), 'A01');
    expect(requests.last.queryParameters.containsKey('color'), isFalse);
    await tester.tap(find.text('查询'));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters, {
      'sales_only': 'true',
      'search': '米白',
      'color': '蓝',
      'warehouse_id': '3',
      'style_code': 'A01',
      'status': 'active',
      'ordering': 'style_code',
      'page': '1',
    });
    expect(find.text('颜色待查询'), findsNothing);
    expect(find.text('门店仓 · 蓝'), findsOneWidget);
    expect(find.text('筛选 (3)'), findsOneWidget);
    await tester.tap(find.text('库存明细'));
    await tester.pumpAndSettle();
    expect(find.text('门店仓 · 本款全部色码'), findsOneWidget);
    expect(requests.last.path, ApiPath.stockList);
    expect(requests.last.queryParameters, {
      'sales_only': 'true',
      'style_id': '7',
      'warehouse_id': '3',
      'page': '1',
    });
    expect(find.text('米白'), findsWidgets);
    await tester.tap(find.byTooltip('关闭').last);
    await tester.pumpAndSettle();
    expect(find.text('门店仓 · 蓝'), findsOneWidget);
    await tester.tap(find.byTooltip('移除颜色 蓝'));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters['style_code'], 'A01');
    expect(requests.last.queryParameters.containsKey('color'), isFalse);
    await tester.tap(find.text('筛选 (2)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('清除'));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters, {
      'sales_only': 'true',
      'page': '1',
      'ordering': 'style_code',
    });

    await tester.tap(find.text('货品查询'));
    await tester.pumpAndSettle();
    expect(requests.last.path, '/api/v1/styles/catalog/');
    expect(find.text('门店仓'), findsNothing);
    stockRefresh = Completer<void>();
    await tester.tap(find.text('当前库存'));
    await tester.pump();
    expect(requests.last.path, '/api/v1/stock/styles/');
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    stockRefresh.complete();
    await tester.pumpAndSettle();
    expect(find.byType(LinearProgressIndicator), findsNothing);

    await tester.binding.setSurfaceSize(const Size(870, 420));
    await tester.pumpAndSettle();
    expect(find.byType(InputDecorator), findsNWidgets(3));
    expect(find.text('筛选').hitTestable(), findsOneWidget);
    expect(find.text('27').hitTestable(), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(tester.widget<Text>(find.text('-2')).style?.color, salesWarning);
    final quantitySort = find.widgetWithText(SortableTableHeader, '筛选后在库（件）');
    await tester.tap(quantitySort);
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters['ordering'], 'quantity');
    await tester.tap(quantitySort);
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters['ordering'], '-quantity');
    // The style total opens the color and size list before the ledger.
    await tester.tap(find.text('27'));
    await tester.pumpAndSettle();
    expect(requests.last.path, '/api/v1/stock/');
    expect(requests.last.queryParameters['style_id'], '7');
    await tester.tap(find.text('库存流水').last);
    await tester.pumpAndSettle();
    expect(requests.last.path, '/api/v1/stock-movements/');
    expect(requests.last.queryParameters, {
      'warehouse_id': '3',
      'sku_id': '17',
      'page': '1',
    });
    expect(find.text('RK-0090'), findsOneWidget);
    expect(find.text('XS-0091'), findsNWidgets(2));
    expect(find.text('XS-0091-R1'), findsNothing);
    expect(find.text('XS-0091-R2'), findsNothing);
    expect(find.text('2026-11-18 14:00'), findsOneWidget);
    final ledger = find.byType(Dialog).last;
    expect(
      find.descendant(of: ledger, matching: find.text('门店仓 · 库存流水')),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('关闭').last);
    await tester.pumpAndSettle();
  });
  testWidgets('基本设置在窄屏长名称下保留编辑入口和只读默认项', (tester) async {
    final longName = '按客户要求调整袖口和领口水洗标' * 4;
    final api = ErpApi(
      client: MockClient((request) async {
        final data = request.url.path == ApiPath.labelCategoriesPagesList
            ? {
                'count': 2,
                'results': [
                  {'id': 0, 'name': '不踩标', 'sort_order': 0, 'active': true},
                  {'id': 8, 'name': longName, 'sort_order': 12, 'active': true},
                ],
              }
            : {'count': 0, 'results': []};
        return http.Response(
          jsonEncode(data),
          200,
          headers: {
            'content-type': 'application/json; charset=utf-8',
            'x-can-create': 'true',
            'x-can-change': 'true',
          },
        );
      }),
    );
    addTearDown(api.close);
    await tester.binding.setSurfaceSize(const Size(590, 490));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: WorkspacePages(
            section: SalesSection.products,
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
    await tester.tap(find.text('基本设置'));
    await tester.pumpAndSettle();
    expect(find.text('暂无特殊货品'), findsOneWidget);
    await tester.tap(find.text('定标要求'));
    await tester.pumpAndSettle();
    expect(find.text('系统默认'), findsOneWidget);
    expect(find.byTooltip(longName), findsOneWidget);
    expect(find.text('编辑').hitTestable(), findsOneWidget);
    await tester.tap(find.text('编辑'));
    await tester.pumpAndSettle();
    expect(find.text('编辑定标要求'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
