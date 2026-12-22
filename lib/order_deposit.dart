import 'generated/api_schema.dart';
import 'sales_amount.dart';

/// Preview only. The API reapplies the limits with all source orders locked.
BigInt? previewDepositOffset(
  Iterable<OrderRead> orders,
  int Function(int lineId) quantity,
) {
  var gross = BigInt.zero;
  var applied = BigInt.zero;
  for (final order in orders) {
    var subtotal = BigInt.zero;
    for (final line in order.lines) {
      final count = quantity(line.id);
      if (count <= 0) continue;
      final price = signedSalesCents(line.unitPrice);
      if (price == null) return null;
      subtotal += price * BigInt.from(count);
    }
    gross += subtotal;
    if (subtotal.isNegative) continue;
    final available = salesCents(order.depositRemainingAmount) ?? BigInt.zero;
    applied += available < subtotal ? available : subtotal;
  }
  if (gross.isNegative) return null;
  return applied < gross ? applied : gross;
}

bool hasRecordedDeposit(OrderRead order) =>
    (salesCents(order.depositPaidAmount) ?? BigInt.zero) > BigInt.zero;

BigInt? revisedDepositOffset(
  OrderRead order,
  ShipmentRead original,
  String? amount,
) {
  final gross = salesCents(amount);
  if (gross == null || !hasRecordedDeposit(order)) return null;
  // The replaced shipment releases only its own allocation.
  final available =
      (salesCents(order.depositRemainingAmount) ?? BigInt.zero) +
      (salesCents(original.depositAppliedAmount) ?? BigInt.zero);
  return available < gross ? available : gross;
}
