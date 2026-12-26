// Presentation only. Decimal strings stay exact and half-tenths round away
// from zero. Never use this helper to store or submit an amount.
final _decimal = RegExp(r'^([+-]?)(\d+)(?:\.(\d+))?$');

String displayDecimal(Object? value) {
  if (value == null) return '';
  final text = value.toString();
  final match = _decimal.firstMatch(text);
  if (match == null) return text;
  final fraction = (match[3] ?? '').padRight(2, '0');
  final ten = BigInt.from(10);
  final tenths = BigInt.parse(match[2]!) * ten +
      BigInt.parse(fraction[0]) +
      (int.parse(fraction[1]) >= 5 ? BigInt.one : BigInt.zero);
  final prefix = tenths == BigInt.zero ? '' : match[1]!;
  final remainder = tenths % ten;
  return '$prefix${tenths ~/ ten}${remainder == BigInt.zero ? '' : '.$remainder'}';
}

final _businessLabel = RegExp(
  r'金额|单价|售价|特价|约定价|调价|报价|费用|工价|成本|利润|实收|实付|应收|应付|已收|已付|未收|未付|欠款|余额|定金|尾款|折扣|损耗|比例|重量|克重|用量|数量|件数|库存|在库|在途|预留|到货|领料|退料|公差|档差|尺寸|差额|合计|小计',
);
final _identityLabel = RegExp(r'编号|单号|款号|名称|状态|日期|时间|单位|备注|方式|人员|类型');
final _labeledDecimal = RegExp(
  r'^(¥\s*|±\s*)?([+-]?\d+(?:\.\d+)?)(\s*(?:%|元|件|克|公斤|千克|kg|g|cm|mm|元/件))?$',
);

String displayBusinessValue(String label, String value) {
  if (!_businessLabel.hasMatch(label) || _identityLabel.hasMatch(label)) {
    return value;
  }
  final match = _labeledDecimal.firstMatch(value);
  if (match == null) return value;
  return '${match[1] ?? ''}${displayDecimal(match[2])}${match[3] ?? ''}';
}
