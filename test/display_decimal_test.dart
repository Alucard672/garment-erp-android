import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/display_decimal.dart';
import 'package:garment_erp_android/sales_amount.dart';

void main() {
  test('only displayed decimals round to one place and drop trailing zero', () {
    for (final (raw, expected) in [
      ('0.000', '0'),
      ('12.00', '12'),
      ('12.50', '12.5'),
      ('12.34', '12.3'),
      ('12.35', '12.4'),
      ('-12.35', '-12.4'),
      ('9.95', '10'),
      ('-0.04', '0'),
      ('+2.50', '+2.5'),
      ('1234567890123456789012.05', '1234567890123456789012.1'),
    ]) {
      expect(displayDecimal(raw), expected);
    }
    expect(formatSaleMoney(BigInt.from(1235)), '¥12.4');
    expect(salesCentsText(BigInt.from(1235)), '12.35');
    expect(salesCents('12.35'), BigInt.from(1235));
    expect(displayBusinessValue('款号', '001.20'), '001.20');
    expect(displayBusinessValue('金额', '12.35'), '12.4');
  });
}
