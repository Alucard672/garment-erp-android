import 'package:flutter/material.dart';

import 'sales_amount.dart';
import 'sales_theme.dart';

/// The entered unit price replaces the customer quote, never the adjustment.
class SalePriceInput {
  SalePriceInput({String? initialManual, String? initialEntered})
    : manual = TextEditingController(text: initialManual),
      target = TextEditingController(text: initialEntered);

  static final limit = BigInt.from(9999999999);
  final TextEditingController manual;
  final TextEditingController target;
  bool _edited = false;

  bool get byTarget => target.text.trim().isNotEmpty;
  bool get edited => _edited;
  BigInt? get _targetCents => garmentUnitCents(target.text.trim());
  BigInt? get adjustment {
    final text = manual.text.trim();
    final cents = text.isEmpty ? BigInt.zero : signedSalesCents(text);
    return cents != null && cents.abs() <= limit ? cents : null;
  }

  bool get invalidTarget => byTarget && _targetCents == null;
  bool get invalid => invalidTarget || adjustment == null;
  String? get enteredPrice =>
      _targetCents == null ? null : salesCentsText(_targetCents!);
  String? get manualPrice =>
      edited && adjustment != null ? salesCentsText(adjustment!) : null;

  void markEdited() => _edited = true;

  void dispose() {
    manual.dispose();
    target.dispose();
  }
}

/// Both the row dialog and style entry step the signed adjustment only.
class SaleAdjustmentStepper extends StatelessWidget {
  const SaleAdjustmentStepper({
    super.key,
    required this.input,
    required this.fieldKey,
    required this.onChanged,
  });

  final SalePriceInput input;
  final Key fieldKey;
  final VoidCallback onChanged;

  VoidCallback? _step(int yuan) {
    final current = input.adjustment;
    if (current == null) return null;
    final next = current + BigInt.from(yuan * 100);
    if (next.abs() > SalePriceInput.limit) return null;
    return () {
      final text = salesCentsText(next);
      input.manual.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
      onChanged();
    };
  }

  @override
  Widget build(BuildContext context) => Material(
    color: salesPaper,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: salesLineStrong),
      borderRadius: BorderRadius.circular(salesControlRadius),
    ),
    clipBehavior: Clip.antiAlias,
    child: Row(
      children: [
        IconButton(
          constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          tooltip: '减少 1 元',
          icon: const Icon(Icons.remove),
          onPressed: _step(-1),
        ),
        const SizedBox(
          height: 46,
          child: VerticalDivider(width: 1, color: salesLine),
        ),
        Expanded(
          child: Semantics(
            label: '每件调价',
            child: TextFormField(
              key: fieldKey,
              selectAllOnFocus: true,
              controller: input.manual,
              textAlign: TextAlign.center,
              textAlignVertical: TextAlignVertical.center,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              decoration: const InputDecoration(
                hintText: '0.00',
                contentPadding: EdgeInsets.symmetric(vertical: 12),
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
              onChanged: (_) => onChanged(),
            ),
          ),
        ),
        const SizedBox(
          height: 46,
          child: VerticalDivider(width: 1, color: salesLine),
        ),
        IconButton(
          constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          tooltip: '增加 1 元',
          icon: const Icon(Icons.add),
          onPressed: _step(1),
        ),
      ],
    ),
  );
}
