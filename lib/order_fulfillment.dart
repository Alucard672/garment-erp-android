import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart' as td;
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'display_decimal.dart';
import 'api.dart';
import 'customer_pricing.dart';
import 'dispatch_basket.dart';
import 'dispatch_sources.dart';
import 'dispatch_basket_page.dart';
import 'dispatch_workbench.dart';
import 'dispatch_quantity_pad.dart';
import 'document_share_image.dart';
import 'document_actions.dart';
import 'document_origin.dart';
import 'document_list_columns.dart';
import 'document_list_filters.dart';
import 'workspace_pages.dart' show OrderSummaryRow, showOrderDetails;
import 'customer_receipts.dart';
import 'generated/api_schema.dart';
import 'line_note.dart';
import 'posted_notes.dart';
import 'record_pages.dart';
import 'list_filter_fields.dart';
import 'sale_revision.dart';
import 'main.dart' show openSalesDocumentEdit, openSalesCopy;
import 'sales_amount.dart';
import 'order_deposit.dart';
import 'session_drafts.dart';
import 'sales_fields.dart';
import 'sales_theme.dart';
import 'tablet_filter_panel.dart';
import 'tablet_dialog.dart';
import 'search_picker.dart';
import 'shipment_settlement.dart';
import 'shipment_history.dart';
import 'order_shipment_edit.dart';
import 'label_requirement.dart';
import 'style_details.dart';

extension OrderQuantities on OrderRead {
  int get ordered =>
      orderedQuantity ?? lines.fold(0, (sum, line) => sum + line.quantity);
  int get sent => sentQuantity ?? lines.fold(0, (sum, line) => sum + line.sent);
  int get pending => isVoid == true ? 0 : ordered - sent;
  SalesDocumentStatus get fulfillmentStatus => isVoid == true
      ? SalesDocumentStatus.voided
      : pending == 0
      ? SalesDocumentStatus.fulfilled
      : sent == 0
      ? SalesDocumentStatus.waiting
      : SalesDocumentStatus.partial;
  String? get documentAmount =>
      totalAmount ??
      formatSalesDocumentAmount(
        lines.map(
          (line) => (unitPrice: line.unitPrice, quantity: line.quantity),
        ),
      );
}

Future<void> showShipmentDetails(
  BuildContext context,
  ShipmentRead shipment, {
  required ErpApi api,
  required String token,
  required LoginResult employee,
  bool expandInWorkspace = true,
  VoidCallback? onChanged,
}) {
  return showDetailSurface(
    context,
    expandInWorkspace: expandInWorkspace,
    buildDetail: (close) =>
        _RecordedSaleDetail(shipment, api, token, employee, onChanged, close),
  );
}

class _RecordedSaleDetail extends StatefulWidget {
  const _RecordedSaleDetail(
    this.item,
    this.api,
    this.token,
    this.employee,
    this.onChanged,
    this.close,
  );
  final VoidCallback close;
  final VoidCallback? onChanged;
  final LoginResult employee;
  final ShipmentRead item;
  final ErpApi api;
  final String token;
  @override
  State<_RecordedSaleDetail> createState() => _RecordedSaleDetailState();
}

class _RecordedSaleDetailState extends State<_RecordedSaleDetail> {
  late ShipmentRead shipment = widget.item;
  bool busy = false;

  Future<void> copySale() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final saved = await openSalesCopy(
        context,
        widget.api,
        widget.employee,
        sale: shipment,
      );
      if (mounted && saved == true) widget.onChanged?.call();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> editNotes() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final path = ApiPath.shipmentsRetrieve(shipment.id);
      final saved = await editPostedNotes(
        context,
        api: widget.api,
        token: widget.token,
        path: path,
        code: shipment.code,
        previousNotes: shipment.notes ?? '',
      );
      if (!saved || !mounted) return;
      widget.onChanged?.call();
      final updated = ShipmentRead.fromJson(
        await widget.api.documentRequest(widget.token, path),
      );
      if (mounted) setState(() => shipment = updated);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(requestFailure(error, '详情刷新失败，请重新打开单据。'))),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> change(bool disable) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      ShipmentRead? updated;
      if (disable) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (c) => TabletDialog(
            title: Text('停用 ${shipment.code}？'),
            content: const Text('将冲回这张销售单的库存、应收和实收。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('取消'),
              ),
              TabletAction(
                '确认停用',
                destructive: true,
                primary: true,
                onPressed: () => Navigator.pop(c, true),
              ),
            ],
          ),
        );
        if (ok != true || !mounted) return;
        updated = ShipmentRead.fromJson(
          await widget.api.documentRequest(
            widget.token,
            ApiPath.shipmentsDisableCreate(shipment.id),
            method: 'POST',
            body: {},
          ),
        );
      } else if (shipment.isDirect == false &&
          shipment.canEditOrderLines == true) {
        final order = await widget.api.order(widget.token, shipment.orderId!);
        if (!mounted) return;
        updated = await OrderShipmentEdit.open(
          context,
          api: widget.api,
          token: widget.token,
          sale: shipment,
          order: order,
        );
      } else {
        updated = await openSalesDocumentEdit<ShipmentRead>(
          context,
          widget.api,
          widget.employee,
          SalesDocumentEdit.sale(shipment),
        );
      }
      if (mounted && updated != null) {
        setState(() => shipment = updated!);
        widget.onChanged?.call();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(requestFailure(e, '操作结果未确认，请刷新重试。'))),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = widget.api, token = widget.token;
    final canEditSale =
        shipment.canEditOrderLines == true ||
        (shipment.canEdit ??
            (shipment.isDirect == true &&
                shipment.canEditNotes == true &&
                shipment.canCopy == true));
    final canEditNotes =
        shipment.canEditNotes == true && shipment.isVoid != true;
    final canEdit = canEditSale || canEditNotes;
    final hasDiscount = shipment.lines.any(
      (line) => line.discountPercent != null,
    );
    final settlement = <(String, String)>[
      if (shipment.paymentBreakdown case final breakdown?)
        for (final method in directSalePaymentMethods)
          if (breakdown.amountFor(method) case final amount?)
            (method.label, '¥${displayDecimal(amount)}'),
      if (shipment.paymentBreakdown == null && shipment.paymentMethod != null)
        ('付款方式', shipment.paymentMethod!.label),
      if ((salesCents(shipment.depositAppliedAmount) ?? BigInt.zero) >
          BigInt.zero) ...[
        ('实发货款', formatSaleMoney(salesCents(shipment.grossAmount))),
        ('定金抵扣', formatSaleMoney(salesCents(shipment.depositAppliedAmount))),
        if (shipment.grossAmount case final gross?)
          (
            '本单应收',
            formatSaleMoney(
              salesCents(gross)! - salesCents(shipment.depositAppliedAmount)!,
            ),
          ),
        if ((shipment.depositAllocations?.length ?? 0) > 1)
          for (final row in shipment.depositAllocations!)
            ('${row.orderCode} 抵扣', '¥${displayDecimal(row.amount)}'),
      ] else if (shipment.grossAmount case final gross?)
        ('本单应收', '¥${displayDecimal(gross)}'),
      if (shipment.paidAmount case final paid?) ('发货时实收', '¥${displayDecimal(paid)}'),
      if (shipment.outstandingAmount case final outstanding?)
        ('当前待收', '¥${displayDecimal(outstanding)}'),
      if (shipment.receivableAmount case final amount?) ('发货时欠款', '¥${displayDecimal(amount)}'),
    ];
    return DocumentDetailPage(
      title: '销售单 ${shipment.code}',
      close: widget.close,
      status: shipment.isVoid == true ? '已停用' : '已保存',
      modified: shipment.isModified == true,
      actions: DocumentDetailActions(
        destructive:
            shipment.isDirect == true &&
                shipment.canEditNotes == true &&
                shipment.isVoid != true
            ? TabletAction(
                '停用',
                destructive: true,
                onPressed: busy ? null : () => change(true),
              )
            : null,
        children: [
          TabletAction(
            '操作记录',
            icon: Icons.history,
            onPressed: () => showTabletPageDialog<void>(
              context,
              width: 740,
              height: 480,
              builder: (_) =>
                  ShipmentHistoryPage(api: api, token: token, sale: shipment),
            ),
          ),
          DocumentShareButton(
            api: api,
            token: token,
            document: shipment,
            onShared: widget.onChanged,
          ),
          if (shipment.canCopy == true)
            TabletAction('复制', onPressed: busy ? null : copySale),
          Tooltip(
            message: shipment.isVoid == true
                ? '已停用单据仅供查看'
                : !canEdit
                ? '当前账号没有编辑权限'
                : shipment.canEditOrderLines == true
                ? '编辑按订货发货明细'
                : canEditSale
                ? '编辑销售单明细和收款'
                : '编辑整单备注',
            child: TabletAction(
              canEditSale || shipment.isDirect == true && !canEditNotes
                  ? '编辑'
                  : '编辑备注',
              icon: Icons.edit_outlined,
              primary: true,
              onPressed: busy || !canEdit
                  ? null
                  : canEditSale
                  ? () => change(false)
                  : editNotes,
            ),
          ),
        ],
      ),
      children: [
        facts(
          [
            if (shipment.replacesCode?.isNotEmpty == true)
              ('原单', shipment.replacesCode!),
            if (shipment.isDirect == true) ('发货方式', '现货直发'),
            (shipment.isDirect == true ? '关联单号' : '原订货单', shipment.orderCode),
            (
              '客户',
              customerDocumentLabel(shipment.customerCode, shipment.customer),
            ),
            ('发货仓库', shipment.warehouseName),
            if (shipment.clerkName case final clerk? when clerk.isNotEmpty)
              ('店员', clerk),
            ('实发件数', '${shipment.quantity}'),
            ('发货日期', shipment.businessDate ?? displayDate(shipment.postedAt)),
            ('定标要求', shipment.labelRequirement ?? defaultLabelRequirement),
          ],
          maxColumns: 3,
          fullWidthField: ('整单备注', shipment.notes ?? ''),
        ),
        if (settlement.isNotEmpty) ...[
          const DetailSectionTitle('收付款'),
          facts(settlement, maxColumns: 4),
        ],
        DetailSectionTitle('色码明细', count: shipment.lines.length),
        PagedDocumentLines(
          lines: shipment.lines,
          builder: (visible) => SalesPanel(
            child: SalesGrid(
              dataRowColor: shipment.isVoid == true ? salesDisabledRow : null,
              alignEnd: hasDiscount ? const {3, 4, 5} : const {3, 4},
              columns: [
                (title: '图片', width: 70),
                (title: '款号', width: 130),
                (title: '颜色 / 尺码', width: 125),
                if (hasDiscount) (title: '折扣（%）', width: 85),
                (title: '成交单价', width: 92),
                (title: '实发', width: 80),
                (title: '明细备注', width: 145),
                if (shipment.isDirect == true) (title: '本款要求', width: 156),
                if (shipment.isCombined == true) (title: '原订货单', width: 144),
              ],
              rows: [
                for (final line in visible)
                  [
                    if (line.styleId case final id?)
                      StylePhoto(
                        api: api,
                        token: token,
                        id: id,
                        label: '${line.styleCode} 款式图',
                      )
                    else
                      const Text('—'),
                    Text(
                      line.specialName?.isNotEmpty == true
                          ? line.specialName!
                          : line.styleCode,
                    ),
                    Text(
                      line.specialName?.isNotEmpty == true
                          ? '特殊货品'
                          : '${line.color} / ${line.size}',
                    ),
                    if (hasDiscount)
                      SalesRecordText(displayDecimal(line.discountPercent ?? '100')),
                    Tooltip(
                      message:
                          pricingSnapshotLabel(
                            base: line.baseUnitPrice,
                            agreedPrice: line.agreedUnitPrice,
                            tagName: line.customerPricingTag,
                            customerAdjustment: line.customerPriceAdjustment,
                            manualAdjustment: line.unitPriceAdjustment,
                            enteredPrice: line.enteredUnitPrice,
                            promotion: line.usePromotionPrice == true,
                          ) ??
                          '',
                      child: SalesRecordText.currency(line.unitPrice),
                    ),
                    SalesRecordText('${line.quantity}'),
                    Text(line.notes ?? ''),
                    if (shipment.isDirect == true)
                      directSaleRequirements(shipment, line),
                    if (shipment.isCombined == true)
                      SalesRecordText(line.sourceOrderCode),
                  ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

Future<void> openOrderDispatch(
  BuildContext context,
  ErpApi api,
  LoginResult employee,
  VoidCallback onShipped, {
  bool showBasketInitially = false,
}) async {
  if (showBasketInitially) {
    final keepPicking = await showDispatchBasket(
      context,
      api: api,
      employee: employee,
      basket: DispatchBasket.forEmployee(api, employee),
      checkout: _dispatchCheckout(api, employee),
      customerCheckout: _customerCheckout(api, employee),
      onShipped: onShipped,
    );
    if (keepPicking != true || !context.mounted) return;
  }
  final dispatch = GlobalKey<_OrderDispatchPageState>();
  Widget page([VoidCallback? close]) => _OrderDispatchPage(
    key: dispatch,
    api: api,
    employee: employee,
    onShipped: onShipped,
    onClose: close,
  );

  final workspace = WorkspaceDetails.maybeOf(context);
  if (workspace != null) {
    await workspace.openEditor<void>(
      (close) => page(() => close(null)),
      confirmExit: () async => true,
      onBack: () => dispatch.currentState?._back(),
    );
  } else {
    await Navigator.of(
      context,
      rootNavigator: true,
    ).push<void>(MaterialPageRoute(builder: (_) => page()));
  }
}

DispatchCheckout _dispatchCheckout(ErpApi api, LoginResult employee) =>
    (context, orderId, quantities) async {
      final basket = DispatchBasket.forEmployee(api, employee);
      final customerId =
          basket.items[quantities.keys.firstOrNull]?.line.customerId;
      if (customerId == null) throw const ApiFailure(400, '请重新核对配货列表。');
      return _customerCheckout(api, employee)(context, customerId, {
        orderId: quantities,
      });
    };

DispatchCustomerCheckout _customerCheckout(ErpApi api, LoginResult employee) =>
    (context, customerId, picks) async {
      final sources = await DispatchSources.load(
        api,
        employee,
        customerId,
        picks,
      );
      if (!context.mounted) return null;
      return _openShipmentPage(
        context,
        api,
        employee,
        sources.orders.first,
        sources.quantities,
        sources.combined ? sources.orders : null,
      );
    };

/// Open the original order, preserving any previous uncertain checkout.
Future<bool?> shipHomeOrder(
  BuildContext context,
  ErpApi api,
  LoginResult employee,
  OrderRead order,
) async {
  final pending = await DispatchSources.pendingForOrder(api, employee, order);
  if (!context.mounted) return null;
  return _openShipmentPage(
    context,
    api,
    employee,
    pending?.orders.first ?? order,
    pending?.quantities,
    pending?.orders,
  );
}

Future<bool?> _openShipmentPage(
  BuildContext context,
  ErpApi api,
  LoginResult employee,
  OrderRead order, [
  Map<int, int>? quantities,
  List<OrderRead>? sources,
]) {
  final shipment = GlobalKey<_ShipmentDetailState>();
  Widget page(ValueChanged<bool?> close, {required bool embedded}) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: _ShipmentDetail(
          key: shipment,
          order: order,
          api: api,
          employee: employee,
          initialQuantities: quantities,
          sources: sources,
          embedded: embedded,
          onBack: () => close(null),
          onShipped: (_) => close(true),
        ),
      ),
    ),
  );

  final workspace = WorkspaceDetails.maybeOf(context);
  if (workspace != null) {
    return workspace.openEditor<bool>(
      (close) => page(close, embedded: true),
      confirmExit: () async =>
          await shipment.currentState?.allowLeave() ?? true,
    );
  }

  return Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (routeContext) => page(
        (result) => Navigator.pop(routeContext, result),
        embedded: false,
      ),
    ),
  );
}

class _OrderDispatchPage extends StatefulWidget {
  const _OrderDispatchPage({
    super.key,
    required this.api,
    required this.employee,
    required this.onShipped,
    this.onClose,
  });

  final VoidCallback? onClose;
  final ErpApi api;
  final LoginResult employee;
  final VoidCallback onShipped;

  @override
  State<_OrderDispatchPage> createState() => _OrderDispatchPageState();
}

class _OrderDispatchPageState extends State<_OrderDispatchPage> {
  bool _pendingOnly = false;
  bool _ordersOpened = false;
  bool _byOrder = false;
  int _listRevision = 0;
  var _dispatch = GlobalKey<DispatchWorkbenchState>();
  OrderRead? _selected;
  String get _token => widget.employee.token;

  void _shipped() {
    if (!mounted) return;
    setState(() => _listRevision++);
    widget.onShipped();
  }

  void _back() {
    if (widget.onClose case final close?) {
      if (!_byOrder && _dispatch.currentState?.backToGroups() == true) return;
      close();
    } else {
      Navigator.maybePop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TabletEscapeScope(
      onEscape: _back,
      child: Scaffold(
        appBar: _selected != null
            ? null
            : AppBar(
                leading: TabletBackButton(onPressed: _back),
                title: const Text('订货发货'),
                actions: [
                  TextButton(
                    onPressed: () => setState(() {
                      _byOrder = !_byOrder;
                      if (_byOrder) _ordersOpened = true;
                    }),
                    child: Text(_byOrder ? '汇总配货' : '按单查询'),
                  ),
                  if (_byOrder)
                    TabletAction(
                      '配货列表',
                      icon: Icons.inventory_2_outlined,
                      onPressed: () =>
                          showDispatchBasket(
                            context,
                            api: widget.api,
                            employee: widget.employee,
                            basket: DispatchBasket.forEmployee(
                              widget.api,
                              widget.employee,
                            ),
                            customerCheckout: _customerCheckout(
                              widget.api,
                              widget.employee,
                            ),
                            checkout: _dispatchCheckout(
                              widget.api,
                              widget.employee,
                            ),
                            onShipped: _shipped,
                          ).then((keepPicking) {
                            if (mounted && keepPicking == true) {
                              setState(() => _byOrder = false);
                            }
                          }),
                    ),
                  const SizedBox(width: 6),
                  TabletAction('选订货单', onPressed: _chooseOrder),
                  const SizedBox(width: 6),
                ],
              ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: IndexedStack(
              index: _selected != null
                  ? 2
                  : _byOrder
                  ? 1
                  : 0,
              sizing: StackFit.expand,
              children: [
                DispatchWorkbench(
                  key: _dispatch,
                  embedded: widget.onClose != null,
                  api: widget.api,
                  employee: widget.employee,
                  active: !_byOrder && _selected == null,
                  onShipped: _shipped,
                  checkout: _dispatchCheckout(widget.api, widget.employee),
                  customerCheckout: _customerCheckout(
                    widget.api,
                    widget.employee,
                  ),
                ),
                if (_ordersOpened) _orders() else const SizedBox.shrink(),
                if (_selected case final order?)
                  _ShipmentDetail(
                    api: widget.api,
                    employee: widget.employee,
                    order: order,
                    onBack: () => setState(() => _selected = null),
                    onShipped: (_) {
                      setState(() {
                        _selected = null;
                        _dispatch = GlobalKey<DispatchWorkbenchState>();
                      });
                      _shipped();
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseOrder() async {
    final order = await showDialog<OrderRead>(
      context: context,
      builder: (_) => SearchPicker<OrderRead>(
        title: '选择待发订货单',
        hint: '客户 / 订单号 / 款号',
        empty: '暂无待发订货单，请先在客户订单中保存订单。',
        label: (item) => item.code,
        code: (item) => '${item.customerName} · 待发 ${item.pending} 件',
        load: (query, page) async {
          final result = await _loadOrders(query, page, pendingOnly: true);
          return (
            items: result.items.where((o) => o.isVoid != true).toList(),
            hasNext: result.hasNext,
          );
        },
      ),
    );
    if (mounted && order != null) await _openSourceOrder(order, ship: true);
  }

  Future<RecordPageData<OrderRead>> _loadOrders(
    String query,
    int page, {
    required bool pendingOnly,
  }) => widget.api.documentSummaries(
    token: _token,
    path: ApiPath.ordersList,
    decode: OrderRead.fromJson,
    search: query,
    page: page,
    query: {'pending': '$pendingOnly'},
  );

  Future<void> _openSourceOrder(OrderRead item, {bool ship = false}) async {
    try {
      final order = OrderRead.fromJson(
        await widget.api.documentRequest(
          _token,
          ApiPath.ordersRetrieve(item.id),
        ),
      );
      if (!mounted) return;
      if (ship) {
        final pending = await DispatchSources.pendingForOrder(
          widget.api,
          widget.employee,
          order,
        );
        if (!mounted) return;
        if (widget.onClose == null && pending == null) {
          setState(() => _selected = order);
          return;
        }
        final shipped = await _openShipmentPage(
          context,
          widget.api,
          widget.employee,
          pending?.orders.first ?? order,
          pending?.quantities,
          pending?.orders,
        );
        if (shipped == true && mounted) {
          setState(() => _dispatch = GlobalKey<DispatchWorkbenchState>());
          _shipped();
        }
      } else {
        await showOrderDetails(context, order, api: widget.api, token: _token);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(requestFailure(error, '订货单加载失败，请重试。'))),
        );
      }
    }
  }

  Widget _orderActions(OrderRead order) => DocumentActions(
    key: ValueKey(order.code),
    source: DocumentOrigin.order(order),
    api: widget.api,
    employee: widget.employee,
    primaryAction: SalesRecordAction(
      primary: order.pending > 0,
      onPressed: () => _openSourceOrder(order, ship: order.pending > 0),
      label: order.pending > 0 ? '开单发货' : '查看订单',
    ),
  );

  Widget _orders() => RecordList<OrderRead>(
    active: _byOrder && _selected == null,
    filterRevision: _listRevision,
    title: _pendingOnly ? '待发订货单' : '订货单列表',
    showFiltersInitially: true,
    showSequence: true,
    documentLines: orderDocumentLines,
    onOpen: _openSourceOrder,
    summaryOnNarrowScreens: true,
    summaryRow: (order) => OrderSummaryRow(
      key: ValueKey(order.id),
      order: order,
      actions: _orderActions(order),
      onOpen: () => _openSourceOrder(order),
    ),
    inlineCount: true,
    hint: '客户 / 订单号 / 款号',
    empty: _pendingOnly ? '暂无待发订单。请先在客户订单中保存订单。' : '暂无已确认订货单。',
    compact: true,
    alignEnd: const {4, 5, 6, 7},
    rowColor: (order) => order.fulfillmentStatus.surface,
    legend: OrderStatusLegend(pendingOnly: _pendingOnly),
    salesSource: SalesListSource(
      api: widget.api,
      token: _token,
      path: ApiPath.ordersList,
      decode: OrderRead.fromJson,
      dateLabel: '订货日期',
      showOrderStatus: true,
      pendingOnly: _pendingOnly,
    ),
    filters: ListFilterSelect<bool>(
      label: '订单范围',
      value: _pendingOnly,
      valueText: _pendingOnly ? '待发订单' : '全部订单',
      options: const {true: '待发订单', false: '全部订单'},
      onSelected: (pending) => setState(() => _pendingOnly = pending),
    ),
    columns: const [
      (title: '批次', width: 136),
      (title: '订货日期', width: 88),
      (title: '客户', width: 83),
      (title: '交货日期', width: 82),
      (title: '订货数', width: 52),
      (title: '已发数', width: 52),
      (title: '待发数', width: 52),
      (title: '订货金额', width: 80),
      (title: '店员', width: 55),
      (title: '付款方式', width: 64),
      (title: '状态', width: 72),
      (title: '操作', width: 82),
    ],
    cells: (order) => [
      documentNumber(DocumentOrigin.order(order)),
      SalesRecordText(displayDate(order.confirmedAt)),
      SalesRecordText(
        customerDocumentLabel(order.customerCode, order.customerName),
      ),
      SalesRecordText(
        order.multipleDueDates == true
            ? '分款交期'
            : order.summaryDueDate ?? order.dueDate,
        emptyText: '',
      ),
      SalesRecordText('${order.ordered}'),
      SalesRecordText('${order.sent}'),
      SalesRecordText('${order.pending}'),
      SalesRecordText.currency(order.documentAmount),
      SalesRecordText(order.clerkName),
      SalesRecordText(order.paymentMethod?.label),
      SalesStatusLabel(order.fulfillmentStatus),
      _orderActions(order),
    ],
    footer: (orders) => Container(
      alignment: Alignment.centerRight,
      decoration: const BoxDecoration(
        color: salesTableHeader,
        border: Border(top: BorderSide(color: salesLine)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Text(
        '本页 ${orders.length} 单　　订货 ${orders.fold(0, (sum, item) => sum + item.ordered)}'
        '　　已发 ${orders.fold(0, (sum, item) => sum + item.sent)}'
        '　　待发 ${orders.fold(0, (sum, item) => sum + item.pending)}',
        textAlign: TextAlign.end,
        style: const TextStyle(color: salesMuted, fontSize: TabletUi.tableText),
      ),
    ),
  );
}

class OrderFulfillment extends StatefulWidget {
  const OrderFulfillment({
    super.key,
    required this.api,
    required this.employee,
    this.onOpenDirectShipment,
    this.refreshRevision = 0,
  });

  final ErpApi api;
  final LoginResult employee;
  final VoidCallback? onOpenDirectShipment;
  final int refreshRevision;

  @override
  State<OrderFulfillment> createState() => OrderFulfillmentState();
}

class OrderFulfillmentState extends State<OrderFulfillment> {
  String get _token => widget.employee.token;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: pageInsets, child: _shipments());

  int _listRevision = 0;
  Future<void> _showShipment(ShipmentRead item) async {
    try {
      final shipment = ShipmentRead.fromJson(
        await widget.api.documentRequest(
          _token,
          ApiPath.shipmentsRetrieve(item.id),
        ),
      );
      if (!mounted) return;
      await showShipmentDetails(
        context,
        shipment,
        api: widget.api,
        token: _token,
        employee: widget.employee,
        onChanged: () {
          if (mounted) setState(() => _listRevision++);
        },
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(requestFailure(error, '单据详情加载失败，请重试。'))),
        );
      }
    }
  }

  Widget _shipmentActions(ShipmentRead shipment) => PostedDocumentActions(
    api: widget.api,
    token: _token,
    code: shipment.code,
    path: ApiPath.shipmentsRetrieve(shipment.id),
    previousNotes: shipment.notes,
    canEdit: shipment.canEditNotes,
    onPressed: () => _showShipment(shipment),
  );

  String? _shipmentAmount(ShipmentRead shipment) =>
      shipment.grossAmount ??
      formatSalesDocumentAmount(
        shipment.lines.map(
          (line) => (unitPrice: line.unitPrice, quantity: line.quantity),
        ),
      );

  Widget _shipments() => RecordList<ShipmentRead>(
    title: '发货单列表',
    filterRevision: _listRevision + widget.refreshRevision,
    onOpen: _showShipment,
    documentKind: DocumentListKind.sale,
    action: TabletAction(
      '开单',
      primary: true,
      icon: Icons.add,
      onPressed: widget.onOpenDirectShipment,
    ),
    detailTable: shipmentDetailColumns(
      (styleId, code) => styleId == null
          ? const SizedBox.shrink()
          : StylePhoto(
              api: widget.api,
              token: _token,
              id: styleId,
              label: '$code 款式图',
              size: 34,
            ),
    ),
    inlineCount: true,
    hint: '发货单号 / 订货单号 / 客户 / 款号',
    empty: '暂无销售单。',
    compact: true,
    alignEnd: const {5, 6, 7, 8, 9},
    rowColor: (_) => SalesDocumentStatus.posted.surface,
    salesSource: SalesListSource(
      api: widget.api,
      token: _token,
      path: ApiPath.shipmentsList,
      decode: ShipmentRead.fromJson,
      dateLabel: '发货日期',
    ),
    columns: const [
      (title: '批次', width: 140),
      (title: '发货仓库', width: 114),
      (title: '日期', width: 98),
      (title: '客户', width: 108),
      (title: '店员', width: 86),
      (title: '数量', width: 60),
      (title: '金额', width: 90),
      (title: '实收', width: 90),
      (title: '未结', width: 90),
      (title: '核销', width: 90),
      (title: '付款方式', width: 86),
      (title: '单据状态', width: 94),
      (title: '订货号', width: 138),
      (title: '整单备注', width: 152),
      (title: '操作', width: 80),
    ],
    cells: (shipment) => [
      InkWell(
        onTap: () => _showShipment(shipment),
        child: SalesRecordText(shipment.code, emphasized: true),
      ),
      SalesRecordText(shipment.warehouseName),
      SalesRecordText(shipment.businessDate ?? displayDate(shipment.postedAt)),
      SalesRecordText(
        customerDocumentLabel(shipment.customerCode, shipment.customer),
      ),
      SalesRecordText(shipment.clerkName),
      SalesRecordText('${shipment.quantity}'),
      SalesRecordText.currency(_shipmentAmount(shipment)),
      SalesRecordText.currency(shipment.paidAmount),
      SalesRecordText.currency(shipment.outstandingAmount),
      SalesRecordText.currency(shipment.settledAmount),
      SalesRecordText(
        shipment.paymentMethod?.label ??
            (shipment.paymentBreakdown == null ? null : '组合收款'),
      ),
      DocumentStatusTag(
        shipment.isVoid == true
            ? '已停用'
            : shipment.isModified == true
            ? '已修改'
            : '已保存',
      ),
      SalesRecordText(shipment.isDirect == true ? '现货直发' : shipment.orderCode),
      SalesRecordText(shipment.notes),
      _shipmentActions(shipment),
    ],
  );
}

class _QuantityStatus extends StatelessWidget {
  const _QuantityStatus(this.quantity);

  final int quantity;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: quantity > 0 ? salesWarningSurface : salesTint,
      borderRadius: BorderRadius.circular(salesControlRadius),
    ),
    child: Text(
      '待发 $quantity 件',
      style: TextStyle(
        fontSize: TabletUi.tableText,
        color: quantity > 0 ? salesWarning : salesPrimary,
      ),
    ),
  );
}

class _ShipmentDetail extends StatefulWidget {
  const _ShipmentDetail({
    super.key,
    this.embedded = false,
    required this.order,
    required this.api,
    required this.employee,
    required this.onBack,
    this.initialQuantities,
    this.sources,
    this.onShipped,
  });
  final bool embedded;
  final Map<int, int>? initialQuantities;
  final List<OrderRead>? sources;
  final ValueChanged<List<ShipmentItemWrite>>? onShipped;
  final OrderRead order;
  final ErpApi api;
  final LoginResult employee;
  final VoidCallback onBack;

  @override
  State<_ShipmentDetail> createState() => _ShipmentDetailState();
}

class _ShipmentDetailState extends State<_ShipmentDetail> {
  final _preferences = SharedPreferencesAsync();
  final _scroll = ScrollController(keepScrollOffset: false);
  late final Map<int, TextEditingController> _qty;
  final _stock = <int, int>{};
  final _nodes = <int, FocusNode>{};
  OrderLineRead? _active;
  final _lineNotes = <int, String>{};
  String _notes = '';
  String? _labelRequirement;
  late WarehouseRead? _warehouse = widget.employee.defaultWarehouse;
  bool _canAssignWarehouse = false;
  late final Map<int, int?> _pickVersions;
  StaffRead? _clerk;
  ShipmentWrite? _pending;
  bool? _pendingFromBasket;
  bool _readFailed = false;
  bool _reviewingPrevious = false;

  late final _orders = widget.sources ?? [widget.order];
  late final _allLines = _orders.expand((order) => order.lines).toList();
  late final _sourceCodes = {
    for (final order in _orders)
      for (final line in order.lines) line.id: order.code,
  };
  bool get _combined => widget.sources != null;

  Map<int, int> _shippedPerOrder(ShipmentWrite request) {
    final sent = {
      for (final item in request.lines) item.orderLineId: item.quantity,
    };
    return {
      for (final order in _orders)
        if (order.lines.any((line) => sent.containsKey(line.id)))
          order.id: order.lines.fold<int>(
            0,
            (sum, line) => sum + (sent[line.id] ?? 0),
          ),
    };
  }

  int get _totalPending => _orders.fold(0, (sum, order) => sum + order.pending);
  PaymentMethod? get _defaultPayment =>
      _combined || hasRecordedDeposit(widget.order)
      ? PaymentMethod.unpaid
      : widget.order.paymentMethod;
  String? get _defaultLabel =>
      _orders.every((o) => o.labelRequirement == widget.order.labelRequirement)
      ? widget.order.labelRequirement
      : defaultLabelRequirement;

  Iterable<OrderLineRead> get _lines {
    final selection = widget.initialQuantities;
    if (selection == null) return _allLines;
    final ids = _pending?.lines.map((line) => line.orderLineId).toSet();
    return _allLines.where(
      (line) => ids?.contains(line.id) ?? selection.containsKey(line.id),
    );
  }

  final _paid = ValueNotifier('');
  late final Listenable _summaryChanges;
  PaymentMethod? _paymentMethod;
  bool _loading = true;
  bool _posting = false;
  bool _confirmingBack = false;
  bool _restoredEntry = false;
  VoidCallback? _unregisterDraft;
  String? _error;
  String? _inventoryError;

  String get _token => widget.employee.token;
  String get _key => _combined
      ? combinedShipmentKey(
          widget.api,
          widget.employee,
          widget.order.customerId!,
        )
      : shipmentStorageKey(widget.api, widget.employee, widget.order.id);

  String get _entryKey =>
      widget.initialQuantities == null ? '$_key.entry' : '$_key.pick-entry';

  @override
  void initState() {
    super.initState();
    _pickVersions = {
      if (widget.initialQuantities != null)
        for (final entry in DispatchBasket.forEmployee(
          widget.api,
          widget.employee,
        ).items.entries)
          entry.key: entry.value.line.pickId,
    };
    _paymentMethod = _defaultPayment;
    _labelRequirement = _defaultLabel;
    _qty = {
      for (final line in _allLines) line.id: TextEditingController(text: '0'),
    };
    _summaryChanges = Listenable.merge([_paid, ..._qty.values]);
    _unregisterDraft = SessionDraftHost.register(context, _keepEntryOnExpiry);
    _restore();
  }

  Future<void> _restore() async {
    try {
      final saved = await _preferences.getString(_key);
      if (saved != null && mounted) {
        final data = jsonDecode(saved) as Map<String, dynamic>;
        final pending = ShipmentWrite.fromJson(data);
        _pendingFromBasket = data['basket_checkout'] as bool?;
        final picks = widget.initialQuantities;
        if (picks != null &&
            (_pendingFromBasket != true ||
                pending.lines.any(
                  (line) => line.quantity > (picks[line.orderLineId] ?? 0),
                ))) {
          // Older builds stored ordinary and basket requests under the same key.
          // Never replace an uncertain request or reuse it as the current pick.
          final review = await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (dialog) => TabletDialog(
              title: const Text('上次发货待确认'),
              content: Text(
                '${_combined ? widget.order.customerName : widget.order.code} 有尚未确认结果的发货请求。可单独核对原请求，再继续本次配货。',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialog, false),
                  child: const Text('返回配货列表'),
                ),
                TabletAction(
                  '核对上次请求',
                  primary: true,
                  onPressed: () => Navigator.pop(dialog, true),
                ),
              ],
            ),
          );
          if (!mounted) return;
          if (review != true) {
            widget.onBack();
            return;
          }
          _reviewingPrevious = true;
        }
        setState(() {
          _pending = pending;
          _notes = pending.notes ?? '';
          _labelRequirement = pending.labelRequirement ?? _defaultLabel;
          _paid.value = pending.paidAmount ?? '';
          _paymentMethod = pending.paymentMethod ?? _defaultPayment;
          for (final line in pending.lines) {
            _lineNotes[line.orderLineId] = line.notes ?? '';
            _qty[line.orderLineId]?.text = '${line.quantity}';
          }
        });
      } else if (mounted) {
        final kept = await _preferences.getString(_entryKey);
        final data = kept == null
            ? null
            : jsonDecode(kept) as Map<String, dynamic>;
        var useDraft = data != null;
        final picks = widget.initialQuantities;
        if (data != null && picks != null) {
          // Keep a draft only while its positive quantities still fit the pick.
          final quantities = data['quantities'] as Map<String, dynamic>;
          useDraft = quantities.entries.every((entry) {
            final quantity = int.tryParse(entry.value as String) ?? 0;
            return quantity <= (picks[int.parse(entry.key)] ?? 0);
          });
        }
        if (useDraft && picks != null && mounted) {
          useDraft =
              await showDialog<bool>(
                context: context,
                barrierDismissible: false,
                builder: (c) => TabletDialog(
                  title: const Text('这张订货单有配货草稿'),
                  content: const Text('选择本次要核对并发出的数量。'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('继续草稿'),
                    ),
                    TabletAction(
                      '按本次配货',
                      primary: true,
                      onPressed: () => Navigator.pop(c, false),
                    ),
                  ],
                ),
              ) ==
              true;
        }
        if (useDraft && data != null && mounted) {
          setState(() {
            _restoredEntry = true;
            _clerk = data['clerk'] == null
                ? null
                : StaffRead.fromJson(data['clerk'] as Map<String, dynamic>);
            _paid.value = data['paid'] as String;
            _paymentMethod = PaymentMethod.fromCode(
              data['payment_method'] as String?,
            );
            _notes = data['notes'] as String;
            _labelRequirement =
                data['label_requirement'] as String? ?? _defaultLabel;
            for (final entry
                in (data['quantities'] as Map<String, dynamic>).entries) {
              _qty[int.parse(entry.key)]?.text = entry.value as String;
            }
            for (final entry
                in (data['line_notes'] as Map<String, dynamic>).entries) {
              _lineNotes[int.parse(entry.key)] = entry.value as String;
            }
          });
        } else if (mounted && widget.initialQuantities != null) {
          for (final line in _lines) {
            _qty[line.id]!.text = '${_max(line)}';
          }
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _readFailed = true;
          _error = '无法读取上次发货请求，请返回后重试。';
        });
      }
    }
    if (!mounted) return;
    if (_pending == null &&
        _totalPending > 0 &&
        _warehouse == null &&
        !_readFailed) {
      await _refreshWarehouse();
    } else if (_pending == null && _totalPending > 0 && _warehouse != null) {
      await _readAvailability();
    } else {
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _unregisterDraft?.call();
    for (final node in _nodes.values) {
      node.dispose();
    }
    _paid.dispose();
    _scroll.dispose();
    for (final controller in _qty.values) {
      controller.dispose();
    }
    super.dispose();
  }

  int _quantity(int id) => int.tryParse(_qty[id]!.text) ?? 0;
  String? get _merchandise => formatSalesDocumentAmount([
    for (final line in _lines)
      if (_quantity(line.id) > 0)
        (unitPrice: line.unitPrice, quantity: _quantity(line.id)),
  ]);
  BigInt? get _depositApplied {
    if (_pending != null) {
      return salesCents(_pending!.expectedDepositAppliedAmount) ?? BigInt.zero;
    }
    return previewDepositOffset(
      _orders,
      (id) => _qty.containsKey(id) ? _quantity(id) : 0,
    );
  }

  String? get _amount {
    final gross = signedSalesCents(_merchandise);
    final applied = _depositApplied;
    if (gross == null || applied == null) return null;
    return salesCentsText(gross - applied);
  }

  int _max(OrderLineRead line) {
    final remaining = line.quantity - line.sent;
    final picks = widget.initialQuantities;
    return picks == null ? remaining : math.min(remaining, picks[line.id] ?? 0);
  }

  bool get _canEdit =>
      !_loading && !_posting && !_readFailed && _pending == null;
  bool get _editable => _canEdit && _warehouse != null;
  String get _clerkLabel {
    if (_clerk case final clerk?) {
      return clerk.name.isEmpty ? clerk.username : clerk.name;
    }
    if (_pending?.clerkId case final id?) return '员工 #$id';
    return '默认当前操作员';
  }

  bool get _hasEntry =>
      _qty.keys.any((id) => _quantity(id) > 0) ||
      _notes.trim().isNotEmpty ||
      _lineNotes.values.any((note) => note.trim().isNotEmpty) ||
      _clerk != null ||
      _paid.value.trim().isNotEmpty ||
      _paymentMethod != _defaultPayment ||
      _labelRequirement != _defaultLabel;

  Future<void> _keepEntry() => _preferences.setString(
    _entryKey,
    jsonEncode({
      'clerk': _clerk?.toJson(),
      'paid': _paid.value,
      'payment_method': _paymentMethod?.code,
      'notes': _notes,
      'label_requirement': _labelRequirement,
      'quantities': _qty.map((id, value) => MapEntry('$id', value.text)),
      'line_notes': _lineNotes.map((id, value) => MapEntry('$id', value)),
    }),
  );

  Future<void> _keepEntryOnExpiry() async {
    if (_canEdit && _hasEntry) await _keepEntry();
  }

  Future<bool> allowLeave() async {
    if (_posting || _confirmingBack) return false;
    final hasEntry = _hasEntry;
    if (_pending != null || (!hasEntry && !_restoredEntry)) return true;
    _confirmingBack = true;
    try {
      final clear = hasEntry ? await confirmClearDocument(context) : true;
      if (!mounted || clear == null) return false;
      if (clear) {
        await _preferences.remove(_entryKey);
      } else {
        await _keepEntry();
      }
      return true;
    } catch (_) {
      if (mounted) setState(() => _error = '无法处理单据录入内容，请重试。');
      return false;
    } finally {
      _confirmingBack = false;
    }
  }

  Future<void> _leave() async {
    if (await allowLeave() && mounted) widget.onBack();
  }

  Future<void> _chooseClerk() async {
    final clerk = await showDialog<StaffRead>(
      context: context,
      builder: (_) => SearchPicker<StaffRead>(
        title: '选择店员',
        hint: '搜索姓名或员工账号',
        label: (item) => item.name.isEmpty ? item.username : item.name,
        code: (item) => item.username,
        load: (query, page) async {
          final result = await widget.api.clerks(_token, query, page);
          return (items: result.results, hasNext: result.next != null);
        },
      ),
    );
    if (mounted && clerk != null) setState(() => _clerk = clerk);
  }

  Future<void> _refreshWarehouse({bool allowSetup = false}) async {
    if (_posting || _pending != null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final current = await widget.api.dispatchWarehouse(_token);
      if (!mounted) return;
      _canAssignWarehouse = current.canChangeDefaultWarehouse;
      _warehouse = current.defaultWarehouse;
      _stock.clear();
      if (allowSetup && _warehouse == null && _canAssignWarehouse) {
        final choice = await showDialog<WarehouseRead>(
          context: context,
          builder: (_) => SearchPicker<WarehouseRead>(
            title: '设置我的默认发货仓库',
            hint: '搜索仓库编号或名称',
            label: (item) => item.name,
            code: (item) => item.code,
            load: (query, page) async {
              final result = await widget.api.list(
                token: _token,
                path: ApiPath.warehousesList,
                decode: WarehouseRead.fromJson,
                search: query,
                page: page,
              );
              return (
                items: result.items.where((w) => w.active != false).toList(),
                hasNext: result.hasNext,
              );
            },
          ),
        );
        if (!mounted || choice == null) return;
        final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => TabletDialog(
            title: const Text('设置默认发货仓库'),
            content: Text(
              '将「${choice.name}」设为当前员工 ${widget.employee.username} 的默认发货仓库？',
            ),
            actions: [
              TabletAction('取消', onPressed: () => Navigator.pop(ctx, false)),
              TabletAction(
                '确认设置',
                primary: true,
                onPressed: () => Navigator.pop(ctx, true),
              ),
            ],
          ),
        );
        if (!mounted || confirm != true) return;
        _warehouse = await widget.api.assignDispatchWarehouse(
          widget.employee,
          choice.id,
        );
      }
      if (mounted && _warehouse != null) await _readAvailability();
    } catch (error) {
      if (mounted) {
        setState(() => _error = requestFailure(error, '读取默认发货仓库失败，请点仓库重试。'));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _readAvailability() async {
    final warehouse = _warehouse;
    if (warehouse == null) return;
    setState(() {
      _loading = true;
      _inventoryError = null;
    });
    try {
      final stock = <int, int>{};
      for (var i = 0; i < _orders.length; i += 4) {
        final available = await Future.wait([
          for (final order in _orders.skip(i).take(4))
            widget.api.availability(_token, order.id, warehouse.id),
        ]);
        if (!mounted) return;
        for (final data in available) {
          for (final line in data.lines) {
            stock[line.orderLineId] = line.available;
          }
        }
      }
      setState(() {
        _stock
          ..clear()
          ..addAll(stock);
      });
    } catch (error) {
      if (mounted) {
        setState(() => _inventoryError = requestFailure(error, '库存查询失败，请重试。'));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickLabelRequirement() async {
    final value = await chooseLabelRequirement(
      context,
      api: widget.api,
      token: _token,
      selected: _labelRequirement ?? defaultLabelRequirement,
    );
    if (mounted && value != null) setState(() => _labelRequirement = value);
  }

  Future<void> _post() async {
    final request =
        _pending ??
        ShipmentWrite(
          expectedDepositAppliedAmount: _orders.any(hasRecordedDeposit)
              ? salesCentsText(_depositApplied!)
              : null,
          warehouseId: _warehouse!.id,
          useDefaultWarehouse: true,
          clerkId: _clerk?.id,
          paidAmount: salesCentsText(
            shipmentPaidCents(_paid.value, _amount, _paymentMethod)!,
          ),
          paymentMethod: _paymentMethod,
          notes: _notes.trim(),
          labelRequirement: _labelRequirement,
          requestKey: newRequestKey(),
          lines: [
            for (final line in _lines)
              if (_quantity(line.id) > 0)
                ShipmentItemWrite(
                  orderLineId: line.id,
                  pickId: _pickVersions[line.id],
                  quantity: _quantity(line.id),
                  notes: _lineNotes[line.id],
                ),
          ],
        );
    if (_pending == null) {
      if (_combined && request.lines.length > 250) {
        setState(() => _error = '一次最多发货 250 行，请减少本次实发明细。');
        return;
      }
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => TabletDialog(
          title: const Text('确认本次发货'),
          content: _shipmentReview(request),
          actions: [
            TabletAction('返回修改', onPressed: () => Navigator.pop(dialog, false)),
            TabletAction(
              '确认发货',
              primary: true,
              onPressed: () => Navigator.pop(dialog, true),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }
    setState(() {
      _posting = true;
      _active = null;
      if (_pending == null) {
        _pendingFromBasket = widget.initialQuantities != null;
      }
      _error = null;
      _pending = request;
    });
    final visibleIndices = {
      for (final (index, line) in _lines.indexed) line.id: index,
    };
    final linePositions = [
      for (final line in request.lines) visibleIndices[line.orderLineId],
    ];
    try {
      await _preferences.setString(
        _key,
        jsonEncode({
          ...request.toJson(),
          if (_combined) ...{
            'customer_id': widget.order.customerId,
            'source_orders': _shippedPerOrder(request).keys.toList(),
          },
          if (_pendingFromBasket != null) 'basket_checkout': _pendingFromBasket,
        }),
      );
      final posted = _combined
          ? await widget.api.shipCombined(
              _token,
              widget.order.customerId!,
              request,
            )
          : await widget.api.ship(_token, widget.order.id, request);
      // Reconcile the pick before clearing the retriable shipment. Both
      // acknowledgements are idempotent if the app stops between the writes.
      if (_pendingFromBasket == true) {
        final basket = DispatchBasket.forEmployee(widget.api, widget.employee);
        if (_combined) {
          await basket.shippedCombined(widget.order.customerId!, request);
        } else {
          await basket.shipped(widget.order.id, request);
        }
      }
      final entryKey = switch (_pendingFromBasket) {
        true => '$_key.pick-entry',
        false => '$_key.entry',
        null => null,
      };
      if (entryKey != null) await _preferences.remove(entryKey);
      await _preferences.remove(_key);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('发货单 ${posted.code} 已保存')));
      if (widget.onShipped case final onShipped?) {
        onShipped(request.lines);
      } else {
        widget.onBack();
      }
    } catch (error) {
      if (error is ApiFailure &&
          (error.status == 400 ||
              error.code == 'dispatch_pick_changed' ||
              error.code == 'deposit_amount_changed')) {
        await _preferences.remove(_key);
        if (mounted) {
          if (_reviewingPrevious ||
              error.code == 'deposit_amount_changed' ||
              error.code == 'dispatch_pick_changed') {
            if (error.code == 'dispatch_pick_changed') {
              await DispatchBasket.forEmployee(
                widget.api,
                widget.employee,
              ).refresh();
              if (!mounted) return;
            }
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(requestFailure(error, '上次发货未能完成，请重新配货。'))),
            );
            widget.onBack();
            return;
          }
          setState(() => _pending = null);
        }
      }
      if (mounted) {
        setState(
          () => _error = requestFailure(
            error,
            '发货结果暂未确认，请重试同一请求。',
            linePositions: linePositions,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  int get _shippedNow =>
      _lines.fold(0, (sum, line) => sum + _quantity(line.id));

  Widget _shipmentReview(ShipmentWrite request) {
    final total = request.lines.fold(0, (n, item) => n + item.quantity);
    final gross = salesCents(_amount);
    final actual = salesCents(request.paidAmount);
    final order = widget.order;
    final perOrder = _shippedPerOrder(request);
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Text(
            _combined
                ? '${order.customerName} · 合并发货'
                : '${order.customerName} · ${order.code}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          if (_combined)
            for (final source in _orders)
              if (perOrder[source.id] case final quantity?)
                Text('${source.code}　$quantity 件'),
          Text('发货仓库　${_warehouse!.name}'),
          Text(
            '本次实发 $total 件　${_combined ? '原单' : '整单'}发后待发 ${_totalPending - total} 件',
          ),
          const Divider(height: 1),
          if ((_depositApplied ?? BigInt.zero) > BigInt.zero) ...[
            Text('实发货款　${formatSaleMoney(salesCents(_merchandise))}'),
            Text('定金抵扣　${formatSaleMoney(_depositApplied)}'),
          ],
          Text('本单应收　${formatSaleMoney(gross)}'),
          Text(
            '实收（${request.paymentMethod?.label ?? '未指定'}）　${formatSaleMoney(actual)}',
          ),
          if (gross != null && actual != null)
            Text('本单欠款　${formatSaleMoney(gross - actual)}'),
        ],
      ),
    );
  }

  void _closePad() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_active != null) setState(() => _active = null);
  }

  FocusNode _node(OrderLineRead line) => _nodes.putIfAbsent(line.id, () {
    final node = FocusNode();
    node.addListener(() {
      if (!mounted || !node.hasFocus || !_editable || _max(line) <= 0) return;
      final c = _qty[line.id]!;
      c.selection = TextSelection(baseOffset: 0, extentOffset: c.text.length);
      setState(() => _active = line);
      final target = node.context;
      if (target != null) Scrollable.ensureVisible(target, alignment: .5);
    });
    return node;
  });

  OrderLineRead? _next(OrderLineRead line) => _lines
      .skipWhile((other) => other.id != line.id)
      .skip(1)
      .where((other) => _max(other) > 0)
      .firstOrNull;

  Widget _pad(OrderLineRead line) {
    final next = _next(line);
    final special = line.specialName?.isNotEmpty == true;
    final info = widget.initialQuantities == null
        ? '库存 ${special ? '—' : _stock[line.id] ?? '—'}'
        : '已配 ${widget.initialQuantities![line.id] ?? 0}';
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _qty[line.id]!,
      builder: (_, value, child) => DispatchQuantityPad(
        key: ValueKey(('ship-pad', line.id)),
        title: special
            ? line.specialName!
            : '${line.styleCode} · ${line.color} / ${line.size}',
        subtitle: _sourceCodes[line.id]!,
        details: '$info · 待发 ${line.quantity - line.sent}',
        label: '本次实发',
        maximum: _max(line),
        quantity: int.tryParse(value.text) ?? 0,
        onChanged: (qty) {
          final text = '$qty';
          _qty[line.id]!.value = TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          );
        },
        onNext: next == null ? null : () => _node(next).requestFocus(),
        onClose: _closePad,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => TabletEscapeScope(
    onEscape: () async {
      if (_active != null) {
        _closePad();
      } else {
        await _leave();
      }
    },
    child: LayoutBuilder(
      builder: (context, box) {
        final scale = math.max(
          1.0,
          MediaQuery.textScalerOf(context).scale(TabletUi.tableText) /
              TabletUi.tableText,
        );
        // Scaffold consumes the IME inset. Use the window inset to keep the
        // focused payment field mounted when the system keyboard opens.
        final view = View.of(context);
        final keyboard = view.viewInsets.bottom / view.devicePixelRatio;
        final wide =
            box.maxWidth >= 820 * scale &&
            box.maxHeight + keyboard >= 548 * scale;
        return _shipmentForm(wide, scale, keyboard > 0);
      },
    ),
  );

  Widget _shipmentForm(bool wide, double scale, bool typing) {
    final order = widget.order;
    final showEntry = _totalPending > 0 || _pending != null;
    final settle = ListenableBuilder(
      listenable: _summaryChanges,
      builder: (context, _) => ShipmentSettlement(
        sidePanel: wide,
        key: ValueKey((_warehouse?.id, _pending?.requestKey)),
        total: _amount,
        depositApplied: _depositApplied,
        paid: _paid.value,
        method: _paymentMethod,
        onPaidChanged: _canEdit ? (value) => _paid.value = value : null,
        onMethodChanged: _canEdit
            ? (method) => setState(() => _paymentMethod = method)
            : null,
        onWriteOff: _canEdit && order.customerId != null
            ? () => openCustomerReceipt(
                context,
                widget.api,
                widget.employee,
                order.customerId!,
              )
            : null,
      ),
    );
    final fields = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final count = width >= 800 * scale
                ? 4
                : width >= 450 * scale
                ? 2
                : 1;
            final fieldWidth = (width - 6 * (count - 1)) / count;
            return Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                SizedBox(
                  width: fieldWidth,
                  child: SalesChoiceField(
                    label: '默认发货仓库',
                    value: _pending == null && _warehouse == null
                        ? (_canAssignWarehouse ? '去设置' : '刷新仓库')
                        : shipmentWarehouseLabel(
                            _warehouse,
                            _pending?.warehouseId,
                          ),
                    selected: _warehouse != null || _pending != null,
                    icon: _warehouse == null
                        ? Icons.refresh
                        : Icons.warehouse_outlined,
                    onTap: _canEdit
                        ? () => _refreshWarehouse(allowSetup: true)
                        : null,
                  ),
                ),
                SizedBox(
                  width: fieldWidth,
                  child: Row(
                    children: [
                      Expanded(
                        child: SalesChoiceField(
                          label: '店员',
                          value: _clerkLabel,
                          selected: _clerk != null || _pending?.clerkId != null,
                          icon: Icons.person_outline,
                          onTap: _canEdit ? _chooseClerk : null,
                        ),
                      ),
                      if (_canEdit && _clerk != null)
                        IconButton(
                          onPressed: () => setState(() => _clerk = null),
                          tooltip: '恢复默认店员',
                          icon: const Icon(Icons.clear),
                        ),
                    ],
                  ),
                ),
                SizedBox(
                  width: fieldWidth,
                  child: LabelRequirementField(
                    value: _labelRequirement ?? defaultLabelRequirement,
                    onTap: _canEdit ? _pickLabelRequirement : null,
                  ),
                ),
                SizedBox(
                  width: fieldWidth,
                  child: SalesNoteField(
                    key: ValueKey((_pending?.requestKey, _warehouse?.id)),
                    initialValue: _notes,
                    onChanged: _canEdit ? (value) => _notes = value : null,
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
    final lines = _lines.toList();
    final title = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 8,
        spacing: 12,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                widget.initialQuantities == null
                    ? '订单商品与本次发货'
                    : _reviewingPrevious
                    ? '上次请求的发货明细'
                    : '本次配货明细',
                style: TextStyle(
                  color: salesInk,
                  fontSize: TabletUi.title,
                  fontWeight: FontWeight.w600,
                ),
              ),
              _QuantityStatus(_totalPending),
            ],
          ),
          TabletAction(
            widget.initialQuantities == null ? '按待发数量填满' : '按配货数量填满',
            onPressed: !_editable || !lines.any((line) => _max(line) > 0)
                ? null
                : () {
                    _closePad();
                    for (final line in _lines) {
                      _qty[line.id]!.text = '${_max(line)}';
                    }
                  },
          ),
        ],
      ),
    );
    final table = _shipmentGrid(lines, wide, scale);
    final warnings = [
      if (_loading) const LinearProgressIndicator(minHeight: 2),
      if (_inventoryError case final error?)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(error),
              TabletAction('重查库存', onPressed: _readAvailability),
            ],
          ),
        ),
    ];
    final showSide = wide && showEntry;
    final panel = SalesPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          title,
          if (wide) ...[
            Expanded(
              child: Column(
                children: [
                  ...warnings,
                  Expanded(child: table),
                ],
              ),
            ),
            if (!typing && widget.initialQuantities != null && _pending == null)
              _pickRemainder(),
          ] else ...[
            ...warnings,
            table,
          ],
        ],
      ),
    );
    return PopScope(
      canPop: widget.embedded,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !widget.embedded) _leave();
      },
      child: Column(
        children: [
          ColoredBox(
            color: salesPaper,
            child: Row(
              children: [
                TabletBackButton(
                  tooltip: widget.initialQuantities == null ? '返回' : '返回配货列表',
                  onPressed: _posting ? null : _leave,
                ),
                Expanded(
                  child: SalesTitle(
                    customerDocumentLabel(
                      order.customerCode,
                      order.customerName,
                    ),
                    subtitle: [
                      if (_combined)
                        '${_orders.length} 张订货单 · 合并发货'
                      else
                        order.code,
                      if ((order.multipleDueDates == true
                              ? '分款交期'
                              : order.summaryDueDate ?? order.dueDate)
                          case final due? when !_combined && due.isNotEmpty)
                        '交期 $due',
                    ].join(' · '),
                  ),
                ),
                if (wide)
                  Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: Text(
                      _combined ? '合并发货' : '按单发货',
                      style: const TextStyle(
                        color: salesPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          if (wide) ...[
            if (showEntry) ...[
              SalesPanel(padding: const EdgeInsets.all(8), child: fields),
              const SizedBox(height: 8),
            ],
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  // Keep the field tree mounted while the Android keyboard is up.
                  final minHeight =
                      (typing && _active == null && _inventoryError == null
                          ? 144.0
                          : 410.0) *
                      scale;
                  return SingleChildScrollView(
                    primary: false,
                    child: SizedBox(
                      height: math.max(minHeight, box.maxHeight),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 10,
                        children: [
                          Expanded(child: panel),
                          if (showSide)
                            SizedBox(
                              width: 260 * scale,
                              child: _active != null && _editable
                                  ? _pad(_active!)
                                  : SingleChildScrollView(
                                      primary: false,
                                      child: settle,
                                    ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ] else
            Expanded(
              child: ListView(
                controller: _scroll,
                children: [
                  if (showEntry) ...[
                    fields,
                    const SizedBox(height: 8),
                    settle,
                    const SizedBox(height: 8),
                  ],
                  panel,
                ],
              ),
            ),
          const SizedBox(height: 6),
          ListenableBuilder(
            listenable: _summaryChanges,
            builder: (context, _) => _footer(wide, typing),
          ),
        ],
      ),
    );
  }

  Widget _pickRemainder() {
    final picks = widget.initialQuantities!;
    final total = picks.values.fold(0, (sum, n) => sum + n);
    final stale = _lines.any((l) => (picks[l.id] ?? 0) > l.quantity - l.sent);
    return ListenableBuilder(
      listenable: _summaryChanges,
      builder: (context, _) {
        final remaining = total - _shippedNow;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          color: stale ? salesWarningSurface : salesSummarySurface,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 10,
            children: [
              Text(
                '本单已配 $total 件',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if (stale)
                const Text(
                  '待发量已变，实发按最新上限校验',
                  style: TextStyle(color: salesWarning),
                ),
              if (remaining >= 0) Text('发货后本单配货还剩 $remaining 件'),
            ],
          ),
        );
      },
    );
  }

  Widget _shipmentGrid(List<OrderLineRead> lines, bool wide, double scale) {
    final picked = widget.initialQuantities != null && !_reviewingPrevious;
    final columns = <RecordColumn>[
      for (final c in <RecordColumn>[
        (title: '款号 / 色码', width: wide ? 113 : 145),
        (title: '单价', width: 68),
        (title: '订货', width: 44),
        (title: '已发', width: 44),
        (title: '待发', width: 44),
        (title: '库存', width: 46),
        if (picked) (title: '已配', width: 44),
        (title: '本次发货', width: wide ? 74 : 150),
        (title: '明细备注', width: 60),
      ])
        (title: c.title, width: c.width * scale),
    ];
    const aligned = {1, 2, 3, 4, 5};
    final ends = {...aligned, if (picked) 6};
    final grid = SalesGrid(
      columns: columns,
      alignEnd: ends,
      compact: true,
      showHeader: !wide,
      minRowHeight: wide ? 58 : 48,
      rowColors: [
        for (final (i, line) in lines.indexed)
          _active?.id == line.id
              ? salesTint
              : i.isEven
              ? salesPaper
              : salesTableAlternate,
      ],
      rows: [
        for (final line in lines)
          [
            _goods(line),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: SalesRecordText.currency(line.unitPrice),
            ),
            for (final count in [
              line.quantity,
              line.sent,
              line.quantity - line.sent,
            ])
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('$count', style: salesTableCellStyle),
              ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                _warehouse == null || line.specialName?.isNotEmpty == true
                    ? '—'
                    : '${_stock[line.id] ?? '—'}',
                style: salesTableCellStyle.copyWith(
                  color: (_stock[line.id] ?? 0) < 0 ? salesWarning : null,
                ),
              ),
            ),
            if (picked)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${widget.initialQuantities![line.id] ?? '—'}',
                  style: salesTableCellStyle,
                ),
              ),
            _quantityField(line, wide),
            Center(
              child: LineNoteButton(
                item: '${line.styleCode} ${line.color} / ${line.size}',
                notes: _lineNotes[line.id] ?? '',
                onChanged: _editable && _max(line) > 0
                    ? (notes) => setState(() => _lineNotes[line.id] = notes)
                    : null,
              ),
            ),
          ],
      ],
    );
    if (!wide) return grid;
    return Column(
      children: [
        SalesGrid(
          compact: true,
          minHeadingHeight: 28,
          alignEnd: ends,
          columns: columns,
          rows: const [],
        ),
        Expanded(
          child: SingleChildScrollView(controller: _scroll, child: grid),
        ),
      ],
    );
  }

  Widget _goods(OrderLineRead line) {
    final special = line.specialName?.isNotEmpty == true;
    final subtitle = [
      if (!special) '${line.color} / ${line.size}',
      ?line.saleStatus?.label,
    ].join(' · ');
    return Tooltip(
      message: '${line.styleCode} ${line.styleName} $subtitle',
      child: Row(
        spacing: 5,
        children: [
          if (line.styleId case final id?)
            StylePhoto(
              api: widget.api,
              token: _token,
              id: id,
              label: '${line.styleCode} 款式图',
              size: 30,
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                RecordIdentity(
                  special ? line.specialName! : line.styleCode,
                  subtitle,
                ),
                if (_combined)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _sourceCodes[line.id]!,
                      style: const TextStyle(
                        color: salesPrimary,
                        fontSize: TabletUi.caption,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quantityField(OrderLineRead line, bool wide) {
    final enabled = _editable && _max(line) > 0;
    final selected = wide && _active?.id == line.id;
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _qty[line.id]!,
      builder: (context, value, child) {
        final invalid = _pending == null && _quantity(line.id) > _max(line);
        return Material(
          color: salesPaper,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(salesControlRadius),
            side: BorderSide(
              color: invalid
                  ? salesErrorInk
                  : selected
                  ? salesPrimary
                  : salesLineStrong,
              width: invalid || selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              if (!wide) _step(line, -1, Icons.remove),
              Expanded(
                child: Semantics(
                  label: '${line.styleCode} ${line.color} ${line.size} 本次实发',
                  child: TextField(
                    key: ValueKey(('ship-quantity', line.id)),
                    controller: _qty[line.id],
                    enabled: enabled,
                    focusNode: wide ? _node(line) : null,
                    enableInteractiveSelection: !wide,
                    keyboardType: wide
                        ? TextInputType.none
                        : TextInputType.number,
                    textAlign: TextAlign.center,
                    onTap: wide
                        ? () {
                            if (!selected) setState(() => _active = line);
                          }
                        : null,
                    onSubmitted: wide
                        ? (_) {
                            final next = _next(line);
                            if (next == null) {
                              _closePad();
                            } else {
                              _node(next).requestFocus();
                            }
                          }
                        : null,
                    style: TextStyle(
                      color: invalid ? salesErrorInk : salesPrimary,
                      fontSize: TabletUi.title,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    decoration: const InputDecoration(
                      isDense: true,
                      constraints: BoxConstraints(
                        minHeight: kMinInteractiveDimension,
                      ),
                      contentPadding: EdgeInsets.symmetric(vertical: 12),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(8),
                    ],
                  ),
                ),
              ),
              if (!wide) _step(line, 1, Icons.add),
            ],
          ),
        );
      },
    );
  }

  Widget _shipmentSubmitAction() {
    final invalid = _lines.any((line) => _quantity(line.id) > _max(line));
    final total = _shippedNow;
    final canPost =
        !_loading &&
        !_posting &&
        (_pending != null ||
            (_editable &&
                !invalid &&
                total > 0 &&
                shipmentPaymentError(_paid.value, _amount, _paymentMethod) ==
                    null));
    return TabletAction.documentSave(
      _pending == null ? '确认发货' : '重试确认发货',
      icon: Icons.check,
      onPressed: canPost ? _post : null,
    );
  }

  Widget _footer(bool wide, bool typing) {
    final amount = _amount;
    final gross = salesCents(amount);
    final total = _shippedNow;
    final invalid = _lines.any((line) => _quantity(line.id) > _max(line));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        color: salesSidebar,
        border: Border(top: BorderSide(color: salesLine)),
      ),
      child: Row(
        spacing: 14,
        children: [
          Expanded(
            child: Text(
              _error ??
                  (_pending != null
                      ? '有待确认的发货请求'
                      : _loading
                      ? '正在读取发货资料…'
                      : _totalPending > 0 && _warehouse == null
                      ? (_canAssignWarehouse
                            ? '请点「去设置」选择默认发货仓库。'
                            : '请管理员在员工管理设置默认发货仓库，再点「刷新仓库」。')
                      : invalid
                      ? (widget.initialQuantities == null
                            ? '发货数量超过待发数量。'
                            : '发货数量超过本次配货数或剩余待发数。')
                      : '本次实发 $total 件 · 发后待发 ${_totalPending - total} 件'),
              style: TextStyle(
                fontSize: TabletUi.title,
                fontWeight: FontWeight.w600,
                color: _error != null || invalid
                    ? Theme.of(context).colorScheme.error
                    : salesInk,
              ),
            ),
          ),
          if ((wide || typing) && _pending == null && !invalid)
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                heightFactor: 1,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if ((_depositApplied ?? BigInt.zero) > BigInt.zero)
                        Text('定金抵扣  ${formatSaleMoney(_depositApplied)}'),
                      Text(
                        '本单应收  ${formatSaleMoney(gross)}',
                        style: const TextStyle(
                          color: salesPrimary,
                          fontSize: TabletUi.workbenchTitle,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      // The keyboard can scroll the settlement card out of view.
                      if (typing)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 12,
                          children: shipmentBalanceFigures(
                            gross,
                            shipmentPaidCents(
                              _paid.value,
                              amount,
                              _paymentMethod,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          _shipmentSubmitAction(),
        ],
      ),
    );
  }

  Widget _step(OrderLineRead line, int delta, IconData icon) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _qty[line.id]!,
      builder: (context, value, _) {
        final next = (int.tryParse(value.text) ?? 0) + delta;
        return td.TButton(
          variant: td.TButtonVariant.text,
          colorPreset: td.TButtonColorPreset.primary,
          size: td.TButtonSize.small,
          style: TextButton.styleFrom(
            minimumSize: const Size.square(TabletUi.rowHeight),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: EdgeInsets.zero,
          ),
          onPressed: !_editable || next < 0 || next > _max(line)
              ? null
              : () => _qty[line.id]!.text = '$next',
          child: Icon(
            icon,
            size: 18,
            semanticLabel: delta < 0 ? '减少发货数量' : '增加发货数量',
          ),
        );
      },
    );
  }
}
