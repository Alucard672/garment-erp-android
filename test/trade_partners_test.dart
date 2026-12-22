import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/customer_archive_page.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/record_pages.dart';
import 'package:garment_erp_android/workspace_pages.dart';
import 'package:garment_erp_android/tablet_filter_panel.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('往来管理在同一行切换档案与账款', (tester) async {
    final requests = <String>[];
    final queryParams = <Map<String, String>>[];
    final api = ErpApi(
      client: MockClient((request) async {
        requests.add(request.url.path);
        queryParams.add(request.url.queryParameters);
        if (request.url.path == ApiPath.supplierBalancesList) {
          return _response({'count': 0, 'results': []});
        }
        if (request.url.path == '/api/v1/customers/receivables/') {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'count': 2,
                'results': [
                  {
                    'id': 1,
                    'code': 'C01',
                    'name': '测试客户',
                    'receivable_amount': '25.00',
                  },
                  {
                    'id': 2,
                    'code': 'C02',
                    'name': '结余客户',
                    'receivable_amount': '-7.00',
                  },
                ],
              }),
            ),
            200,
          );
        }
        final (code, name) = switch (request.url.path) {
          '/api/v1/customers/' || '/api/v1/customers/1/' => ('C01', '测试客户'),
          '/api/v1/suppliers/' || '/api/v1/suppliers/1/' => ('S01', '测试厂家'),
          _ => throw StateError('Unexpected request ${request.url.path}'),
        };
        final record = {
          'id': 1,
          'code': code,
          'name': name,
          'phone': '0571-12345678',
          'address': '杭州四季青',
          'active': true,
        };
        if (request.url.path.endsWith('/1/')) {
          return _response(record, headers: {'x-can-change': 'false'});
        }
        return http.Response(
          jsonEncode({
            'count': 1,
            'results': [
              record,
              if (request.url.queryParameters['include_inactive'] == 'true')
                {'id': 2, 'code': 'C02', 'name': '旧档案', 'active': false},
            ],
          }),
          200,
          headers: {
            'content-type': 'application/json; charset=utf-8',
            'x-can-create': 'true',
          },
        );
      }),
    );
    addTearDown(api.close);
    await tester.binding.setSurfaceSize(const Size(1280, 752));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var section = SalesSection.customers;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            void navigate(SalesSection next) => setState(() => section = next);
            return SalesShell(
              section: section,
              onNavigate: navigate,
              onScan: null,
              onLogout: null,
              child: WorkspacePages(
                section: section,
                api: api,
                employee: const LoginResult(
                  token: 'test',
                  employeeId: 1,
                  username: 'staff',
                  expiresAt: '2026-12-01',
                ),
                onNewOrder: () {},
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SalesTabs), findsOneWidget);
    expect(find.text('客户账款'), findsOneWidget);
    expect(find.text('测试客户'), findsOneWidget);
    expect(find.text('新增客户'), findsOneWidget);
    expect(
      tester.getCenter(find.text('新增客户')).dy,
      tester
          .getCenter(
            find.ancestor(
              of: find.byType(TextField),
              matching: find.byType(CompactFilterBox),
            ),
          )
          .dy,
    );

    final keyword = find.byKey(const ValueKey('list-keyword'));
    await tester.enterText(keyword, '客户');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    final clearTarget = tester.getRect(find.byTooltip('清空搜索'));
    expect(clearTarget.size, const Size(48, 48));
    final input = tester.getRect(keyword);
    expect(input.right, lessThanOrEqualTo(clearTarget.left));
    await tester.tapAt(Offset(input.right - 2, input.center.dy));
    expect(tester.widget<TextField>(keyword).controller!.text, '客户');
    await tester.tapAt(clearTarget.bottomRight - const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(keyword).controller!.text, isEmpty);
    expect(find.text('杭州四季青'), findsOneWidget);
    await tester.tap(find.text('测试客户'));
    await tester.pumpAndSettle();
    expect(find.text('客户详情'), findsOneWidget);
    expect(find.text('未设置'), findsOneWidget);
    expect(find.text('0.00 元/件'), findsOneWidget);
    expect(find.text('编辑'), findsNothing);
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('list-keyword')), '0571');
    await tester.pumpAndSettle(const Duration(milliseconds: 360));
    expect(queryParams.last['search'], '0571');
    await tester.tap(find.byTooltip('档案范围'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('全部客户（含停用）'));
    await tester.pumpAndSettle();
    expect(queryParams.last, {
      'page': '1',
      'search': '0571',
      'include_inactive': 'true',
    });
    expect(find.text('停用'), findsOneWidget);

    await tester.tap(find.text('客户账款'));
    await tester.pumpAndSettle();
    expect(section, SalesSection.customerReceivables);
    expect(find.text('金额（元）'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('¥25.00')).style!.fontSize,
      TabletUi.tableText,
    );
    expect(find.text('¥7.00'), findsOneWidget);
    expect(find.text('客户结余'), findsOneWidget);
    expect(find.text('待收款'), findsOneWidget);
    expect(find.text('新增客户'), findsNothing);

    await tester.tap(find.text('供应商档案'));
    await tester.pumpAndSettle();
    expect(section, SalesSection.suppliers);
    expect(find.text('测试厂家'), findsOneWidget);
    expect(find.text('仅启用供应商'), findsOneWidget);
    expect(queryParams.last['include_inactive'], isNull);
    expect(find.text('S01'), findsOneWidget);
    await tester.tap(find.text('测试厂家'));
    await tester.pumpAndSettle();
    expect(find.text('供应商详情'), findsOneWidget);
    expect(find.text('编辑'), findsNothing);
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('供应商账款'));
    await tester.pumpAndSettle();
    expect(section, SalesSection.supplierPayables);
    expect(find.byType(SalesTabs), findsOneWidget);
    expect(find.text('暂无成衣采购账款。'), findsOneWidget);
    expect(requests, [
      '/api/v1/customers/',
      '/api/v1/customers/',
      '/api/v1/customers/',
      '/api/v1/customers/1/',
      '/api/v1/customers/',
      '/api/v1/customers/',
      '/api/v1/customers/receivables/',
      '/api/v1/suppliers/',
      '/api/v1/suppliers/1/',
      ApiPath.supplierBalancesList,
    ]);
  });

  for (final isCustomer in [true, false]) {
    final kind = isCustomer ? '客户' : '供应商';
    testWidgets('$kind详情可编辑档案并刷新资料', (tester) async {
      final collection = isCustomer
          ? ApiPath.customersList
          : ApiPath.suppliersList;
      final item = '${collection}1/';
      final record = <String, dynamic>{
        'id': 1,
        'code': '001',
        'name': '原单位',
        'phone': '123456',
        'contact': '原联系人',
        'wechat': 'old_demo',
        if (isCustomer) ...{
          'address': '原地址',
          'pricing_tag_id': 7,
          'pricing_tag_name': 'B 类',
          'pricing_adjustment': '3.00',
        },
      };
      final api = ErpApi(
        client: MockClient((request) async {
          if (request.url.path == collection) {
            return _response(
              {
                'count': 1,
                'results': [record],
              },
              headers: {'x-can-create': 'false', 'x-can-change': 'true'},
            );
          }
          if (request.url.path == ApiPath.customersCodeAvailabilityRetrieve) {
            expect(request.url.queryParameters, {
              'code': '002',
              'customer_id': '1',
            });
            return _response({'available': true});
          }
          if (request.url.path == ApiPath.customerPricingTagsList) {
            return _response({'count': 0, 'results': []});
          }
          if (isCustomer &&
              request.url.path == ApiPath.customersIdentifiersRetrieve(1)) {
            return _response({
              'identity_number': '',
              'unified_credit_code': '000000000000000000',
            });
          }
          expect(request.url.path, item);
          if (request.method == 'PATCH') {
            final patch = jsonDecode(request.body) as Map<String, dynamic>;
            expect(patch, {
              'code': '002',
              'name': '新单位',
              'phone': '',
              'contact': '新联系人',
              'wechat': 'new_demo',
              if (isCustomer) ...{
                'address': '新地址',
                'sample_address': '样衣收件处',
                'bulk_address': '大货仓库',
                'identity_number': '00000020000101000X',
                'pricing_tag_id': null,
              },
            });
            record.addAll(patch);
            if (isCustomer) {
              record['pricing_tag_name'] = null;
              record['pricing_adjustment'] = '0.00';
            }
          }
          return _response(record, headers: {'x-can-change': 'true'});
        }),
      );
      addTearDown(api.close);
      await tester.binding.setSurfaceSize(const Size(960, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final section = isCustomer
          ? SalesSection.customers
          : SalesSection.suppliers;
      final records = WorkspacePages(
        section: section,
        api: api,
        employee: const LoginResult(
          token: 'test',
          employeeId: 1,
          username: 'staff',
          expiresAt: '2026-12-01',
        ),
        onNewOrder: () {},
      );
      await tester.pumpWidget(
        MaterialApp(
          home: SalesShell(
            section: section,
            onNavigate: (_) {},
            onScan: null,
            onLogout: null,
            child: records,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('新增客户'), findsNothing);
      await tester.tap(find.text('编辑'));
      await tester.pumpAndSettle();
      expect(find.text(isCustomer ? '编辑客户' : '编辑供应商'), findsOneWidget);
      final page = find.byType(CustomerArchivePage);
      expect(page, findsOneWidget);
      expect(
        ModalRoute.of(tester.element(page)),
        same(ModalRoute.of(tester.element(find.text('往来管理')))),
      );
      if (isCustomer) {
        expect(find.text('身份证人像面'), findsOneWidget);
        expect(find.text('身份证国徽面'), findsOneWidget);
      }
      final name = find.byType(TextFormField).at(1);
      await tester.enterText(name, '未保存的单位');
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('继续编辑'));
      await tester.pumpAndSettle();
      expect(find.text('未保存的单位'), findsOneWidget);
      // Restore the persisted name: no prompt should block cancellation.
      await tester.enterText(name, '原单位');
      await tester.pump();
      expect(find.text('取消'), findsNothing);
      final back = tester.getCenter(find.text('返回'));
      final save = tester.getCenter(find.text('保存'));
      expect(back.dx, lessThan(save.dx));
      expect(back.dy, closeTo(save.dy, 1));
      await tester.tap(find.text('返回'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('原单位'));
      await tester.pumpAndSettle();
      if (isCustomer) {
        expect(find.text('B 类'), findsOneWidget);
        expect(find.text('+3.00 元/件'), findsOneWidget);
      }
      await tester.tap(find.text('编辑').hitTestable());
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '002');
      await tester.pump();
      if (isCustomer) {
        await tester.tap(find.text('检查客户编号'));
        await tester.pumpAndSettle();
        expect(find.text('此编号可用'), findsOneWidget);
      }
      await tester.enterText(fields.at(1), '新单位');
      Finder contactField(String label) =>
          find.byKey(ValueKey(('customer-field', label)));
      expect(find.text('123456'), findsOneWidget);
      expect(find.text('原联系人'), findsOneWidget);
      expect(find.text('old_demo'), findsOneWidget);
      await tester.enterText(contactField('联系电话'), '');
      await tester.enterText(contactField('联系人'), '新联系人');
      await tester.enterText(contactField('微信号'), 'new_demo');
      if (isCustomer) {
        expect(find.text('原地址').hitTestable(), findsNothing);
        await tester.tap(find.text('历史地址'));
        await tester.pumpAndSettle();
        final legacy = find.descendant(
          of: find.widgetWithText(ExpansionTile, '历史地址'),
          matching: find.byType(TextFormField),
        );
        expect(legacy.hitTestable(), findsOneWidget);
        await tester.enterText(legacy, '新地址');
        await tester.tap(find.text('历史地址'));
        await tester.pumpAndSettle();
        final sampleAddress = find.byKey(
          const ValueKey(('customer-field', '样衣地址')),
        );
        final bulkAddress = find.byKey(
          const ValueKey(('customer-field', '大货地址')),
        );
        await tester.ensureVisible(sampleAddress);
        await tester.enterText(sampleAddress, '样衣收件处');
        await tester.ensureVisible(bulkAddress);
        await tester.enterText(bulkAddress, '大货仓库');
        FocusManager.instance.primaryFocus?.unfocus();
        final pricingType = find.byWidgetPredicate(
          (widget) => widget is TextField && widget.controller?.text == 'B 类',
        );
        await Scrollable.ensureVisible(
          tester.element(pricingType),
          alignment: 0.3,
        );
        await tester.pumpAndSettle();
        await tester.tap(pricingType);
        await tester.pumpAndSettle();
        await tester.tap(find.text('未设置').last);
        await tester.pumpAndSettle();
        expect(find.text('每件调价 0.00 元/件'), findsOneWidget);
        expect(find.text('新建类型'), findsNothing);
        expect(find.text('修改价格规则'), findsNothing);
        expect(find.text('000000000000000000'), findsOneWidget);
        final identity = find.byKey(
          const ValueKey(('customer-field', '身份证号码')),
        );
        await tester.ensureVisible(identity);
        await tester.enterText(identity, '00000020000101000X');
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(find.text('新单位').hitTestable(), findsOneWidget);
      expect(find.text('新联系人'), findsOneWidget);
      expect(find.text('new_demo'), findsOneWidget);
      expect(find.byTooltip('复制微信号'), findsOneWidget);
      expect(find.byTooltip('复制联系电话'), findsNothing);
      if (isCustomer) {
        expect(find.text('新地址').hitTestable(), findsOneWidget);
        expect(find.text('样衣收件处').hitTestable(), findsOneWidget);
        expect(find.text('大货仓库').hitTestable(), findsOneWidget);
      }
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      expect(find.text('新单位'), findsOneWidget);
    });
  }
}

http.Response _response(
  Map<String, dynamic> data, {
  Map<String, String> headers = const {},
}) => http.Response.bytes(utf8.encode(jsonEncode(data)), 200, headers: headers);
