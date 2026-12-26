import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'generated/api_schema.dart';
import 'display_decimal.dart';
import 'sales_amount.dart';
import 'order_line_terms.dart';

typedef SaleDraftRow = ({int? lineKey, int? specialIndex});
typedef SelectedSaleLine = ({int key, StyleDetail style, Sku sku});

const maxSaleLines = 250;
const maxSaleSkuQuantity = 99999999;

class OrderDraft {
  OrderDraft({
    Customer? customer,
    this.debtTransfers = const [],
    List<StyleDetail>? styles,
    String? dueDate,
    this.orderType = OrderType.regular,
    this.businessDate,
    this.warehouse,
    this.clerk,
    this.paymentMethod,
    this.paidAmount = '',
    List<OrderItemWrite>? specialLines,
    this.notes = '',
    this.labelRequirement,
    this.requireOrderLabel,
    this.depositPercent,
    this.depositInput = '',
    this.depositMethod,
    this.paymentTermDays,
    Map<int, OrderLineTerms>? orderLineTerms,
    Map<int, OrderLineType>? styleOrderTypes,
    Map<int, String>? lineNotes,
    this.pending,
    this.pendingShipment,
    Map<int, int>? quantities,
    List<SaleDraftRow?>? saleRows,
    Map<int, int>? additionalSkuIds,
    Map<PaymentMethod, String>? salePayments,
    Map<int, String>? skuDiscounts,
    Map<int, String>? skuEnteredPrices,
    Map<int, String>? skuPriceAdjustments,
    Set<int>? promotionSkus,
    Map<int, String>? specialDiscounts,
  }) : dueDate = dueDate == '' ? null : dueDate,
       _customer = customer,
       _agreedPrices = _indexPrices(customer),
       orderLineTerms = orderLineTerms ?? {},
       styleOrderTypes = {...?styleOrderTypes},
       styles = [...?styles],
       specialLines = [...?specialLines],
       quantities = quantities ?? {},
       lineNotes = lineNotes ?? {},
       _additionalSkuIds = {...?additionalSkuIds},
       _saleRows = saleRows == null ? null : [...saleRows],
       _salePayments = salePayments == null ? null : {...salePayments},
       skuDiscounts = skuDiscounts ?? {},
       skuEnteredPrices = {...?skuEnteredPrices},
       skuPriceAdjustments = {...?skuPriceAdjustments},
       promotionSkus = {...?promotionSkus},
       specialDiscounts = specialDiscounts ?? {};

  Customer? _customer;
  Map<int, String> _agreedPrices;
  static Map<int, String> _indexPrices(Customer? customer) => {
    for (final item in customer?.stylePrices ?? const <CustomerStylePrice>[])
      item.styleId: item.unitPrice,
  };

  Customer? get customer => _customer;
  set customer(Customer? value) {
    if (_customer != null && value?.id != _customer!.id && !hasPending) {
      skuEnteredPrices.clear();
      skuPriceAdjustments.clear();
    }
    if (value?.id != _customer?.id && debtTransfers.isNotEmpty) {
      debtTransfers = const [];
      salePayments.clear();
    }
    _customer = value;
    _agreedPrices = _indexPrices(value);
  }

  List<ReceiptAllocation> debtTransfers;
  BigInt recordedTransfer = BigInt.zero;
  BigInt recordedSettlement = BigInt.zero;
  BigInt? get saleOutstanding {
    final due = saleDue;
    final paid = salePaid;
    return due == null || paid == null ? null : due - paid - recordedSettlement;
  }

  BigInt get transferred => debtTransfers.fold(
    recordedTransfer,
    (sum, row) => sum + salesCents(row.amount)!,
  );
  BigInt? get saleDue {
    final merchandise = signedSalesCents(estimatedAmount);
    return merchandise == null ? null : merchandise + transferred;
  }

  final List<StyleDetail> styles;
  String? dueDate;
  OrderType orderType;
  final Map<int, OrderLineType> styleOrderTypes;
  String? businessDate;
  WarehouseRead? warehouse;
  StaffRead? clerk;
  PaymentMethod? paymentMethod;
  String paidAmount;
  final List<OrderItemWrite> specialLines;
  String notes;
  String? labelRequirement;
  bool? requireOrderLabel;
  Set<int> get _submittedStyleIds => {
    for (final line in selectedLines)
      if ((quantities[line.key] ?? 0) > 0) line.style.id,
  };

  OrderLineType orderTypeForStyle(int styleId) =>
      styleOrderTypes[styleId] ??
      switch (orderType) {
        OrderType.regular => OrderLineType.order,
        OrderType.replenishment => OrderLineType.replenishment,
        OrderType.sample => OrderLineType.sample,
      };

  OrderType get submittedOrderType {
    final styles = _submittedStyleIds;
    if (!styles.any(styleOrderTypes.containsKey)) return orderType;
    final types = styles.map(orderTypeForStyle).toSet();
    if (types.length != 1) return OrderType.regular;
    return switch (types.single) {
      OrderLineType.replenishment => OrderType.replenishment,
      OrderLineType.sample => OrderType.sample,
      _ => OrderType.regular,
    };
  }

  bool get orderLabelEnabled =>
      requireOrderLabel ??
      (labelRequirement != null && labelRequirement != '不踩标');
  bool get labelSelectionValid =>
      !orderLabelEnabled ||
      ((labelRequirement?.isNotEmpty ?? false) && labelRequirement != '不踩标');
  String? depositPercent;
  String depositInput;
  PaymentMethod? depositMethod;

  BigInt? get depositCents {
    final text = depositInput.trim();
    if (text.isEmpty) return BigInt.zero;
    if (text.split('.').first.length > 22) return null;
    return salesCents(text);
  }

  bool get hasDeposit => (depositCents ?? BigInt.zero) > BigInt.zero;
  String? get depositError {
    final paid = depositCents;
    if (paid == null) return '实收定金须为非负金额，最多两位小数。';
    if (paid == BigInt.zero) return null;
    final amount = signedSalesCents(estimatedAmount);
    if (amount == null || paid > amount) return '实收定金不能超过订货金额。';
    if (depositMethod == null || depositMethod == PaymentMethod.unpaid) {
      return '请选择定金收款方式。';
    }
    return null;
  }

  OrderWrite newOrderRequest(String requestKey) {
    if (depositError != null) throw StateError(depositError!);
    return OrderWrite(
      depositPercent: depositPercent,
      depositPaidAmount: hasDeposit ? salesCentsText(depositCents!) : null,
      depositPaymentMethod: hasDeposit ? depositMethod!.code : null,
      paymentTermDays: paymentTermDays,
      customerId: customer!.id,
      dueDate: dueDate,
      orderType: submittedOrderType,
      paymentMethod: paymentMethod,
      clerkId: clerk?.id,
      notes: notes.trim(),
      labelRequirement: labelRequirement,
      requestKey: requestKey,
      lines: orderItems.toList(),
    );
  }

  int? paymentTermDays;
  final Map<int, OrderLineTerms> orderLineTerms;

  String? get estimatedDeposit {
    final cents = signedSalesCents(estimatedAmount);
    final rate = salesCents(depositPercent);
    if (cents == null || cents.isNegative || rate == null) return null;
    return salesCentsText(
      (cents * rate + BigInt.from(5000)) ~/ BigInt.from(10000),
    );
  }

  // All per-row maps use a local line key. Legacy and first rows use the
  // positive SKU id. Further rows get separate negative keys, never sent as
  // product IDs. sourceLineIds only exists while revising a saved document.
  final Map<int, int> _additionalSkuIds;
  final sourceLineIds = <int, int>{};
  int skuIdFor(int key) => key < 0 ? _additionalSkuIds[key]! : key;
  final Map<int, String> lineNotes;
  OrderWrite? pending;
  DirectShipmentWrite? pendingShipment;
  final Map<int, int> quantities;
  List<SaleDraftRow?>? _saleRows;
  Map<PaymentMethod, String>? _salePayments;
  final Map<int, String> skuDiscounts;
  final Map<int, String> skuEnteredPrices;
  final Map<int, String> skuPriceAdjustments;
  final Set<int> promotionSkus;
  final recordedPromotionSkus = <int>{};
  final recordedCustomerPriceAdjustments = <int, String>{};
  final recordedAgreedPrices = <int, String>{};
  int? recordedPricingCustomerId;
  bool hasPricingSnapshot = false;

  bool get hasCustomerPricing =>
      customer?.pricingAdjustment != null ||
      _agreedPrices.isNotEmpty ||
      hasPricingSnapshot;
  bool _hasPricingQuote(int id) =>
      hasCustomerPricing ||
      skuEnteredPrices.containsKey(id) ||
      skuPriceAdjustments.containsKey(id) ||
      promotionSkus.contains(id) ||
      recordedPromotionSkus.contains(id);
  bool usesSignedPricing(int id) =>
      skuEnteredPrices.containsKey(id) ||
      skuPriceAdjustments.containsKey(id) ||
      (hasCustomerPricing &&
          !skuDiscounts.containsKey(id) &&
          (orderLineTerms[id]?.allowance ?? '0.00') == '0.00');

  void setSkuPriceMode(
    int id, {
    required bool promotion,
    String? enteredPrice,
    String? manual,
  }) {
    if (promotion) {
      promotionSkus.add(id);
    } else {
      promotionSkus.remove(id);
    }
    if (enteredPrice == null || enteredPrice.trim().isEmpty) {
      skuEnteredPrices.remove(id);
    } else {
      final cents = garmentUnitCents(enteredPrice);
      skuEnteredPrices[id] = cents == null
          ? enteredPrice
          : salesCentsText(cents);
      _removeLegacyDiscount(id);
    }
    if (manual != null) setSkuPriceAdjustment(id, manual);
  }

  void _removeLegacyDiscount(int id) {
    skuDiscounts.remove(id);
    final terms = orderLineTerms[id];
    if (terms != null) orderLineTerms[id] = terms.withAllowance('0.00');
  }

  void setSkuPriceAdjustment(int id, String value) {
    _removeLegacyDiscount(id);
    skuPriceAdjustments[id] = value;
  }

  void useCustomerPrices({bool keepManualAdjustments = false}) {
    if (hasPending) return;
    if (!keepManualAdjustments) {
      skuEnteredPrices.clear();
      skuPriceAdjustments.clear();
    }
    skuDiscounts.clear();
    editPrices.clear();
    orderLineTerms.updateAll((_, terms) => terms.withAllowance('0.00'));
  }

  Iterable<SelectedSaleLine> get invalidSkuPrices => selectedLines.where(
    (line) =>
        (quantities[line.key] ?? 0) > 0 &&
        _hasPricingQuote(line.key) &&
        netUnitPrice(line.style, line.sku, lineKey: line.key) == null,
  );

  final Map<int, String> specialDiscounts;

  Map<PaymentMethod, String> get salePayments {
    if (_salePayments != null) return _salePayments!;
    final method = pendingShipment?.paymentMethod ?? paymentMethod;
    final legacyAmount = pendingShipment?.paidAmount ?? paidAmount;
    return _salePayments = {
      if (method != null && method != PaymentMethod.unpaid)
        method: legacyAmount.isEmpty ? estimatedAmount ?? '' : legacyAmount,
    };
  }

  BigInt? get salePaid {
    var total = BigInt.zero;
    for (final input in salePayments.values) {
      final text = input.trim();
      if (text.isEmpty) continue;
      final amount = salesCents(text);
      if (amount == null || amount.toString().length > 24) return null;
      total += amount;
    }
    return total;
  }

  String? get salePaymentError {
    final paid = salePaid;
    if (paid == null) return '收款金额最多填写两位小数。';
    final due = saleDue;
    if (due != null && due < BigInt.zero) return '抵扣金额超过本单应收。';
    if (due != null && paid > due) return '分项实收合计不能超过本单应收。';
    if (due != null && due - paid < recordedSettlement) {
      return '须为已核销或转出账款保留 ¥${displayDecimal(salesCentsText(recordedSettlement))}。';
    }
    return null;
  }

  PaymentBreakdown get paymentBreakdown {
    String? amount(PaymentMethod method) {
      final cents = salesCents(salePayments[method]?.trim());
      return cents == null || cents == BigInt.zero
          ? null
          : salesCentsText(cents);
    }

    return PaymentBreakdown(
      cash: amount(PaymentMethod.cash),
      wechat: amount(PaymentMethod.wechat),
      alipay: amount(PaymentMethod.alipay),
      card: amount(PaymentMethod.card),
      bankTransfer: amount(PaymentMethod.bankTransfer),
    );
  }

  bool get hasInvalidSaleDiscount => [
    ...skuDiscounts.values,
    ...specialDiscounts.values,
  ].any((value) => discountHundredths(value) == null);

  List<SaleDraftRow?> get saleRows => _saleRows ??= [
    for (final line in selectedLines) (lineKey: line.key, specialIndex: null),
    for (final index in specialLines.asMap().keys)
      (lineKey: null, specialIndex: index),
  ];

  int get saleLineCount => saleRows.nonNulls.length;

  /// A selection always inserts fresh rows. Return the local key for each
  /// selected SKU so prices and terms are written to just this selection.
  Map<int, int> insertSaleSkus(int start, Map<int, int> added) {
    final rows = saleRows;
    if (saleLineCount + added.length > maxSaleLines) {
      throw const FormatException('明细最多可录入 $maxSaleLines 行。');
    }
    if (added.values.any((q) => q <= 0 || q > maxSaleSkuQuantity)) {
      throw const FormatException('每行数量须为 1 到 $maxSaleSkuQuantity 件。');
    }
    if (added.isEmpty) return {};
    final inserted = <int, int>{};
    var nextKey = -1;
    while (rows.length < start) {
      rows.add(null);
    }
    for (final entry in added.entries) {
      var key = entry.key;
      if (quantities.containsKey(key) || lineNotes.containsKey(key)) {
        while (_additionalSkuIds.containsKey(nextKey)) {
          nextKey--;
        }
        key = nextKey--;
        _additionalSkuIds[key] = entry.key;
      }
      inserted[entry.key] = key;
      quantities[key] = entry.value;
      final row = (lineKey: key, specialIndex: null);
      if (start == rows.length || rows[start] != null) {
        rows.insert(start, row);
      } else {
        rows[start] = row;
      }
      start++;
    }
    return inserted;
  }

  void removeSaleSkus(Set<int> ids) {
    final rows = saleRows;
    for (final (index, row) in rows.indexed) {
      if (row != null && ids.contains(row.lineKey)) rows[index] = null;
    }
    for (final key in ids) {
      quantities.remove(key);
      lineNotes.remove(key);
      skuDiscounts.remove(key);
      skuEnteredPrices.remove(key);
      skuPriceAdjustments.remove(key);
      promotionSkus.remove(key);
      editPrices.remove(key);
      orderLineTerms.remove(key);
      recordedCustomerPriceAdjustments.remove(key);
      recordedAgreedPrices.remove(key);
      recordedPromotionSkus.remove(key);
      sourceLineIds.remove(key);
      _additionalSkuIds.remove(key);
    }
    _trimSaleRows();
  }

  void addSaleSpecial(OrderItemWrite item) {
    saleRows.add((lineKey: null, specialIndex: specialLines.length));
    specialLines.add(item);
  }

  void removeSaleSpecial(int specialIndex) {
    final rows = saleRows;
    for (final (index, row) in rows.indexed) {
      final slot = row?.specialIndex;
      if (slot == specialIndex) {
        rows[index] = null;
      } else if (slot != null && slot > specialIndex) {
        rows[index] = (lineKey: null, specialIndex: slot - 1);
      }
    }
    specialLines.removeAt(specialIndex);
    final remaining = {
      for (final entry in specialDiscounts.entries)
        if (entry.key != specialIndex)
          (entry.key > specialIndex ? entry.key - 1 : entry.key): entry.value,
    };
    specialDiscounts
      ..clear()
      ..addAll(remaining);
    _trimSaleRows();
  }

  void _trimSaleRows() {
    final rows = saleRows;
    while (rows.isNotEmpty && rows.last == null) {
      rows.removeLast();
    }
  }

  List<int> get submittedLinePositions => [
    for (final (index, row) in saleRows.indexed)
      if (row != null &&
          (row.specialIndex != null || (quantities[row.lineKey] ?? 0) > 0))
        index,
  ];

  Iterable<OrderItemWrite> get saleItems => _items(order: false);
  Iterable<OrderItemWrite> get orderItems => _items(order: true);

  Iterable<OrderItemWrite> _items({required bool order}) sync* {
    final selected = {for (final line in selectedLines) line.key: line};
    // A pasted size can have no terms of its own. Use the active style's choice.
    final packagedStyles = {
      for (final (:style, :key, sku: _) in selected.values)
        if ((quantities[key] ?? 0) > 0 &&
            orderLineTerms[key]?.independentPackaging == true)
          style.id,
    };
    final typed = order && _submittedStyleIds.any(styleOrderTypes.containsKey);
    for (final row in saleRows.nonNulls) {
      if (row.specialIndex case final index?) {
        final item = specialLines[index];
        yield OrderItemWrite(
          specialCode: item.specialCode,
          specialName: item.specialName,
          unitPrice: item.unitPrice,
          quantity: item.quantity,
          notes: item.notes,
          discountPercent: _discountPayload(specialDiscounts[index]),
        );
      } else if (row.lineKey case final id?) {
        final quantity = quantities[id] ?? 0;
        if (quantity > 0) {
          final terms =
              orderLineTerms[id] ?? (order ? const OrderLineTerms() : null);
          final entered = skuEnteredPrices[id];
          final adjustment = skuPriceAdjustments[id];
          final discount = adjustment == null && entered == null
              ? _discountPayload(skuDiscounts[id])
              : null;
          final row = selected[id];
          yield OrderItemWrite(
            skuId: skuIdFor(id),
            orderLineId: sourceLineIds[id],
            usePromotionPrice: promotionSkus.contains(id)
                ? true
                : recordedPromotionSkus.contains(id)
                ? false
                : null,
            quantity: quantity,
            notes: lineNotes[id],
            discountPercent: discount,
            unitDiscountAmount:
                adjustment == null &&
                    entered == null &&
                    discount == null &&
                    order &&
                    (!usesSignedPricing(id) || terms?.allowance != '0.00')
                ? terms?.allowance
                : null,
            enteredUnitPrice: entered,
            unitPriceAdjustment: adjustment == null
                ? null
                : salesCentsText(signedSalesCents(adjustment)!),
            expectedUnitPrice: !_hasPricingQuote(id) || row == null
                ? null
                : netUnitPrice(row.style, row.sku, lineKey: id),
            labelOverride: terms?.labelOverride,
            sewWashLabel: terms?.sewWashLabel,
            independentPackaging: packagedStyles.contains(row?.style.id)
                ? true
                : null,
            styleDueDate: order ? terms?.dueDate : null,
            sizeRequirements: terms?.sizeRequirements,
            measurementTables: terms?.measurementTables,
            otherRequirements: terms?.otherRequirements,
            orderType: typed && row != null
                ? orderTypeForStyle(row.style.id)
                : null,
          );
        }
      }
    }
  }

  bool get hasPending => pending != null || pendingShipment != null;
  bool get hasLines => styles.isNotEmpty || specialLines.isNotEmpty;
  int get total =>
      quantities.values.fold(0, (sum, quantity) => sum + quantity) +
      specialLines.fold(0, (sum, line) => sum + line.quantity);

  Iterable<SelectedSaleLine> get selectedLines sync* {
    final keys = <int, List<int>>{};
    for (final key in {...quantities.keys, ...lineNotes.keys}) {
      (keys[skuIdFor(key)] ??= []).add(key);
    }
    for (final style in styles) {
      for (final sku in style.skus) {
        for (final key in keys[sku.id] ?? const <int>[]) {
          yield (key: key, style: style, sku: sku);
        }
      }
    }
  }

  final editPrices = <int, String>{};

  String? unitPrice(
    StyleDetail style,
    Sku sku, {
    bool? promotion,
    int? lineKey,
  }) {
    final id = lineKey ?? sku.id;
    promotion ??= promotionSkus.contains(id);
    // The original customer keeps the historic base only for the same price
    // source. A source switch still uses the historic customer adjustment.
    if (promotion == recordedPromotionSkus.contains(id) &&
        (usesRecordedPricing(id) ||
            !recordedCustomerPriceAdjustments.containsKey(id)) &&
        editPrices.containsKey(id)) {
      return editPrices[id];
    }
    if (promotion) return style.promotionPrice;
    return pending?.unitPrice ?? style.salePrice ?? sku.wholesalePrice;
  }

  bool usesRecordedPricing(int id) =>
      customer?.id == recordedPricingCustomerId &&
      recordedCustomerPriceAdjustments.containsKey(id);

  String customerAdjustment(int id) => usesRecordedPricing(id)
      ? recordedCustomerPriceAdjustments[id]!
      : customer?.pricingAdjustment ?? '0.00';

  // An old line with no agreement must not acquire one during an edit.
  // New lines, even for an identical SKU, always use the selected customer.
  String? agreedPrice(int styleId, {int? lineKey}) =>
      lineKey != null && usesRecordedPricing(lineKey)
      ? recordedAgreedPrices[lineKey]
      : _agreedPrices[styleId];

  String? customerUnitPrice(
    StyleDetail style,
    Sku sku, {
    bool? promotion,
    int? lineKey,
  }) {
    final id = lineKey ?? sku.id;
    promotion ??= promotionSkus.contains(id);
    if (!promotion) {
      final agreed = agreedPrice(style.id, lineKey: id);
      if (agreed != null) return agreed;
    }
    return adjustedSalesPrice(
      unitPrice(style, sku, promotion: promotion, lineKey: id),
      customerAdjustment(id),
    );
  }

  String? _discountPayload(String? value) {
    final rate = discountHundredths(value);
    return rate == null || rate == BigInt.from(10000)
        ? null
        : salesCentsText(rate);
  }

  String? netUnitPrice(
    StyleDetail style,
    Sku sku, {
    int? lineKey,
    bool? promotion,
    String? manual,
  }) => previewUnitPrice(
    style,
    sku,
    lineKey: lineKey,
    promotion: promotion ?? promotionSkus.contains(lineKey ?? sku.id),
    enteredPrice: skuEnteredPrices[lineKey ?? sku.id],
    manual: manual,
  );

  /// A null entered price previews clearing the override. The original price
  /// source still needs to exist for the server to record its price snapshot.
  String? previewUnitPrice(
    StyleDetail style,
    Sku sku, {
    int? lineKey,
    required bool promotion,
    required String? enteredPrice,
    required String? manual,
  }) {
    final key = lineKey ?? sku.id;
    final catalog = customerUnitPrice(
      style,
      sku,
      promotion: promotion,
      lineKey: key,
    );
    if (catalog == null) return null;
    if (enteredPrice != null || manual != null || usesSignedPricing(key)) {
      final entered = enteredPrice == null
          ? null
          : garmentUnitCents(enteredPrice);
      if (enteredPrice != null && entered == null) return null;
      return adjustedSalesPrice(
        entered == null ? catalog : salesCentsText(entered),
        manual ?? skuPriceAdjustments[key] ?? '0.00',
        validateFinal: true,
      );
    }
    final terms = orderLineTerms[key];
    return terms != null && !skuDiscounts.containsKey(key)
        ? terms.priceAfter(catalog)
        : discountedUnitPrice(catalog, skuDiscounts[key]);
  }

  String? manualAdjustmentForDisplay(StyleDetail style, Sku sku) {
    if (skuPriceAdjustments[sku.id] case final adjustment?) return adjustment;
    if (skuEnteredPrices.containsKey(sku.id)) return '0.00';
    final tagged = signedSalesCents(customerUnitPrice(style, sku));
    final net = signedSalesCents(netUnitPrice(style, sku));
    return tagged == null || net == null ? null : salesCentsText(net - tagged);
  }

  String? lineAmount(StyleDetail style, Sku sku, {int? lineKey}) =>
      formatSalesDocumentAmount([
        (
          unitPrice: netUnitPrice(style, sku, lineKey: lineKey),
          quantity: quantities[lineKey ?? sku.id] ?? 0,
        ),
      ]);

  String? specialLineAmount(int index) {
    final line = specialLines[index];
    return formatSalesDocumentAmount([
      (
        unitPrice: discountedUnitPrice(line.unitPrice, specialDiscounts[index]),
        quantity: line.quantity,
      ),
    ]);
  }

  String? get estimatedAmount => formatSalesDocumentAmount([
    for (final (:key, :style, :sku) in selectedLines)
      if ((quantities[key] ?? 0) > 0)
        (
          unitPrice: netUnitPrice(style, sku, lineKey: key),
          quantity: quantities[key]!,
        ),
    for (final (index, line) in specialLines.indexed)
      (
        unitPrice: discountedUnitPrice(line.unitPrice, specialDiscounts[index]),
        quantity: line.quantity,
      ),
  ]);

  /// Duplicate order inputs only. The new order creates its own request key at save.
  OrderDraft copyForNewOrder() {
    final copy = OrderDraft.decode(encode())
      ..pending = null
      ..pendingShipment = null
      ..businessDate = null
      ..debtTransfers = const []
      ..depositInput = ''
      ..depositMethod = null
      ..paidAmount = ''
      ..warehouse = null;
    copy.promotionSkus.clear();
    copy.salePayments.clear();
    copy.useCustomerPrices(keepManualAdjustments: true);
    for (final index in specialDiscounts.keys) {
      final line = copy.specialLines[index];
      final price = discountedUnitPrice(
        line.unitPrice,
        specialDiscounts[index],
      );
      if (price == null) throw const FormatException('特殊货品折扣金额无效。');
      copy.specialLines[index] = OrderItemWrite.fromJson({
        ...line.toJson(),
        'unit_price': price,
      });
    }
    copy.specialDiscounts.clear();
    return copy;
  }

  /// A copied shipment starts a new direct sale at current catalog prices.
  OrderDraft copyForNewSale() => OrderDraft(
    customer: customer,
    clerk: clerk,
    styles: styles,
    quantities: {...quantities},
    saleRows: saleRows,
    additionalSkuIds: _additionalSkuIds,
    specialLines: specialLines,
    lineNotes: {...lineNotes},
    orderLineTerms: {...orderLineTerms},
    skuDiscounts: {...skuDiscounts},
    skuEnteredPrices: {...skuEnteredPrices},
    skuPriceAdjustments: {...skuPriceAdjustments},
    specialDiscounts: {...specialDiscounts},
    labelRequirement: labelRequirement,
    notes: notes,
  );

  factory OrderDraft.decode(String input) {
    final json = jsonDecode(input) as Map<String, dynamic>;
    Map<int, String> discounts(String key) =>
        (json[key] as Map<String, dynamic>? ?? {}).map(
          (id, value) => MapEntry(int.parse(id), value as String),
        );
    final draft = OrderDraft(
      customer: json['customer'] == null
          ? null
          : Customer.fromJson(json['customer'] as Map<String, dynamic>),
      styles: switch (json['styles']) {
        final List<dynamic> stored => [
          for (final item in stored)
            StyleDetail.fromJson(item as Map<String, dynamic>),
        ],
        _ => [
          if (json['style'] case final Map<String, dynamic> legacy)
            StyleDetail.fromJson(legacy),
        ],
      },
      dueDate: json['due_date'] as String?,
      orderType:
          OrderType.fromCode(json['order_type'] as String?) ??
          OrderType.regular,
      styleOrderTypes: {
        for (final entry
            in (json['style_order_types'] as Map<String, dynamic>? ?? {})
                .entries)
          int.parse(entry.key): ?OrderLineType.fromCode(entry.value as String?),
      },
      businessDate: json['business_date'] as String?,
      warehouse: json['warehouse'] == null
          ? null
          : WarehouseRead.fromJson(json['warehouse'] as Map<String, dynamic>),
      clerk: json['clerk'] == null
          ? null
          : StaffRead.fromJson(json['clerk'] as Map<String, dynamic>),
      paymentMethod: PaymentMethod.fromCode(json['payment_method'] as String?),
      paidAmount: json['paid_amount'] as String? ?? '',
      debtTransfers: [
        for (final row in json['debt_transfers'] as List? ?? [])
          ReceiptAllocation.fromJson(row),
      ],
      salePayments: (json['sale_payments'] as Map<String, dynamic>?)?.map(
        (code, amount) =>
            MapEntry(PaymentMethod.fromCode(code)!, amount as String),
      ),
      skuDiscounts: discounts('sku_discounts'),
      skuEnteredPrices: discounts('sku_entered_prices'),
      skuPriceAdjustments: discounts('sku_price_adjustments'),
      promotionSkus: (json['promotion_skus'] as List?)?.cast<int>().toSet(),
      specialDiscounts: discounts('special_discounts'),
      specialLines: [
        for (final item in json['special_lines'] as List<dynamic>? ?? const [])
          OrderItemWrite.fromJson(item as Map<String, dynamic>),
      ],
      requireOrderLabel: json['require_order_label'] as bool?,
      depositPercent: json['deposit_percent'] as String?,
      depositInput: json['deposit_input'] as String? ?? '',
      depositMethod: PaymentMethod.fromCode(json['deposit_method'] as String?),
      paymentTermDays: json['payment_term_days'] as int?,
      orderLineTerms: (json['order_line_terms'] as Map<String, dynamic>? ?? {})
          .map(
            (id, value) => MapEntry(
              int.parse(id),
              OrderLineTerms.fromJson(value as Map<String, dynamic>),
            ),
          ),
      notes: json['notes'] as String? ?? '',
      labelRequirement: json['label_requirement'] as String?,
      lineNotes: (json['line_notes'] as Map<String, dynamic>? ?? {}).map(
        (id, notes) => MapEntry(int.parse(id), notes as String),
      ),
      pending: json['pending'] == null
          ? null
          : OrderWrite.fromJson(json['pending'] as Map<String, dynamic>),
      pendingShipment: json['pending_shipment'] == null
          ? null
          : DirectShipmentWrite.fromJson(
              json['pending_shipment'] as Map<String, dynamic>,
            ),
      quantities: (json['quantities'] as Map<String, dynamic>).map(
        (id, quantity) => MapEntry(int.parse(id), quantity as int),
      ),
      additionalSkuIds: {
        for (final entry
            in (json['additional_sku_ids'] as Map<String, dynamic>? ?? {})
                .entries)
          int.parse(entry.key): entry.value as int,
      },
      saleRows: (json['sale_rows'] as List<dynamic>?)
          ?.map<SaleDraftRow?>(
            (row) => row == null
                ? null
                : (
                    lineKey: (row['line_key'] ?? row['sku_id']) as int?,
                    specialIndex: row['special_index'] as int?,
                  ),
          )
          .toList(),
    )..editPrices.addAll(discounts('edit_prices'));
    // 旧版的整单交期迁入已选规格。重试使用独立保存的 pending 原请求。
    final legacyDue = draft.dueDate;
    if (legacyDue != null &&
        (draft.quantities.isNotEmpty || draft.specialLines.isEmpty)) {
      for (final id in draft.quantities.keys) {
        final terms = draft.orderLineTerms[id] ?? const OrderLineTerms();
        draft.orderLineTerms[id] = terms.withStyleOptions(
          sewWashLabel: terms.sewWashLabel,
          dueDate: terms.dueDate ?? legacyDue,
        );
      }
      draft.dueDate = null;
    }
    return draft;
  }

  String encode() => jsonEncode({
    if (editPrices.isNotEmpty)
      'edit_prices': editPrices.map(
        (id, value) => MapEntry(id.toString(), value),
      ),
    if (_additionalSkuIds.isNotEmpty)
      'additional_sku_ids': _additionalSkuIds.map(
        (key, id) => MapEntry(key.toString(), id),
      ),
    // The order draft does not need the contact person or WeChat account.
    'customer': customer?.toJson()
      ?..remove('contact')
      ..remove('wechat'),
    if (debtTransfers.isNotEmpty)
      'debt_transfers': debtTransfers.map((row) => row.toJson()).toList(),
    'styles': styles.map((style) => style.toJson()).toList(),
    'due_date': dueDate,
    'order_type': orderType.code,
    if (styleOrderTypes.isNotEmpty)
      'style_order_types': styleOrderTypes.map(
        (id, type) => MapEntry(id.toString(), type.code),
      ),
    'business_date': businessDate,
    'warehouse': warehouse?.toJson(),
    'clerk': clerk?.toJson(),
    'payment_method': paymentMethod?.code,
    'paid_amount': paidAmount,
    if (_salePayments case final payments?)
      'sale_payments': payments.map(
        (method, amount) => MapEntry(method.code, amount),
      ),
    if (skuDiscounts.isNotEmpty)
      'sku_discounts': skuDiscounts.map(
        (id, value) => MapEntry(id.toString(), value),
      ),
    if (promotionSkus.isNotEmpty) 'promotion_skus': promotionSkus.toList(),
    if (skuEnteredPrices.isNotEmpty)
      'sku_entered_prices': skuEnteredPrices.map(
        (id, value) => MapEntry(id.toString(), value),
      ),
    if (skuPriceAdjustments.isNotEmpty)
      'sku_price_adjustments': skuPriceAdjustments.map(
        (id, value) => MapEntry(id.toString(), value),
      ),
    if (specialDiscounts.isNotEmpty)
      'special_discounts': specialDiscounts.map(
        (id, value) => MapEntry(id.toString(), value),
      ),
    'special_lines': specialLines.map((item) => item.toJson()).toList(),
    'require_order_label': requireOrderLabel,
    'deposit_percent': depositPercent,
    if (depositInput.isNotEmpty) 'deposit_input': depositInput,
    if (depositMethod != null) 'deposit_method': depositMethod!.code,
    'payment_term_days': paymentTermDays,
    if (orderLineTerms.isNotEmpty)
      'order_line_terms': orderLineTerms.map(
        (id, value) => MapEntry(id.toString(), value.toJson()),
      ),
    'notes': notes,
    'label_requirement': labelRequirement,
    'line_notes': lineNotes.map((id, notes) => MapEntry(id.toString(), notes)),
    'pending': pending?.toJson(),
    'pending_shipment': pendingShipment?.toJson(),
    if (_saleRows case final rows?)
      'sale_rows': [
        for (final row in rows)
          if (row == null)
            null
          else
            {
              'line_key': row.lineKey,
              'sku_id': row.lineKey == null ? null : skuIdFor(row.lineKey!),
              'special_index': row.specialIndex,
            },
      ],
    'quantities': quantities.map(
      (id, quantity) => MapEntry(id.toString(), quantity),
    ),
  });
}

class ParkedSale {
  const ParkedSale(this.savedAt, this.draft);

  final String savedAt;
  final OrderDraft draft;
}

class DraftStorage {
  DraftStorage(
    int employeeId, {
    required String serverUrl,
    this.direct = false,
    String? copySource,
  }) : _key =
           'erp.draft${direct ? '.direct' : ''}.v1.$serverUrl.$employeeId'
           '${copySource == null ? '' : '.copy.$copySource'}';

  final bool direct;
  final String _key;
  final _preferences = SharedPreferencesAsync();
  Future<void> _writes = Future.value();

  Future<OrderDraft> read() async =>
      OrderDraft.decode((await _readSaleState()).active);

  /// The home screen only needs the count. Do not decode every parked order.
  Future<({OrderDraft active, int parkedCount})> readForWorkspace() async {
    final state = await _readSaleState();
    return (
      active: OrderDraft.decode(state.active),
      parkedCount: state.parked.length,
    );
  }

  Future<List<ParkedSale>> parkedSales() async => [
    for (final entry in (await _readSaleState()).parked.entries)
      ParkedSale(entry.key, OrderDraft.decode(entry.value)),
  ];

  Future<void> write(OrderDraft draft) {
    final snapshot = draft.encode();
    return _updateSale((state) => (active: snapshot, parked: state.parked));
  }

  Future<void> parkSale(OrderDraft draft) {
    final snapshot = draft.encode();
    final savedAt = DateTime.now().toUtc().toIso8601String();
    return _updateSale(
      (state) => (
        active: OrderDraft().encode(),
        parked: {...state.parked, savedAt: snapshot},
      ),
    );
  }

  Future<void> takeParkedSale(ParkedSale sale) => _updateSale((state) {
    final snapshot = state.parked.remove(sale.savedAt);
    if (snapshot == null) throw StateError('挂单已被取回。');
    return (active: snapshot, parked: state.parked);
  });

  Future<_StoredSaleDrafts> _readSaleState() async {
    final existing = await _preferences.getString(_key);
    if (existing != null) {
      final data = jsonDecode(existing);
      if (data case {
        'active_draft': final String active,
        'parked_sales': final Map stored,
      }) {
        return (active: active, parked: Map<String, String>.from(stored));
      }
    }
    return (
      active: existing ?? OrderDraft().encode(),
      parked: <String, String>{},
    );
  }

  Future<void> _updateSale(
    _StoredSaleDrafts Function(_StoredSaleDrafts) change,
  ) {
    final operation = _writes.then((_) async {
      final state = change(await _readSaleState());
      await _preferences.setString(
        _key,
        jsonEncode({
          'active_draft': state.active,
          'parked_sales': state.parked,
        }),
      );
    });
    _writes = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return operation;
  }
}

typedef _StoredSaleDrafts = ({String active, Map<String, String> parked});
