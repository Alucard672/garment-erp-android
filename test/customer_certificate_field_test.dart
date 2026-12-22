import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/customer_certificate_field.dart';
import 'package:garment_erp_android/sales_theme.dart';

void main() {
  testWidgets('证件默认不露图，查看和关闭不改变图片，移除后整块可重新选图', (tester) async {
    const image =
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAAAAAA6fptVAAAACklEQVR4nGNgAAAAAgABSK+kcQAAAABJRU5ErkJggg==';
    final changes = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 238,
              child: CustomerCertificateField(
                label: '身份证人像面',
                initialImage: image,
                onChanged: changes.add,
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(Image), findsNothing);
    for (final label in ['查看', '更换图片', '移除']) {
      final button = find.widgetWithText(TextButton, label);
      expect(tester.getSize(button).shortestSide, greaterThanOrEqualTo(48));
    }
    await tester.tap(find.byTooltip('查看身份证人像面'));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNothing);
    expect(changes, isEmpty);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    await tester.tap(find.text('移除'));
    await tester.pumpAndSettle();
    expect(changes, ['']);
    expect(find.text('选择图片').hitTestable(), findsOneWidget);
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();
    final area = tester.getRect(find.byType(CustomerCertificateField));
    expect(area.height, inInclusiveRange(64, 72));
    const channel = MethodChannel('garment_erp/customer_certificate');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => {'access': 'full', 'photos': [], 'hasMore': false},
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.tapAt(area.topLeft + const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.text('选择身份证人像面'), findsOneWidget);
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    expect(changes, ['']);
    expect(find.text('选择图片'), findsOneWidget);
  });
}
