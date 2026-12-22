import 'production_access_fixture.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/style_details.dart';
import 'package:garment_erp_android/workspace_pages.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qr_flutter/qr_flutter.dart';

void main() {
  testWidgets('跨页和视图选择款号，发布一个 H5 并发送微信链接卡片', (tester) async {
    const wechat = MethodChannel('garment_erp/document_share');
    final calls = <MethodCall>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(wechat, (call) async {
      if (call.method == 'isAssortmentShareConfigured') return true;
      calls.add(call);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(wechat, null));
    final published = <Map<String, dynamic>>[];
    final api = ErpApi(
      client: MockClient((request) async {
        Map<String, Object?> catalog(int id) => {
          'id': id,
          'code': '00$id',
          'name': '示例款$id',
          'has_style_image': false,
          'active': true,
          'sale_price': '83.00',
          if (id != 3) 'promotion_price': '68.00',
          'category': '针织',
          'composition': '羊毛',
        };
        final path = request.url.path;
        if (path == ApiPath.assortmentSections) return http.Response('{}', 200);
        final Object result;
        if (path == ApiPath.stylesCatalogList) {
          final firstPage = request.url.queryParameters['page'] == '1';
          result = {
            'count': 3,
            'next': firstPage ? '${ApiPath.stylesCatalogList}?page=2' : null,
            'results': firstPage ? [catalog(1), catalog(3)] : [catalog(2)],
          };
        } else if (path == ApiPath.assortmentSharesCreate) {
          expect(request.method, 'POST');
          published.add(jsonDecode(request.body) as Map<String, dynamic>);
          result = {
            'sheet_confirmed': true,
            'share_template': published.last['share_template'],
            'url': 'https://catalog.example.com/api/v1/public/assortment/link/',
            'title': '简上服饰 · 商品货盘',
            'description': '共 2 款',
            'expires_at': '2026-12-17T12:00:00Z',
          };
        } else {
          result = {'count': 0, 'results': [], 'permissions': []};
        }
        return http.Response.bytes(utf8.encode(jsonEncode(result)), 200);
      }),
    );
    addTearDown(api.close);
    await tester.binding.setSurfaceSize(const Size(1200, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        builder: withProduction,
        home: SalesShell(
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
              expiresAt: '2027-01-01',
            ),
            onNewOrder: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tapText(String text) async {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    await tapText('货品查询');
    await tapText('批量选款');
    await tester.tap(find.byKey(const ValueKey(('assortment-style', 1))));
    await tester.pumpAndSettle();
    await tapText('本页全选');
    await tapText('分享货盘');
    expect(find.text('有 1 款未设特价'), findsOneWidget);
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '展示特价'))
          .onSelected,
      isNull,
    );
    await tapText('取消');
    expect(published, isEmpty);
    await tester.tap(find.byKey(const ValueKey(('assortment-style', 3))));
    await tester.pumpAndSettle();
    await tapText('下一页');
    await tapText('本页全选');
    expect(find.text('已选 2 款'), findsOneWidget);
    await tapText('图片');
    expect(
      tester
          .widget<Checkbox>(find.byKey(const ValueKey(('assortment-style', 2))))
          .value,
      isTrue,
    );

    expect(find.text('导出货盘表'), findsNothing);
    await tapText('分享货盘');
    await tapText('展示特价');
    await tapText('生成链接');
    expect(published.single['share_template'], 'customer');
    expect(published.single['style_ids'], [1, 2]);
    expect(published.single['show_price'], isTrue);
    expect(published.single['use_promotion_price'], isTrue);
    expect(published.single['request_key'], isNotEmpty);
    expect(find.text('简上服饰 · 商品货盘'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('点右上角「…」，选择「发送给朋友」'), findsOneWidget);
    expect(calls, isEmpty);
    await tapText('预览网页');
    await tapText('分享到微信');
    expect(calls.map((call) => call.method), [
      'openAssortmentPage',
      'sendAssortmentLink',
    ]);
    expect(calls.last.arguments, {
      'url': 'https://catalog.example.com/api/v1/public/assortment/link/',
      'title': '简上服饰 · 商品货盘',
      'description': '共 2 款',
    });
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
    await tapText('分享货盘');
    await tapText('展示售价');
    await tapText('分享给生产');
    expect(find.text('展示售价'), findsNothing);
    expect(find.textContaining('针型、工序、纱线、支数、克重、辅料和尺寸表'), findsOneWidget);
    expect(find.textContaining('库存').hitTestable(), findsNothing);
    await tapText('生成链接');
    expect(published, hasLength(2));
    expect(published.last['style_ids'], [1, 2]);
    expect(published.last['share_template'], 'production');
    expect(published.last['show_price'], isFalse);
    expect(published.last, isNot(contains('use_promotion_price')));
    expect(
      published.last['request_key'],
      isNot(published.first['request_key']),
    );
    expect(find.text('用手机微信扫码打开生产资料'), findsOneWidget);
    await tapText('关闭');
    await tapText('取消本页全选');
    expect(find.text('已选 1 款'), findsOneWidget);
    await tapText('退出批量');
    expect(find.text('已选 1 款'), findsNothing);
  });

  for (final hasRoute in [true, false]) {
    testWidgets('款式工序按保存顺序展示，兼容旧款资料 (hasRoute=$hasRoute)', (tester) async {
      final api = ErpApi(
        client: MockClient((request) async {
          final payload = {
            'id': 1,
            'code': 'A-1',
            'name': '测试款',
            'skus': [],
            'has_style_image': false,
            'specification': {
              'bom': [],
              'measurements': [],
              'care_label': {},
              'profile': {
                if (hasRoute)
                  'process_route': {
                    'flow_id': 3,
                    'flow_name': '针织',
                    'steps': [
                      {'id': 8, 'code': '02', 'name': '织片'},
                      {'id': 4, 'code': '01', 'name': '整烫'},
                    ],
                  },
              },
            },
          };
          return http.Response(
            jsonEncode(payload),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      addTearDown(api.close);
      await tester.binding.setSurfaceSize(const Size(960, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          builder: withProduction,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () =>
                    showStyleDetails(context, api, 'test', id: 1, code: 'A-1'),
                child: const Text('查看款式'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('查看款式'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('工序与工艺'));
      await tester.pumpAndSettle();
      expect(
        find.text(hasRoute ? '02 · 织片 → 01 · 整烫' : '尚未设置工序'),
        findsOneWidget,
      );
      if (hasRoute) expect(find.text('针织'), findsOneWidget);
    });
  }
  testWidgets('货品查询在两种视图复用筛选和分页，清除恢复全部状态', (tester) async {
    const dictionaries = {
      'color': ('颜色', '藏青'),
      'season': ('季节', '冬季'),
      'brand': ('品牌', '青禾'),
      'category': ('类别', '针织'),
    };
    final queries = <Map<String, String>>[];
    final api = ErpApi(
      client: MockClient((request) async {
        final params = request.url.queryParameters;
        var payload = <String, dynamic>{};
        if (request.url.path == ApiPath.stockList) {
          return http.Response('{"count":0,"results":[]}', 200);
        }
        if (request.url.path == ApiPath.styleDictionaryList) {
          final kind = params['kind']!;
          payload = {
            'count': 1,
            'results': [
              {
                'id': 1,
                'kind': kind,
                'label': dictionaries[kind]!.$2,
                'active': true,
              },
            ],
          };
        } else {
          expect(request.url.path, ApiPath.stylesCatalogList);
          queries.add(params);
          final page = params['page'];
          payload = {
            'count': 2,
            'next': page == '1' ? '/api/v1/styles/catalog/?page=2' : null,
            'results': [
              {
                'id': int.parse(page!),
                'code': 'A-$page',
                'name': '冬衣$page',
                'active': false,
                'has_style_image': false,
                'sale_price': '83.00',
                'launch_date': '2026-11-01',
                'total_stock': page == '1' ? null : -3,
              },
            ],
          };
        }
        return http.Response(
          jsonEncode(payload),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    addTearDown(api.close);
    await tester.binding.setSurfaceSize(const Size(1000, 420));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WorkspacePages(
            section: SalesSection.products,
            api: api,
            employee: const LoginResult(
              token: 'test',
              employeeId: 1,
              username: 'staff',
              expiresAt: '2027-01-01',
            ),
            onNewOrder: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('货品查询'));
    await tester.pumpAndSettle();
    expect(queries.single, {
      'sales_only': 'true',
      'status': 'active',
      'page': '1',
    });
    await tester.enterText(find.byKey(const ValueKey('list-keyword')), '冬衣');
    await tester.pumpAndSettle(const Duration(milliseconds: 360));
    expect(queries.last['search'], '冬衣');
    expect(find.byKey(const ValueKey('operator')), findsNothing);
    await tester.tap(find.text('筛选'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('operator')), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('operator')), '员工');
    for (final (label, text) in dictionaries.values) {
      await tester.tap(find.byTooltip('展开$label'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(MenuItemButton, text));
      await tester.pumpAndSettle();
    }

    Future<void> date(String key, String value) async {
      final label = key == 'launch_from' ? '上架日期从' : '上架日期至';
      final clear = find.byTooltip('清空$label');
      if (clear.evaluate().isNotEmpty) {
        await tester.tap(clear);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byTooltip('选择$label'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('键盘输入'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(TextFormField),
        ),
        value,
      );
    }

    await date('launch_from', '2026-11-01');
    await date('launch_to', '2026-10-30');
    await tester.tap(find.text('查询'));
    await tester.pumpAndSettle();
    expect(find.text('截止日期不能早于起始日期'), findsOneWidget);
    expect(queries, hasLength(2));
    await date('launch_to', '2026-11-18');
    for (final (label, text) in [
      ('商品状态', '停用'),
      ('是否有图', '无图'),
      ('销售状态', '新款'),
      ('特价筛选', '有特价'),
    ]) {
      await tester.tap(find.byTooltip(label));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(PopupMenuItem<String>, text));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('查询'));
    await tester.pumpAndSettle();
    final applied = {
      'search': '冬衣',
      'operator': '员工',
      'sales_only': 'true',
      'status': 'disabled',
      'sale_status': 'on_sale',
      'is_new': 'true',
      'has_promotion_price': 'true',
      'has_image': 'false',
      'launch_from': '2026-11-01',
      'launch_to': '2026-11-18',
      for (final e in dictionaries.entries) e.key: e.value.$2,
    };
    expect(queries.last, {...applied, 'page': '1'});
    expect(find.text('筛选 (10)'), findsOneWidget);
    expect(find.byKey(const ValueKey('operator')), findsNothing);
    final tally = queries.length;
    await tester.tap(find.text('图片').first);
    await tester.pumpAndSettle();
    expect(queries.length, tally);
    expect(find.text('总库存 —'), findsOneWidget);
    await tester.tap(find.text('下一页'));
    await tester.pumpAndSettle();
    expect(queries.last, {...applied, 'page': '2'});
    expect(find.text('总库存 -3'), findsOneWidget);
    expect(find.text('¥83.00'), findsOneWidget);
    expect(find.text('上架 2026-11-01'), findsOneWidget);
    await tester.tap(find.text('列表'));
    await tester.pumpAndSettle();
    expect(find.text('A-2'), findsOneWidget);
    expect(find.text('第 2 页'), findsOneWidget);
    expect(queries.length, tally + 1);
    await tester.ensureVisible(find.byTooltip('移除品牌 青禾'));
    await tester.tap(find.byTooltip('移除品牌 青禾'));
    await tester.pumpAndSettle();
    expect(queries.last.containsKey('brand'), isFalse);
    expect(queries.last['color'], '藏青');
    expect(queries.last['page'], '1');
    await tester.tap(find.text('筛选 (9)'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('operator')), '另一位员工');
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(find.text('筛选 (9)'), findsOneWidget);
    await tester.tap(find.text('筛选 (9)'));
    await tester.pumpAndSettle();
    expect(find.text('员工'), findsOneWidget);
    await tester.tap(find.text('清除'));
    await tester.pumpAndSettle();
    expect(queries.last, {'sales_only': 'true', 'status': 'all', 'page': '1'});
    expect(find.text('A-1'), findsOneWidget);
  });
}
