import 'package:flutter/material.dart';

import 'generated/api_schema.dart';
import 'sales_amount.dart';
import 'sales_theme.dart';

/// Product availability is independent of the archive's enabled/disabled flag.
/// New and regular are both on sale and differ only in the is_new flag.
enum StyleSaleState {
  fresh('新款', SaleStatus.onSale),
  regular('正常', SaleStatus.onSale),
  sellThrough('售完不补', SaleStatus.sellThrough),
  offSale('下架', SaleStatus.offSale),
  orderOnly('只接订单', SaleStatus.orderOnly);

  const StyleSaleState(this.label, this.status);
  final String label;
  final SaleStatus status;

  static StyleSaleState? read(SaleStatus? status, bool? isNew) =>
      switch (status) {
        SaleStatus.onSale => isNew == true ? fresh : regular,
        SaleStatus.sellThrough => sellThrough,
        SaleStatus.offSale => offSale,
        SaleStatus.orderOnly => orderOnly,
        null => null,
      };

  Map<String, String> get filters => {
    'sale_status': status.code,
    if (status == SaleStatus.onSale) 'is_new': (this == fresh).toString(),
  };
}

extension StyleSalePrice on StyleDetail {
  bool get hasPromotion =>
      (salesCents(promotionPrice) ?? BigInt.zero) > BigInt.zero;

  String? catalogPrice(Sku? sku, {required bool promotion}) =>
      promotion ? promotionPrice : salePrice ?? sku?.wholesalePrice;
}

/// Selects the catalog price before customer and manual adjustments.
class StylePriceSelector extends StatelessWidget {
  const StylePriceSelector({
    super.key,
    required this.regularPrice,
    this.agreedPrice,
    this.regularBySku = false,
    this.compactPrice = false,
    required this.promotionPrice,
    required this.promotion,
    required this.onChanged,
  });

  final String? regularPrice;
  final String? agreedPrice;
  final bool regularBySku;
  final bool compactPrice;
  final String promotionPrice;
  final bool promotion;
  final ValueChanged<bool> onChanged;

  String _displayPrice(String? price) {
    final money = formatSaleMoney(salesCents(price));
    return compactPrice ? displayOrderUnitPrice(money) : money;
  }

  @override
  Widget build(BuildContext context) => Material(
    color: salesPaper,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(salesControlRadius),
      side: const BorderSide(color: salesLineStrong),
    ),
    clipBehavior: Clip.antiAlias,
    child: Row(
      children: [
        for (final (special, name, price) in [
          (
            false,
            agreedPrice == null ? '正常价' : '约定价',
            agreedPrice ?? regularPrice,
          ),
          (true, '特价', promotionPrice),
        ])
          Expanded(
            child: Semantics(
              selected: special == promotion,
              button: true,
              child: Ink(
                color: special == promotion ? salesPrimary : salesPaper,
                child: InkWell(
                  key: ValueKey(('price-mode', special)),
                  onTap: () => onChanged(special),
                  child: Container(
                    constraints: const BoxConstraints(
                      minHeight: kMinInteractiveDimension,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        !special && regularBySku && agreedPrice == null
                            ? '正常价  按规格'
                            : '$name  ${_displayPrice(price)}',
                        style: TextStyle(
                          color: special == promotion ? salesPaper : salesInk,
                          fontSize: TabletUi.body,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
