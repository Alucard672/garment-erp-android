import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/design_system/gallery/design_system_gallery.dart';
import 'package:garment_erp_android/design_system/gallery/gallery_business.dart';
import 'package:garment_erp_android/design_system/gallery/gallery_controls.dart';
import 'package:garment_erp_android/design_system/gallery/gallery_foundations.dart';
import 'package:garment_erp_android/erp_environment.dart';
import 'package:garment_erp_android/sales_theme.dart';

void main() {
  test('展示入口仅在启用预览的本地或测试环境可用', () {
    for (final environment in ErpEnvironment.values) {
      expect(
        enableDesignGallery(
          environment,
          username: '营业员',
          reviewers: '验收',
          previewBuild: true,
        ),
        isFalse,
      );
      expect(
        enableDesignGallery(
          environment,
          username: '验收',
          reviewers: '验收',
          previewBuild: false,
        ),
        isFalse,
      );
      expect(
        enableDesignGallery(
          environment,
          username: '验收',
          reviewers: '开发, 验收',
          previewBuild: true,
        ),
        environment != ErpEnvironment.production,
      );
    }
  });

  testWidgets('OPPO 横屏从展示中心切换六类组件并返回设置', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const DesignSystemGallery(),
                ),
              ),
              child: const Text('打开组件展示中心'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开组件展示中心'));
    await tester.pumpAndSettle();
    expect(find.byType(GalleryFoundations), findsOneWidget);
    for (final (category, widgetType) in [
      ('按钮与输入', GalleryControls),
      ('筛选与表格', GalleryTable),
      ('导航与反馈', GalleryOverlays),
      ('业务组件', GalleryBusiness),
      ('页面模板', GalleryTemplates),
      ('基础样式', GalleryFoundations),
    ]) {
      await tester.tap(find.widgetWithText(TextButton, category));
      await tester.pumpAndSettle();
      expect(find.byType(widgetType), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    expect(find.text('打开组件展示中心'), findsOneWidget);
  });
}
