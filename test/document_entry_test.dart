import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/customer_archive_page.dart';
import 'package:garment_erp_android/customer_photo_picker.dart';
import 'package:garment_erp_android/document_entry.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/expandable_document_note.dart';
import 'package:garment_erp_android/tablet_dialog.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  testWidgets('相册无授权或没有照片时均可返回，文件选择取消后保留照片页', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const channel = MethodChannel('garment_erp/customer_certificate');
    final messenger = tester.binding.defaultBinaryMessenger;
    var granted = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'listPhotos':
          return {
            'access': granted ? 'partial' : 'none',
            'photos': [],
            'hasMore': false,
          };
        case 'requestPhotos':
          granted = true;
          return null;
        case 'browseFiles':
          return null;
        default:
          throw StateError(call.method);
      }
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => chooseCustomerPhoto(context, '营业执照图片'),
              child: const Text('打开照片页'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开照片页'));
    await tester.pumpAndSettle();
    expect(find.text('允许访问相册'), findsOneWidget);
    await tester.tap(find.text('允许访问相册'));
    await tester.pumpAndSettle();
    expect(find.text('相册中没有可选照片'), findsOneWidget);
    expect(find.text('添加可访问照片'), findsOneWidget);
    await tester.tap(find.text('浏览文件'));
    await tester.pumpAndSettle();
    expect(find.text('选择营业执照图片'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(find.text('选择营业执照图片'), findsNothing);
    expect(find.text('打开照片页'), findsOneWidget);
  });

  testWidgets('检查客户编号并在窗口内重试证件资料，号码和图片不写入本地偏好', (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    await tester.binding.setSurfaceSize(const Size(1280, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const image =
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAAAAAA6fptVAAAACklEQVR4nGNgAAAAAgABSK+kcQAAAABJRU5ErkJggg==';
    const picker = MethodChannel('garment_erp/customer_certificate');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(picker, (call) async {
      switch (call.method) {
        case 'listPhotos':
          return {
            'access': 'full',
            'photos': [
              {'id': 1, 'name': '证件示例.jpg'},
            ],
            'hasMore': false,
          };
        case 'thumbnail':
        case 'readPhoto':
          expect(call.arguments, {'id': 1});
          return base64Decode(image);
        default:
          throw StateError('Unexpected photo method ${call.method}');
      }
    });
    addTearDown(() => messenger.setMockMethodCallHandler(picker, null));
    final submissions = <Map<String, dynamic>>[];
    var supportsBack = false;
    final api = ErpApi(
      client: MockClient((request) async {
        if (request.url.path == ApiPath.customersCodeAvailabilityRetrieve) {
          return http.Response(
            jsonEncode({
              'available': request.url.queryParameters['code'] != 'TAKEN',
              if (supportsBack) 'supports_identity_back_image': true,
            }),
            200,
          );
        }
        expect(request.url.path, ApiPath.customersCreate);
        submissions.add(jsonDecode(request.body) as Map<String, dynamic>);
        if (submissions.length == 2) return http.Response('{}', 401);
        return submissions.length == 1
            ? http.Response('{}', 503)
            : http.Response('{}', 201);
      }),
    );
    addTearDown(api.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => openDocumentEntry(
                context,
                kind: DocumentKind.customer,
                api: api,
                employee: const LoginResult(
                  token: 'test',
                  employeeId: 1,
                  username: 'staff',
                  expiresAt: '2099-01-01',
                ),
              ),
              child: const Text('打开新增客户'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开新增客户'));
    await tester.pumpAndSettle();
    expect(find.byType(CustomerArchivePage), findsOneWidget);
    expect(
      ModalRoute.of(tester.element(find.byType(CustomerArchivePage))),
      isA<MaterialPageRoute<bool>>(),
    );
    expect(find.text('打开新增客户').hitTestable(), findsNothing);
    expect(find.text('销售定价'), findsOneWidget);
    expect(
      tester.getSize(find.byType(CustomerAddresses)).width,
      greaterThan(1000),
    );
    expect(find.text('营业执照图片').hitTestable(), findsOneWidget);
    expect(
      tester.getCenter(find.text('身份证人像面')).dy,
      tester.getCenter(find.text('营业执照图片')).dy,
    );
    expect(find.text('身份证人像面'), findsOneWidget);
    expect(find.text('身份证国徽面'), findsOneWidget);
    final inputs = find.byType(TextFormField);
    await tester.enterText(inputs.at(0), 'TAKEN');
    await tester.pump();
    await tester.tap(find.byTooltip('检查客户编号'));
    await tester.pumpAndSettle();
    expect(find.text('此客户编号已存在'), findsOneWidget);
    await tester.enterText(inputs.at(1), '测试客户');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(find.text('此客户编号已存在，请换一个编号'), findsOneWidget);
    expect(submissions, isEmpty);
    await tester.enterText(inputs.at(0), 'AVAILABLE');
    await tester.pump();
    expect(find.text('此客户编号已存在'), findsNothing);
    Finder field(String label) =>
        find.byKey(ValueKey(('customer-field', label)));
    await tester.enterText(field('身份证号码'), '00000020000101000X');
    await tester.enterText(field('营业执照'), '91310115MA1H8K4F4T');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.text('选择图片').first);
    await tester.pumpAndSettle();
    expect(find.text('选择身份证人像面'), findsOneWidget);
    await tester.tap(find.byTooltip('返回').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('AVAILABLE'), findsOneWidget);
    expect(find.text('00000020000101000X'), findsOneWidget);
    expect(find.byTooltip('查看身份证人像面'), findsNothing);

    await tester.tap(find.text('选择图片').first);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('证件示例.jpg'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消').last);
    await tester.pumpAndSettle();
    expect(find.byTooltip('查看身份证人像面'), findsNothing);

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('选择图片').first);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('证件示例.jpg'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('确认选择'));
      await tester.pumpAndSettle();
    }
    expect(find.byTooltip('查看身份证人像面'), findsOneWidget);
    expect(find.byTooltip('查看身份证国徽面'), findsOneWidget);
    expect(find.byTooltip('查看营业执照图片'), findsOneWidget);
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(find.text('当前服务暂不支持保存身份证国徽面，请联系管理员更新。'), findsOneWidget);
    expect(submissions, isEmpty);
    expect(find.byTooltip('查看身份证国徽面'), findsOneWidget);
    supportsBack = true;
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(submissions.single['sample_address'], isEmpty);
    expect(submissions.single['bulk_address'], isEmpty);
    expect(submissions.single['identity_number'], '00000020000101000X');
    expect(submissions.single['unified_credit_code'], '91310115MA1H8K4F4T');
    expect(submissions.single['identity_image'], image);
    expect(submissions.single['identity_back_image'], image);
    expect(submissions.single['license_image'], image);
    expect(await SharedPreferencesAsync().getKeys(), isEmpty);
    await tester.tap(find.text('重试提交'));
    await tester.pumpAndSettle();
    expect(submissions[1], submissions[0]);
    expect(await SharedPreferencesAsync().getKeys(), isEmpty);
    expect(find.text('重试提交'), findsOneWidget);
  });

  testWidgets('生产跟单长文本放大时保持字段名称并回填原字段', (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    await tester.binding.setSurfaceSize(const Size(1024, 680));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = ErpApi(
      client: MockClient(
        (request) async => throw StateError('编辑跟单草稿不应发起请求：${request.url.path}'),
      ),
    );
    addTearDown(api.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              child: const Text('打开跟单'),
              onPressed: () => openDocumentEntry(
                context,
                kind: DocumentKind.progress,
                api: api,
                employee: const LoginResult(
                  token: 'test',
                  employeeId: 1,
                  username: '员工',
                  expiresAt: '',
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开跟单'));
    await tester.pumpAndSettle();
    for (final label in ['跟单内容', '明细备注']) {
      final preview = find.descendant(
        of: find.byWidgetPredicate(
          (w) => w is ExpandableDocumentNote && w.label == label,
        ),
        matching: find.byType(EditableText),
      );
      await tester.ensureVisible(preview);
      await tester.tap(preview);
      await tester.pump(const Duration(milliseconds: 75));
      await tester.tap(preview);
      await tester.pumpAndSettle();
      final editor = find.byWidgetPredicate(
        (w) => w is EditableText && (w.maxLines ?? 1) > 1,
      );
      expect(
        find.ancestor(
          of: editor,
          matching: find.widgetWithText(TabletDialog, label),
        ),
        findsOneWidget,
      );
      await tester.enterText(editor, '$label第一行\n第二行');
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(preview).controller.text,
        '$label第一行\n第二行',
      );
    }

    final note = find.descendant(
      of: find.byWidgetPredicate(
        (w) => w is ExpandableDocumentNote && w.label == '跟单内容',
      ),
      matching: find.byType(EditableText),
    );
    await tester.showKeyboard(note);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'yin',
        selection: TextSelection.collapsed(offset: 3),
        composing: TextRange(start: 0, end: 3),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('放弃修改'), findsNothing);
    expect(
      tester.widget<EditableText>(note).controller.value.composing.isValid,
      isTrue,
    );
    await tester.enterText(note, '印花');
    tester.view.viewInsets = const FakeViewPadding(bottom: 170);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(note).focusNode.hasFocus, isFalse);
    expect(find.text('放弃修改'), findsNothing);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('放弃修改'), findsOneWidget);
  });

  testWidgets('新增货品校验颜色尺码成对填写并使用现有款式接口', (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    await tester.binding.setSurfaceSize(const Size(1280, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final requests = <Map<String, dynamic>>[];
    final api = ErpApi(
      client: MockClient((request) async {
        expect(request.url.path, ApiPath.stylesCreate);
        expect(request.method, 'POST');
        requests.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response('{"id":5}', 201);
      }),
    );
    addTearDown(api.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => openDocumentEntry(
                context,
                kind: DocumentKind.style,
                api: api,
                employee: const LoginResult(
                  token: 'test',
                  employeeId: 1,
                  username: 'staff',
                  expiresAt: '2099-01-01',
                ),
              ),
              child: const Text('打开录入'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开录入'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'TEST-STYLE');
    await tester.enterText(fields.at(1), '测试款');
    await tester.enterText(fields.at(2), '蓝');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(requests, isEmpty);
    expect(find.text('请填写尺码'), findsOneWidget);

    await tester.enterText(fields.at(3), 'M');
    await tester.ensureVisible(find.byType(DropdownButtonFormField<String>));
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('基础款').last);
    await tester.pumpAndSettle();
    expect(find.text('新款'), findsOneWidget);
    await tester.enterText(fields.at(7), '0.00');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(requests, isEmpty);
    expect(find.text('请输入有效数值，最多 2 位小数'), findsOneWidget);
    await tester.enterText(fields.at(7), '88.50');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(requests.single, containsPair('code', 'TEST-STYLE'));
    expect(requests.single, containsPair('sale_status', 'on_sale'));
    expect(requests.single['is_new'], isTrue);
    expect(requests.single['promotion_price'], '88.50');
    expect(requests.single['request_key'], isNotEmpty);
    expect(requests.single['skus'], [
      {'color': '蓝', 'size': 'M'},
    ]);
    expect(find.text('打开录入'), findsOneWidget);
  });

  for (final kind in [DocumentKind.purchase, DocumentKind.receipt]) {
    testWidgets('${kind.title}使用横屏明细表和连续键盘录入', (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
      await tester.binding.setSurfaceSize(const Size(1280, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final style = const StyleDetail(
        id: 5,
        code: 'QA01',
        name: '针织样品',
        skus: [Sku(id: 8, color: '蓝', size: 'M')],
      );
      final api = ErpApi(
        client: MockClient((request) async {
          final response =
              request.url.path == ApiPath.garmentPayablesCapabilitiesRetrieve
              ? {'can_view': true, 'can_pay': true, 'can_reverse': true}
              : request.url.path == ApiPath.stylesRetrieve(5)
              ? style.toJson()
              : {
                  'count': 1,
                  'results': [
                    const Style(id: 5, code: 'QA01', name: '针织样品').toJson(),
                  ],
                };
          return http.Response.bytes(utf8.encode(jsonEncode(response)), 200);
        }),
      );
      addTearDown(api.close);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => openDocumentEntry(
                  context,
                  kind: kind,
                  api: api,
                  employee: const LoginResult(
                    token: 'test',
                    employeeId: 1,
                    username: 'tester',
                    expiresAt: '2099-01-01',
                  ),
                ),
                child: const Text('打开单据'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开单据'));
      await tester.pumpAndSettle();
      final purchase = kind == DocumentKind.purchase;
      final add = find.text(purchase ? '新增采购明细' : '新增入库明细');
      final submit = find.text(purchase ? '保存' : '确认入库');
      expect(tester.getCenter(submit).dy, tester.getCenter(add).dy);
      expect(tester.getCenter(submit).dx, greaterThan(850));
      expect(
        tester.getTopLeft(submit).dy,
        lessThan(tester.getTopLeft(find.text('整单备注')).dy),
      );
      final firstLabel = find.text(purchase ? '选择供应商' : '选择入库仓库');
      final lastLabel = find.text(purchase ? '预计到货' : '整单备注');
      expect(
        tester.getCenter(firstLabel).dy,
        closeTo(
          tester.getCenter(purchase ? lastLabel : find.text('选择厂家')).dy,
          2,
        ),
      );
      await tester.binding.setSurfaceSize(const Size(840, 640));
      await tester.pumpAndSettle();
      expect(find.text('操作').hitTestable(), findsOneWidget);
      await tester.binding.setSurfaceSize(const Size(700, 640));
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(lastLabel).dy,
        greaterThan(tester.getCenter(firstLabel).dy),
      );
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(const Size(1280, 760));
      await tester.pumpAndSettle();
      if (purchase) {
        await tester.tap(add);
        await tester.pumpAndSettle();
        expect(find.text('2 行采购明细'), findsOneWidget);
      } else {
        expect(find.text('序号'), findsOneWidget);
        await tester.tap(find.text('点击录入下一款'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('针织样品'));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('蓝').last);
        await tester.pumpAndSettle();
        expect(find.text('QA01'), findsOneWidget);
      }
      Finder field(String hint) => find
          .byWidgetPredicate(
            (widget) =>
                widget is TextField && widget.decoration?.hintText == hint,
          )
          .first;
      final qty = field(purchase ? '采购数量' : '入库件数');
      final next = field('采购单价');
      await tester.enterText(qty, purchase ? '2.500' : '2');
      if (purchase) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      } else {
        await tester.testTextInput.receiveAction(TextInputAction.next);
      }
      await tester.pump();
      final input = tester.widget<EditableText>(
        find.descendant(of: next, matching: find.byType(EditableText)),
      );
      expect(input.focusNode.hasFocus, isTrue);
      if (!purchase) {
        expect(find.text('1  行', findRichText: true), findsOneWidget);
        expect(find.text('入库合计'), findsOneWidget);
        expect(find.text('2  件', findRichText: true), findsOneWidget);
      }
      await tester.tap(find.text('返回'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('继续编辑'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(qty).controller!.text,
        purchase ? '2.500' : '2',
      );
      if (purchase) {
        await tester.binding.handlePopRoute();
      } else {
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      }
      await tester.pumpAndSettle();
      await tester.tap(find.text('放弃修改'));
      await tester.pumpAndSettle();
      expect(find.text('打开单据'), findsOneWidget);
      await tester.tap(find.text('打开单据'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('返回'));
      await tester.pumpAndSettle();
      expect(find.text('打开单据'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('已暂存的客户请求遇 401 仍能重试，明确拒绝的 403 恢复编辑', (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    final storage = SharedPreferencesAsync();
    const pending = {'code': 'C01', 'name': '示例', 'request_key': 'old-key'};
    final requests = <Object>[];
    final api = ErpApi(
      client: MockClient((request) async {
        expect(request.url.path, ApiPath.customersCreate);
        requests.add(jsonDecode(request.body) as Object);
        return http.Response('{}', requests.length == 1 ? 401 : 403);
      }),
    );
    addTearDown(api.close);
    final key = 'erp.create.${api.storageServerKey}.1.customer';
    await storage.setString(key, jsonEncode(pending));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => openDocumentEntry(
                context,
                kind: DocumentKind.customer,
                api: api,
                employee: const LoginResult(
                  token: 'demo',
                  employeeId: 1,
                  username: 'staff',
                  expiresAt: '',
                ),
              ),
              child: const Text('打开'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('重试提交'));
    await tester.pumpAndSettle();
    expect(await storage.getString(key), jsonEncode(pending));
    await tester.tap(find.text('重试提交'));
    await tester.pumpAndSettle();
    expect(requests, [pending, pending]);
    expect(await storage.getString(key), isNull);
    expect(find.text('保存'), findsOneWidget);
  });

  testWidgets(
    'customer creation retries the same request after a lost response',
    (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
      await tester.binding.setSurfaceSize(const Size(900, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final requests = <Map<String, dynamic>>[];
      var rules = 0;
      final ruleKeys = <String>[];
      final api = ErpApi(
        client: MockClient((request) async {
          if (request.url.path.startsWith(ApiPath.customerPricingTagsList)) {
            Map<String, dynamic> rule(String amount) => {
              'id': 7,
              'name': 'B 类',
              'adjustment_amount': amount,
              'active': true,
            };
            final response = switch (request.method) {
              'GET' => {
                'count': 1,
                'results': [rule('3.00')],
              },
              'POST' => rule('3.00'),
              _ => rule('-2.25'),
            };
            if (request.method != 'GET') {
              rules++;
              final payload = jsonDecode(request.body) as Map<String, dynamic>;
              expect(payload['name'], 'B 类');
              expect(
                payload['adjustment_amount'],
                request.method == 'POST' ? '3.00' : '-2.25',
              );
              expect(
                payload.containsKey('request_key'),
                request.method == 'POST',
              );
              if (request.method == 'POST') {
                ruleKeys.add(payload['request_key'] as String);
                if (ruleKeys.length == 1) return http.Response('{}', 401);
              }
            }
            return http.Response.bytes(
              utf8.encode(jsonEncode(response)),
              200,
              headers: {'x-can-create': 'true', 'x-can-change': 'true'},
            );
          }
          expect(request.method, 'POST');
          expect(request.url.path, ApiPath.customersCreate);
          requests.add(jsonDecode(request.body) as Map<String, dynamic>);
          if (requests.length == 1) throw http.ClientException('lost response');
          if (requests.length == 2) return http.Response('{}', 401);
          return http.Response('{"id":5,"code":"C01","name":"Sample"}', 201);
        }),
      );
      addTearDown(api.close);
      bool? saved;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async => saved = await openDocumentEntry(
                  context,
                  kind: DocumentKind.customer,
                  api: api,
                  employee: const LoginResult(
                    token: 'test',
                    employeeId: 1,
                    username: 'tester',
                    expiresAt: '2026-11-17',
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextFormField).last);
      tester.view.viewInsets = FakeViewPadding(
        bottom: 360 * tester.view.devicePixelRatio,
      );
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(find.text('保存').hitTestable(), findsOneWidget);
      expect(tester.getBottomLeft(find.text('保存')).dy, lessThan(240));
      expect(tester.takeException(), isNull);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.text('每件调价 0.00 元/件'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(0), 'C01');
      await tester.enterText(find.byType(TextFormField).at(1), 'Sample');
      Finder field(String label) =>
          find.byKey(ValueKey(('customer-field', label)));
      await tester.enterText(field('联系人'), '  李店长  ');
      await tester.enterText(field('联系电话'), '0571-12345');
      await tester.enterText(field('微信号'), 'wx_demo');
      await tester.enterText(field('样衣地址'), 'Hangzhou');
      await tester.tap(find.text('新建类型'));
      await tester.pumpAndSettle();
      final ruleFields = find.byType(TextFormField).hitTestable();
      await tester.enterText(ruleFields.at(0), 'B 类');
      await tester.enterText(ruleFields.at(1), '+2.00');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('每件加 1 元'));
      await tester.pumpAndSettle();
      expect(find.text('+3.00'), findsOneWidget);
      await tester.tap(find.text('保存规则').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('重试保存'));
      await tester.pumpAndSettle();
      expect(ruleKeys, hasLength(2));
      expect(ruleKeys.first, ruleKeys.last);
      expect(find.text('每件调价 +3.00 元/件'), findsOneWidget);
      expect(
        tester.getCenter(find.text('客户类型')).dy,
        closeTo(tester.getCenter(find.text('客户编号')).dy, 1),
      );
      expect(
        tester.getCenter(find.text('修改价格规则')).dy,
        closeTo(tester.getCenter(find.text('每件调价 +3.00 元/件')).dy, 1),
      );
      expect(
        tester.getCenter(find.text('样衣地址')).dy,
        closeTo(tester.getCenter(find.text('大货地址')).dy, 1),
      );
      expect(find.text('地址'), findsNothing);
      expect(find.text('历史地址'), findsNothing);
      await tester.tap(find.text('修改价格规则'));
      await tester.pumpAndSettle();
      expect(find.textContaining('使用此类型的所有客户'), findsOneWidget);
      await tester.enterText(ruleFields.last, '-1.25');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('每件减 1 元'));
      await tester.pumpAndSettle();
      expect(find.text('-2.25'), findsOneWidget);
      await tester.tap(find.text('保存规则').last);
      await tester.pumpAndSettle();
      expect(find.text('每件调价 -2.25 元/件'), findsOneWidget);
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(find.text('重试提交'), findsOneWidget);
      await tester.tap(find.text('重试提交'));
      await tester.pumpAndSettle();
      // A 401 on replay must leave the previous request available on reopening.
      expect(find.text('重试提交'), findsOneWidget);
      await tester.tap(find.text('返回'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('重试提交'));
      await tester.pumpAndSettle();
      expect(requests.length, 3);
      expect(requests.last, requests.first);
      expect(rules, 3);
      expect(requests.first['phone'], '0571-12345');
      expect(requests.first['contact'], '李店长');
      expect(requests.first['wechat'], 'wx_demo');
      expect(requests.first['address'] ?? '', isEmpty);
      expect(requests.first['sample_address'], 'Hangzhou');
      expect(requests.first['pricing_tag_id'], 7);
      expect(requests[1], requests[0]);
      expect(saved, isTrue);
    },
  );
  testWidgets(
    'return entry submits customer and SKU without a source shipment',
    (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final attempts = <Map<String, dynamic>>[];
      final api = ErpApi(
        client: MockClient((request) async {
          Object result;
          if (request.url.path == ApiPath.salesReturnsCreate &&
              request.method == 'POST') {
            attempts.add(jsonDecode(request.body) as Map<String, dynamic>);
            if (attempts.length == 1) {
              throw http.ClientException('lost response');
            }
            result = {'code': 'XT-5'};
          } else if (request.url.path == ApiPath.stylesRetrieve(7)) {
            result = {
              'id': 7,
              'name': 'Top',
              'code': 'TOP',
              'skus': [
                {
                  'id': 9,
                  'color': 'Red',
                  'size': 'M',
                  'wholesale_price': '12.50',
                },
              ],
            };
          } else {
            final item = switch (request.url.path) {
              ApiPath.customersList => {
                'id': 3,
                'name': 'Customer A',
                'code': 'A',
              },
              ApiPath.warehousesList => {
                'id': 4,
                'name': 'Warehouse B',
                'code': 'B',
              },
              ApiPath.stylesList => {'id': 7, 'name': 'Top', 'code': 'TOP'},
              _ => throw StateError('Unexpected request ${request.url}'),
            };
            result = {
              'count': 1,
              'next': null,
              'previous': null,
              'results': [item],
            };
          }
          return http.Response(jsonEncode(result), 200);
        }),
      );
      addTearDown(api.close);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => openDocumentEntry(
                  context,
                  kind: DocumentKind.returns,
                  api: api,
                  employee: const LoginResult(
                    token: 'demo',
                    employeeId: 1,
                    username: 'seller',
                    expiresAt: '2099-12-01',
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      Future<void> tap(String label) async {
        final finder = find.text(label);
        await tester.ensureVisible(finder.first);
        await tester.tap(finder.first);
        await tester.pumpAndSettle();
      }

      await tap('open');
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('单价（元）'), findsOneWidget);
      expect(find.text('0  行', findRichText: true), findsOneWidget);
      expect(find.text('退货合计'), findsOneWidget);
      expect(find.text('0  件', findRichText: true), findsOneWidget);
      expect(find.text('退货类型'), findsOneWidget);
      await tap('返货');
      for (final type in ['退样', '退次', '返修', '换色']) {
        expect(find.text(type), findsOneWidget);
      }
      await tap('换色');
      await tap('未选择');
      await tap('Customer A');
      await tap('未选择');
      await tap('Warehouse B');
      await tap('添加退货款号');
      await tap('Top');
      await tap('Red / M');
      await tester.enterText(find.byType(TextFormField).at(1), '3');
      await tester.pump();
      expect(find.text('1  行', findRichText: true), findsOneWidget);
      expect(find.text('退货合计'), findsOneWidget);
      expect(find.text('3  件', findRichText: true), findsOneWidget);
      expect(find.text('¥37.50'), findsOneWidget);
      final price = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText == '退货单价',
      );
      await tester.enterText(price, '10.01');
      await tester.pump();
      expect(find.text('30.03'), findsOneWidget);
      expect(find.text('¥30.03'), findsOneWidget);
      await tap('保存');
      await tap('重试提交');
      expect(attempts, hasLength(2));
      expect(attempts.first, attempts.last);
      expect(attempts.first['lines'][0]['unit_price'], '10.01');
      expect(attempts.first['customer_id'], 3);
      expect(attempts.first['warehouse_id'], 4);
      expect(attempts.first['return_type'], 'color_exchange');
      expect(attempts.first['lines'], [containsPair('sku_id', 9)]);
      expect(attempts.first['lines'][0]['quantity'], 3);
      expect(attempts.first.containsKey('shipment_line_id'), isFalse);
    },
  );
}
