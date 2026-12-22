import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/document_share_data.dart';
import 'package:garment_erp_android/generated/api_schema.dart';

OrderLineRead _line(
  int id,
  String color,
  String size,
  int quantity,
  String price, {
  String code = '001',
  String name = '羊毛衫',
  String? special,
  String? dueDate,
  int? styleId,
}) => OrderLineRead(
  id: id,
  styleId: styleId,
  styleCode: code,
  styleName: name,
  specialName: special,
  styleDueDate: dueDate,
  color: color,
  size: size,
  quantity: quantity,
  unitPrice: price,
  sent: 0,
);

ShareSheet _order(List<OrderLineRead> lines) => ShareSheet.fromDocument(
  OrderRead(
    id: 1,
    code: 'DH-1',
    customerName: '测试客户',
    confirmedAt: '2026-11-23',
    lines: lines,
  ),
);

void main() {
  test('分享和打印按款说明不同交期，单一交期只显示在表头', () {
    final lines = [
      _line(1, '蓝', 'M', 1, '50', dueDate: '2026-12-21'),
      _line(2, '灰', 'S', 2, '50', code: '002'),
    ];
    OrderRead order({bool multiple = true}) => OrderRead(
      id: 1,
      code: 'DH-1',
      customerName: '测试客户',
      confirmedAt: '2026-12-14',
      lines: multiple ? lines : lines.take(1).toList(),
      multipleDueDates: multiple,
      summaryDueDate: multiple ? null : '2026-12-21',
    );
    for (final printing in [false, true]) {
      final sheet = ShareSheet.fromDocument(order(), printing: printing);
      expect(sheet.details['约定交期'], '分款交期');
      expect(sheet.items.map((item) => item.details['约定交期']), [
        '2026-12-21',
        '未约定',
      ]);
      final single = ShareSheet.fromDocument(
        order(multiple: false),
        printing: printing,
      );
      expect(single.details['约定交期'], '2026-12-21');
      expect(single.items.single.details, isEmpty);
    }
  });

  test('单据本地显示编号与名称，打印使用编号', () {
    const document = OrderRead(
      id: 1,
      code: 'DH-1',
      customerName: '测试客户',
      customerCode: '0007',
      confirmedAt: '2026-11-23',
      lines: [],
    );
    expect(
      customerDocumentLabel(document.customerCode, document.customerName),
      '0007 测试客户',
    );
    expect(
      ShareSheet.fromDocument(document, printing: true).details['客户'],
      '0007',
    );
    expect(ShareSheet.fromDocument(document).details['客户'], '测试客户');
  });

  test('同款同价合并重复规格，不同成交价分开列示', () {
    final sheet = _order([
      _line(1, '蓝', 'XL', 2, '19.9'),
      _line(2, '蓝', 'S', 4, '19.90', styleId: 8),
      _line(3, '白', 'M', 3, '19.90', styleId: 8),
      _line(4, '蓝', 'XL', 1, '19.90', styleId: 8),
      _line(5, '蓝', 'M', 2, '16.80', styleId: 8),
      _line(6, '', '', 1, '-0.48', special: '抹零', code: 'TR-1'),
    ]);
    expect(sheet.items, hasLength(3));
    final item = sheet.items.first;
    expect((item.title, item.subtitle, item.styleId), ('001', '羊毛衫', 8));
    expect(item.sizes, ['S', 'M', 'XL']);
    expect(item.quantities, {
      '蓝': {'XL': 3, 'S': 4},
      '白': {'M': 3},
    });
    expect(
      (item.quantityText, item.unitPrice, item.subtotal),
      ('10 件', '19.90', '199.00'),
    );
    expect(
      (sheet.items[1].quantityText, sheet.items[1].subtotal),
      ('2 件', '33.60'),
    );
    final special = sheet.items.last;
    expect(
      (special.title, special.styleCode, special.styleId, special.subtotal),
      ('抹零', '', null, '-0.48'),
    );
    expect(special.quantities, isEmpty);
    expect(sheet.totals['订货金额'], '¥232.12');
  });

  test('无款号与特殊项目保留各行，同一编号的不同商品身份不混合', () {
    final sheet = _order([
      _line(1, '白', 'M', 1, '2', code: '', name: '旧款甲'),
      _line(2, '白', 'M', 2, '2', code: '', name: '旧款乙'),
      _line(3, '', '', 3, '2', special: '运费'),
      _line(4, '', '', 4, '2', special: '运费'),
      _line(5, '白', 'M', 5, '2', styleId: 9),
      _line(6, '白', 'M', 6, '2', styleId: 10),
    ]);
    expect(sheet.items.map((item) => item.title), [
      '旧款甲',
      '旧款乙',
      '运费',
      '运费',
      '001',
      '001',
    ]);
    expect(sheet.items.map((item) => item.quantityText), [
      '1 件',
      '2 件',
      '3 件',
      '4 件',
      '5 件',
      '6 件',
    ]);
  });

  test('数字、扩展尺码保留原文并按大小横排，自定义尺码保持单据顺序', () {
    final sheet = _order([
      for (final size in [
        '10',
        '4',
        '3XL',
        'L',
        'XXS',
        'XS',
        'S',
        '2XL',
        '甲',
        '乙',
      ])
        _line(1, '白', size, 1, '0'),
    ]);
    expect(sheet.items.single.sizes, [
      'XXS',
      'XS',
      'S',
      'L',
      '2XL',
      '3XL',
      '4',
      '10',
      '甲',
      '乙',
    ]);
  });

  test('采购物料使用原单位和精度，并携带所关联的真实款号', () {
    final sheet = ShareSheet.fromDocument(
      const PurchaseOrderRead(
        id: 1,
        code: 'CG',
        supplierName: '测试供应商',
        orderedOn: '2026-11-23',
        dueOn: '',
        totalAmount: '30.87',
        lines: [
          PurchaseLineRead(
            id: 1,
            item: '棉纱',
            materialCode: 'M001',
            colorCode: '002',
            garmentStyleId: 17,
            garmentStyleCode: '001',
            garmentColor: '靛蓝',
            quantity: '2.500',
            unit: '公斤',
            unitPrice: '12.3460',
            subtotal: '30.87',
            receivedQuantity: '1.250',
          ),
        ],
      ),
    );
    final item = sheet.items.single;
    expect(
      (item.title, item.subtitle, item.quantityText),
      ('M001', '棉纱', '2.500 公斤'),
    );
    expect(
      (item.styleId, item.styleCode, item.unitPrice, item.subtotal),
      (17, '001', '12.3460', '30.87'),
    );
    expect(item.details, {'物料色号': '002', '对应款号': '001', '成衣颜色': '靛蓝'});
    expect(item.quantities, isEmpty);
  });

  test('退货特殊项保留编号和件数，只给同编号的成衣提供款图查询键', () {
    final sheet = ShareSheet.fromDocument(
      const SalesReturnRead(
        id: 1,
        code: 'TH',
        customerId: 3,
        customerName: '测试客户',
        warehouseName: '仓库',
        postedByName: '操作员',
        postedAt: '2026-11-23',
        amount: '12.00',
        lines: [
          SalesReturnLineRead(
            styleCode: 'T-001',
            styleName: '包装材料费',
            quantity: 2,
            unitPrice: '2.00',
          ),
          SalesReturnLineRead(
            styleCode: 'T-001',
            styleName: '旧款',
            color: '红',
            size: 'M',
            quantity: 3,
            unitPrice: '2.00',
          ),
          SalesReturnLineRead(styleName: '包装费', quantity: 1, unitPrice: '2.00'),
        ],
      ),
    );
    expect(sheet.items, hasLength(3));
    final codedFee = sheet.items.first,
        garment = sheet.items[1],
        fee = sheet.items.last;
    expect(
      (codedFee.title, codedFee.subtitle, codedFee.quantityText),
      ('T-001', '包装材料费', '2 件'),
    );
    expect((codedFee.styleId, codedFee.styleCode), (null, ''));
    expect(codedFee.quantities, isEmpty);
    expect(garment.styleCode, 'T-001');
    expect(garment.quantities, {
      '红': {'M': 3},
    });
    expect((fee.title, fee.styleCode, fee.styleId), ('包装费', '', null));
    expect(fee.quantities, isEmpty);
  });
}
