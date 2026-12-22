import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/dispatch_share_data.dart';
import 'package:garment_erp_android/dispatch_share_xlsx.dart';
import 'package:garment_erp_android/generated/api_schema.dart';

void main() {
  DispatchLine line(int id, int customer) => DispatchLine(
    orderLineId: id,
    orderId: id,
    orderCode: '内部单号$id',
    customerId: customer,
    customerName: '甲 & 乙服饰',
    orderDate: '2026-11-29',
    styleId: 3,
    styleCode: '001',
    styleName: '针织衫',
    color: '米白',
    size: 'L',
    quantity: 10,
    sent: 3,
    pending: 7,
    available: -9,
    unitPrice: '99.00',
    notes: '内部备注',
  );

  test('工作簿只包含当页选中的客户明细，嵌入款图并导出已加入配货数量', () {
    final first = line(5, 7), second = line(6, 7);
    final lines = DispatchShareData.selectedPage(
      [first, line(8, 9), second, line(10, 7)],
      [2, 5, 8, 6],
      '7',
    );
    final data = DispatchShareData.fromBasket(
      customer: first.customerName,
      queriedAt: DateTime(2026, 11, 29, 10, 30),
      lines: lines,
      items: {5: (line: first, quantity: 2)},
    );
    expect(data.rows.map((r) => r.line.orderLineId), [5, 6]);
    expect(data.packed, 2);
    final png = Uint8List.fromList(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jX1sAAAAASUVORK5CYII=',
      ),
    );
    final zip = ZipDecoder().decodeBytes(buildDispatchWorkbook(data, {5: png}));
    String xml(String path) => utf8.decode(zip.findFile(path)!.content);
    final sheet = xml('xl/worksheets/sheet1.xml');
    expect(sheet, contains('甲 &amp; 乙服饰｜欠单明细'));
    expect(sheet, contains('r="A4" t="inlineStr"'));
    expect(sheet, contains('>001</t>'));
    expect(sheet, contains('<c r="H4"><v>7</v></c>'));
    expect(sheet, contains('<c r="I4"><v>2</v></c>'));
    expect(sheet, contains('<c r="I5"><v>0</v></c>'));
    expect(sheet, contains('autoFilter ref="A3:I5"'));
    expect(sheet, contains('ySplit="3"'));
    expect(sheet, isNot(contains('内部')));
    expect(zip.findFile('xl/media/image1.png')!.content, png);
    expect(xml('xl/drawings/drawing1.xml'), contains('<xdr:row>3</xdr:row>'));
    expect(
      xml('xl/drawings/_rels/drawing1.xml.rels'),
      contains('../media/image1.png'),
    );
  });
}
