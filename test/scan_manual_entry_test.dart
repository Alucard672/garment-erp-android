import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/scan_page.dart';
import 'package:garment_erp_android/tablet_filter_panel.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class _TestCamera extends MobileScannerPlatform {
  var startup = Completer<MobileScannerViewAttributes>();

  @override
  Stream<BarcodeCapture?> get barcodesStream => const Stream.empty();
  @override
  Stream<TorchState> get torchStateStream => const Stream.empty();
  @override
  Stream<double> get zoomScaleStateStream => const Stream.empty();
  @override
  Future<MobileScannerViewAttributes> start(StartOptions options) =>
      startup.future;
  @override
  Future<void> dispose() async {}
  @override
  Future<void> stop() async {}

  void reportUnavailable() => startup.completeError(
    const MobileScannerException(errorCode: MobileScannerErrorCode.unsupported),
  );
}

class _PopObserver extends NavigatorObserver {
  int pops = 0;

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pops++;
    super.didPop(route, previousRoute);
  }
}

void main() {
  testWidgets('相机不可用或尚在启动时可手动输入，回车和按钮只返回一次有效单号', (tester) async {
    final original = MobileScannerPlatform.instance;
    final camera = _TestCamera();
    MobileScannerPlatform.instance = camera;
    addTearDown(() => MobileScannerPlatform.instance = original);
    final observer = _PopObserver();
    final results = <String?>[];
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [observer],
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                results.add(
                  await Navigator.push<String>(
                    context,
                    MaterialPageRoute(builder: (_) => const ScanPage()),
                  ),
                );
              },
              child: const Text('打开扫码页'),
            ),
          ),
        ),
      ),
    );

    for (final waitForCameraError in [true, false]) {
      camera.startup = Completer<MobileScannerViewAttributes>();
      await tester.tap(find.text('打开扫码页'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      final detect = tester
          .widget<MobileScanner>(find.byType(MobileScanner))
          .onDetect!;
      if (waitForCameraError) {
        camera.reportUnavailable();
        await tester.pumpAndSettle();
        expect(find.textContaining('暂时无法打开相机'), findsOneWidget);
      }
      final previousPops = observer.pops;
      await tester.tap(find.text('手动输入'));
      await tester.pump();
      if (!waitForCameraError) camera.reportUnavailable();
      await tester.pumpAndSettle();
      detect(const BarcodeCapture(barcodes: [Barcode(rawValue: '过期扫码结果')]));
      final field = find.byType(TextField);
      await tester.enterText(field, '   ');
      await tester.tap(find.text('查询'));
      await tester.pump();
      expect(find.text('请输入款号或订货单号。'), findsOneWidget);
      expect(observer.pops, previousPops);

      final code = waitForCameraError ? 'DH-000001' : 'A0001';
      await tester.enterText(field, '  $code  ');
      await tester.pump();
      final confirm = tester
          .widget<TabletAction>(find.widgetWithText(TabletAction, '查询'))
          .onPressed!;
      await tester.testTextInput.receiveAction(TextInputAction.search);
      confirm();
      await tester.pumpAndSettle();
      expect(observer.pops, previousPops + 1);
      expect(find.text('打开扫码页'), findsOneWidget);
    }
    camera.startup = Completer<MobileScannerViewAttributes>();
    await tester.tap(find.text('打开扫码页'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    camera.reportUnavailable();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    expect(find.text('打开扫码页'), findsOneWidget);
    expect(results, ['DH-000001', 'A0001', null]);
  });
}
