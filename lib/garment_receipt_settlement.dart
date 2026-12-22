import 'package:flutter/material.dart';

import 'garment_payment_method.dart';
import 'sales_amount.dart';
import 'sales_theme.dart';

BigInt? receiptPaidCents(String value) {
  final text = value.trim();
  if (text.isEmpty) return BigInt.zero;
  if (text.split('.').first.length > 22) return null;
  return salesCents(text);
}

/// Records one payment at receipt time. Later payments belong to the ledger.
class GarmentReceiptSettlement extends StatelessWidget {
  const GarmentReceiptSettlement({
    super.key,
    required this.amount,
    required this.method,
    required this.onMethod,
    required this.total,
  });

  final TextEditingController amount;
  final String? method;
  final ValueChanged<String> onMethod;
  final BigInt? total;

  @override
  Widget build(BuildContext context) => SalesPanel(
    color: salesTint,
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Text(
              '本次实付',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: salesPrimary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                key: const ValueKey('receipt-paid-amount'),
                controller: amount,
                maxLength: 25,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textAlign: TextAlign.end,
                decoration: const InputDecoration(
                  prefixText: '¥ ',
                  hintText: '0.00',
                  isDense: true,
                  counterText: '',
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  filled: true,
                  fillColor: salesPaper,
                ),
              ),
            ),
            TextButton(
              onPressed: total == null || total == BigInt.zero
                  ? null
                  : () {
                      amount.text = salesCentsText(total!);
                    },
              child: const Text('付清'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            for (final option in garmentPaymentMethods.entries)
              Semantics(
                selected: method == option.key,
                child: TextButton(
                  onPressed: () => onMethod(option.key),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(46, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    backgroundColor: method == option.key
                        ? salesPrimary
                        : salesPaper,
                    foregroundColor: method == option.key
                        ? salesPaper
                        : salesPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(salesControlRadius),
                    ),
                  ),
                  child: Text(option.value),
                ),
              ),
          ],
        ),
        const SizedBox(height: 5),
        ValueListenableBuilder(
          valueListenable: amount,
          builder: (context, value, _) {
            final paid = receiptPaidCents(value.text);
            final error = paid == null
                ? '实付金额最多两位小数'
                : total != null && paid > total!
                ? '本次实付不能超过入库合计'
                : paid > BigInt.zero && method == null
                ? '请选择付款方式'
                : null;
            return Text(
              error ?? '未付款可留空，余款记入厂家账款',
              style: TextStyle(
                fontSize: TabletUi.caption,
                color: error == null ? salesMuted : salesErrorInk,
              ),
            );
          },
        ),
      ],
    ),
  );
}
