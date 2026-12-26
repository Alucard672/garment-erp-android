import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart' as td;
import 'display_decimal.dart';
import 'tablet_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'customer_archive_page.dart';
import 'customer_pricing.dart';
import 'design_system/components/entry_feedback.dart';
import 'document_origin.dart';
import 'design_system/templates/sale_entry_toolbar.dart';
import 'document_share_data.dart' show customerDocumentLabel;
import 'design_system/components/document_totals_bar.dart';
import 'generated/api_schema.dart';
import 'garment_receipt_settlement.dart';
import 'list_filter_fields.dart';
import 'record_pages.dart';
import 'purchase_style_fields.dart';
import 'purchase_number_pad.dart';
import 'receipt_sku_picker.dart';
import 'sale_line_grid.dart';
import 'sales_amount.dart';
import 'expandable_document_note.dart';
import 'sales_fields.dart';
import 'label_requirement.dart';
import 'special_goods.dart';
import 'style_details.dart';
import 'style_sales.dart';
import 'style_image_picker.dart';
import 'sales_theme.dart';
import 'search_picker.dart';
import 'tablet_filter_panel.dart';
import 'wheel_date.dart';

enum DocumentKind {
  customer('新增客户', ApiPath.customersCreate),
  supplier('新增供应商', ApiPath.suppliersCreate),
  style('新增货品', ApiPath.stylesCreate),
  order('订货单', ApiPath.ordersCreate),
  returnRequest('退货申请', ApiPath.returnsCreate),
  purchase('新增采购订货', ApiPath.purchasesCreate),
  receipt('新增采购入库', ApiPath.receiptsCreate),
  returns('开退货单', ApiPath.salesReturnsCreate),
  progress('新增跟单记录', ApiPath.productionNotesCreate);

  const DocumentKind(this.title, this.path);
  final String title;
  final String path;

  bool get _partner =>
      this == DocumentKind.customer || this == DocumentKind.supplier;

  bool get _fullPage =>
      _partner ||
      this == DocumentKind.purchase ||
      this == DocumentKind.receipt ||
      this == DocumentKind.returns;
}

Future<bool?> openDocumentEntry(
  BuildContext context, {
  required DocumentKind kind,
  required ErpApi api,
  required LoginResult employee,
  DocumentOrigin? source,
  bool copy = false,
  WorkspaceDetailsState? workspace,
}) async {
  final workbench = kind._fullPage
      ? workspace ?? WorkspaceDetails.maybeOf(context)
      : null;
  if (workbench != null) {
    final editor = GlobalKey<_DocumentEntryState>();
    return workbench.openEditor<bool>(
      (close) => TabletEscapeScope(
        onEscape: () => editor.currentState?._leave(),
        child: _DocumentEntry(
          key: editor,
          kind: kind,
          api: api,
          employee: employee,
          source: source,
          copy: copy,
          onClose: close,
        ),
      ),
      confirmExit: () async => await editor.currentState?._canLeave() ?? true,
    );
  }

  final entry = _DocumentEntry(
    kind: kind,
    api: api,
    employee: employee,
    source: source,
    copy: copy,
  );
  Widget page(BuildContext pageContext) => TabletEscapeScope(
    onEscape: () => Navigator.maybePop(pageContext),
    child: entry,
  );
  if (kind._fullPage) {
    return Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (pageContext) => Scaffold(
          body: SafeArea(child: SizedBox.expand(child: page(pageContext))),
        ),
      ),
    );
  }
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (pageContext) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      clipBehavior: Clip.antiAlias,
      constraints: const BoxConstraints(maxWidth: 1240, maxHeight: 680),
      child: page(pageContext),
    ),
  );
}

class _PurchaseRow {
  Style? garmentStyle;
  String? garmentColor;
  int? materialId;
  String? colorCode;
  final item = TextEditingController();
  final unit = TextEditingController();
  final quantity = TextEditingController();
  final price = TextEditingController();
  final notes = TextEditingController();

  void dispose() {
    item.dispose();
    unit.dispose();
    quantity.dispose();
    price.dispose();
    notes.dispose();
  }
}

class _ReceiptRow {
  _ReceiptRow(this.style, this.sku, {String? unitPrice})
    : price = TextEditingController(text: unitPrice);

  final TextEditingController price;
  String? get unitPrice {
    final cents = garmentUnitCents(price.text);
    return cents == null ? null : salesCentsText(cents);
  }

  BigInt? get subtotal => garmentLineCents(price.text, quantity.text);

  bool get usesCatalogPrice =>
      unitPrice != null &&
      garmentUnitCents(price.text) == salesCents(sku.wholesalePrice);

  final Style style;
  final Sku sku;
  OrderItemWrite? orderTemplate;
  final quantity = TextEditingController();
  final notes = TextEditingController();

  void dispose() {
    quantity.dispose();
    price.dispose();
    notes.dispose();
  }
}

class _DocumentEntry extends StatefulWidget {
  const _DocumentEntry({
    super.key,
    required this.kind,
    required this.api,
    required this.employee,
    required this.source,
    required this.copy,
    this.onClose,
  });
  final void Function(bool? saved)? onClose;
  final DocumentOrigin? source;
  final bool copy;
  final DocumentKind kind;
  final ErpApi api;
  final LoginResult employee;

  @override
  State<_DocumentEntry> createState() => _DocumentEntryState();
}

class _DocumentEntryState extends State<_DocumentEntry> {
  static const _bulkCodePrefixes = {
    '': '手填写号',
    '68': '68 · 羊毛',
    '88': '88 · 羊绒',
    '98': '98 · 特种纱或混纺',
  };
  final _form = GlobalKey<FormState>();
  final _sourceFocus = FocusNode();
  final _preferences = SharedPreferencesAsync();
  final _fields = <String, TextEditingController>{};
  final _purchases = <_PurchaseRow>[];
  final _receipts = <_ReceiptRow>[];
  SupplierRead? _supplier;
  bool _canPay = false;
  String? _receiptMethod;
  bool get _newReceipt =>
      widget.kind == DocumentKind.receipt &&
      (widget.source == null || widget.copy);
  bool get _needsPrice =>
      widget.kind == DocumentKind.returns ||
      _newReceipt ||
      (widget.kind == DocumentKind.receipt && _supplier != null);
  BigInt? get _receiptPaid => receiptPaidCents(_field('paid_amount').text);
  BigInt? get _receiptTotal {
    if (_receipts.isEmpty) return null;
    var total = BigInt.zero;
    for (final row in _receipts) {
      final amount = row.subtotal;
      if (amount == null) return null;
      total += amount;
    }
    return total;
  }

  StoreRead? _purchaseStore;
  WarehouseRead? _warehouse;
  Customer? _customer;
  CustomerPricingTagRead? _customerPricingTag;
  OrderType _orderType = OrderType.regular;
  ReturnType _returnType = ReturnType.regular;
  String? _depositPercent;
  int? _paymentTermDays;
  StaffRead? _clerk;
  PaymentMethod? _payment;
  String? _styleKind;
  StyleSaleState _saleStatus = StyleSaleState.fresh;
  String _bulkCodePrefix = '';
  String? _labelRequirement;
  int? _revision;
  int? _shipmentLineId;
  String? _shipmentLabel;
  bool _templateReady = false;
  final _specials = <OrderItemWrite>[];
  final _initialLines = <Object>[];
  OrderRead? _order;
  OrderLineRead? _orderLine;
  Map<String, dynamic>? _pending;
  bool _loading = true;
  bool _submitting = false;
  bool _confirmingLeave = false;
  String? _initialForm;
  String? _error;
  String? _checkedCustomerCode;
  String? _identityImage, _identityBackImage, _licenseImage;
  String? _customerCodeStatus;
  bool? _customerCodeAvailable;
  bool _checkingCustomerCode = false;

  String? get _selectedCustomerLabel {
    final customer = _customer;
    return customer == null
        ? null
        : customerDocumentLabel(customer.code, customer.name);
  }

  String get _token => widget.employee.token;
  String get _key =>
      'erp.create.${widget.api.storageServerKey}.${widget.employee.employeeId}.${widget.kind.name}'
      '${widget.source == null ? '' : '.${widget.copy ? 'copy' : 'edit'}.${widget.source!.id}'}';

  @override
  void initState() {
    super.initState();
    if (widget.kind == DocumentKind.purchase && widget.source == null) {
      _purchases.add(_PurchaseRow());
      _field('ordered_on').text = displayDate(DateTime.now().toIso8601String());
    }
    if (widget.kind == DocumentKind.receipt && widget.source == null) {
      _field('business_date').text = displayDate(
        DateTime.now().toIso8601String(),
      );
    }
    _restore();
  }

  Future<GarmentPayableCapabilities> _receiptCapabilities() async {
    final data = await widget.api.documentRequest(
      _token,
      ApiPath.garmentPayablesCapabilitiesRetrieve,
    );
    if (data['can_pay'] is! bool ||
        data['can_view'] is! bool ||
        data['can_reverse'] is! bool) {
      throw const ApiFailure(503, '暂时无法核对厂家账款权限，请重试。');
    }
    return GarmentPayableCapabilities.fromJson(data);
  }

  Future<void> _restore() async {
    final source = widget.source;
    if (!_loading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final saved = await _preferences.getString(_key);
      if (!mounted) return;
      // An older server could accept the stock and silently omit the payable.
      // Never change a pending request when recovering from a lost response.
      if (saved == null && widget.kind == DocumentKind.receipt) {
        _canPay = (await _receiptCapabilities()).canPay;
        if (!mounted) return;
      }
      if (saved != null) {
        final pending = jsonDecode(saved) as Map<String, dynamic>;
        if (source != null) _fillTemplate(source, pending, restored: true);
        setState(() => _pending = pending);
      } else if (source != null) {
        final template = await widget.api.documentRequest(
          _token,
          source.templatePath,
        );
        if (!mounted) return;
        if (!widget.copy &&
            source.revision != null &&
            template['revision'] != source.revision) {
          throw const ApiFailure(409, '单据已变更，请关闭并刷新列表后再修改。');
        }
        _fillTemplate(source, template);
      }
      _initialForm = _formSnapshot();
      _templateReady = true;
    } catch (error) {
      if (mounted) {
        setState(() => _error = requestFailure(error, '读取单据失败，请重试。'));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // Compare editable values only. Opening a picker, or reverting an edit, is clean.
  String _formSnapshot() => jsonEncode([
    {
      for (final field in _fields.entries)
        if (field.value.text.isNotEmpty) field.key: field.value.text,
    },
    _supplier?.id,
    _receiptMethod,
    _purchaseStore?.id,
    _warehouse?.id,
    _customer?.id,
    _customerPricingTag?.id,
    _identityImage != null,
    _identityBackImage != null,
    _licenseImage != null,
    _clerk?.id,
    _payment?.code,
    _labelRequirement,
    _styleKind ?? '',
    _saleStatus.name,
    _bulkCodePrefix,
    _returnType.code,
    _shipmentLineId,
    _order?.id,
    _orderLine?.id,
    [
      for (final row in _purchases)
        [
          row.item.text,
          row.unit.text,
          row.quantity.text,
          row.price.text,
          row.notes.text,
          row.garmentStyle?.id,
          row.garmentColor,
          row.materialId,
          row.colorCode,
        ],
    ],
    [
      for (final row in _receipts)
        [row.sku.id, row.quantity.text, row.price.text, row.notes.text],
    ],
    [for (final line in _specials) line.toJson()],
  ]);

  Future<bool> _canLeave() async {
    if (_submitting || _confirmingLeave) return false;
    if (_pending != null ||
        !_templateReady ||
        _initialForm == _formSnapshot()) {
      return true;
    }
    _confirmingLeave = true;
    try {
      return await confirmDiscardChanges(context);
    } finally {
      _confirmingLeave = false;
    }
  }

  void _close([bool? saved]) {
    final onClose = widget.onClose;
    if (onClose != null) {
      onClose(saved);
    } else {
      Navigator.pop(context, saved);
    }
  }

  Future<void> _leave() async {
    if (await _canLeave() && mounted) _close();
  }

  void _fillTemplate(
    DocumentOrigin source,
    Map<String, dynamic> data, {
    bool restored = false,
  }) {
    _revision = data['revision'] as int?;
    _field('notes').text = data['notes'] as String? ?? '';
    switch (source.record) {
      case final OrderRead order:
        _orderType =
            OrderType.fromCode(data['order_type'] as String?) ??
            order.orderType ??
            OrderType.regular;
        _depositPercent = data['deposit_percent'] as String?;
        _paymentTermDays = data['payment_term_days'] as int?;
        _labelRequirement =
            data['label_requirement'] as String? ?? order.labelRequirement;
        final customerId = data['customer_id'] as int;
        final sameCustomer = !restored || order.customerId == customerId;
        _customer = Customer(
          id: customerId,
          code: sameCustomer ? order.customerCode ?? '' : '',
          name: sameCustomer ? order.customerName : '客户 #$customerId',
        );
        final clerkId = data['clerk_id'] as int?;
        if (clerkId != null) {
          _clerk = StaffRead(
            id: clerkId,
            username: order.clerkName ?? '#$clerkId',
            name: order.clerkName ?? '#$clerkId',
          );
        }
        _payment = PaymentMethod.fromCode(data['payment_method'] as String?);
        _field('due_date').text = data['due_date'] as String? ?? '';
        for (final raw in data['lines'] as List) {
          final line = OrderItemWrite.fromJson(raw as Map<String, dynamic>);
          final skuId = line.skuId;
          if (skuId == null) {
            _specials.add(line);
            _initialLines.add(line);
          } else {
            final info = order.lines
                .where((item) => item.skuId == skuId)
                .firstOrNull;
            final row =
                _ReceiptRow(
                    Style(
                      id: info?.styleId ?? 0,
                      code: info?.styleCode ?? 'SKU #$skuId',
                      name: info?.styleName ?? '',
                      saleStatus: info?.saleStatus,
                    ),
                    Sku(
                      id: skuId,
                      color: info?.color ?? '',
                      size: info?.size ?? '',
                    ),
                  )
                  ..orderTemplate = line
                  ..quantity.text = line.quantity.toString()
                  ..notes.text = line.notes ?? '';
            _receipts.add(row);
            _initialLines.add(row);
          }
        }
      case final ReceiptRead receipt:
        final supplierId = data['supplier_id'] as int? ?? receipt.supplierId;
        if (supplierId != null) {
          _supplier = SupplierRead(
            id: supplierId,
            code: receipt.supplierCode ?? '',
            name:
                supplierId == receipt.supplierId && receipt.supplierName != null
                ? receipt.supplierName!
                : '厂家 #$supplierId',
          );
        }
        _warehouse = WarehouseRead(
          id: data['warehouse_id'] as int,
          code: '',
          name: receipt.warehouseName,
        );
        _field('source_ref').text = data['source_ref'] as String;
        _field('business_date').text =
            data['business_date'] as String? ?? displayDate(receipt.receivedAt);
        for (final raw in data['lines'] as List) {
          final line = ReceiptLineWrite.fromJson(raw as Map<String, dynamic>);
          final info = receipt.lines
              .where((item) => item.skuId == line.skuId)
              .firstOrNull;
          _receipts.add(
            _ReceiptRow(
                Style(
                  id: info?.styleId ?? 0,
                  code: info?.styleCode ?? 'SKU #${line.skuId}',
                  name: info?.styleName ?? '',
                ),
                Sku(
                  id: line.skuId,
                  color: info?.color ?? '',
                  size: info?.size ?? '',
                ),
                unitPrice: line.unitPrice,
              )
              ..quantity.text = line.quantity.toString()
              ..notes.text = line.notes ?? '',
          );
        }
      case final PurchaseOrderRead purchase:
        final storeId = data['store_id'] as int?;
        _purchaseStore = storeId == null
            ? null
            : StoreRead(
                id: storeId,
                code: '',
                name: storeId == purchase.storeId && purchase.storeName != null
                    ? purchase.storeName!
                    : '门店 #$storeId',
              );
        _supplier = SupplierRead(
          id: data['supplier_id'] as int,
          code: '',
          name: restored
              ? '供应商 #${data['supplier_id']}'
              : purchase.supplierName,
        );
        for (final name in ['ordered_on', 'due_on']) {
          _field(name).text = data[name] as String;
        }
        for (final raw in data['lines'] as List) {
          final line = PurchaseItemWrite.fromJson(raw as Map<String, dynamic>);
          final original = purchase.lines
              .where(
                (l) =>
                    l.materialId == line.materialId &&
                    (l.colorCode ?? '') == (line.colorCode ?? '') &&
                    (line.materialId != null || l.item == line.item) &&
                    l.garmentStyleId == line.garmentStyleId &&
                    (l.garmentColor ?? '') == (line.garmentColor ?? ''),
              )
              .firstOrNull;
          _purchases.add(
            _PurchaseRow()
              ..item.text = line.item ?? original?.item ?? ''
              ..unit.text = line.unit ?? original?.unit ?? ''
              ..garmentStyle = line.garmentStyleId == null
                  ? null
                  : Style(
                      id: line.garmentStyleId!,
                      code:
                          original?.garmentStyleCode ??
                          '款号 #${line.garmentStyleId}',
                      name: '',
                    )
              ..garmentColor = line.garmentColor
              ..materialId = line.materialId
              ..colorCode = line.colorCode
              ..quantity.text = line.quantity
              ..price.text = line.materialId == null
                  ? line.unitPrice.replaceFirstMapped(
                      RegExp(r'(\.\d{2})0+$'),
                      (m) => m[1]!,
                    )
                  : line.unitPrice
              ..notes.text = line.notes ?? '',
          );
        }
      case final ReturnRequestRead item:
        _shipmentLineId = data['shipment_line_id'] as int;
        _shipmentLabel = restored
            ? '发货明细 #$_shipmentLineId'
            : '${item.shipmentCode} · ${item.specialName ?? item.styleCode}';
        for (final name in ['quantity', 'reason', 'line_notes']) {
          _field(name).text = data[name]?.toString() ?? '';
        }
    }
  }

  @override
  void dispose() {
    _sourceFocus.dispose();
    for (final node in _numberFocus.values) {
      node.dispose();
    }
    for (final field in _fields.values) {
      field.dispose();
    }
    for (final row in _purchases) {
      row.dispose();
    }
    for (final row in _receipts) {
      row.dispose();
    }
    super.dispose();
  }

  TextEditingController _field(String name) =>
      _fields.putIfAbsent(name, TextEditingController.new);

  String _value(String name) => _field(name).text.trim();

  String? _optionalValue(String field) {
    final text = _value(field);
    return text.isEmpty ? null : text;
  }

  Future<void> _checkCustomerCode() async {
    final code = _value('code');
    if (code.isEmpty || code.length > 48 || _checkingCustomerCode) return;
    setState(() {
      _checkedCustomerCode = code;
      _customerCodeStatus = null;
      _customerCodeAvailable = null;
      _checkingCustomerCode = true;
    });
    try {
      final available = await widget.api.customerCodeAvailable(_token, code);
      if (mounted && _checkedCustomerCode == code) {
        setState(() {
          _customerCodeAvailable = available;
          _customerCodeStatus = available ? '此编号可用' : '此客户编号已存在';
        });
      }
    } catch (error) {
      if (mounted && _checkedCustomerCode == code) {
        setState(
          () => _customerCodeStatus = requestFailure(error, '编号检查失败，请重试。'),
        );
      }
    } finally {
      if (mounted) setState(() => _checkingCustomerCode = false);
    }
  }

  Future<T?> _pick<T>(
    String title,
    String path,
    T Function(Map<String, dynamic>) decode,
    String Function(T) label,
    String Function(T) code, {
    Map<String, String> query = const {},
    bool summaries = false,
  }) => showDialog<T>(
    context: context,
    builder: (_) => SearchPicker<T>(
      title: title,
      hint: '搜索名称或编号',
      label: label,
      code: code,
      load: (search, page) async {
        final load = summaries
            ? widget.api.documentSummaries<T>
            : widget.api.list<T>;
        final result = await load(
          token: _token,
          path: path,
          decode: decode,
          search: search,
          query: query,
          page: page,
        );
        return (
          items: result.items
              .where((item) => item is! OrderRead || item.isVoid != true)
              .toList(),
          hasNext: result.hasNext,
        );
      },
    ),
  );

  Future<void> _chooseSupplier() async {
    final selected = await _pick(
      widget.kind == DocumentKind.receipt ? '选择厂家' : '选择供应商',
      ApiPath.suppliersList,
      SupplierRead.fromJson,
      (item) => item.name,
      (item) => item.code,
    );
    if (mounted && selected != null) setState(() => _supplier = selected);
  }

  Future<void> _chooseMaterial(
    _PurchaseRow row, {
    bool colorOnly = false,
  }) async {
    final material = colorOnly
        ? null
        : await _pick(
            '选择物料',
            ApiPath.materialsList,
            CatalogMaterial.fromJson,
            (item) => item.name,
            (item) => item.code,
          );
    if (!mounted || (!colorOnly && material == null)) return;
    final materialId = material?.id ?? row.materialId;
    if (materialId == null) return;
    bool editable() =>
        mounted &&
        !_submitting &&
        _pending == null &&
        _purchases.contains(row) &&
        (!colorOnly || row.materialId == materialId);
    try {
      final details = MaterialDetail.fromJson(
        await widget.api.documentRequest(
          _token,
          ApiPath.materialsRetrieve(materialId),
        ),
      );
      if (!mounted || !editable()) return;
      final colors = <String>{
        for (final color in details.profile.colors ?? <MaterialColorRead>[])
          if ((color.code ?? '').isNotEmpty)
            color.code!
          else if (color.name.isNotEmpty)
            color.name,
      };
      final color = colors.isEmpty
          ? ''
          : await showDialog<String>(
              context: context,
              builder: (dialog) => TabletDialog.choices(
                title: Text('${details.code} · 选择采购色号'),
                children: [
                  for (final code in colors)
                    SimpleDialogOption(
                      onPressed: () => Navigator.pop(dialog, code),
                      child: Text(code),
                    ),
                ],
              ),
            );
      if (editable() && color != null) {
        setState(() {
          row.materialId = materialId;
          row.item.text = details.name;
          row.unit.text = details.baseUnit;
          row.colorCode = color;
        });
        _activateNumber(row.quantity);
      }
    } catch (error) {
      if (mounted) setState(() => _error = requestFailure(error, '读取物料资料失败。'));
    }
  }

  Future<void> _chooseWarehouse() async {
    final selected = await _pick(
      '选择仓库',
      ApiPath.warehousesList,
      WarehouseRead.fromJson,
      (item) => item.name,
      (item) => item.code,
    );
    if (mounted && selected != null) setState(() => _warehouse = selected);
  }

  Future<void> _chooseCustomer() async {
    final selected = await _pick(
      '选择客户',
      ApiPath.customersList,
      Customer.fromJson,
      (item) => item.name,
      (item) => item.code,
    );
    if (!mounted || selected == null) return;
    setState(() {
      if (widget.kind == DocumentKind.order &&
          _customer != null &&
          _customer!.id != selected.id) {
        for (final row in _receipts) {
          final template = row.orderTemplate;
          if (template == null) continue;
          row.orderTemplate = OrderItemWrite.fromJson({
            ...template.toJson(),
            'entered_unit_price': null,
            'unit_price_adjustment': null,
            'expected_unit_price': null,
          });
        }
      }
      _customer = selected;
    });
  }

  Future<void> _chooseClerk() async {
    final clerk = await _pick(
      '选择店员',
      ApiPath.staffClerksList,
      StaffRead.fromJson,
      (item) => item.name.isEmpty ? item.username : item.name,
      (item) => item.username,
    );
    if (mounted && clerk != null) setState(() => _clerk = clerk);
  }

  Future<T?> _pickSourceLine<T>(
    String title,
    Iterable<T> lines,
    String Function(T) label, {
    String? empty,
  }) => showDialog<T>(
    context: context,
    builder: (_) => SearchPicker<T>(
      title: title,
      hint: '搜索款号、颜色或尺码',
      label: label,
      code: (_) => '',
      empty: empty,
      load: (query, page) async {
        final needle = query.toLowerCase();
        final matches = needle.isEmpty
            ? lines
            : lines.where((line) => label(line).toLowerCase().contains(needle));
        final slice = matches
            .skip((page - 1) * tabletRecordPageSize)
            .take(tabletRecordPageSize + 1)
            .toList();
        return (
          items: slice.take(tabletRecordPageSize).toList(),
          hasNext: slice.length > tabletRecordPageSize,
        );
      },
    ),
  );

  Future<void> _chooseShipmentLine() async {
    final source = await _pick(
      '选择原发货单',
      ApiPath.shipmentsList,
      ShipmentRead.fromJson,
      (item) => item.code,
      (item) => item.customer,
      summaries: true,
    );
    if (!mounted || source == null) return;
    late final ShipmentRead shipment;
    try {
      shipment = ShipmentRead.fromJson(
        await widget.api.documentRequest(
          _token,
          ApiPath.shipmentsRetrieve(source.id),
        ),
      );
    } catch (error) {
      if (mounted) {
        setState(() => _error = requestFailure(error, '发货单加载失败，请重试。'));
      }
      return;
    }
    if (!mounted) return;
    final available = shipment.lines.where(
      (line) =>
          line.returnable > 0 || (!widget.copy && line.id == _shipmentLineId),
    );
    final selected = await _pickSourceLine(
      '选择 ${shipment.code} 的发货明细',
      available,
      (line) =>
          '${line.specialName ?? line.styleCode} ${line.color} ${line.size} · 可申请 ${line.returnable}',
      empty: '没有可申请的发货明细。',
    );
    if (mounted && selected != null) {
      setState(() {
        _shipmentLineId = selected.id;
        _shipmentLabel =
            '${shipment.code} · ${selected.specialName ?? selected.styleCode} ${selected.color} ${selected.size}';
      });
    }
  }

  String _orderLineLabel(OrderLineRead line) =>
      '${line.styleCode} · ${line.color} / ${line.size}';

  Future<void> _chooseOrder() async {
    final selected = await _pick(
      '选择原订货单',
      ApiPath.ordersList,
      OrderRead.fromJson,
      (item) => item.customerName,
      (item) => item.code,
      query: const {'is_void': 'false'},
      summaries: true,
    );
    if (!mounted || selected == null) return;
    try {
      final order = OrderRead.fromJson(
        await widget.api.documentRequest(
          _token,
          ApiPath.ordersRetrieve(selected.id),
        ),
      );
      if (mounted) {
        setState(() {
          _order = order;
          _orderLine = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = requestFailure(error, '订货单加载失败，请重试。'));
      }
    }
  }

  bool get _garment =>
      widget.kind == DocumentKind.receipt ||
      widget.kind == DocumentKind.returns;
  bool _compact = false;
  bool _picking = false;

  Future<void> _addReceiptLine({bool images = false}) async {
    if (_picking || _submitting || _pending != null) return;
    _picking = true;
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      await _pickReceiptStyle(images);
    } finally {
      _picking = false;
    }
  }

  Future<void> _pickReceiptStyle(bool images) async {
    final choice = images
        ? pickStyleImage(context, widget.api, _token)
        : _pick(
            '选择款号',
            ApiPath.stylesList,
            Style.fromJson,
            (item) => item.name,
            (item) => item.code,
          );
    final style = await choice;
    if (!mounted || style == null) return;
    try {
      final details = await widget.api.style(_token, style.id);
      if (!mounted || _submitting || _pending != null) return;
      final remaining = 250 - _receipts.length - _specials.length;
      if (remaining <= 0) return;
      final used = _receipts.map((row) => row.sku.id).toSet();
      final available = details.skus
          .where((sku) => !used.contains(sku.id))
          .toList();
      if ((widget.kind == DocumentKind.receipt ||
              widget.kind == DocumentKind.returns) &&
          available.length > 1 &&
          ReceiptSkuPicker.fits(context)) {
        final lines = await showTabletPageDialog<List<ReceiptSkuPick>>(
          context,
          height: 558,
          builder: (_) => ReceiptSkuPicker(
            style: style,
            skus: available,
            availableRows: remaining,
            returns: widget.kind == DocumentKind.returns,
          ),
        );
        if (!mounted || lines == null || _submitting || _pending != null) {
          return;
        }
        setState(() {
          for (final line in lines) {
            _receipts.add(
              _ReceiptRow(style, line.sku, unitPrice: line.unitPrice)
                ..quantity.text = '${line.quantity}',
            );
          }
        });
        return;
      }
      final selected = await showDialog<Sku>(
        context: context,
        builder: (pickerContext) => TabletDialog.choices(
          title: Text('${style.code} · 选择色码'),
          children: [
            if (available.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('没有可新增的色码。'),
              ),
            for (final sku in available)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(pickerContext, sku),
                child: Text('${sku.color} / ${sku.size}'),
              ),
          ],
        ),
      );
      if (mounted && selected != null) {
        final row = _ReceiptRow(
          style,
          selected,
          unitPrice: widget.kind == DocumentKind.returns
              ? selected.wholesalePrice
              : null,
        );
        setState(() => _receipts.add(row));
      }
    } catch (error) {
      if (mounted) setState(() => _error = requestFailure(error, '加载色码失败。'));
    }
  }

  (String, VoidCallback)? get _entryStep {
    if (!_garment ||
        _pending != null ||
        _loading ||
        !_templateReady ||
        _submitting) {
      return null;
    }
    if (_newReceipt && _supplier == null) return ('请先选择厂家', _chooseSupplier);
    if (widget.kind == DocumentKind.returns && _customer == null) {
      return ('请先选择客户', _chooseCustomer);
    }
    if (_warehouse == null) return ('请选择入库仓库', _chooseWarehouse);
    if (widget.kind == DocumentKind.receipt && _value('source_ref').isEmpty) {
      return ('请填写来源单号', _sourceFocus.requestFocus);
    }
    if (_receipts.isEmpty && _specials.isEmpty) {
      return ('请添加货品并录入数量', () => _addReceiptLine());
    }
    return null;
  }

  bool _validateSelection() {
    final message = switch (widget.kind) {
      DocumentKind.order when _customer == null => '请选择客户。',
      DocumentKind.order when _receipts.isEmpty && _specials.isEmpty =>
        '请添加订货明细。',
      DocumentKind.returnRequest when _shipmentLineId == null => '请选择原发货明细。',
      DocumentKind.purchase when _supplier == null => '请选择供应商。',
      DocumentKind.purchase
          when _purchases.any(
            (row) => row.garmentStyle != null && row.garmentColor == null,
          ) =>
        '请为所选款号选择成衣颜色。',
      DocumentKind.receipt when _newReceipt && _supplier == null => '请选择厂家。',
      DocumentKind.receipt when _warehouse == null => '请选择入库仓库。',
      DocumentKind.receipt when _receipts.isEmpty => '请新增至少一行入库明细。',
      DocumentKind.receipt when _newReceipt && _receiptPaid == null =>
        '请填写有效的实付金额，最多两位小数。',
      DocumentKind.receipt
          when _newReceipt &&
              _receiptPaid! > BigInt.zero &&
              _receiptTotal != null &&
              _receiptPaid! > _receiptTotal! =>
        '本次实付不能超过入库合计。',
      DocumentKind.receipt
          when _newReceipt &&
              _receiptPaid! > BigInt.zero &&
              (!_canPay || _receiptMethod == null) =>
        '请选择付款方式。',
      DocumentKind.returns when _customer == null => '请选择客户。',
      DocumentKind.returns when _warehouse == null => '请选择退货入库仓库。',
      DocumentKind.returns when _receipts.isEmpty && _specials.isEmpty =>
        '请添加退货明细。',
      DocumentKind.progress when _orderLine == null => '请选择原订货明细。',
      _ => null,
    };
    if (message == null) return true;
    setState(() => _error = message);
    return false;
  }

  Map<String, dynamic> _request() {
    final key = newRequestKey();
    return switch (widget.kind) {
      DocumentKind.order => OrderWrite(
        orderType: _orderType,
        depositPercent: _depositPercent,
        paymentTermDays: _paymentTermDays,
        requestKey: key,
        customerId: _customer!.id,
        dueDate: _value('due_date').isEmpty ? null : _value('due_date'),
        clerkId: _clerk?.id,
        paymentMethod: _payment,
        labelRequirement: _labelRequirement,
        notes: _value('notes'),
        lines: _itemLines(),
      ).toJson(),
      DocumentKind.returnRequest => ReturnWrite(
        requestKey: key,
        shipmentLineId: _shipmentLineId!,
        quantity: int.parse(_value('quantity')),
        reason: _value('reason'),
        notes: _value('notes'),
        lineNotes: _value('line_notes'),
      ).toJson(),
      DocumentKind.style => {
        'request_key': key,
        if (_value('code').isNotEmpty)
          'code': _value('code')
        else if (_bulkCodePrefix.isNotEmpty)
          'bulk_code_prefix': _bulkCodePrefix,
        'name': _value('name'),
        'category': _value('category'),
        'composition': _value('composition'),
        'style_kind': _styleKind,
        'sale_status': _saleStatus.status.code,
        'is_new': _saleStatus == StyleSaleState.fresh,
        if (_value('promotion_price').isNotEmpty)
          'promotion_price': _value('promotion_price'),
        if (_value('sale_price').isNotEmpty) 'sale_price': _value('sale_price'),
        if (_value('color').isNotEmpty)
          'skus': [
            {'color': _value('color'), 'size': _value('size')},
          ],
      },
      DocumentKind.supplier => SupplierWrite(
        requestKey: key,
        code: _optionalValue('code'),
        name: _value('name'),
        contact: _optionalValue('contact'),
        phone: _optionalValue('phone'),
        wechat: _optionalValue('wechat'),
      ).toJson(),
      DocumentKind.customer => CustomerWrite(
        requestKey: key,
        identityImage: _identityImage,
        identityBackImage: _identityBackImage,
        licenseImage: _licenseImage,
        pricingTagId: _customerPricingTag?.id,
        code: _value('code'),
        name: _value('name'),
        contact: _optionalValue('contact'),
        phone: _value('phone'),
        wechat: _optionalValue('wechat'),
        sampleAddress: _value('sample_address'),
        bulkAddress: _value('bulk_address'),
        identityNumber: _optionalValue('identity_number'),
        unifiedCreditCode: _optionalValue('unified_credit_code'),
      ).toJson(),
      DocumentKind.purchase => PurchaseWrite(
        storeId: _purchaseStore?.id,
        requestKey: key,
        supplierId: _supplier!.id,
        orderedOn: _value('ordered_on'),
        dueOn: _value('due_on'),
        notes: _value('notes'),
        lines: [
          for (final row in _purchases)
            PurchaseItemWrite(
              item: row.materialId == null ? row.item.text.trim() : null,
              unit: row.materialId == null ? row.unit.text.trim() : null,
              garmentStyleId: row.garmentStyle?.id,
              garmentColor: row.garmentColor,
              materialId: row.materialId,
              colorCode: row.colorCode,
              quantity: row.quantity.text.trim(),
              unitPrice: row.price.text.trim(),
              notes: row.notes.text.trim(),
            ),
        ],
      ).toJson(),
      DocumentKind.receipt => ReceiptWrite(
        requestKey: key,
        supplierId: _supplier?.id,
        paidAmount: _newReceipt && _receiptPaid! > BigInt.zero
            ? salesCentsText(_receiptPaid!)
            : null,
        paymentMethod: _newReceipt && _receiptPaid! > BigInt.zero
            ? _receiptMethod
            : null,
        warehouseId: _warehouse!.id,
        businessDate: _value('business_date'),
        sourceRef: _value('source_ref'),
        notes: _value('notes'),
        lines: [
          for (final row in _receipts)
            ReceiptLineWrite(
              unitPrice: row.unitPrice,
              skuId: row.sku.id,
              quantity: int.parse(row.quantity.text.trim()),
              notes: row.notes.text.trim(),
            ),
        ],
      ).toJson(),
      DocumentKind.returns => SalesReturnWrite(
        requestKey: key,
        returnType: _returnType,
        customerId: _customer!.id,
        warehouseId: _warehouse!.id,
        notes: _value('notes'),
        lines: _itemLines(),
      ).toJson(),
      DocumentKind.progress => ProgressWrite(
        requestKey: key,
        orderLineId: _orderLine!.id,
        note: _value('note'),
        notes: _value('notes'),
        lineNotes: _value('line_notes'),
      ).toJson(),
    };
  }

  List<OrderItemWrite> _itemLines() {
    final available = <Object>{..._receipts, ..._specials};
    final ordered = [
      for (final row in _initialLines)
        if (available.remove(row)) row,
      ...available,
    ];
    return [
      for (final row in ordered)
        switch (row) {
          final _ReceiptRow row => OrderItemWrite(
            unitPrice:
                widget.kind == DocumentKind.returns && !row.usesCatalogPrice
                ? row.unitPrice
                : null,
            expectedUnitPrice:
                widget.kind == DocumentKind.returns && row.usesCatalogPrice
                ? row.unitPrice
                : row.orderTemplate?.expectedUnitPrice,
            unitDiscountAmount: row.orderTemplate?.unitDiscountAmount,
            enteredUnitPrice: row.orderTemplate?.enteredUnitPrice,
            unitPriceAdjustment: row.orderTemplate?.unitPriceAdjustment,
            usePromotionPrice: row.orderTemplate?.usePromotionPrice,
            orderType: row.orderTemplate?.orderType,
            styleDueDate: row.orderTemplate?.styleDueDate,
            sewWashLabel: row.orderTemplate?.sewWashLabel,
            independentPackaging:
                row.orderTemplate?.independentPackaging == true ? true : null,
            measurementTables: row.orderTemplate?.measurementTables,
            labelOverride: row.orderTemplate?.labelOverride,
            sizeRequirements: row.orderTemplate?.sizeRequirements,
            otherRequirements: row.orderTemplate?.otherRequirements,
            discountPercent: row.orderTemplate?.discountPercent,
            skuId: row.sku.id,
            quantity: int.parse(row.quantity.text.trim()),
            notes: row.notes.text.trim(),
          ),
          final OrderItemWrite special => special,
          _ => throw StateError('Unknown goods line'),
        },
    ];
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final previous = _pending;
    if (previous == null) {
      final form = _form.currentState;
      if (form == null) return;
      if (!validateEntryForm(form)) return;
      if (!_validateSelection()) return;
      if (_garment) {
        for (final (index, row) in _receipts.indexed) {
          final qty = row.quantity.text.trim();
          final price = row.price.text.trim();
          if (_intQuantity(qty) != null ||
              (row.unitPrice == null && (price.isNotEmpty || _needsPrice))) {
            setState(() => _error = '第 ${index + 1} 行的数量或单价无效，请核对。');
            return;
          }
        }
      }
    }
    final editing = widget.source != null && !widget.copy;
    final request = previous ?? _request();
    final containsPrivateIdentifiers =
        widget.kind == DocumentKind.customer &&
        (request.containsKey('identity_number') ||
            request.containsKey('unified_credit_code') ||
            request.containsKey('identity_image') ||
            request.containsKey('identity_back_image') ||
            request.containsKey('license_image'));
    if (editing && previous == null) {
      request.remove('request_key');
      if (widget.kind == DocumentKind.order) request.remove('unit_price');
      request['revision'] = _revision;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      if (previous != null &&
          widget.kind == DocumentKind.receipt &&
          (previous['supplier_id'] != null ||
              previous['paid_amount'] != null)) {
        // A retry may happen after the server has rolled back. Keep the
        // original request until this server can account for its payment.
        try {
          await _receiptCapabilities();
        } catch (error) {
          if (mounted) {
            setState(
              () => _error = requestFailure(error, '未能核对厂家账款，已保留原单，请重试。'),
            );
          }
          return;
        }
      }
      if (widget.kind == DocumentKind.customer &&
          request.containsKey('identity_back_image')) {
        final availability = await widget.api.customerCodeAvailability(
          _token,
          request['code'] as String,
        );
        if (availability.supportsIdentityBackImage != true) {
          throw const ApiFailure(409, '当前服务暂不支持保存身份证国徽面，请联系管理员更新。');
        }
      }
      if (!containsPrivateIdentifiers) {
        await _preferences.setString(_key, jsonEncode(request));
      }
      final legacyReturn =
          widget.kind == DocumentKind.returns &&
          request.containsKey('shipment_line_id');
      await widget.api.documentRequest(
        _token,
        editing
            ? widget.source!.updatePath
            : legacyReturn
            ? ApiPath.returnsCreate
            : widget.kind.path,
        method: editing ? 'PUT' : 'POST',
        body: request,
      );
      await _preferences.remove(_key);
      if (mounted) _close(true);
    } catch (error) {
      final pending = request;
      // A 401 on retry tells us nothing about the original submission.
      if (error is ApiFailure &&
          error.status >= 400 &&
          error.status < 500 &&
          error.status != 401) {
        try {
          await _preferences.remove(_key);
          if (mounted) setState(() => _pending = null);
        } catch (_) {
          if (mounted) setState(() => _pending = pending);
        }
      } else if (mounted) {
        setState(() => _pending = pending);
      }
      if (mounted) {
        setState(() {
          _error = requestFailure(
            error,
            containsPrivateIdentifiers
                ? '暂未确认保存结果，请在当前窗口重试。'
                : '暂未确认提交结果，请重试同一请求。',
          );
        });
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _text(
    String label,
    TextEditingController controller, {
    bool required = true,
    int? limit,
    TextInputType? keyboard,
    String? Function(String)? check,
    bool cell = false,
    bool usePad = false,
    bool active = false,
    bool header = false,
    Widget? suffix,
    ValueChanged<String>? onChanged,
  }) {
    final numeric = keyboard?.index == TextInputType.number.index;
    final input = TextFormField(
      controller: controller,
      enabled: !_submitting,
      maxLength: limit,
      onChanged: onChanged,
      keyboardType: usePad ? TextInputType.none : keyboard,
      enableInteractiveSelection: !usePad,
      focusNode: header && label == '来源单号'
          ? _sourceFocus
          : cell && numeric && (_purchasing || _garment)
          ? _focusNumber(controller)
          : null,
      onTap: usePad
          ? () => _activateNumber(controller)
          : _garment && !numeric
          ? _closeNumberPad
          : null,
      textInputAction: TextInputAction.next,
      textAlign: cell && numeric ? TextAlign.end : TextAlign.start,
      style: cell
          ? salesTableCellStyle
          : numeric
          ? const TextStyle(
              fontSize: TabletUi.body,
              fontFeatures: [FontFeature.tabularFigures()],
            )
          : null,
      decoration: cell && _garment
          ? (numeric ? saleQuantityDecoration : saleCellDecoration).copyWith(
              hintText: label,
              errorMaxLines: 2,
              errorStyle: const TextStyle(fontSize: TabletUi.caption),
            )
          : header && _garment
          ? _entryFieldDecoration.copyWith(
              hintText: required ? '请输入' : '选填',
              counterText: '',
            )
          : InputDecoration(
              counterText: '',
              suffixIcon: suffix,
              enabledBorder: active
                  ? const OutlineInputBorder(
                      borderSide: BorderSide(color: salesPrimary, width: 2),
                    )
                  : null,
              hintText: cell
                  ? label
                  : required
                  ? '请输入'
                  : '选填',
              errorMaxLines: 3,
              constraints: const BoxConstraints(
                minHeight: TabletUi.fieldHeight,
              ),
              contentPadding: header
                  ? const EdgeInsets.symmetric(horizontal: 8, vertical: 6)
                  : _purchasing && numeric && cell
                  ? const EdgeInsets.symmetric(horizontal: 5, vertical: 6)
                  : null,
              isDense: true,
            ),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (required && text.isEmpty) return '请填写$label';
        return check?.call(text);
      },
    );
    final expand =
        label == '整单备注' ||
        (widget.kind == DocumentKind.progress &&
            (label == '跟单内容' || label == '明细备注'));
    final field = expand
        ? ExpandableDocumentNote(
            label: label,
            controller: controller,
            enabled: !_submitting,
            limit: limit ?? 1000,
            child: input,
          )
        : input;
    if (header) return _headerField(label, field);
    return cell
        ? Semantics(label: label, child: field)
        : Padding(
            padding: EdgeInsets.only(bottom: _wideEntry ? 0 : 8),
            child: ListFilterLabel(label, child: field),
          );
  }

  Widget _select(String label, String? value, VoidCallback onTap) => Padding(
    padding: EdgeInsets.only(bottom: _wideEntry ? 0 : 8),
    child: SalesChoiceField(
      compact: true,
      label: label,
      value: value ?? '未选择',
      selected: value != null,
      icon: Icons.search,
      onTap: onTap,
    ),
  );

  Widget _fieldPair(Widget left, Widget right) => LayoutBuilder(
    builder: (context, constraints) => constraints.maxWidth < 440
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [left, right],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: left),
              const SizedBox(width: 8),
              Expanded(child: right),
            ],
          ),
  );

  String? _intQuantity(String value, [int max = 99999999]) {
    final number = int.tryParse(value);
    return number == null || number < 1 || number > max
        ? '请输入 1 至 $max 的整数'
        : null;
  }

  String? _date(String value) {
    final date = DateTime.tryParse(value);
    return date == null || displayDate(date.toIso8601String()) != value
        ? '请输入 YYYY-MM-DD 格式的日期'
        : null;
  }

  double get _labelWidth =>
      widget.kind == DocumentKind.receipt || widget.kind == DocumentKind.returns
      ? 72
      : 64;

  Widget _headerField(String label, Widget field) => Row(
    children: [
      SizedBox(
        width: MediaQuery.textScalerOf(context).scale(_labelWidth),
        child: Text(
          label,
          style: const TextStyle(fontSize: TabletUi.caption, color: salesMuted),
        ),
      ),
      const SizedBox(width: 4),
      Expanded(child: field),
    ],
  );

  static const _entryFieldDecoration = InputDecoration(
    isDense: true,
    contentPadding: EdgeInsets.symmetric(horizontal: 5, vertical: 8),
    enabledBorder: UnderlineInputBorder(
      borderSide: BorderSide(color: salesLineStrong),
    ),
    focusedBorder: UnderlineInputBorder(
      borderSide: BorderSide(color: salesPrimary, width: 2),
    ),
  );

  Widget _receiptHeader({required bool padOpen}) {
    final fields = _documentHeader([
      _select('选择厂家', _supplier?.name, _chooseSupplier),
      _select('选择入库仓库', _warehouse?.name, _chooseWarehouse),
      _dateInput('入库日期', 'business_date'),
      _text(
        '来源单号',
        _field('source_ref'),
        limit: 80,
        header: true,
        onChanged: (_) => setState(() {}),
      ),
      _text(
        '整单备注',
        _field('notes'),
        required: false,
        limit: 1000,
        header: true,
      ),
    ], wideLast: true);
    if (padOpen) return fields;
    final settlement = _newReceipt && _canPay
        ? ListenableBuilder(
            listenable: Listenable.merge([
              for (final row in _receipts) ...[row.quantity, row.price],
            ]),
            builder: (_, _) => GarmentReceiptSettlement(
              amount: _field('paid_amount'),
              method: _receiptMethod,
              onMethod: (method) => setState(() => _receiptMethod = method),
              total: _receiptTotal,
            ),
          )
        : SalesPanel(
            color: salesTint,
            padding: const EdgeInsets.all(12),
            child: Text(
              _newReceipt
                  ? '本账号无付款权限，保存后全额记入厂家应付。'
                  : _supplier == null
                  ? '历史入库单可不选厂家。补选并填全单价后，保存将新增厂家应付。'
                  : (widget.source!.record as ReceiptRead).supplierId == null
                  ? '保存后将按本单金额新增厂家应付。'
                  : '修改入库单不会新增付款，请在「供应商账款」登记或冲销付款。',
            ),
          );
    return LayoutBuilder(
      builder: (context, box) {
        final scale = MediaQuery.textScalerOf(context);
        if (box.maxWidth < scale.scale(748)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [fields, settlement],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Expanded(child: fields),
            SizedBox(width: scale.scale(326), child: settlement),
          ],
        );
      },
    );
  }

  Widget _documentHeader(List<Widget> fields, {bool wideLast = false}) =>
      SalesPanel(
        padding: _garment
            ? const EdgeInsets.symmetric(horizontal: 10, vertical: 2)
            : const EdgeInsets.all(6),
        child: InlineSalesFields(
          saleEntry: _garment,
          height: MediaQuery.textScalerOf(
            context,
          ).scale(_garment ? (_compact ? 36 : 42) : TabletUi.fieldHeight),
          labelWidth: _labelWidth,
          child: LayoutBuilder(
            builder: (context, bounds) {
              final scale = MediaQuery.textScalerOf(context);
              final columns =
                  bounds.maxWidth >=
                      scale.scale(fields.length * (_garment ? 198.0 : 174.0))
                  ? fields.length
                  : bounds.maxWidth >= scale.scale(390)
                  ? 2
                  : 1;
              final width = (bounds.maxWidth - 8 * (columns - 1)) / columns;
              return Wrap(
                spacing: 8,
                runSpacing: InlineSalesFields.gap,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final field in fields)
                    SizedBox(
                      width: wideLast && columns == 2 && field == fields.last
                          ? bounds.maxWidth
                          : width,
                      child: field,
                    ),
                ],
              );
            },
          ),
        ),
      );

  Widget _dateInput(String label, String key) {
    final compact =
        widget.kind == DocumentKind.purchase ||
        widget.kind == DocumentKind.receipt;
    final input = WheelDateInput(
      label: label,
      controller: _field(key),
      decoration: _garment
          ? _entryFieldDecoration.copyWith(
              enabledBorder: InputBorder.none,
              hintText: '年-月-日',
              suffixIconConstraints: const BoxConstraints.tightFor(
                width: 26,
                height: TabletUi.fieldHeight,
              ),
            )
          : compact
          ? const InputDecoration(
              hintText: '年-月-日',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              suffixIconConstraints: BoxConstraints.tightFor(
                width: 26,
                height: TabletUi.fieldHeight,
              ),
              constraints: BoxConstraints(minHeight: TabletUi.fieldHeight),
            )
          : const InputDecoration(
              hintText: '年-月-日',
              constraints: BoxConstraints(minHeight: TabletUi.fieldHeight),
            ),
      onChanged: (_) {},
      validator: (value) =>
          key == 'due_date' &&
              _orderType == OrderType.replenishment &&
              (value?.isEmpty ?? true)
          ? null
          : _date(value ?? ''),
    );
    return compact
        ? _headerField(label, input)
        : Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ListFilterLabel(label, child: input),
          );
  }

  String? _decimal(
    String value, {
    required int scale,
    required int digits,
    bool positive = false,
  }) {
    final pattern = RegExp('^[0-9]{1,$digits}(\\.[0-9]{1,$scale})?\$');
    if (!pattern.hasMatch(value) ||
        (positive && !RegExp('[1-9]').hasMatch(value))) {
      return '请输入有效数值，最多 $scale 位小数';
    }
    return null;
  }

  Widget _archiveInput(
    String label,
    String key,
    int limit, {
    bool required = false,
    String? hint,
    TextInputType? keyboard,
    String? Function(String)? check,
    ValueChanged<String>? onChanged,
  }) => CustomerArchiveInput(
    label: label,
    controller: _field(key),
    enabled: !_submitting && _pending == null,
    maxLength: limit,
    required: required,
    keyboardType: keyboard,
    hint: hint,
    check: check,
    onChanged: onChanged,
  );

  Widget _contacts() => PartnerContacts.form(
    enabled: !_submitting && _pending == null,
    controllerFor: _field,
  );

  List<Widget> _inputs({
    bool usePad = false,
    TextEditingController? active,
  }) => switch (widget.kind) {
    DocumentKind.supplier => [
      SupplierArchiveFields(
        code: _archiveInput('供应商编号', 'code', 48, hint: '留空自动生成'),
        name: _archiveInput('供应商名称', 'name', 120, required: true),
      ),
      _contacts(),
    ],
    DocumentKind.customer => [
      CustomerArchiveHeader(
        api: widget.api,
        token: _token,
        value: _customerPricingTag,
        enabled: !_submitting && _pending == null,
        onSelected: (tag) => setState(() => _customerPricingTag = tag),
        code: _archiveInput(
          '客户编号',
          'code',
          48,
          required: true,
          check: (value) =>
              value == _checkedCustomerCode && _customerCodeAvailable == false
              ? '此客户编号已存在，请换一个编号'
              : null,
          onChanged: (_) => setState(() {
            _checkedCustomerCode = null;
            _customerCodeStatus = null;
            _customerCodeAvailable = null;
          }),
        ),
        name: _archiveInput('客户名称', 'name', 120, required: true),
        checkCode: CustomerCodeCheck(
          checking: _checkingCustomerCode,
          status: _customerCodeStatus,
          available: _customerCodeAvailable,
          onPressed:
              _submitting ||
                  _pending != null ||
                  _checkingCustomerCode ||
                  _value('code').isEmpty
              ? null
              : _checkCustomerCode,
        ),
      ),
      _contacts(),
      CustomerAddresses(
        sample: _archiveInput('样衣地址', 'sample_address', 255),
        bulk: _archiveInput('大货地址', 'bulk_address', 255),
      ),
      CustomerCertificates(
        enabled: !_submitting && _pending == null,
        identityNumber: _archiveInput('身份证号码', 'identity_number', 18),
        creditCode: _archiveInput(
          '营业执照',
          'unified_credit_code',
          18,
          hint: '统一社会信用代码',
        ),
        onImage: (image) =>
            setState(() => _identityImage = image.isEmpty ? null : image),
        onBackImage: (image) =>
            setState(() => _identityBackImage = image.isEmpty ? null : image),
        onLicenseImage: (image) =>
            setState(() => _licenseImage = image.isEmpty ? null : image),
      ),
    ],
    DocumentKind.style => [_styleFields()],
    DocumentKind.purchase => [
      _documentHeader([
        _select('选择供应商', _supplier?.name, _chooseSupplier),
        _headerField(
          '订货门店',
          ListFilterLookup<StoreRead>(
            label: '订货门店',
            allLabel: '未指定',
            value: _purchaseStore,
            showLabel: false,
            embedded: true,
            name: (store) => store.name,
            code: (store) => store.code,
            load: (search, page) async {
              final data = await widget.api.list(
                token: _token,
                path: ApiPath.storesList,
                search: search,
                page: page,
                decode: StoreRead.fromJson,
              );
              return (items: data.items, hasNext: data.hasNext);
            },
            onSelected: (store) => setState(() => _purchaseStore = store),
          ),
        ),
        _dateInput('采购日期', 'ordered_on'),
        _text(
          '整单备注',
          _field('notes'),
          required: false,
          limit: 1000,
          header: true,
        ),
        _dateInput('预计到货', 'due_on'),
      ]),
      const SizedBox(height: 6),
      _purchaseGrid(usePad, active),
    ],
    DocumentKind.receipt => [
      _receiptHeader(padOpen: active != null),
      const SizedBox(height: 10),
      _receiptGrid(usePad: usePad, active: active),
    ],
    DocumentKind.returnRequest => [
      _select('原发货明细', _shipmentLabel, _chooseShipmentLine),
      _text(
        '申请数量',
        _field('quantity'),
        keyboard: TextInputType.number,
        check: _intQuantity,
      ),
      _text('退货原因', _field('reason'), limit: 200),
      _text('整单备注', _field('notes'), required: false, limit: 1000),
      _text('明细备注', _field('line_notes'), required: false, limit: 500),
    ],
    DocumentKind.order => [
      LabelRequirementField(
        value: _labelRequirement ?? defaultLabelRequirement,
        onTap: () async {
          final value = await chooseLabelRequirement(
            context,
            api: widget.api,
            token: _token,
            selected: _labelRequirement ?? defaultLabelRequirement,
          );
          if (mounted && value != null) {
            setState(() => _labelRequirement = value);
          }
        },
      ),
      _fieldPair(
        _select('选择客户', _selectedCustomerLabel, _chooseCustomer),
        _dateInput('交货日期', 'due_date'),
      ),
      _fieldPair(
        _select('选择店员', _clerk?.name, _chooseClerk),
        ListFilterLabel(
          '付款方式',
          child: DropdownButtonFormField<String>(
            initialValue: _payment?.code ?? '',
            items: [
              const DropdownMenuItem(value: '', child: Text('未指定')),
              for (final method in PaymentMethod.values)
                DropdownMenuItem(value: method.code, child: Text(method.label)),
            ],
            onChanged: (code) =>
                setState(() => _payment = PaymentMethod.fromCode(code)),
          ),
        ),
      ),
      _text('整单备注', _field('notes'), required: false, limit: 1000),
      Wrap(
        spacing: 4,
        children: [
          for (final shortcut in orderNoteShortcuts)
            TextButton(
              onPressed: () {
                final field = _field('notes');
                field.text = appendOrderNote(field.text, shortcut);
              },
              child: Text(shortcut),
            ),
        ],
      ),
      for (final row in _receipts)
        SalesPanel(
          key: ObjectKey(row),
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${row.style.code} · ${row.sku.color} / ${row.sku.size}${row.style.saleStatus == null ? '' : ' · ${row.style.saleStatus!.label}'}',
                    ),
                  ),
                  IconButton(
                    tooltip: '移除该行',
                    onPressed: () {
                      setState(() => _receipts.remove(row));
                      WidgetsBinding.instance.addPostFrameCallback(
                        (_) => row.dispose(),
                      );
                    },
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
              _fieldPair(
                _text(
                  '订货件数',
                  row.quantity,
                  keyboard: TextInputType.number,
                  check: _intQuantity,
                ),
                _text('明细备注', row.notes, required: false, limit: 500),
              ),
            ],
          ),
        ),
      const SizedBox(height: 10),
      TabletAction(
        '添加订货款号',
        onPressed: _receipts.length + _specials.length >= 250
            ? null
            : _addReceiptLine,
        icon: Icons.add,
      ),
      for (final line in _specials)
        ListTile(
          onTap: () => _editSpecial(line),
          title: Text(line.specialName!),
          subtitle: Text('单价 ${displayDecimal(line.unitPrice)} 元 · ${line.quantity} 件'),
          trailing: _removeLine(() => setState(() => _specials.remove(line))),
        ),
      _specialAction(),
    ],
    DocumentKind.returns => [
      _documentHeader([
        _select('选择客户', _selectedCustomerLabel, _chooseCustomer),
        _select('选择入库仓库', _warehouse?.name, _chooseWarehouse),
        _headerField(
          '退货类型',
          DropdownButtonFormField<ReturnType>(
            initialValue: _returnType,
            isExpanded: true,
            isDense: true,
            decoration: _entryFieldDecoration.copyWith(
              enabledBorder: InputBorder.none,
            ),
            items: [
              for (final type in ReturnType.values)
                DropdownMenuItem(value: type, child: Text(type.label)),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _returnType = value);
            },
          ),
        ),
        _text(
          '整单备注',
          _field('notes'),
          required: false,
          limit: 1000,
          header: true,
        ),
      ]),
      const SizedBox(height: 10),
      _receiptGrid(usePad: usePad, active: active),
    ],
    DocumentKind.progress => [
      _select('选择原订货单', _order?.code, _chooseOrder),
      if (_order case final order?)
        _select(
          '原订货明细',
          _orderLine == null ? null : _orderLineLabel(_orderLine!),
          () async {
            final line = await _pickSourceLine(
              '选择原订货明细',
              order.lines.where((line) => line.skuId != null),
              _orderLineLabel,
            );
            if (mounted && line != null) setState(() => _orderLine = line);
          },
        ),
      if (_order != null) const SizedBox(height: 8),
      _text('跟单内容', _field('note'), limit: 240),
      _fieldPair(
        _text('整单备注', _field('notes'), required: false, limit: 1000),
        _text('明细备注', _field('line_notes'), required: false, limit: 500),
      ),
    ],
  };

  Widget _styleFields() => SalesPanel(
    padding: const EdgeInsets.all(10),
    child: DocumentFieldGrid(
      maxColumns: 4,
      fields: [
        _text(
          '款号',
          _field('code'),
          limit: 48,
          required: _bulkCodePrefix.isEmpty,
        ),
        ListFilterSelect<String>(
          label: '自动编码号段',
          value: _bulkCodePrefix,
          valueText: _bulkCodePrefixes[_bulkCodePrefix]!,
          options: _bulkCodePrefixes,
          onSelected: (prefix) => setState(() => _bulkCodePrefix = prefix),
        ),
        _text('名称', _field('name'), limit: 120),
        _text(
          '颜色',
          _field('color'),
          required: false,
          limit: 48,
          check: (text) =>
              text.isEmpty && _value('size').isNotEmpty ? '请填写颜色' : null,
        ),
        _text(
          '尺码',
          _field('size'),
          required: false,
          limit: 24,
          check: (text) =>
              text.isEmpty && _value('color').isNotEmpty ? '请填写尺码' : null,
        ),
        DropdownButtonFormField<String>(
          initialValue: _styleKind,
          decoration: const InputDecoration(labelText: '款式分类 *'),
          hint: const Text('请选择'),
          items: const [
            DropdownMenuItem(value: 'basic', child: Text('基础款')),
            DropdownMenuItem(value: 'design', child: Text('设计款')),
          ],
          validator: (value) => value == null ? '请选择款式分类' : null,
          onChanged: (value) => setState(() => _styleKind = value),
        ),
        _text('类别', _field('category'), required: false, limit: 80),
        _text('成分', _field('composition'), required: false, limit: 160),
        _text(
          '售价',
          _field('sale_price'),
          required: false,
          keyboard: const TextInputType.numberWithOptions(decimal: true),
          check: (text) =>
              text.isEmpty ? null : _decimal(text, digits: 8, scale: 2),
        ),
        _text(
          '特价',
          _field('promotion_price'),
          required: false,
          keyboard: const TextInputType.numberWithOptions(decimal: true),
          check: (text) => text.isEmpty
              ? null
              : _decimal(text, digits: 8, scale: 2, positive: true),
        ),
        ListFilterSelect<StyleSaleState>(
          label: '销售状态',
          value: _saleStatus,
          valueText: _saleStatus.label,
          options: {
            for (final status in StyleSaleState.values) status: status.label,
          },
          onSelected: (status) => setState(() => _saleStatus = status),
        ),
      ],
    ),
  );

  Future<void> _editSpecial([OrderItemWrite? line]) async {
    final updated = await openSpecialGoods(
      context,
      widget.api,
      _token,
      line,
      widget.kind == DocumentKind.returns,
    );
    if (!mounted || updated == null) return;
    setState(() {
      if (line == null) {
        _specials.add(updated);
      } else {
        final index = _initialLines.indexOf(line);
        if (index >= 0) _initialLines[index] = updated;
        _specials[_specials.indexOf(line)] = updated;
      }
    });
  }

  TabletAction _specialAction() => TabletAction(
    '特殊货品',
    onPressed:
        _loading ||
            _submitting ||
            !_templateReady ||
            _pending != null ||
            _receipts.length + _specials.length >= 250
        ? null
        : () => _editSpecial(),
  );

  bool get _wideEntry =>
      widget.kind._fullPage || widget.kind == DocumentKind.style;

  Widget _removeLine(VoidCallback onPressed) => IconButton(
    tooltip: '移除该行',
    onPressed: onPressed,
    icon: const Icon(Icons.delete_outline),
  );

  bool get _purchasing =>
      widget.kind == DocumentKind.purchase ||
      widget.kind == DocumentKind.receipt;

  List<PurchaseNumberLine> get _purchaseNumbers => [
    for (final row in _purchases)
      PurchaseNumberLine(
        quantity: row.quantity,
        price: row.price,
        unit: row.unit,
        item: row.item,
        color: row.colorCode,
        catalogMaterial: row.materialId != null,
      ),
    for (final row in _receipts)
      PurchaseNumberLine(
        quantity: row.quantity,
        price: row.price,
        receiptSku: '${row.style.code} · ${row.sku.color} / ${row.sku.size}',
      ),
  ];

  final _numberFocus = <TextEditingController, FocusNode>{};
  TextEditingController? _number;
  bool _padHidden = false;

  void _closeNumberPad() {
    if (_number != null && !_padHidden) setState(() => _padHidden = true);
  }

  void _activateNumber(TextEditingController field) {
    if (!mounted || _submitting || _pending != null) return;
    setState(() {
      _number = field;
      _padHidden = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final node = _numberFocus[field];
      if (!mounted || node?.context == null || _number != field) return;
      node!.requestFocus();
      field.selection = TextSelection(
        baseOffset: 0,
        extentOffset: field.text.length,
      );
      // Keep the style and the amount visible together when the pad opens.
      Scrollable.ensureVisible(node.context!, alignment: _garment ? .84 : .5);
    });
  }

  FocusNode _focusNumber(TextEditingController field) =>
      _numberFocus.putIfAbsent(field, () {
        final node = FocusNode();
        node.addListener(() {
          if (node.hasFocus && (_number != field || _padHidden)) {
            _activateNumber(field);
          }
        });
        return node;
      });

  void _forgetNumber(TextEditingController field) {
    if (field == _number) _number = null;
    final node = _numberFocus.remove(field);
    WidgetsBinding.instance.addPostFrameCallback((_) => node?.dispose());
  }

  void _addPurchaseLine() {
    final row = _PurchaseRow();
    setState(() => _purchases.add(row));
    _activateNumber(row.quantity);
  }

  Widget _purchaseWorkspace() => LayoutBuilder(
    builder: (context, constraints) {
      final lines = _purchaseNumbers;
      final selected = lines.indexWhere((line) => line.includes(_number));
      final index = selected < 0 ? 0 : selected;
      final line = lines.isEmpty ? null : lines[index];
      final field = selected < 0 ? line?.quantity : _number;
      final scale =
          MediaQuery.textScalerOf(context).scale(TabletUi.body) / TabletUi.body;
      final width = (constraints.maxWidth * .34).clamp(276.0, 340.0);
      final wide =
          constraints.maxWidth >= 24 + 508 + 10 + width &&
          constraints.maxHeight >= 438 + (scale - 1) * 130 &&
          scale <= 1.4;
      final showPad =
          wide &&
          !_padHidden &&
          line != null &&
          field != null &&
          (!_garment || selected >= 0);
      return Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          spacing: 10,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _inputs(
                    usePad: wide,
                    active: showPad ? field : null,
                  ),
                ),
              ),
            ),
            if (showPad)
              SizedBox(
                width: width,
                child: PurchaseNumberPad(
                  line: line,
                  index: index,
                  active: field,
                  select: _activateNumber,
                  onClose: () {
                    FocusScope.of(context).unfocus();
                    setState(() => _padHidden = true);
                  },
                  onNext: index + 1 == lines.length
                      ? null
                      : () {
                          final next = lines[index + 1];
                          _activateNumber(
                            field == line.price ? next.price! : next.quantity,
                          );
                        },
                ),
              ),
          ],
        ),
      );
    },
  );

  Widget _purchaseGrid(bool usePad, TextEditingController? active) {
    const columns = <RecordColumn>[
      (title: '序号', width: 36),
      (title: '物料', width: 148),
      (title: '物料色号', width: 64),
      (title: '单位', width: 56),
      (title: '采购数量', width: 76),
      (title: '采购单价', width: 80),
      (title: '操作', width: 48),
    ];
    return SalesPanel(
      child: LayoutBuilder(
        builder: (_, bounds) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: bounds.maxWidth.clamp(508.0, double.infinity),
            child: Column(
              children: [
                const SalesGrid(
                  columns: columns,
                  rows: [],
                  alignEnd: {4, 5},
                  compact: true,
                  horizontalScroll: false,
                  minHeadingHeight: 28,
                ),
                for (final (index, row) in _purchases.indexed)
                  ColoredBox(
                    key: ObjectKey(row),
                    color: active == row.quantity || active == row.price
                        ? salesTint
                        : index.isEven
                        ? salesPaper
                        : salesTableAlternate,
                    child: Column(
                      children: [
                        SalesGrid(
                          columns: columns,
                          compact: true,
                          horizontalScroll: false,
                          showHeader: false,
                          minRowHeight: 52,
                          alignEnd: const {4, 5},
                          dataRowColor: Colors.transparent,
                          rows: [
                            [
                              SalesRecordText('${index + 1}'),
                              Row(
                                children: [
                                  Expanded(
                                    child: row.materialId == null
                                        ? _text(
                                            '物料名称',
                                            row.item,
                                            limit: 120,
                                            cell: true,
                                          )
                                        : Tooltip(
                                            message: row.item.text,
                                            child: Text(
                                              row.item.text,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                  ),
                                  Tooltip(
                                    message: row.materialId == null
                                        ? '选择物料'
                                        : '更换物料',
                                    child: TextButton(
                                      style: TextButton.styleFrom(
                                        minimumSize: const Size(48, 48),
                                        padding: EdgeInsets.zero,
                                      ),
                                      onPressed: () => _chooseMaterial(row),
                                      child: Text(
                                        row.materialId == null ? '选料' : '换料',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (row.colorCode?.isNotEmpty == true)
                                TextButton(
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                    padding: EdgeInsets.zero,
                                  ),
                                  onPressed: () =>
                                      _chooseMaterial(row, colorOnly: true),
                                  child: Text(
                                    row.colorCode!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                )
                              else
                                const SalesRecordText(null),
                              if (row.materialId == null)
                                _text('单位', row.unit, limit: 20, cell: true)
                              else
                                Text(row.unit.text),
                              _text(
                                '采购数量',
                                row.quantity,
                                cell: true,
                                usePad: usePad,
                                active: active == row.quantity,
                                keyboard: const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                check: (text) => _decimal(
                                  text,
                                  digits: 9,
                                  scale: 3,
                                  positive: true,
                                ),
                              ),
                              _text(
                                '采购单价',
                                row.price,
                                cell: true,
                                usePad: usePad,
                                active: active == row.price,
                                keyboard: const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                check: (text) => _decimal(
                                  text,
                                  digits: 8,
                                  scale: row.materialId == null ? 2 : 4,
                                ),
                              ),
                              if (_purchases.length > 1)
                                _removeLine(() {
                                  setState(() {
                                    _forgetNumber(row.quantity);
                                    _forgetNumber(row.price);
                                    _purchases.remove(row);
                                  });
                                  WidgetsBinding.instance.addPostFrameCallback(
                                    (_) => row.dispose(),
                                  );
                                })
                              else
                                const SizedBox.shrink(),
                            ],
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 2, 10, 10),
                          child: Row(
                            spacing: 8,
                            children: [
                              const Text('款号', style: salesTableCellStyle),
                              Expanded(
                                child: purchaseStyleField(
                                  api: widget.api,
                                  token: _token,
                                  value: row.garmentStyle,
                                  onChanged: (style) => setState(() {
                                    if (row.garmentStyle?.id != style?.id) {
                                      row.garmentColor = null;
                                    }
                                    row.garmentStyle = style;
                                  }),
                                ),
                              ),
                              const Text('成衣颜色', style: salesTableCellStyle),
                              Expanded(
                                child: purchaseColorField(
                                  api: widget.api,
                                  token: _token,
                                  styleId: row.garmentStyle?.id,
                                  value: row.garmentColor,
                                  onChanged: (color) =>
                                      setState(() => row.garmentColor = color),
                                ),
                              ),
                              Expanded(
                                child: _text(
                                  '明细备注',
                                  row.notes,
                                  required: false,
                                  limit: 500,
                                  cell: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _lineMoney(BigInt? cents) => Align(
    alignment: Alignment.centerRight,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: SalesRecordText(
        cents == null ? null : salesCentsText(cents),
        emphasized: true,
      ),
    ),
  );

  Widget _receiptGrid({bool usePad = false, TextEditingController? active}) {
    final returns = widget.kind == DocumentKind.returns;
    final lineCount = _receipts.length + _specials.length;
    final slots = (lineCount + 1).clamp(_compact ? 10 : 8, 250);
    final current = _receipts
        .where((r) => active == r.quantity || active == r.price)
        .firstOrNull;
    final scale =
        MediaQuery.textScalerOf(context).scale(TabletUi.tableText) /
        TabletUi.tableText;
    RecordColumn column(String name, double width, [double? withPad]) => (
      title: name,
      width: (current == null ? width : withPad ?? width) * scale,
    );
    return LayoutBuilder(
      builder: (_, bounds) {
        // Give the style name any space left beside the number pad before
        // scrolling to the notes and actions. Eight columns fit on the tablet.
        final styleWidth = (bounds.maxWidth / scale - 394).clamp(110.0, 140.0);
        return SalesPanel(
          child: SaleLineGrid(
            gridKey: ValueKey(
              returns ? 'return-entry-grid' : 'receipt-entry-grid',
            ),
            compact: _compact,
            focusColumns: const {5, 6, 8},
            activeRow: current == null ? null : ObjectKey(current),
            alignEnd: const {5, 6, 7},
            columns: [
              column('序号', 38),
              column('图片', 40),
              column('款号 / 商品', 140, styleWidth),
              column('颜色', 68, 50),
              column('尺码', 42),
              column('数量', 66, 58),
              column('单价（元）', 92, 80),
              column('小计（元）', 94, 86),
              column('明细备注', 130),
              column('操作', 56),
            ],
            rowKeys: [
              for (final row in _receipts) ObjectKey(row),
              for (final line in _specials) ObjectKey(line),
              for (var i = lineCount; i < slots; i++) ValueKey(('empty', i)),
            ],
            rows: [
              for (final (index, row) in _receipts.indexed)
                [
                  SalesRecordText('${index + 1}'),
                  StylePhoto(
                    api: widget.api,
                    token: _token,
                    id: row.style.id,
                    label: '${row.style.code} 款式图',
                    available: row.style.hasStyleImage,
                    size: 30,
                  ),
                  RecordIdentity(row.style.code, row.style.name),
                  SalesRecordText(row.sku.color),
                  SalesRecordText(row.sku.size),
                  _text(
                    returns ? '数量' : '入库件数',
                    row.quantity,
                    cell: true,
                    usePad: usePad,
                    keyboard: TextInputType.number,
                    check: _intQuantity,
                  ),
                  _text(
                    returns ? '退货单价' : '采购单价',
                    row.price,
                    required: _needsPrice,
                    cell: true,
                    usePad: usePad,
                    keyboard: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    check: (value) =>
                        value.isEmpty && !_needsPrice ||
                            garmentUnitCents(value) != null
                        ? null
                        : '最多8位整数和2位小数',
                  ),
                  ListenableBuilder(
                    listenable: Listenable.merge([row.price, row.quantity]),
                    builder: (_, _) => _lineMoney(row.subtotal),
                  ),
                  _text(
                    '明细备注',
                    row.notes,
                    required: false,
                    limit: 500,
                    cell: true,
                  ),
                  _removeLine(() {
                    setState(() {
                      _forgetNumber(row.quantity);
                      _forgetNumber(row.price);
                      _receipts.remove(row);
                    });
                    WidgetsBinding.instance.addPostFrameCallback(
                      (_) => row.dispose(),
                    );
                  }),
                ],
              for (final (index, line) in _specials.indexed)
                [
                  SalesRecordText('${_receipts.length + index + 1}'),
                  const SizedBox.shrink(),
                  TextButton(
                    onPressed: () => _editSpecial(line),
                    child: Text(line.specialName!),
                  ),
                  const SalesRecordText('特殊货品'),
                  const SalesRecordText(null),
                  SalesRecordText('${line.quantity}'),
                  InkWell(
                    onTap: () => _editSpecial(line),
                    child: SalesRecordText(displayDecimal(line.unitPrice)),
                  ),
                  _lineMoney(
                    signedSalesCents(line.unitPrice) == null
                        ? null
                        : signedSalesCents(line.unitPrice)! *
                              BigInt.from(line.quantity),
                  ),
                  SalesRecordText(line.notes),
                  _removeLine(() => setState(() => _specials.remove(line))),
                ],
              for (var i = lineCount; i < slots; i++)
                [
                  SalesRecordText('${i + 1}'),
                  const SizedBox.shrink(),
                  SaleAddStyleCell(
                    index: i,
                    next: i == lineCount,
                    onTap: _submitting ? null : _addReceiptLine,
                  ),
                  for (var column = 0; column < 7; column++)
                    const SizedBox.shrink(),
                ],
            ],
          ),
        );
      },
    );
  }

  Widget _lineSummary() {
    if (widget.kind == DocumentKind.purchase) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        color: salesPaper,
        child: PurchaseEntryTotals(lines: _purchaseNumbers),
      );
    }
    return ListenableBuilder(
      listenable: Listenable.merge([
        for (final row in _receipts) ...[row.quantity, row.price],
        if (_newReceipt) _field('paid_amount'),
      ]),
      builder: (_, _) {
        var quantity = 0;
        var total = BigInt.zero;
        var unknown = 0;
        var unpriced = 0;
        for (final row in _receipts) {
          final qty = int.tryParse(row.quantity.text.trim());
          if (qty != null && qty > 0 && qty <= 99999999) quantity += qty;
          final amount = row.subtotal;
          if (amount == null) {
            unknown++;
            if (row.price.text.trim().isEmpty) unpriced++;
          } else {
            total += amount;
          }
        }
        for (final line in _specials) {
          quantity += line.quantity;
          final cents = signedSalesCents(line.unitPrice);
          if (cents == null) {
            unknown++;
          } else {
            total += cents * BigInt.from(line.quantity);
          }
        }
        final returns = widget.kind == DocumentKind.returns;
        final paid = returns
            ? null
            : _newReceipt
            ? _receiptPaid
            : salesCents((widget.source!.record as ReceiptRead).paidAmount);
        final balance = paid == null || unknown != 0 ? null : total - paid;
        return DocumentTotalsBar(
          compact: _compact,
          counts: [
            (_receipts.map((row) => row.style.id).toSet().length, '款'),
            (_receipts.length + _specials.length, '行'),
            (quantity, '件'),
          ],
          figures: [
            if (unknown != 0)
              (
                unknown == unpriced ? '未填单价' : '请核对数量和单价',
                '$unknown 行',
                salesMuted,
              ),
            (
              returns ? '退货合计' : '入库合计',
              unknown == 0 ? formatSaleMoney(total) : '—',
              salesPrimary,
            ),
            if (paid != null && !returns) ...[
              (_newReceipt ? '实付' : '已付', formatSaleMoney(paid), salesInk),
              (
                balance?.isNegative == true ? '超付' : '未付',
                formatSaleMoney(balance?.abs()),
                balance?.isNegative == true ? salesErrorInk : salesWarning,
              ),
            ],
          ],
        );
      },
    );
  }

  String get _entryTitle {
    final source = widget.source;
    if (source == null) return widget.kind.title;
    final action = widget.copy ? '复制' : (_wideEntry ? '编辑' : '修改');
    return '$action${source.label} · ${source.code}';
  }

  TabletAction _submitAction({bool pageAction = false}) {
    final label = _submitting
        ? '提交中…'
        : _pending != null
        ? '重试提交'
        : widget.kind == DocumentKind.receipt && widget.source == null
        ? '确认入库'
        : '保存';
    final submit =
        _loading || _submitting || !_templateReady || _entryStep != null
        ? null
        : _submit;
    return pageAction
        ? TabletAction.documentSave(label, onPressed: submit)
        : TabletAction(label, primary: true, onPressed: submit);
  }

  TabletAction _addLineAction() {
    final purchase = widget.kind == DocumentKind.purchase;
    final unavailable =
        _loading || _submitting || !_templateReady || _pending != null;
    return TabletAction(
      purchase
          ? '新增采购明细'
          : widget.kind == DocumentKind.returns
          ? '添加退货款号'
          : '新增入库明细',
      icon: Icons.add,
      onPressed:
          unavailable ||
              (purchase
                      ? _purchases.length
                      : _receipts.length + _specials.length) >=
                  250
          ? null
          : purchase
          ? _addPurchaseLine
          : _addReceiptLine,
    );
  }

  Widget _partnerPage() => CustomerArchivePage(
    title: widget.kind.title,
    onBack: _submitting ? null : _leave,
    editing: false,
    pending: _pending != null && !_submitting,
    save: _submitAction(pageAction: true),
    error: _loading ? null : _error,
    child: _loading
        ? const Center(child: td.TLoading())
        : Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                if (_pending != null)
                  facts([('提交状态', '上次结果暂未确认，可继续重试同一请求。')])
                else if (_templateReady)
                  ..._inputs()
                else
                  TabletAction('重新读取', onPressed: _restore),
              ],
            ),
          ),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: widget.onClose != null,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && widget.onClose == null) _leave();
    },
    child: Material(
      color: salesCanvas,
      child: widget.kind._partner
          ? _partnerPage()
          : SizedBox(
              width: MediaQuery.sizeOf(
                context,
              ).width.clamp(0.0, _wideEntry ? 1240.0 : 680.0),
              child: Column(
                mainAxisSize: widget.kind._fullPage
                    ? MainAxisSize.max
                    : MainAxisSize.min,
                children: [
                  if (widget.kind._fullPage)
                    SaleEntryToolbar(
                      title: _entryTitle,
                      editing: widget.source != null && !widget.copy,
                      pending: _pending != null && !_submitting,
                      compactSale: _compact,
                      onToggleDensity: _garment
                          ? () => setState(() => _compact = !_compact)
                          : null,
                      tools: [
                        if (_garment)
                          TabletAction(
                            '图片选款',
                            icon: Icons.image_outlined,
                            onPressed:
                                _loading ||
                                    _submitting ||
                                    !_templateReady ||
                                    _pending != null ||
                                    _receipts.length + _specials.length >= 250
                                ? null
                                : () => _addReceiptLine(images: true),
                          ),
                        _addLineAction(),
                        if (widget.kind == DocumentKind.returns)
                          _specialAction(),
                      ],
                      back: TabletAction(
                        '返回',
                        onPressed: _submitting ? null : _leave,
                      ),
                      save: _submitAction(pageAction: true),
                    )
                  else ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      color: widget.source != null && !widget.copy
                          ? salesEditTint
                          : salesPaper,
                      child: SalesTitle(
                        _entryTitle,
                        action: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_wideEntry) _submitAction(pageAction: true),
                            TabletCloseButton(
                              onPressed: _submitting ? null : _leave,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 1, color: salesLine),
                  ],
                  if (_entryStep case (final label, final action))
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: _picking ? null : action,
                        icon: const Icon(Icons.arrow_forward, size: 18),
                        label: Text(label),
                      ),
                    ),
                  if (_wideEntry && _error != null) EntryErrorBanner(_error!),
                  Flexible(
                    fit: widget.kind._fullPage ? FlexFit.tight : FlexFit.loose,
                    child: _loading
                        ? const Center(heightFactor: 2, child: td.TLoading())
                        : Form(
                            key: _form,
                            child:
                                (_purchasing || _garment) &&
                                    _templateReady &&
                                    _pending == null
                                ? IgnorePointer(
                                    ignoring: _submitting,
                                    child: _purchaseWorkspace(),
                                  )
                                : ListView(
                                    shrinkWrap: !widget.kind._fullPage,
                                    padding: const EdgeInsets.all(10),
                                    children: [
                                      if (_pending != null)
                                        facts([('提交状态', '上次结果暂未确认，可继续重试同一请求。')])
                                      else if (_templateReady)
                                        ..._inputs()
                                      else
                                        TabletAction(
                                          '重新读取',
                                          onPressed: _restore,
                                        ),
                                      if (!_wideEntry && _error != null)
                                        EntryErrorBanner(_error!),
                                    ],
                                  ),
                          ),
                  ),
                  if (_wideEntry &&
                      widget.kind != DocumentKind.style &&
                      _templateReady &&
                      _pending == null)
                    _lineSummary()
                  else if (!_wideEntry)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: const BoxDecoration(
                        color: salesPaper,
                        border: Border(top: BorderSide(color: salesLine)),
                      ),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: _submitAction(),
                      ),
                    ),
                ],
              ),
            ),
    ),
  );
}
