import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/draft.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/order_fulfillment.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  testWidgets('从订货发货的销售单复制完整明细至独立现货新单，实收及核销从零开始', (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await tester.binding.setSurfaceSize(const Size(1360, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const employee = LoginResult(
      token: 'test',
      employeeId: 1,
      username: 'test',
      expiresAt: '2026-12-31',
      defaultWarehouse: WarehouseRead(id: 4, code: 'W', name: '当前仓'),
    );
    const line = ShipmentLineRead(
      id: 123,
      skuId: 4,
      styleId: 8,
      styleCode: 'A8',
      styleName: '毛衣',
      color: '红',
      size: 'M',
      unitPrice: '12.00',
      quantity: 2,
      returnable: 2,
      notes: '包好',
    );
    const sale = ShipmentRead(
      id: 9,
      code: 'XS-09',
      orderCode: 'DH-9',
      customerId: 3,
      customer: '测试客户',
      warehouseName: '原仓',
      quantity: 2,
      postedAt: '2025-11-11T00:00:00Z',
      isDirect: false,
      canCopy: true,
      lines: [],
      notes: '整单备注',
      paymentBreakdown: PaymentBreakdown(cash: '20.00'),
      grossAmount: '29.00',
      settledAmount: '5.00',
    );
    const style = StyleDetail(
      id: 8,
      code: 'A8',
      name: '毛衣',
      salePrice: '18.00',
      skus: [Sku(id: 4, color: '红', size: 'M', wholesalePrice: '18.00')],
    );
    Map<String, dynamic>? posted;
    final api = ErpApi(
      client: MockClient((request) async {
        Object data;
        if (request.url.path == ApiPath.shipmentsRetrieve(9)) {
          data = {
            ...sale.toJson(),
            'lines': [line.toJson()],
          };
        } else if (request.url.path == ApiPath.stylesRetrieve(8)) {
          data = style.toJson();
        } else if (request.url.path == ApiPath.customersList) {
          data = {
            'count': 1,
            'results': [
              const Customer(id: 12, code: 'C12', name: '新客户').toJson(),
            ],
          };
        } else if (request.url.path == ApiPath.shipmentsDirectCreate) {
          posted = jsonDecode(request.body) as Map<String, dynamic>;
          data = {'id': 10, 'code': 'XS-10'};
        } else if (request.url.path == ApiPath.labelRequirementsPagesList) {
          data = {
            'count': 1,
            'results': [
              {'id': 0, 'name': '不踩标'},
            ],
          };
        } else {
          data = {'count': 0, 'results': []};
        }
        return http.Response.bytes(utf8.encode(jsonEncode(data)), 200);
      }),
    );
    final normal = DraftStorage(
      1,
      serverUrl: api.storageServerKey,
      direct: true,
    );
    await normal.write(OrderDraft(notes: '保留原开单'));
    await tester.pumpWidget(
      MaterialApp(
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
                token: employee.token,
                employee: employee,
              ),
              child: const Text('打开单据'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开单据'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('复制'));
    await tester.pumpAndSettle();
    expect(find.textContaining('复制为现货销售单'), findsOneWidget);
    expect(find.text('往来管理').hitTestable(), findsOneWidget);
    await tester.tap(find.text('测试客户').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('C12 新客户').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存并记账'));
    await tester.pumpAndSettle();
    expect(posted, isNotNull);
    expect(find.text('销售单 XS-09'), findsOneWidget);
    expect(find.text('往来管理').hitTestable(), findsOneWidget);
    expect(posted!['customer_id'], 12);
    expect(posted!['warehouse_id'], 4);
    expect(posted!['request_key'], isNotEmpty);
    expect(posted!['business_date'], isNot('2025-11-11'));
    expect(posted!['debt_transfers'], isNull);
    expect(
      (posted!['payment_breakdown'] as Map).values.whereType<String>(),
      isEmpty,
    );
    expect(posted!['lines'], [containsPair('sku_id', 4)]);
    expect(posted!['lines'].single['quantity'], 2);
    expect(posted!['lines'].single['notes'], '包好');
    expect(posted!['notes'], '整单备注');
    expect(posted!.containsKey('order_id'), false);
    expect((await normal.read()).notes, '保留原开单');
  });
}
