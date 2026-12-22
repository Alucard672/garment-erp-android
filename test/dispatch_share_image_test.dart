import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/dispatch_share_data.dart';
import 'package:garment_erp_android/dispatch_share_image.dart';
import 'package:garment_erp_android/generated/api_schema.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('清单保持明细顺序，分页输出独立竖版 PNG', () async {
    final data = DispatchShareData(
      customer: '佳佳服饰',
      queriedAt: DateTime.utc(2026, 11, 29, 2),
      rows: List.generate(
        9,
        (index) => (
          line: DispatchLine(
            orderLineId: index + 1,
            orderId: 1,
            orderCode: 'DH-1',
            customerId: 7,
            customerName: '佳佳服饰',
            orderDate: '2026-11-20',
            styleCode: '00$index',
            styleName: '针织衫',
            color: '米白',
            size: 'L',
            quantity: 10,
            sent: 3,
            pending: 7,
            unitPrice: '0',
            notes: '',
          ),
          packed: 2,
        ),
      ),
    );
    final groups = paginateDispatchImageRows(data.rows);
    expect(groups.map((page) => page.length), [4, 4, 1]);
    expect(groups.expand((page) => page), orderedEquals(data.rows));
    expect(paginateDispatchImageRows(data.rows.take(4).toList()), hasLength(1));

    final pages = await renderDispatchShareImages(data, {});
    expect(pages, hasLength(3));
    for (final bytes in pages) {
      final codec = await ui.instantiateImageCodec(bytes);
      final image = (await codec.getNextFrame()).image;
      try {
        expect(image.width, 1080);
        expect(image.height, greaterThan(image.width));
        expect(image.height, lessThanOrEqualTo(2040));
      } finally {
        image.dispose();
        codec.dispose();
      }
    }
  });
}
