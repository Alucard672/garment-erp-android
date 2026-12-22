import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/workspace_pages.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('员工列表可直达默认发货仓库，受权限控制且只保存仓库变更', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const warehouse = {'id': 1, 'code': 'WH01', 'name': '成衣仓', 'active': true};
    const alternate = {'id': 2, 'code': 'WH02', 'name': '门店仓', 'active': true};
    const roles = [
      {'id': 1, 'name': '销售员'},
      {'id': 2, 'name': '仓库管理员'},
      {'id': 3, 'name': '销售主管'},
    ];
    final patches = <Map<String, dynamic>>[];
    final api = ErpApi(
      client: MockClient((request) async {
        final path = request.url.path;
        final staff = [
          for (final (id, username, name, role, current, canEdit) in [
            (1, 'sales01', '林小青', 0, patches.isEmpty ? null : warehouse, true),
            (2, 'sales02', '王美丽', 0, alternate, true),
            (3, 'store01', '李芳', 1, warehouse, true),
            (4, 'lead01', '赵明', 2, warehouse, false),
          ])
            {
              'id': id,
              'username': username,
              'name': name,
              'is_active': true,
              'default_warehouse': current,
              'can_change_default_warehouse': canEdit,
              'positions': [roles[role]],
              'can_edit_positions': canEdit,
              'can_change_status': canEdit,
              'can_change_name': canEdit,
              'can_reset_password': canEdit,
            },
        ];
        if (request.method == 'PATCH') {
          expect(path, ApiPath.staffPartialUpdate(1));
          patches.add(jsonDecode(request.body) as Map<String, dynamic>);
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({...staff.first, 'default_warehouse': warehouse}),
            ),
            200,
          );
        }
        final body = switch (path) {
          ApiPath.staffOptionsRetrieve => {
            'can_create': true,
            'assignable_positions': roles,
          },
          ApiPath.staffList => {'count': staff.length, 'results': staff},
          ApiPath.warehousesList => {
            'count': 2,
            'results': [warehouse, alternate],
          },
          _ => throw StateError(path),
        };
        return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
      }),
    );
    addTearDown(api.close);
    final app = MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: salesTabletTheme,
      home: SalesShell(
        section: SalesSection.staff,
        onNavigate: (_) {},
        onScan: null,
        onLogout: null,
        child: WorkspacePages(
          section: SalesSection.staff,
          api: api,
          employee: const LoginResult(
            token: 'test',
            employeeId: 4,
            username: 'lead01',
            expiresAt: '2099-01-01',
          ),
          onNewOrder: () {},
        ),
      ),
    );
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    final unassigned = find.byKey(const ValueKey(('staff-warehouse', 1)));
    expect(unassigned.hitTestable(), findsOneWidget);
    expect(find.byKey(const ValueKey(('staff-warehouse', 4))), findsNothing);
    await tester.tap(unassigned);
    await tester.pumpAndSettle();
    final picker = find.byTooltip('展开默认发货仓库');
    expect(picker.hitTestable(), findsOneWidget);
    await tester.tap(picker);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, '成衣仓').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存修改'));
    await tester.pumpAndSettle();
    expect(patches, [
      {'warehouse_id': 1},
    ]);
    expect(
      find.descendant(of: unassigned, matching: find.text('成衣仓')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey(('staff-warehouse', 2))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(patches.length, 1);
  });
}
