import 'package:flutter/material.dart';

import 'display_decimal.dart';
import 'customer_pricing.dart';
import 'draft.dart';
import 'generated/api_schema.dart';
import 'sale_price_input.dart';
import 'sales_amount.dart';
import 'sales_theme.dart';
import 'style_sales.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

typedef LinePriceChoice = ({
  bool promotion,
  String? manual,
  String? enteredPrice,
});

/// Closing the dialog never mutates a draft or its price snapshots.
Future<LinePriceChoice?> pickLinePrice(
  BuildContext context,
  OrderDraft draft,
  StyleDetail style,
  Sku sku, {
  int? lineKey,
}) => showDialog<LinePriceChoice>(
  context: context,
  builder: (_) => _LinePricePicker(
    draft: draft,
    style: style,
    sku: sku,
    lineKey: lineKey ?? sku.id,
  ),
);

class _LinePricePicker extends StatefulWidget {
  const _LinePricePicker({
    required this.draft,
    required this.style,
    required this.sku,
    required this.lineKey,
  });

  final OrderDraft draft;
  final StyleDetail style;
  final Sku sku;
  final int lineKey;

  @override
  State<_LinePricePicker> createState() => _LinePricePickerState();
}

class _LinePricePickerState extends State<_LinePricePicker> {
  late final _input = SalePriceInput(
    initialEntered: widget.draft.skuEnteredPrices[widget.lineKey],
    initialManual: widget.draft.skuPriceAdjustments[widget.lineKey],
  );
  late bool _promotion = widget.draft.promotionSkus.contains(widget.lineKey);

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final style = widget.style;
    final sku = widget.sku;
    final regular = draft.unitPrice(
      style,
      sku,
      lineKey: widget.lineKey,
      promotion: false,
    );
    final special = draft.unitPrice(
      style,
      sku,
      lineKey: widget.lineKey,
      promotion: true,
    );
    final recorded = draft.usesRecordedPricing(widget.lineKey);
    final agreed = draft.agreedPrice(style.id, lineKey: widget.lineKey);
    final hasAgreement = !_promotion && agreed != null;
    final base = draft.customerUnitPrice(
      style,
      sku,
      lineKey: widget.lineKey,
      promotion: _promotion,
    );
    final manual = _input.manualPrice;
    final net = draft.previewUnitPrice(
      style,
      sku,
      lineKey: widget.lineKey,
      promotion: _promotion,
      enteredPrice: _input.enteredPrice,
      manual: manual,
    );
    final missing = base == null;
    final valid =
        !missing && !_input.invalid && garmentUnitCents(net ?? '') != null;
    return TabletDialog(
      title: Text('单价 · ${style.code}  ${sku.color} / ${sku.size}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          if (special != null)
            StylePriceSelector(
              regularPrice: regular,
              agreedPrice: agreed,
              promotionPrice: special,
              promotion: _promotion,
              onChanged: (value) => setState(() => _promotion = value),
            )
          else if (_promotion)
            TabletAction(
              '特价已失效，改用${agreed == null ? '正常价' : '约定价'} ${formatSaleMoney(salesCents(agreed ?? regular))}',
              onPressed: regular == null && agreed == null
                  ? null
                  : () => setState(() => _promotion = false),
            )
          else if (regular != null || agreed == null)
            Text('正常价  ${formatSaleMoney(salesCents(regular))}'),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            children: [
              if (hasAgreement)
                Text('${recorded ? '原单' : ''}客户约定价 ¥${displayDecimal(agreed)}')
              else ...[
                Text(
                  '${recorded ? '原单' : ''}客户类型调价  ${customerPriceRuleAmount(draft.customerAdjustment(widget.lineKey))}',
                ),
                if (base != null) Text('客户价 ¥${displayDecimal(base)}'),
              ],
            ],
          ),
          TextFormField(
            key: const ValueKey('line-price-unit'),
            controller: _input.target,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            selectAllOnFocus: true,
            style: const TextStyle(
              color: salesPrimary,
              fontWeight: FontWeight.w700,
              fontSize: TabletUi.workbenchTitle,
            ),
            decoration: InputDecoration(
              labelText: '默认单价（元/件）',
              floatingLabelBehavior: FloatingLabelBehavior.always,
              hintText: _input.byTarget ? '' : base ?? '—',
              hintStyle: const TextStyle(
                color: salesPrimary,
                fontWeight: FontWeight.w700,
                fontSize: TabletUi.workbenchTitle,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 13,
              ),
              errorText: _input.invalidTarget ? '须为非负金额，最多 8 位整数和 2 位小数' : null,
              suffixIcon: !_input.byTarget
                  ? null
                  : IconButton(
                      tooltip: '恢复客户价',
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() {
                        _input.target.clear();
                        _input.markEdited();
                      }),
                    ),
            ),
            onChanged: (_) => setState(_input.markEdited),
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('手动调价（元/件）'),
              Text('每次 1 元', style: TextStyle(color: salesMuted)),
            ],
          ),
          SaleAdjustmentStepper(
            input: _input,
            fieldKey: const ValueKey('line-price-manual'),
            onChanged: () => setState(_input.markEdited),
          ),
          if (_input.adjustment == null)
            const Text(
              '调价最多 8 位整数和 2 位小数',
              style: TextStyle(color: salesErrorInk),
            ),
          if (missing || (!valid && !_input.invalid))
            Text(
              missing ? '所选价格未设置，请核对商品资料。' : '调价后单价须为有效的非负金额。',
              style: const TextStyle(color: salesErrorInk),
            ),
          Text(
            '成交单价  ${formatSaleMoney(valid ? salesCents(net) : null)}',
            style: const TextStyle(
              color: salesPrimary,
              fontWeight: FontWeight.w700,
              fontSize: TabletUi.title,
            ),
          ),
        ],
      ),
      actions: [
        TabletAction('取消', onPressed: () => Navigator.pop(context)),
        TabletAction(
          '确认单价',
          primary: true,
          onPressed: !valid
              ? null
              : () => Navigator.pop<LinePriceChoice>(context, (
                  promotion: _promotion,
                  manual: manual,
                  enteredPrice: _input.enteredPrice,
                )),
        ),
      ],
    );
  }
}
