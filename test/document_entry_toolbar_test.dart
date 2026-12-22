import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/draft.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/main.dart';
import 'package:garment_erp_android/record_pages.dart';
import 'package:garment_erp_android/search_picker.dart';
import 'package:garment_erp_android/sales_fields.dart';
import 'package:garment_erp_android/wheel_date.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

enum _Page {
  sale('销售开单', '开单', '现货销售单', '图片选款', '保存并记账'),
  order('销售订货', '新增客户订货', '新增客户订货', '图片选款', '保存'),
  receipt('采购管理', '新增采购入库', '新增采购入库', '新增入库明细', '确认入库'),
  editReceipt('采购管理', '编辑', '编辑入库单 · RK-000561', '新增入库明细', '保存'),
  returns('退货管理', '开退货单', '开退货单', '添加退货款号', '保存');

  const _Page(this.menu, this.open, this.title, this.add, this.save);

  final String menu, open, title, add, save;
  bool get sales => this == sale || this == order;
}

const _warehouse = {'id': 2, 'code': 'W02', 'name': '成衣仓'};
const _receipt = {
  'id': 3,
  'can_edit': true,
  'revision': 4,
  'code': 'RK-000561',
  'warehouse_id': 2,
  'warehouse_name': '成衣仓',
  'source_ref': 'CG-000561',
  'received_at': '2026-12-13',
  'business_date': '2026-12-13',
  'lines': [
    {
      'id': 1,
      'style_id': 8,
      'sku_id': 81,
      'style_code': '68026',
      'style_name': '圆领针织衫',
      'color': '燕麦',
      'size': 'M',
      'quantity': 5,
    },
  ],
};

Map<String, Object> _list([Object? item]) => {
  'count': item == null ? 0 : 1,
  'results': [?item],
};

Future<void> _tap(WidgetTester tester, String text) async {
  final target = find.text(text).last;
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _checkPicker(WidgetTester tester, _Page page) async {
  if (find.text(page.add).hitTestable().evaluate().isEmpty) {
    await _tap(tester, '更多');
  }
  await _tap(tester, page.add);
  final title = page.sales ? '图片选款' : '选择款号';
  expect(
    find.byWidgetPredicate((w) => w is SearchPicker && w.title == title),
    findsOneWidget,
  );
  await _tap(tester, '取消');
}

Future<void> _withPage(
  WidgetTester tester,
  _Page page,
  Future<void> Function(List<http.Request> writes) verify, {
  bool withSku = false,
}) async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
  await tester.binding.setSurfaceSize(const Size(960, 640));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  if (withSku) {
    await DraftStorage(1, serverUrl: 'http://10.0.2.2:8001').write(
      OrderDraft(
        customer: const Customer(id: 1, code: 'C1', name: '示例客户'),
        styles: const [
          StyleDetail(
            id: 1,
            code: 'S1',
            name: '上衣',
            salePrice: '20.00',
            skus: [Sku(id: 2, color: '蓝', size: 'M')],
          ),
        ],
        quantities: {2: 1},
      ),
    );
  }
  final reads = <String>[];
  final writes = <http.Request>[];
  final client = MockClient((request) async {
    final path = request.url.path;
    if (request.method != 'GET' && path != ApiPath.authLoginCreate) {
      writes.add(request);
      return http.Response('{"id":3}', 200);
    }
    reads.add(path);
    final result = switch (path) {
      ApiPath.garmentPayablesCapabilitiesRetrieve => {
        'can_view': true,
        'can_pay': true,
        'can_reverse': true,
      },
      ApiPath.suppliersList => _list(const {
        'id': 4,
        'code': 'CJ04',
        'name': '青禾纺织',
      }),
      ApiPath.authLoginCreate => {
        'token': 'test',
        'employee_id': 1,
        'username': 'seller',
        'expires_at': '2099-01-01T00:00:00Z',
        'default_warehouse': _warehouse,
      },
      ApiPath.authCapabilitiesRetrieve => {
        'permissions': ['sales.view_order', 'fulfillment.view_shipment'],
      },
      ApiPath.salesSummaryRetrieve => {
        'order_count': 0,
        'shipment_count': 0,
        'ordered': 0,
        'sent': 0,
      },
      ApiPath.receiptsSummariesList || ApiPath.receiptsList => _list(_receipt),
      _
          when path == ApiPath.receiptsCopyTemplateRetrieve(3) ||
              path == ApiPath.receiptsRetrieve(3) =>
        _receipt,
      _ => _list(),
    };
    return http.Response.bytes(utf8.encode(jsonEncode(result)), 200);
  });
  await http.runWithClient(() async {
    try {
      await tester.pumpWidget(const ErpApp());
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'seller');
      await tester.enterText(find.byType(TextField).at(1), 'test-password');
      await _tap(tester, '登录');
      await _tap(tester, page.menu);
      if (page == _Page.receipt || page == _Page.editReceipt) {
        expect(find.text('采购订货'), findsNothing);
        expect(find.text('新增采购订货'), findsNothing);
        expect(
          find.byWidgetPredicate(
            (w) => w is SalesTabs && w.labels.contains('采购入库'),
          ),
          findsNothing,
        );
        expect(find.text('新增采购入库').hitTestable(), findsOneWidget);
        expect(
          reads.where((path) => path.startsWith(ApiPath.purchasesList)),
          isEmpty,
        );
      }
      if (page == _Page.editReceipt) {
        await _tap(tester, _receipt['code'] as String);
      }
      await _tap(tester, page.open);
      await verify(writes);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
    }
  }, () => client);
}

void main() {
  for (final page in [_Page.receipt, _Page.returns]) {
    testWidgets('${page.title}空单有可点击的缺项提示且不会写入', (tester) async {
      await _withPage(tester, page, (writes) async {
        final receipt = page == _Page.receipt;
        await _tap(tester, page.save);
        await _tap(tester, receipt ? '请先选择厂家' : '请先选择客户');
        expect(find.text(receipt ? '青禾纺织' : '没有符合条件的资料'), findsOneWidget);
        expect(writes, isEmpty);
      });
    });
  }

  for (final page in [_Page.order, _Page.sale]) {
    testWidgets('${page.title}空单可定位客户，大字号可展开结算', (tester) async {
      await _withPage(tester, page, (writes) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpAndSettle();
        final section = page == _Page.sale ? '收款' : '结算';
        await _tap(tester, '展开$section');
        await _tap(tester, '收起$section');
        await _tap(tester, '请先选择客户');
        expect(find.byType(SearchPicker<Customer>), findsOneWidget);
        expect(find.text('没有符合条件的资料'), findsOneWidget);
        Navigator.of(tester.element(find.byType(SearchPicker<Customer>))).pop();
        await tester.pumpAndSettle();
        expect(find.text('请先选择客户'), findsOneWidget);
        expect(writes, isEmpty);
      });
    });
  }

  for (final page in _Page.values) {
    testWidgets('横屏标题行 · ${page.title}', (tester) async {
      await _withPage(tester, page, (writes) async {
        final title = find.text(page.title);
        final header = tester.getRect(title);
        expect(tester.getTopLeft(find.byType(WorkspaceDetails).first).dx, 104);
        expect(header.left, greaterThanOrEqualTo(104));
        for (final label in [page.add, '返回', page.save]) {
          final action = find.text(label);
          expect(action.hitTestable(), findsOneWidget, reason: label);
          final rect = tester.getRect(action);
          expect(
            rect.center.dy,
            closeTo(header.center.dy, 3),
            reason: '${page.title}与$label应在同一行',
          );
          expect(rect.left, greaterThan(header.right));
        }
        expect(
          tester.getTopRight(find.text('返回')).dx,
          lessThan(tester.getTopLeft(find.text(page.save)).dx),
        );
        expect(tester.getTopLeft(find.text(page.save)).dx, greaterThan(810));
        expect(find.text('更多'), page.sales ? findsOneWidget : findsNothing);
        expect(
          find.text(page == _Page.editReceipt ? '编辑中' : '未提交'),
          findsOneWidget,
        );
        if (page == _Page.returns) {
          expect(find.text('特殊货品').hitTestable(), findsOneWidget);
        }
        if (page == _Page.editReceipt) {
          await tester.enterText(
            find.widgetWithText(
              TextFormField,
              _receipt['source_ref'] as String,
            ),
            'CG-000562',
          );
          await _tap(tester, page.save);
          expect(writes.single.method, 'PUT');
          expect(writes.single.url.path, ApiPath.receiptsUpdate(3));
          final body = jsonDecode(writes.single.body) as Map<String, dynamic>;
          expect(body['revision'], 4);
          expect(body['source_ref'], 'CG-000562');
          expect(body['warehouse_id'], 2);
          expect(title, findsNothing);
          return;
        }
        await _checkPicker(tester, page);
        await _tap(tester, '返回');
        expect(find.text('返回'), findsNothing);
        expect(writes, isEmpty);
      });
    });
  }

  for (final page in _Page.values) {
    testWidgets('窄屏放大字号能使用明细、返回和保存 · ${page.title}', (tester) async {
      await _withPage(tester, page, (writes) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.35;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.binding.setSurfaceSize(const Size(700, 500));
        await tester.pumpAndSettle();
        expect(find.text(page.title), findsOneWidget);
        expect(find.text('返回').hitTestable(), findsOneWidget);
        expect(find.text(page.save).hitTestable(), findsOneWidget);
        await _checkPicker(tester, page);
        if (page.sales) {
          await _tap(tester, '更多');
          expect(find.text('保存草稿').hitTestable(), findsOneWidget);
          expect(
            find.text(page == _Page.sale ? '历史记录' : '本单查询').hitTestable(),
            findsOneWidget,
          );
          await tester.tapAt(const Offset(2, 2));
          await tester.pumpAndSettle();
        }
        await _tap(tester, '返回');
        expect(writes, isEmpty);
        expect(tester.takeException(), isNull);
      });
    });
  }
  for (final page in [_Page.order, _Page.returns]) {
    testWidgets('960 横屏单行完整显示${page == _Page.order ? '选定的约定交期' : '退货入库仓库标签'}', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final font = FontLoader('Noto Sans SC')
          ..addFont(rootBundle.load('assets/fonts/NotoSansSC-VF.ttf'));
        await font.load();
      });
      await _withPage(tester, page, (writes) async {
        if (page == _Page.order) {
          expect(find.text('约定交期'), findsNothing);
          await tester.tap(find.byTooltip('本款要求'));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('约定交期'));
          await tester.tap(
            find
                .descendant(
                  of: find.widgetWithText(SalesFieldSurface, '约定交期'),
                  matching: find.byType(InkWell),
                )
                .first,
          );
          await tester.pumpAndSettle();
          tester
              .widget<BusinessCalendar>(find.byType(BusinessCalendar))
              .onDateChanged(DateTime(2040, 12, 25));
          await tester.pumpAndSettle();
          expect(find.byTooltip('清除交货日期').hitTestable(), findsOneWidget);
        }
        final text = page == _Page.order ? '2040-12-25' : '选择入库仓库';
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: find.text(text), matching: find.byType(RichText)),
        );
        expect(paragraph.didExceedMaxLines, isFalse, reason: text);
        final boxes = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: text.length),
        );
        expect(boxes.map((box) => box.top).toSet(), hasLength(1), reason: text);
        if (page == _Page.order) {
          await _tap(tester, '确定');
          expect(find.textContaining('交期 12-25'), findsOneWidget);
        }
        expect(writes, isEmpty);
      }, withSku: page == _Page.order);
    });
  }
}
