import 'package:flutter/material.dart';

import 'generated/api_schema.dart';
import 'order_sku_matrix.dart';
import 'sales_theme.dart';
import 'sales_amount.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

typedef ReceiptSkuPick = ({Sku sku, int quantity, String? unitPrice});

/// Quantities stay in this dialog until the user confirms the entire batch.
class ReceiptSkuPicker extends StatefulWidget {
  const ReceiptSkuPicker({
    super.key,
    required this.style,
    required this.skus,
    required this.availableRows,
    required this.returns,
  });

  final Style style;
  final List<Sku> skus;
  final int availableRows;
  final bool returns;

  static bool fits(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final scale =
        MediaQuery.textScalerOf(context).scale(TabletUi.body) / TabletUi.body;
    return size.width >= 788 * scale.clamp(1, 2) &&
        size.height >= 470 * scale.clamp(1, 2) &&
        scale <= 1.4;
  }

  @override
  State<ReceiptSkuPicker> createState() => _ReceiptSkuPickerState();
}

class _ReceiptSkuPickerState extends State<ReceiptSkuPicker> {
  final _matrix = GlobalKey<OrderSkuMatrixState>();
  final _quantities = <int, int>{};
  late Sku _active = widget.skus.first;
  bool _pad = true;
  final _price = TextEditingController();

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  String? _unitPrice(Sku sku) {
    if (_price.text.trim().isEmpty) {
      return widget.returns ? sku.wholesalePrice : null;
    }
    final cents = garmentUnitCents(_price.text);
    return cents == null ? null : salesCentsText(cents);
  }

  bool get _invalidPrice =>
      _price.text.trim().isNotEmpty && garmentUnitCents(_price.text) == null;

  BigInt? get _amount {
    var sum = BigInt.zero;
    for (final sku in widget.skus) {
      final quantity = _quantities[sku.id];
      if (quantity == null) continue;
      final price = salesCents(_unitPrice(sku));
      if (price == null) return null;
      sum += price * BigInt.from(quantity);
    }
    return sum;
  }

  void _closePad() {
    FocusScope.of(context).unfocus();
    setState(() => _pad = false);
  }

  void _confirm() {
    if (_invalidPrice ||
        _quantities.isEmpty ||
        _quantities.length > widget.availableRows) {
      return;
    }
    Navigator.pop(context, <ReceiptSkuPick>[
      for (final sku in widget.skus)
        if (_quantities[sku.id] case final quantity?)
          (sku: sku, quantity: quantity, unitPrice: _unitPrice(sku)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final count = _quantities.length;
    final total = _quantities.values.fold(0, (sum, value) => sum + value);
    final overLimit = count > widget.availableRows;
    final scale =
        MediaQuery.textScalerOf(context).scale(TabletUi.body) / TabletUi.body;
    final style = widget.style;
    return TabletEscapeScope(
      onEscape: () => Navigator.maybePop(context),
      child: ColoredBox(
        color: salesCanvas,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ColoredBox(
              color: salesPaper,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Text(
                        '${widget.returns ? "退货数量" : "入库数量"}　${style.code} · ${style.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    SizedBox(
                      width: 210,
                      child: TextField(
                        controller: _price,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          isDense: true,
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                          labelText: widget.returns ? '本款退货单价（元）' : '本款采购单价（元）',
                          hintText: widget.returns ? '留空按各规格原价' : '可在明细中分别填写',
                          errorText: _invalidPrice ? '最多8位整数和2位小数' : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    final wide =
                        bounds.maxWidth >= 720 * scale &&
                        bounds.maxHeight >= 292;
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 12,
                      children: [
                        Expanded(
                          child: SalesPanel(
                            child: OrderSkuMatrix(
                              key: _matrix,
                              autofocus: wide && _pad,
                              skus: widget.skus,
                              quantities: _quantities,
                              active: _active,
                              onChanged: (id, value) => setState(() {
                                if (value > 0) {
                                  _quantities[id] = value;
                                } else {
                                  _quantities.remove(id);
                                }
                              }),
                              onSelect: (sku) => setState(() => _active = sku),
                              onTouch: wide
                                  ? () => setState(() => _pad = true)
                                  : null,
                              onDone: _closePad,
                            ),
                          ),
                        ),
                        if (wide && _pad)
                          SizedBox(
                            width: 310 * scale.clamp(1, 1.4),
                            child: OrderQuantityPad(
                              sku: _active,
                              quantity: _quantities[_active.id] ?? 0,
                              isLast:
                                  _matrix.currentState?.isLast(_active) ??
                                  false,
                              onKey: (key) => _matrix.currentState?.press(key),
                              onClose: _closePad,
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
            ColoredBox(
              color: salesPaper,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Text(
                        overLimit
                            ? '已选 $count 行，本单还可添加 ${widget.availableRows} 行'
                            : '已选 $count 行 · 合计 $total 件',
                        style: TextStyle(
                          color: overLimit ? salesErrorInk : salesPrimary,
                          fontSize: TabletUi.title,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (count > 0 && !overLimit)
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '本款金额  ${formatSaleMoney(_amount)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: salesPrimary,
                              fontSize: TabletUi.title,
                            ),
                          ),
                        ),
                      ),
                    TabletAction('取消', onPressed: () => Navigator.pop(context)),
                    TabletAction.documentSave(
                      '确认添加',
                      onPressed: count == 0 || overLimit || _invalidPrice
                          ? null
                          : _confirm,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
