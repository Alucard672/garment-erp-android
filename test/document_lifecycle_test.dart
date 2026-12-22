import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/document_list_columns.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/workspace_pages.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  test('轻量采购批次按单位显示数量，过量到货不抵消其他行的欠数', () {
    final summary = PurchaseOrderRead.fromJson({
      'id': 4,
      'code': 'CG-4',
      'supplier_name': '供应商',
      'ordered_on': '2026-11-01',
      'due_on': '2026-11-28',
      'lines': [],
      'unit_totals': [
        {
          'unit': '米',
          'quantity': '8.750',
          'received_quantity': '9.000',
          'pending_quantity': '0.100',
        },
        {
          'unit': '件',
          'quantity': '3.000',
          'received_quantity': '3.000',
          'pending_quantity': '0.000',
        },
      ],
    });
    expect(purchaseReceiptStatus(summary), '部分入库');
    expect(purchaseQuantities(summary, (u) => u.quantity), '8.750 米 / 3.000 件');
    expect(
      purchaseQuantities(summary, (u) => u.pendingQuantity),
      '0.100 米 / 0.000 件',
    );

    final older = PurchaseOrderRead.fromJson({
      ...summary.toJson()..remove('unit_totals'),
      'lines': [
        for (final (id, ordered) in [(1, '8.250'), (2, '0.500')])
          {
            'id': id,
            'item': '布料',
            'unit': '米',
            'quantity': ordered,
            'unit_price': '1.00',
            'received_quantity': '0.000',
          },
      ],
    });
    expect(purchaseReceiptStatus(older), '待入库');
    expect(purchaseQuantities(older, (u) => u.quantity), '8.750 米');
    expect(purchaseQuantities(older, (u) => u.pendingQuantity), isNull);
  });
  const cases = [
    (
      SalesSection.orders,
      ApiPath.ordersList,
      {
        'code': 'DH-000003',
        'customer_name': '客户甲',
        'customer_id': 18,
        'due_date': '2026-11-30',
        'deposit_percent': '30.00',
        'payment_term_days': 10,
        'confirmed_at': '2026-11-18',
        'lines': [
          {
            'id': 4,
            'special_name': '运费',
            'style_code': '',
            'style_name': '',
            'color': '',
            'size': '',
            'quantity': 1,
            'sent': 0,
            'unit_price': '9.00',
            'notes': '特殊备注',
          },
          {
            'id': 5,
            'sku_id': 12,
            'style_code': 'K1',
            'style_name': '夹克',
            'color': '红',
            'size': 'M',
            'quantity': 2,
            'sent': 0,
            'unit_price': '30.00',
            'list_unit_price': '35.00',
            'unit_discount_amount': '5.00',
            'label_override': '不踩标',
            'size_requirements': '衣长加二',
            'other_requirements': '单独包装',
            'notes': '明细备注',
          },
        ],
      },
      {
        'customer_id': 18,
        'due_date': null,
        'deposit_percent': '30.00',
        'payment_term_days': 10,
        'clerk_id': null,
        'payment_method': null,
        'lines': [
          {
            'special_name': '运费',
            'quantity': 1,
            'unit_price': '9.00',
            'notes': '特殊备注',
          },
          {
            'sku_id': 12,
            'style_due_date': '2026-11-30',
            'quantity': 2,
            'notes': '明细备注',
            'unit_discount_amount': '5.00',
            'label_override': '不踩标',
            'size_requirements': '衣长加二',
            'other_requirements': '单独包装',
          },
        ],
      },
    ),
    (
      SalesSection.purchase,
      ApiPath.purchasesList,
      {
        'code': 'CG-000003',
        'store_id': 8,
        'store_name': '南门店',
        'supplier_name': '供应商甲',
        'ordered_on': '2026-11-18',
        'due_on': '2026-11-30',
        'lines': [
          {
            'id': 9,
            'garment_style_code': 'M035',
            'material_id': 22,
            'garment_style_id': 35,
            'garment_color': '米黄',
            'item': '纱线',
            'unit': 'kg',
            'quantity': '2.350',
            'unit_price': '3.9852',
            'color_code': '01',
            'received_quantity': '0',
          },
        ],
      },
      {
        'supplier_id': 3,
        'store_id': 8,
        'ordered_on': '2026-11-18',
        'due_on': '2026-11-30',
        'lines': [
          {
            'material_id': 22,
            'production_order_id': null,
            'receipt_warehouse_id': null,
            'garment_style_id': 35,
            'garment_color': '米黄',
            'color_code': '01',
            'quantity': '2.350',
            'unit_price': '3.9852',
            'notes': '',
          },
        ],
      },
    ),
  ];

  for (final (section, path, read, template) in cases) {
    testWidgets('${section.label} 保留单据字段，按版本修改、停用，复制后使用新请求键', (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      int listRequests = 0;
      int revision = 0;
      bool isVoid = false;
      var notes = '原始单头备注';
      final writes = <Map<String, dynamic>>[];
      final api = ErpApi(
        client: MockClient((request) async {
          final url = request.url.path;
          final body = request.body.isEmpty
              ? null
              : jsonDecode(request.body) as Map<String, dynamic>;
          Object response;
          if (request.method != 'GET') writes.add(body!);
          if (url == '${path}3/copy-template/') {
            response = {...template, 'revision': revision, 'notes': notes};
          } else if (request.method == 'PUT' && url == '${path}3/') {
            expect(body, {
              ...template,
              if (section == SalesSection.orders) ...{
                'order_type': OrderType.regular.code,
                'lines': [
                  for (final line in template['lines'] as List)
                    {
                      ...line as Map,
                      if (line['sku_id'] != null) 'order_line_id': 5,
                    },
                ],
              },
              'revision': 0,
              'notes': '新的备注',
            });
            revision++;
            notes = '新的备注';
            response = {'id': 3};
          } else if (url == '${path}3/void/' && request.method == 'POST') {
            expect(body, {'revision': 1});
            isVoid = true;
            response = {'id': 3};
          } else if (url == path && request.method == 'POST') {
            expect(body!['request_key'], isNotEmpty);
            expect(body.containsKey('revision'), isFalse);
            expect(body.containsKey('id'), isFalse);
            expect(body['notes'], notes);
            for (final entry in template.entries) {
              expect(body[entry.key], entry.value);
            }
            if (section == SalesSection.orders && writes.length == 3) {
              throw http.ClientException('connection lost');
            }
            response = section == SalesSection.orders
                ? {...read, 'id': 4, 'code': 'DH-000004'}
                : {'id': 4};
          } else if (url == path ||
              url == '${path}summaries/' ||
              url == '${path}3/') {
            final record = {
              ...read,
              'id': 3,
              'notes': notes,
              'revision': revision,
              'is_modified': revision > 0,
              'is_void': isVoid,
              'can_edit': !isVoid,
              'can_void': !isVoid,
              'can_copy': isVoid,
            };
            if (url == path || url == '${path}summaries/') {
              listRequests++;
              response = {
                'count': 1,
                'results': [
                  if (url.endsWith('/summaries/'))
                    {...record, 'lines': []}
                  else
                    record,
                ],
              };
            } else {
              response = record;
            }
          } else if (url == ApiPath.customersRetrieve(18)) {
            response = const Customer(
              id: 18,
              code: 'C18',
              name: '客户甲',
            ).toJson();
          } else {
            expect(
              url,
              anyOf(
                ApiPath.salesReturnsList,
                ApiPath.salesReturnsSummariesList,
              ),
            );
            response = {'count': 0, 'results': []};
          }
          return http.Response.bytes(utf8.encode(jsonEncode(response)), 200);
        }),
      );
      addTearDown(api.close);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WorkspacePages(
              api: api,
              section: section,
              employee: const LoginResult(
                token: 'test',
                employeeId: 1,
                username: 'test',
                expiresAt: '2099-01-01',
              ),
              onNewOrder: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      if (section == SalesSection.orders || section == SalesSection.purchase) {
        final before = listRequests;
        await tap(find.text(read['code'] as String));
        await tap(find.byTooltip('关闭'));
        expect(listRequests, before);
      }
      if (section == SalesSection.orders) await tap(find.text('全部列'));
      final menu = find.byTooltip('${read['code']} 单据操作');
      await tap(menu);
      await tap(find.text('修改'));
      final notesField = find.widgetWithText(TextFormField, '原始单头备注');
      await tester.enterText(notesField, '新的备注');
      await tap(find.text('保存'));
      if (section == SalesSection.orders) {
        final code = tester.widget<Text>(find.text(read['code'] as String));
        expect(code.semanticsLabel, contains('已修改'));
      } else {
        expect(find.text('已修改'), findsOneWidget);
      }
      await tap(menu);
      await tap(find.text('停用'));
      expect(writes, hasLength(1));
      await tap(find.text('确认停用'));
      await tap(menu);
      expect(find.text('修改'), findsNothing);
      await tap(find.text('复制开新单'));
      expect(writes, hasLength(2));
      await tap(find.text('保存'));
      expect(writes, hasLength(3));
      if (section == SalesSection.orders) {
        await tap(find.text('重试保存'));
        expect(writes, hasLength(4));
        expect(writes[3], writes[2]);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
