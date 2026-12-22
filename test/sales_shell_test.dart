import 'package:garment_erp_android/tablet_access.dart';
import 'production_access_fixture.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart' as td;
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/login_page.dart';

void main() {
  testWidgets('只授予供应商和库存时，隐藏首页、客户、开单和系统设置，侧栏进入已授权子项', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1024, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SalesSection? target;
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: TabletAccess(
          permissions: const {
            'purchase.view_supplier',
            'inventory.view_stockmovement',
          },
          menus: const {'suppliers', 'stock'},
          child: SalesShell(
            section: SalesSection.suppliers,
            onNavigate: (s) => target = s,
            onScan: null,
            onLogout: () {},
            child: const SizedBox.shrink(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('供应商档案'), findsOneWidget);
    for (final text in ['客户档案', '客户账款', '供应商账款', '首页', '系统设置', '销售开单']) {
      expect(find.text(text), findsNothing);
    }
    await tester.tap(find.text('货品管理'));
    expect(target, SalesSection.products);
    expect(find.text('退出登录'), findsOneWidget);
  });

  testWidgets('平板生产功能默认隐藏，打样工作台独立开放', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1024, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final permissions in [
      <String>{},
      {'production.view_followuptask'},
      {'production.show_tablet_production'},
      {'production.show_tablet_production', 'production.view_progressnote'},
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: salesTabletTheme,
          home: TabletAccess(
            permissions: permissions,
            child: SalesShell(
              section: SalesSection.home,
              workEnabled: true,
              onNavigate: (_) {},
              onScan: null,
              onLogout: null,
              child: const SizedBox.shrink(),
            ),
          ),
        ),
      );
      expect(find.text('员工工作台'), findsOneWidget);
      expect(
        find.text('生产跟单'),
        permissions.length == 2 ? findsOneWidget : findsNothing,
      );
    }
  });

  testWidgets('业务正文与 TDesign 控件共用随包的可变主字体', (tester) async {
    const family = 'Noto Sans SC';
    final token = salesTabletTheme.extension<td.TThemeData>()!;
    expect(salesTabletTheme.textTheme.bodyMedium!.fontFamily, family);
    expect(token.fontFamily!.flutterFontFamily, family);
    expect(token.fontFamilyMedium!.flutterFontFamily, family);
    expect(salesTabletTheme.textTheme.titleMedium!.fontWeight, FontWeight.w600);
    final fonts =
        jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
    final entry = fonts.singleWhere((entry) => entry['family'] == family);
    final asset = entry['fonts'].single['asset'] as String;
    expect((await rootBundle.load(asset)).lengthInBytes, greaterThan(0));
  });

  testWidgets('menu labels fit the compact landscape sidebar', (tester) async {
    await tester.binding.setSurfaceSize(const Size(720, 460));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: SalesShell(
          section: SalesSection.home,
          onNavigate: (_) {},
          onScan: null,
          onLogout: null,
          child: const SizedBox.shrink(),
        ),
      ),
    );
    final inventory = tester.renderObject<RenderParagraph>(find.text('采购管理'));
    expect(inventory.didExceedMaxLines, isFalse);
  });

  testWidgets('大字模式下完整显示容易混淆的销售与采购菜单', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 460));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(1000, 460),
            textScaler: TextScaler.linear(1.6),
          ),
          child: SalesShell(
            section: SalesSection.home,
            onNavigate: (_) {},
            onScan: null,
            onLogout: null,
            child: const SizedBox.shrink(),
          ),
        ),
      ),
    );
    for (final label in ['采购管理', '销售订货', '销售开单', brandName]) {
      final item = find.text(label);
      await tester.ensureVisible(item);
      expect(
        tester.renderObject<RenderParagraph>(item).didExceedMaxLines,
        isFalse,
        reason: label,
      );
    }
  });

  testWidgets('空白登录定位必填项，补齐字段再发送', (tester) async {
    final username = TextEditingController();
    final password = TextEditingController();
    addTearDown(username.dispose);
    addTearDown(password.dispose);
    var logins = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: LoginPage(
          username: username,
          password: password,
          environment: '测试环境',
          loading: false,
          error: null,
          onLogoTap: () {},
          onLogin: () => logins++,
        ),
      ),
    );
    await tester.tap(find.text('登录'));
    await tester.pumpAndSettle();
    expect(find.text('请输入员工账号。'), findsOneWidget);
    expect(find.text('请输入密码。'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byType(TextField).first)
          .focusNode!
          .hasFocus,
      isTrue,
    );
    await tester.enterText(find.byType(TextField).first, 'test-user');
    await tester.pumpAndSettle();
    expect(find.text('请输入员工账号。'), findsNothing);
    expect(logins, 0);
    await tester.enterText(find.byType(TextField).last, 'example');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(logins, 1);
  });

  for (final (name, buildNumber) in [
    ('0.1.34', 117),
    ('0.2.0', 118),
    ('0.2.0', 119),
    ('', 120),
  ]) {
    testWidgets('侧栏仅显示安装包版本名称，隐藏构建号 $buildNumber', (tester) async {
      const channel = MethodChannel('garment_erp/app_updates');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'version');
        return {'name': name, 'code': buildNumber};
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tester.pumpWidget(
        MaterialApp(
          theme: salesTabletTheme,
          home: SalesShell(
            section: SalesSection.home,
            onNavigate: (_) {},
            onScan: null,
            onLogout: null,
            child: const SizedBox.shrink(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('+$buildNumber'), findsNothing);
      expect(find.text('构建 $buildNumber'), findsNothing);
      if (name.isEmpty) {
        expect(find.text('未知版本'), findsNothing);
        return;
      }
      final label = find.text(name);
      expect(label, findsOneWidget);
      expect(
        tester.renderObject<RenderParagraph>(label).didExceedMaxLines,
        isFalse,
      );
      expect(
        tester.getTopLeft(label).dy,
        greaterThan(tester.getBottomLeft(find.byType(SalesBrand)).dy - 1),
      );
    });
  }

  testWidgets('pages outside the home screen have no scan button', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: SalesShell(
          section: SalesSection.orders,
          onNavigate: (_) {},
          onScan: () {},
          onLogout: null,
          child: const SizedBox.shrink(),
        ),
      ),
    );
    expect(find.text('扫码'), findsNothing);
  });

  testWidgets('secondary destinations share a row above the workspace', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(997, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var section = SalesSection.receipt;
    late StateSetter changeSection;
    await tester.pumpWidget(
      MaterialApp(
        builder: withProduction,
        theme: salesTabletTheme,
        home: StatefulBuilder(
          builder: (context, setState) {
            changeSection = setState;
            return SalesShell(
              section: section,
              onNavigate: (next) => setState(() => section = next),
              onScan: null,
              onLogout: null,
              child: const SizedBox.shrink(),
            );
          },
        ),
      ),
    );

    final productionMenu = find.text('生产跟单');
    final partnersMenu = find.text('往来管理');
    final purchase = find.text('采购管理');
    expect(find.text('采购订货'), findsNothing);
    expect(purchase, findsOneWidget);
    expect(find.text('采购入库'), findsNothing);
    final labels = [
      '货品管理',
      '往来管理',
      '采购管理',
      '销售订货',
      '销售开单',
      '退货管理',
      '生产跟单',
      '系统设置',
    ];
    for (var i = 1; i < labels.length; i++) {
      expect(
        tester.getCenter(find.text(labels[i - 1])).dy,
        lessThan(tester.getCenter(find.text(labels[i])).dy),
      );
    }
    // 采购管理直接进入成衣入库，不再单独占一行页签。
    expect(section, SalesSection.receipt);
    await tester.tap(productionMenu);
    await tester.pumpAndSettle();
    expect(section, SalesSection.production);
    expect(purchase, findsOneWidget);
    await tester.tap(partnersMenu);
    await tester.pumpAndSettle();
    expect(section, SalesSection.customers);
    expect(find.text('供应商账款'), findsOneWidget);
    expect(find.text('基础信息'), findsNothing);
    expect(find.text('入库与发货'), findsNothing);

    await tester.tap(purchase);
    await tester.pumpAndSettle();
    expect(section, SalesSection.receipt);
    await tester.tap(find.text('退货管理'));
    await tester.pumpAndSettle();
    expect(section, SalesSection.returns);
    await tester.tap(find.text('系统设置'));
    await tester.pumpAndSettle();
    expect(section, SalesSection.staff);
    expect(find.text('员工管理'), findsOneWidget);
    expect(find.text('账号信息'), findsNothing);
    await tester.tap(find.text('修改密码'));
    await tester.pumpAndSettle();
    expect(section, SalesSection.password);
    await tester.tap(find.text('应用更新'));
    await tester.pumpAndSettle();
    expect(section, SalesSection.appUpdate);

    changeSection(() => section = SalesSection.receipt);
    await tester.pumpAndSettle();
    expect(purchase, findsOneWidget);
    expect(
      tester.getSemantics(find.widgetWithText(InkWell, '采购管理')),
      isSemantics(isSelected: true),
    );
  });
}
