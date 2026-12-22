final _pricePattern = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$');

BigInt? salesCents(String? value) {
  final match = value == null ? null : _pricePattern.firstMatch(value);
  if (match == null) return null;
  return BigInt.parse('${match[1]}${(match[2] ?? '').padRight(2, '0')}');
}

/// Garment receipt and return prices share a Decimal(10, 2) input.
BigInt? garmentUnitCents(String value) {
  final text = value.trim();
  if (text.length > 11 || text.split('.').first.length > 8) return null;
  return salesCents(text);
}

BigInt? garmentLineCents(String unitPrice, String quantity) {
  final pieces = int.tryParse(quantity.trim());
  final cents = garmentUnitCents(unitPrice);
  if (pieces == null || pieces < 1 || pieces > 99999999 || cents == null) {
    return null;
  }
  return cents * BigInt.from(pieces);
}

BigInt? signedSalesCents(String? value) {
  if (value != null && value.startsWith('-')) {
    final absolute = salesCents(value.substring(1));
    return absolute == null ? null : -absolute;
  }
  return salesCents(
    value?.startsWith('+') == true ? value!.substring(1) : value,
  );
}

String signedSalesCentsText(BigInt cents) =>
    '${cents > BigInt.zero ? '+' : ''}${salesCentsText(cents)}';

String salesCentsText(BigInt cents) {
  if (cents.isNegative) return '-${salesCentsText(-cents)}';
  final amount = cents.toString().padLeft(3, '0');
  return '${amount.substring(0, amount.length - 2)}.${amount.substring(amount.length - 2)}';
}

/// Order unit prices only. Leave input, settlement and line totals unchanged.
String displayOrderUnitPrice(String price) =>
    price.contains('.') ? price.replaceFirst(RegExp(r'\.?0+$'), '') : price;

/// Display only. API and editable amounts use ungrouped decimal strings.
String formatSaleMoney(BigInt? cents) {
  if (cents == null) return '—';
  final value = salesCentsText(cents);
  final grouped = value.replaceAllMapped(
    RegExp(r'\d(?=(\d{3})+\.)'),
    (match) => '${match[0]},',
  );
  return '¥$grouped';
}

String? formatSalesDocumentAmount(
  Iterable<({String? unitPrice, int quantity})> lines,
) {
  var total = BigInt.zero;
  for (final (:unitPrice, :quantity) in lines) {
    final cents = signedSalesCents(unitPrice);
    if (cents == null) return null;
    total += cents * BigInt.from(quantity);
  }
  return salesCentsText(total);
}

BigInt? discountHundredths(String? input) {
  final value = input?.trim() ?? '';
  if (value.isEmpty) return BigInt.from(10000);
  final parsed = salesCents(value);
  return parsed != null && parsed <= BigInt.from(10000) ? parsed : null;
}

String? discountedUnitPrice(String? price, String? discount) {
  final base = signedSalesCents(price);
  final rate = discountHundredths(discount);
  if (base == null || rate == null) return null;
  return salesCentsText(
    (base.abs() * rate + BigInt.from(5000)) ~/
        BigInt.from(10000) *
        BigInt.from(base.sign),
  );
}

/// Apply signed per-piece adjustments with the same cent precision as the API.
String? adjustedSalesPrice(
  String? base,
  String adjustment, {
  bool validateFinal = false,
}) {
  final cents = signedSalesCents(base);
  final change = signedSalesCents(adjustment);
  if (cents == null || change == null) return null;
  final total = cents + change;
  if (validateFinal && (total.isNegative || total.toString().length > 10)) {
    return null;
  }
  return salesCentsText(total);
}
