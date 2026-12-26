import 'package:flutter/material.dart';

import 'design_system/components/quantity_keys.dart';
import 'display_decimal.dart';
import 'sales_amount.dart';
import 'sales_theme.dart';

/// The editors and the pad share controllers, including unfinished decimals.
class PurchaseNumberLine {
  const PurchaseNumberLine({
    required this.quantity,
    this.price,
    this.item,
    this.unit,
    this.color,
    this.receiptSku,
    this.catalogMaterial = false,
  });

  final TextEditingController quantity;
  final TextEditingController? price, item, unit;
  final String? receiptSku, color;
  final bool catalogMaterial;

  bool includes(TextEditingController? field) =>
      field != null && (field == quantity || field == price);

  int get priceScale => catalogMaterial ? 4 : 2;

  Iterable<TextEditingController> get fields sync* {
    yield quantity;
    if (price != null) yield price!;
    if (unit != null) yield unit!;
    if (item != null) yield item!;
  }

  BigInt? get thousandths {
    final text = quantity.text.trim();
    if (!RegExp(r'^\d{1,9}(\.\d{1,3})?$').hasMatch(text)) return null;
    final value = _scaled(text, 3);
    return value == BigInt.zero ? null : value;
  }

  String get subtotalText => receiptSku == null
      ? _money(amount)
      : formatSaleMoney(garmentLineCents(price?.text ?? '', quantity.text));

  // The server sums unrounded products (3 + 4 decimal places), then rounds.
  BigInt? get amount {
    final qty = thousandths;
    final text = price?.text.trim() ?? '';
    if (qty == null ||
        !RegExp(r'^\d{1,8}(\.\d{1,4})?$').hasMatch(text) ||
        (text.contains('.') && text.split('.').last.length > priceScale)) {
      return null;
    }
    return qty * _scaled(text, 4);
  }
}

BigInt _scaled(String raw, int scale) {
  final parts = raw.split('.');
  return BigInt.parse(
    parts.first + (parts.length == 2 ? parts.last : '').padRight(scale, '0'),
  );
}

String _money(BigInt? amount) => formatSaleMoney(
  amount == null ? null : (amount + BigInt.from(50000)) ~/ BigInt.from(100000),
);

String _quantity(BigInt thousandths) {
  final text = thousandths.toString().padLeft(4, '0');
  final whole = text.substring(0, text.length - 3);
  final fraction = text
      .substring(text.length - 3)
      .replaceFirst(RegExp(r'0+$'), '');
  return fraction.isEmpty ? whole : displayDecimal('$whole.$fraction');
}

class PurchaseEntryTotals extends StatelessWidget {
  const PurchaseEntryTotals({super.key, required this.lines});

  final List<PurchaseNumberLine> lines;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([for (final line in lines) ...line.fields]),
    builder: (_, _) {
      final totals = <String, BigInt>{};
      var amount = BigInt.zero;
      var complete = lines.isNotEmpty;
      for (final line in lines) {
        final unit = line.unit!.text.trim();
        final qty = line.thousandths;
        if (qty != null && unit.isNotEmpty) {
          totals[unit] = (totals[unit] ?? BigInt.zero) + qty;
        }
        final subtotal = line.amount;
        if (subtotal == null) {
          complete = false;
        } else {
          amount += subtotal;
        }
      }
      return Row(
        spacing: 12,
        children: [
          Text('${lines.length} 行采购明细'),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Text(
                totals.entries
                    .map((entry) => '${_quantity(entry.value)} ${entry.key}')
                    .join(' / '),
              ),
            ),
          ),
          Expanded(
            child: FittedBox(
              alignment: Alignment.centerRight,
              fit: BoxFit.scaleDown,
              child: Text(
                '采购合计 ${_money(complete ? amount : null)}',
                style: const TextStyle(
                  color: salesPrimary,
                  fontSize: TabletUi.title,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// The right-hand pad changes only one cell. Next row stays in the same
/// column for consecutive entry of quantities or unit prices.
class PurchaseNumberPad extends StatelessWidget {
  const PurchaseNumberPad({
    super.key,
    required this.line,
    required this.index,
    required this.active,
    required this.select,
    required this.onClose,
    required this.onNext,
  });

  final PurchaseNumberLine line;
  final int index;
  final TextEditingController active;
  final ValueChanged<TextEditingController> select;
  final VoidCallback onClose;
  final VoidCallback? onNext;

  bool get _price => active == line.price;
  int get _scale => _price
      ? line.priceScale
      : (line.receiptSku != null || line.price == null ? 0 : 3);
  int get _digits =>
      _price || line.receiptSku != null || line.price == null ? 8 : 9;

  void _press(BuildContext context, String key) {
    if (key == '下一行' || key == '完成') {
      (onNext ?? onClose)();
      return;
    }
    final value = active.text;
    final selection = active.selection;
    final replace =
        !selection.isValid ||
        (selection.start == 0 && selection.end == value.length);
    final current = replace ? '' : value;
    String text;
    if (key == '退格') {
      text = value.isEmpty ? '' : value.substring(0, value.length - 1);
    } else if (key == '清空') {
      text = '';
    } else if (key == '+1' || key == '-1') {
      final parts = value.split('.');
      final integer = int.tryParse(parts.first) ?? 0;
      final next = integer + (key == '+1' ? 1 : -1);
      text = next < 0 ? '0' : [next, ...parts.skip(1)].join('.');
    } else if (key == '.') {
      if (current.contains('.')) return;
      text = current.isEmpty ? '0.' : '$current.';
    } else {
      text = current == '0' ? key : '$current$key';
    }
    final parts = text.split('.');
    if (parts.first.length > _digits ||
        (parts.length > 1 && parts.last.length > _scale)) {
      final message = parts.first.length > _digits
          ? '整数部分最多 $_digits 位。'
          : '最多输入 $_scale 位小数。';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    active.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  Widget _tab(String label, TextEditingController field) => Expanded(
    child: TextButton(
      onPressed: () => select(field),
      style: TextButton.styleFrom(
        backgroundColor: active == field ? salesTint : salesTableAlternate,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 4),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    ),
  );

  @override
  Widget build(BuildContext context) => TextFieldTapRegion(
    child: SalesPanel(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Row(
            children: [
              Expanded(
                child: ListenableBuilder(
                  listenable: Listenable.merge([line.item, line.unit]),
                  builder: (_, _) {
                    final item = line.item?.text.trim() ?? '';
                    final label =
                        line.receiptSku ?? (item.isEmpty ? '采购明细' : item);
                    final color = line.color;
                    final title =
                        '第 ${index + 1} 行 · $label${color == null || color.isEmpty ? '' : ' · $color'}';
                    return Tooltip(
                      message: title,
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    );
                  },
                ),
              ),
              IconButton(
                tooltip: '收起键盘',
                icon: const Icon(Icons.keyboard_arrow_down),
                onPressed: onClose,
                constraints: const BoxConstraints.tightFor(
                  width: 48,
                  height: 48,
                ),
              ),
            ],
          ),
          ListenableBuilder(
            listenable: Listenable.merge(line.fields.toList()),
            builder: (_, _) {
              final unit = line.unit?.text.trim() ?? '件';
              final label = _price
                  ? '单价 · 元'
                  : unit.isEmpty
                  ? '数量'
                  : '数量 · $unit';
              return SalesPanel(
                color: salesTint,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: salesPrimary),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: FittedBox(
                        alignment: Alignment.centerRight,
                        fit: BoxFit.scaleDown,
                        child: Text(
                          active.text.isEmpty ? '—' : active.text,
                          style: const TextStyle(
                            color: salesPrimary,
                            fontSize: TabletUi.metric,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          if (line.price != null) ...[
            Row(
              spacing: 6,
              children: [
                _tab('数量', line.quantity),
                _tab('单价', line.price!),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                    onPressed: _scale > 0 ? () => _press(context, '.') : null,
                    child: const Text('小数点'),
                  ),
                ),
              ],
            ),
          ],
          Expanded(
            child: QuantityKeys(
              onKey: (key) => _press(context, key),
              advance: onNext == null ? '完成' : '下一行',
            ),
          ),
          if (line.price != null)
            ListenableBuilder(
              listenable: Listenable.merge([line.quantity, line.price]),
              builder: (_, _) => FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  '本行小计 ${line.subtotalText}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: salesPrimary,
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
