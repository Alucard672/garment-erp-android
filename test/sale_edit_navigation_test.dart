import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/main.dart';
import 'package:garment_erp_android/sale_revision.dart';
import 'package:garment_erp_android/sales_fields.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  testWidgets('销售单编辑的系统返回与工具栏都保护未保存的修改', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    final api = ErpApi(
      client: MockClient((request) async {
        throw StateError('离开编辑不应发送请求 ${request.method} ${request.url}');
      }),
    );
    addTearDown(api.close);
    const sale = ShipmentRead(
      id: 1,
      code: 'XS-001',
      orderCode: '',
      customer: '测试客户',
      warehouseName: '测试仓',
      quantity: 0,
      postedAt: '2026-11-28',
      lines: [],
      isDirect: true,
      notes: '原备注',
    );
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
              onPressed: () => openSalesDocumentEdit<ShipmentRead>(
                context,
                api,
                const LoginResult(
                  token: 'test',
                  employeeId: 1,
                  username: 'tester',
                  expiresAt: '',
                ),
                SalesDocumentEdit.sale(sale),
              ),
              child: const Text('打开销售单'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开销售单'));
    await tester.pumpAndSettle();
    expect(find.text('往来管理').hitTestable(), findsOneWidget);
    final note = find.descendant(
      of: find.byType(SalesNoteField),
      matching: find.byType(TextField),
    );
    await tester.enterText(note, '新备注');
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('放弃未保存的修改？'), findsOneWidget);
    await tester.tap(find.text('继续编辑'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(note).controller?.text, '新备注');
    await tester.tap(find.text('返回'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('放弃修改'));
    await tester.pumpAndSettle();
    expect(find.text('打开销售单'), findsOneWidget);
  });
}
