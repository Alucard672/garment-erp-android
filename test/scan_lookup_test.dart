import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/record_pages.dart';
import 'package:garment_erp_android/workspace_pages.dart';
import 'package:http/http.dart' as http;
import 'support/legacy_document_client.dart';

void main() {
  testWidgets('顶栏扫码，左下角可退出登录', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 752));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var scans = 0;
    var logouts = 0;
    SalesSection? visited;
    await tester.pumpWidget(
      MaterialApp(
        home: SalesShell(
          section: SalesSection.home,
          onNavigate: (section) => visited = section,
          onScan: () => scans++,
          onLogout: () => logouts++,
          child: const SizedBox.shrink(),
        ),
      ),
    );

    expect(find.text('首页'), findsOneWidget);
    expect(find.text('销售开单'), findsOneWidget);
    expect(find.text('系统设置'), findsOneWidget);
    expect(find.byType(StretchingOverscrollIndicator), findsNothing);
    await tester.tap(find.text('采购管理'));
    await tester.pumpAndSettle();
    expect(visited, SalesSection.receipt);
    await tester.tap(find.text('扫码'));
    expect(scans, 1);
    expect(find.text('员工账号'), findsNothing);
    await tester.tap(find.text('退出登录'));
    await tester.pumpAndSettle();
    expect(logouts, 1);
  });

  for (final (code, path, section) in [
    ('A01', '/api/v1/styles/catalog/', SalesSection.products),
    ('SO-0123456789ABCD', '/api/v1/orders/', SalesSection.orders),
    ('DH-000001', '/api/v1/orders/', SalesSection.orders),
    ('DH-1000000', '/api/v1/orders/', SalesSection.orders),
    ('DH-0123', '/api/v1/styles/catalog/', SalesSection.products),
  ]) {
    testWidgets('扫码后直接查询 $code', (tester) async {
      final requests = <Uri>[];
      final api = ErpApi(
        client: legacyDocumentClient((request) async {
          if (request.url.path == ApiPath.authCapabilitiesRetrieve) {
            return http.Response('{"permissions":["product.view_style"]}', 200);
          }
          requests.add(request.url);
          return http.Response('{"count":0,"results":[]}', 200);
        }),
      );
      addTearDown(api.close);
      await tester.binding.setSurfaceSize(const Size(1280, 752));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: SalesShell(
            section: SalesSection.forScannedCode(code),
            onNavigate: (_) {},
            onScan: null,
            onLogout: null,
            child: WorkspacePages(
              section: SalesSection.forScannedCode(code),
              api: api,
              employee: const LoginResult(
                token: 'test',
                employeeId: 1,
                username: 'staff',
                expiresAt: '2026-12-01',
              ),
              onNewOrder: () {},
              scannedCode: code,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(SalesSection.forScannedCode(code), section);
      if (section == SalesSection.products) {
        final tabs = tester.widget<SalesTabs>(find.byType(SalesTabs));
        expect(tabs.labels[tabs.selected], '货品查询');
      } else {
        expect(find.text('新增客户订货'), findsOneWidget);
      }
      expect(find.text('款号查询'), findsNothing);
      expect(find.text('原订货单查询'), findsNothing);
      expect(find.text(code), findsOneWidget);
      expect(requests.single.path, path);
      expect(requests.single.queryParameters['search'], code);
    });
  }
}
