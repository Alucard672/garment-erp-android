import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'display_decimal.dart';
import 'api.dart';
import 'generated/api_schema.dart';
import 'label_requirement.dart';
import 'order_line_terms.dart';
import 'order_sku_matrix.dart';
import 'order_terms_editor.dart';
import 'sale_price_input.dart';
import 'sales_amount.dart';
import 'sales_fields.dart';
import 'sales_theme.dart';
import 'style_sales.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

typedef StylePriceChange = ({String? manual, String? enteredPrice});

typedef StyleLineValues = ({
  OrderLineSelection selection,
  StylePriceChange price,
  bool promotion,
});

typedef StyleEntryResult = ({
  Map<int, int> added,
  StyleLineValues newLine,
  OrderLineType? orderType,
  bool changeLabel,
  bool changeShared,
});

typedef OrderStyleConfirmation =
    void Function(StyleDetail style, StyleEntryResult result);

typedef StyleUnitPrices = ({
  String? regular,
  String? promotion,
  String adjustment,
});

class OrderStyleInlineEntry extends StatefulWidget {
  const OrderStyleInlineEntry({
    super.key,
    required this.load,
    this.hasExistingStyle = false,
    required this.availableRows,
    required this.headerLabel,
    required this.loadLabels,
    required this.customerPriceAdjustment,
    this.agreedPrice,
    required this.initialOrderType,
    this.initialDueDate,
    this.initialOrderDate,
    this.draftPrice,
    this.initialLabelRequirement = defaultLabelRequirement,
    this.initialSewWashLabel,
    this.initialIndependentPackaging = false,
    required this.onConfirm,
    required this.onCancel,
    this.photo,
  }) : direct = false,
       initialNotes = '';

  const OrderStyleInlineEntry.direct({
    super.key,
    required this.load,
    this.hasExistingStyle = false,
    required this.availableRows,
    required this.customerPriceAdjustment,
    this.agreedPrice,
    required this.headerLabel,
    required this.loadLabels,
    this.initialLabelRequirement = defaultLabelRequirement,
    this.initialSewWashLabel,
    this.initialIndependentPackaging = false,
    this.initialNotes = '',
    this.draftPrice,
    required this.onConfirm,
    required this.onCancel,
    this.photo,
  }) : direct = true,
       initialOrderType = OrderLineType.order,
       initialDueDate = null,
       initialOrderDate = null;

  final Future<StyleDetail> Function() load;
  // Only shared requirements can affect previous entries for this style.
  final bool hasExistingStyle;
  final int availableRows;
  final String headerLabel;
  final LabelPageLoader loadLabels;
  final String? customerPriceAdjustment;
  final String? agreedPrice;
  final OrderLineType initialOrderType;
  final String initialLabelRequirement;
  final bool? initialSewWashLabel;
  final bool initialIndependentPackaging;
  final String? initialDueDate, initialOrderDate;
  final OrderStyleConfirmation onConfirm;
  final String initialNotes;
  final StyleUnitPrices Function(StyleDetail, Sku)? draftPrice;
  final bool direct;
  final VoidCallback onCancel;
  final Widget Function(StyleDetail, double)? photo;

  @override
  State<OrderStyleInlineEntry> createState() => OrderStyleInlineEntryState();
}

class OrderStyleInlineEntryState extends State<OrderStyleInlineEntry> {
  late Future<StyleDetail> _style = widget.load();
  final _quantities = <int, int>{};
  final _requirements = GlobalKey<OrderLineRequirementsFieldsState>();
  late final _defaults = (
    terms: OrderLineTerms(
      labelOverride: widget.initialLabelRequirement,
      sewWashLabel: widget.initialSewWashLabel,
      independentPackaging: widget.initialIndependentPackaging,
      dueDate: widget.initialDueDate,
    ),
    notes: widget.initialNotes,
  );
  late final _details = OrderLineEdits(_defaults);
  final _price = SalePriceInput();
  bool _promotion = false;
  bool _confirmed = false;
  final _matrix = GlobalKey<OrderSkuMatrixState>();
  Sku? _active;
  final _notesFocus = FocusNode();
  late bool _pad = widget.direct;
  final _padKey = GlobalKey();

  bool get hasChanges =>
      !_confirmed &&
      (_quantities.values.any((value) => value > 0) || _settingsChanged);

  bool _sharedTermsChanged(OrderLineTerms terms) =>
      _orderType != widget.initialOrderType ||
      (terms.sewWashLabel ?? false) != (widget.initialSewWashLabel ?? false) ||
      terms.independentPackaging != widget.initialIndependentPackaging ||
      terms.dueDate != widget.initialDueDate;

  bool get _settingsChanged {
    final fields = _requirements.currentState;
    return _details.changed ||
        _price.edited ||
        _promotion ||
        (fields != null &&
            (fields.labelChanged ||
                _sharedTermsChanged(fields.selection.terms)));
  }

  Future<bool> _confirmSharedChanges() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialog) => TabletDialog(
        title: const Text('同步修改同款要求？'),
        content: Text(
          widget.direct
              ? '踩洗唛、定标和件包的改动将同步到本单同款的所有规格。'
              : '本款类型、约定交期、踩洗唛、定标和件包的改动将同步到本单同款的所有规格。',
        ),
        actions: [
          TabletAction('继续编辑', onPressed: () => Navigator.pop(dialog, false)),
          TabletAction(
            '同步修改',
            primary: true,
            onPressed: () => Navigator.pop(dialog, true),
          ),
        ],
      ),
    );
    return result == true;
  }

  bool closePad() {
    if (!_pad || _padKey.currentContext == null) return false;
    FocusScope.of(context).unfocus();
    setState(() => _pad = false);
    return true;
  }

  void _openPad() {
    if (!_pad) setState(() => _pad = true);
  }

  Future<void> _editMeasurements() async {
    FocusScope.of(context).unfocus();
    await _requirements.currentState?.editMeasurements();
    if (mounted) setState(() {});
  }

  late OrderLineType _orderType = widget.initialOrderType;

  @override
  void dispose() {
    _details.dispose();
    _price.dispose();
    _notesFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<StyleDetail>(
    future: _style,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(
          child: CircularProgressIndicator(semanticsLabel: '正在读取款式规格'),
        );
      }
      if (snapshot.hasError) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(requestFailure(snapshot.error!, '款号规格加载失败，请重试。')),
              TabletAction(
                '重试',
                onPressed: () => setState(() {
                  _style = widget.load();
                }),
              ),
              TabletAction('取消', onPressed: widget.onCancel),
            ],
          ),
        );
      }
      final style = snapshot.requireData;
      final available = style.skus;
      final active = _active ?? available.firstOrNull;
      final added = {
        for (final entry in _quantities.entries)
          if (entry.value > 0) entry.key: entry.value,
      };
      final units = added.values.fold(0, (total, quantity) => total + quantity);
      final chosen = available
          .where((sku) => added.containsKey(sku.id))
          .toList();
      final tooMany = chosen.length > widget.availableRows;
      final quotes = {
        for (final sku in available)
          sku.id:
              widget.draftPrice?.call(style, sku) ??
              (
                regular: style.catalogPrice(sku, promotion: false),
                promotion: style.promotionPrice,
                adjustment: widget.customerPriceAdjustment ?? '0.00',
              ),
      };
      final agreed = _promotion ? null : widget.agreedPrice;
      String? catalogPrice(Sku sku) => _promotion
          ? quotes[sku.id]!.promotion
          : agreed ?? quotes[sku.id]!.regular;
      String? customerPrice(Sku sku) =>
          agreed ??
          adjustedSalesPrice(catalogPrice(sku), quotes[sku.id]!.adjustment);
      final prices = available.map(customerPrice).toSet();
      final activeBase = active == null ? null : customerPrice(active);
      String? netPrice(Sku sku) {
        if (_price.invalid || catalogPrice(sku) == null) return null;
        return adjustedSalesPrice(
          _price.enteredPrice ?? customerPrice(sku),
          salesCentsText(_price.adjustment!),
          validateFinal: true,
        );
      }

      final missingPrice = chosen.any((sku) => catalogPrice(sku) == null);
      final invalidPrice = chosen.any(
        (sku) =>
            _price.invalid ||
            (catalogPrice(sku) == null
                ? _price.byTarget
                : netPrice(sku) == null),
      );
      final amount = formatSalesDocumentAmount([
        for (final sku in chosen)
          (unitPrice: netPrice(sku), quantity: added[sku.id]!),
      ]);
      final activePrices = quotes[active?.id];

      Future<void> confirm() async {
        if (_confirmed) return;
        final input = _requirements.currentState!;
        if (added.isEmpty) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  widget.direct ? '请至少填写一个规格的销售数量。' : '请至少填写一个规格的订货数量。',
                ),
                behavior: SnackBarBehavior.floating,
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 64),
              ),
            );
          return;
        }
        if (!input.validate()) {
          closePad();
          return;
        }
        final selection = input.selection;
        final changeLabel = input.labelChanged;
        final changeShared = _sharedTermsChanged(selection.terms);
        if (widget.hasExistingStyle && (changeShared || changeLabel)) {
          if (!await _confirmSharedChanges() || !mounted || _confirmed) return;
        }
        setState(() => _confirmed = true);
        widget.onConfirm(style, (
          added: added,
          newLine: (
            selection: selection,
            price: (
              enteredPrice: _price.enteredPrice,
              manual: _price.manualPrice,
            ),
            promotion: _promotion,
          ),
          orderType: widget.direct ? null : _orderType,
          changeLabel: changeLabel,
          changeShared: changeShared,
        ));
      }

      final summary = _OrderStyleSummary(
        direct: widget.direct,
        onMeasurements: _editMeasurements,
        measurementsEdited: _details.tables?.isNotEmpty == true,
        count: added.length,
        units: units,
        amount: amount,
        message: invalidPrice && _price.invalidTarget
            ? '默认单价须为非负金额，最多 8 位整数和 2 位小数'
            : _price.byTarget && missingPrice
            ? '所选规格缺少基础价，请先设置售价'
            : invalidPrice
            ? '请核对所选规格的成交单价'
            : tooMany
            ? '本单还可录入 ${widget.availableRows} 条规格'
            : added.isEmpty && available.isNotEmpty
            ? (widget.direct ? '请填写销售数量后确认' : '请填写订货数量后确认')
            : missingPrice
            ? '部分规格未设置售价，可先确认，保存整单前需补齐售价。'
            : null,
        onCancel: widget.onCancel,
        onConfirm: available.isEmpty || invalidPrice || tooMany || _confirmed
            ? null
            : confirm,
      );

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final scale =
                      MediaQuery.textScalerOf(context).scale(TabletUi.body) /
                      TabletUi.body;
                  final wide = bounds.maxWidth >= 720 * scale;
                  // Keep the same input subtree mounted when the IME shortens
                  // the viewport. The whole row scrolls beneath the footer.
                  final rowHeight = math.max(bounds.maxHeight, 490 * scale);
                  final showPad = wide && _pad && active != null;
                  if (bounds.maxHeight < rowHeight && _notesFocus.hasFocus) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && _notesFocus.hasFocus) {
                        final target = _notesFocus.context;
                        if (target != null) {
                          Scrollable.ensureVisible(target, alignment: .5);
                        }
                      }
                    });
                  }
                  final matrix = active == null
                      ? const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('这个款号暂无可选规格。'),
                        )
                      : OrderSkuMatrix(
                          key: _matrix,
                          autofocus: widget.direct && showPad,
                          compactAxes: true,
                          skus: available,
                          quantities: _quantities,
                          active: active,
                          onSelect: (sku) => setState(() => _active = sku),
                          onTouch: wide ? _openPad : null,
                          onDone: closePad,
                          onChanged: (id, value) =>
                              setState(() => _quantities[id] = value),
                        );
                  final colors = available
                      .map((sku) => sku.color)
                      .toSet()
                      .length;
                  final matrixHeight = math.min(316.0, 60.0 + 64 * colors);
                  final left = SalesPanel(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _identity(style, active, wide),
                        if (active == null)
                          matrix
                        else ...[
                          SizedBox(
                            height: wide
                                ? math.min(
                                    matrixHeight,
                                    rowHeight -
                                        (widget.direct ? 178 : 210) * scale,
                                  )
                                : matrixHeight * scale,
                            child: matrix,
                          ),
                          if (!widget.direct)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 7, 10, 0),
                              child: OrderStyleTypeField(
                                value: _orderType,
                                segmented:
                                    wide || bounds.maxWidth >= 440 * scale,
                                onChanged: (value) =>
                                    setState(() => _orderType = value),
                              ),
                            ),
                          if (wide)
                            Expanded(
                              child: Align(
                                alignment: Alignment.topCenter,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxHeight: math.max(
                                      72.0,
                                      bounds.maxHeight - 16,
                                    ),
                                  ),
                                  child: _notesField(),
                                ),
                              ),
                            )
                          else
                            SizedBox(height: 112 * scale, child: _notesField()),
                        ],
                      ],
                    ),
                  );
                  String? displayPrice(String? price) =>
                      price == null ? null : displayOrderUnitPrice(price);
                  final pricing = _OrderStylePrice(
                    selector:
                        activePrices?.promotion != null && style.hasPromotion
                        ? StylePriceSelector(
                            compactPrice: !widget.direct,
                            regularPrice: activePrices!.regular,
                            agreedPrice: widget.agreedPrice,
                            promotionPrice: activePrices.promotion!,
                            promotion: _promotion,
                            onChanged: (value) =>
                                setState(() => _promotion = value),
                          )
                        : null,
                    input: _price,
                    price: active == null
                        ? null
                        : displayPrice(netPrice(active)),
                    base: displayPrice(activeBase),
                    hasAgreement: agreed != null,
                    typeAdjustment: agreed == null
                        ? signedSalesCents(activePrices?.adjustment)
                        : null,
                    bySku: prices.length > 1,
                    onChanged: () => setState(_price.markEdited),
                  );
                  final details = SalesPanel(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 10,
                      children: [
                        const Text(
                          '本款要求',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Flexible(
                          child: SingleChildScrollView(
                            primary: false,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 12,
                              children: [
                                OrderLineRequirementsFields(
                                  key: _requirements,
                                  initial: _defaults,
                                  headerLabel: widget.headerLabel,
                                  labels: widget.loadLabels,
                                  showSizeTable: true,
                                  inlineEdits: _details,
                                  showDueDate: !widget.direct,
                                  initialOrderDate: widget.initialOrderDate,
                                  specification: style.specification,
                                  sizes: style.skus
                                      .map((sku) => sku.size)
                                      .toSet()
                                      .toList(),
                                ),
                                if (widget.direct)
                                  _StyleSubtotals(
                                    items: [
                                      for (final sku in chosen)
                                        (
                                          sku: sku,
                                          quantity: added[sku.id]!,
                                          price: netPrice(sku),
                                        ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                  final alternate = Stack(
                    fit: wide ? StackFit.expand : StackFit.loose,
                    children: [
                      Visibility(
                        visible: !showPad,
                        maintainState: true,
                        child: details,
                      ),
                      if (showPad)
                        SizedBox(
                          child: OrderQuantityPad(
                            key: _padKey,
                            sku: active,
                            quantity: _quantities[active.id] ?? 0,
                            isLast:
                                _matrix.currentState?.isLast(active) ??
                                available.length == 1,
                            onKey: (key) => _matrix.currentState?.press(key),
                            onClose: closePad,
                          ),
                        ),
                    ],
                  );
                  if (!wide) {
                    return SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 12,
                        children: [left, pricing, alternate],
                      ),
                    );
                  }
                  final row = Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      Expanded(flex: 60, child: left),
                      Expanded(
                        flex: 40,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 12,
                          children: [
                            pricing,
                            Expanded(child: alternate),
                          ],
                        ),
                      ),
                    ],
                  );
                  return SingleChildScrollView(
                    primary: false,
                    child: SizedBox(height: rowHeight, child: row),
                  );
                },
              ),
            ),
          ),
          summary,
        ],
      );
    },
  );

  Widget _notesField() => Padding(
    padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
    child: TextField(
      key: const ValueKey('direct-style-notes'),
      controller: _details.notes,
      focusNode: _notesFocus,
      onTap: () {
        if (_pad) setState(() => _pad = false);
      },
      maxLength: 500,
      expands: true,
      minLines: null,
      maxLines: null,
      textAlignVertical: TextAlignVertical.top,
      decoration: const InputDecoration(
        labelText: '明细备注',
        hintText: '应用到本次录入的所有规格',
        alignLabelWithHint: true,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        counterText: '',
        contentPadding: EdgeInsets.fromLTRB(10, 10, 10, 6),
      ),
    ),
  );

  Widget _identity(StyleDetail style, Sku? active, bool wide) {
    final status = widget.direct
        ? StyleSaleState.read(style.saleStatus, style.isNew)
        : null;
    final colorCount = style.skus.map((s) => s.color).toSet().length;
    final sizeCount = style.skus.map((s) => s.size).toSet().length;
    final scale =
        MediaQuery.textScalerOf(context).scale(TabletUi.body) / TabletUi.body;
    final size = scale > 1.2 ? 48.0 : 68.0;
    final counts = Text(
      [
        '$colorCount 色',
        '$sizeCount 个尺码',
        if (status != null) status.label,
      ].join(' · '),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(color: salesMuted, fontSize: TabletUi.tableText),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        spacing: 12,
        children: [
          if (widget.photo != null) widget.photo!(style, size),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Flexible(
                      child: Tooltip(
                        message: style.code,
                        child: Text(
                          style.code,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: salesPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    if (!widget.direct) Flexible(child: counts),
                  ],
                ),
                Tooltip(
                  message: style.name,
                  child: Text(
                    style.name,
                    maxLines: widget.direct ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: TabletUi.workbenchTitle,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (widget.direct) counts,
              ],
            ),
          ),
          if (active != null)
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 2,
                children: [
                  Tooltip(
                    message: '${active.color} / ${active.size}',
                    child: Text(
                      '${active.color} / ${active.size}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: salesPrimary,
                        fontSize: TabletUi.title,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (wide)
                    OutlinedButton.icon(
                      icon: Icon(
                        _pad ? Icons.checklist : Icons.keyboard_outlined,
                      ),
                      label: Text(_pad ? '本款要求' : '数字键盘'),
                      style: OutlinedButton.styleFrom(
                        tapTargetSize: MaterialTapTargetSize.padded,
                      ),
                      onPressed: () {
                        if (_pad) {
                          closePad();
                          return;
                        }
                        _matrix.currentState?.focusActive();
                        _openPad();
                      },
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StyleSubtotals extends StatelessWidget {
  const _StyleSubtotals({required this.items});

  final List<({Sku sku, int quantity, String? price})> items;

  String _subtotal(String? price, int quantity) {
    final cents = salesCents(price);
    return formatSaleMoney(
      cents == null ? null : cents * BigInt.from(quantity),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      for (final (:sku, :quantity, :price) in items)
        Row(
          spacing: 8,
          children: [
            Expanded(flex: 3, child: Text('${sku.color} / ${sku.size}')),
            Text('$quantity 件'),
            Expanded(
              flex: 2,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  _subtotal(price, quantity),
                  style: const TextStyle(
                    color: salesPrimary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ],
        ),
    ],
  );
}

class _OrderStylePrice extends StatelessWidget {
  const _OrderStylePrice({
    required this.selector,
    required this.input,
    required this.price,
    required this.base,
    required this.hasAgreement,
    required this.typeAdjustment,
    required this.bySku,
    required this.onChanged,
  });

  final SalePriceInput input;
  final Widget? selector;
  final String? price, base;
  final bool hasAgreement;
  final BigInt? typeAdjustment;
  final bool bySku;
  final VoidCallback onChanged;
  static const _priceText = TextStyle(
    fontSize: 20,
    height: 1.2,
    color: salesPrimary,
    fontWeight: FontWeight.w700,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  Widget _typeAdjustmentTag(BigInt delta) {
    final money = formatSaleMoney(delta.abs());
    final label = '${delta.isNegative ? '优惠' : '加价'} $money';
    return Tooltip(
      message: '客户类型每件$label，已计入成交单价',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: delta.isNegative ? salesInfoSurface : salesOutgoingSurface,
          borderRadius: BorderRadius.circular(salesControlRadius),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: TabletUi.body,
            fontWeight: FontWeight.w600,
            color: delta.isNegative ? salesInfoInk : salesOutgoingInk,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }

  Widget _dealPrice() {
    final delta = typeAdjustment;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                bySku && input.byTarget ? '成交单价 · 本次同价' : '成交单价',
                style: const TextStyle(
                  fontSize: TabletUi.tableText,
                  color: salesPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(price == null ? '—' : '¥${displayDecimal(price)}', style: _priceText),
              Text(
                base == null
                    ? '未设置售价'
                    : '${hasAgreement ? '客户约定价' : '客户价'} ¥${displayDecimal(base)}',
                style: const TextStyle(
                  fontSize: TabletUi.tableText,
                  color: salesMuted,
                ),
              ),
            ],
          ),
          // Entering a replacement price bypasses the type adjustment.
          // The manual stepper only changes the final price.
          if (price != null &&
              !input.byTarget &&
              delta != null &&
              delta != BigInt.zero)
            _typeAdjustmentTag(delta),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SalesPanel(
    color: salesTint,
    padding: EdgeInsets.symmetric(
      horizontal: 16,
      vertical: selector == null ? 14 : 10,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: selector == null ? 6 : 4,
      children: [
        ?selector,
        Row(
          spacing: 8,
          children: [
            Expanded(
              flex: 4,
              child: Semantics(
                label: '默认单价，留空使用${hasAgreement ? '客户约定价' : '客户价'}',
                child: TextFormField(
                  key: const ValueKey('order-style-unit-price'),
                  controller: input.target,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  selectAllOnFocus: true,
                  style: _priceText,
                  decoration: InputDecoration(
                    hintText: input.byTarget
                        ? ''
                        : base == null
                        ? '—'
                        : '¥${displayDecimal(base)}',
                    labelText: '默认单价',
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    hintStyle: _priceText,
                    prefixText: input.byTarget ? '¥' : null,
                    prefixStyle: _priceText,
                    constraints: const BoxConstraints(minHeight: 48),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 9,
                    ),
                  ),
                  onChanged: (_) => onChanged(),
                ),
              ),
            ),
            Expanded(
              flex: (typeAdjustment?.sign ?? 0) == 0 ? 3 : 5,
              child: _dealPrice(),
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '手动调价',
              style: TextStyle(color: salesMuted, fontSize: TabletUi.tableText),
            ),
            Text(
              bySku && !input.byTarget ? '按规格定价' : '每次 1 元',
              style: const TextStyle(
                color: salesPrimary,
                fontSize: TabletUi.tableText,
              ),
            ),
          ],
        ),
        SaleAdjustmentStepper(
          input: input,
          fieldKey: const ValueKey('order-style-adjustment'),
          onChanged: onChanged,
        ),
      ],
    ),
  );
}

class _OrderStyleSummary extends StatelessWidget {
  const _OrderStyleSummary({
    required this.direct,
    required this.onMeasurements,
    required this.measurementsEdited,
    required this.count,
    required this.units,
    required this.amount,
    required this.message,
    required this.onCancel,
    required this.onConfirm,
  });
  final bool direct, measurementsEdited;
  final VoidCallback? onMeasurements;
  final int count, units;
  final String? amount, message;
  final VoidCallback onCancel;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final scale =
          MediaQuery.textScalerOf(context).scale(TabletUi.body) / TabletUi.body;
      return Container(
        decoration: const BoxDecoration(
          color: salesPaper,
          border: Border(top: BorderSide(color: salesLine)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Wrap(
                spacing: 14,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '$count 条规格',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '$units 件',
                    style: const TextStyle(
                      fontSize: TabletUi.title,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Text('本次金额', style: TextStyle(color: salesMuted)),
                  Text(
                    formatSaleMoney(salesCents(amount)),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: salesPrimary,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (message != null)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        message!,
                        style: const TextStyle(color: salesWarning),
                      ),
                    ),
                ],
              ),
            ),
            if (message == null && bounds.maxWidth >= 1040 * scale)
              Text(
                direct ? '仅加入现货草稿' : '仅加入订货草稿',
                style: const TextStyle(
                  color: salesMuted,
                  fontSize: TabletUi.tableText,
                ),
              ),
            if (onMeasurements != null && bounds.maxWidth >= 540 * scale)
              OutlinedButton.icon(
                icon: Icon(
                  measurementsEdited
                      ? Icons.check_circle_outline
                      : Icons.straighten_outlined,
                ),
                label: const Text('尺寸表'),
                style: OutlinedButton.styleFrom(
                  tapTargetSize: MaterialTapTargetSize.padded,
                ),
                onPressed: onMeasurements,
              )
            else if (onMeasurements != null)
              IconButton(
                tooltip: '尺寸表',
                icon: Icon(
                  measurementsEdited
                      ? Icons.check_circle_outline
                      : Icons.straighten_outlined,
                ),
                onPressed: onMeasurements,
              ),
            SaleToolbarScope(
              compact: false,
              paddedTargets: true,
              child: TabletAction('取消本款', onPressed: onCancel),
            ),
            TabletAction.documentSave(
              '确认本款',
              icon: Icons.arrow_forward,
              onPressed: onConfirm,
            ),
          ],
        ),
      );
    },
  );
}
