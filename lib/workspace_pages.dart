import 'display_decimal.dart';
import 'tablet_access.dart';
import 'sample_workbench.dart';
import 'sales_amount.dart';
import 'special_goods.dart';
import 'package:flutter/material.dart';

import 'api.dart';
import 'basic_settings_table.dart';
import 'document_share_image.dart';
import 'app_update_panel.dart';
import 'customer_archive_views.dart';
import 'customer_portal.dart';
import 'customer_receipts.dart';
import 'customer_pricing.dart';
import 'customer_price_directory.dart';
import 'dispatch_basket.dart';
import 'document_entry.dart';
import 'document_list_columns.dart';
import 'document_list_filters.dart';
import 'document_actions.dart';
import 'document_origin.dart';
import 'employee_editor.dart';
import 'generated/api_schema.dart';
import 'goods_catalog.dart';
import 'label_requirement.dart';
import 'label_category_settings.dart';
import 'order_fulfillment.dart';
import 'order_batch_columns.dart';
import 'order_deposit.dart';
import 'order_deposit_refund.dart';
import 'order_production_export.dart';
import 'order_line_terms.dart' show orderMeasurementRequirements;
import 'order_production_sheet.dart';
import 'partner_accounts.dart';
import 'password_settings.dart';
import 'posted_notes.dart';
import 'production_follow_up.dart';
import 'record_pages.dart';
import 'sales_home.dart';
import 'sales_dashboard.dart';
import 'sales_shell.dart';
import 'search_picker.dart';
import 'sales_theme.dart';
import 'tablet_filter_panel.dart';
import 'style_details.dart';
import 'stock_list.dart';
import 'supplier_payables.dart';
import 'trade_partner_forms.dart';

enum _Directory {
  supplier('供应商', ApiPath.suppliersList),
  customer('客户', ApiPath.customersList),
  warehouse('仓库', ApiPath.warehousesList),
  order('订货单', ApiPath.ordersList);

  const _Directory(this.label, this.path);
  final String label, path;

  (String, String) decode(Map<String, dynamic> json) {
    switch (this) {
      case order:
        final record = OrderRead.fromJson(json);
        return (
          record.code,
          customerDocumentLabel(record.customerCode, record.customerName),
        );
      case supplier:
        final record = SupplierRead.fromJson(json);
        return (record.name, record.code);
      case customer:
        final record = Customer.fromJson(json);
        return (record.name, record.code);
      case warehouse:
        final record = WarehouseRead.fromJson(json);
        return (record.name, record.code);
    }
  }

  Widget Function(ValueChanged<String>) shortcut(ErpApi api, String token) =>
      (search) => Builder(
        builder: (context) => TabletAction(
          '选$label搜索',
          icon: Icons.manage_search,
          onPressed: () async {
            final selected = await showDialog<(String, String)>(
              context: context,
              builder: (_) => SearchPicker<(String, String)>(
                title: '选择$label',
                hint: this == order ? '订单号、客户或款号' : '$label名称或编号',
                label: (item) => item.$1,
                code: (item) => item.$2,
                load: (query, page) async {
                  final result = await api.list(
                    token: token,
                    path: path,
                    decode: decode,
                    search: query,
                    page: page,
                    query: this == order
                        ? const {}
                        : const {'include_inactive': 'true'},
                  );
                  return (items: result.items, hasNext: result.hasNext);
                },
              ),
            );
            if (context.mounted && selected != null) search(selected.$1);
          },
        ),
      );
}

class WorkspacePages extends StatefulWidget {
  const WorkspacePages({
    super.key,
    required this.section,
    required this.api,
    required this.employee,
    required this.onNewOrder,
    this.onDirectSale,
    this.onStock,
    this.homeTasks = const [],
    this.restoringDrafts = false,
    this.stockFirst = false,
    this.scannedCode = '',
    this.refreshRevision = 0,
    this.beforeAppUpdate,
    this.onChangePassword,
    this.checkForUpdateOnOpen = false,
  });

  final SalesSection section;
  final ErpApi api;
  final LoginResult employee;
  final VoidCallback onNewOrder;
  final VoidCallback? onDirectSale, onStock;
  final List<ResumeTask> homeTasks;
  final bool restoringDrafts, stockFirst;
  final String scannedCode;
  final int refreshRevision;
  final Future<void> Function()? beforeAppUpdate;
  final Future<void> Function(String, String)? onChangePassword;
  final bool checkForUpdateOnOpen;

  @override
  State<WorkspacePages> createState() => _WorkspacePagesState();
}

class _WorkspacePagesState extends State<WorkspacePages> {
  int _revision = 0;
  void _documentChanged() {
    if (mounted) setState(() => _revision++);
  }

  int _basicTab = 0;
  late int _productTab = widget.stockFirst ? 1 : 0;
  bool _includeInactive = false;
  bool _canCreateCustomer = false;
  bool _canChangeCustomer = false;
  bool _includeInactiveSupplier = false;
  bool _canCreateSupplier = false;
  bool _canChangeSupplier = false;
  late final _productTabsOpened = <int>{_productTab};
  bool _catalogPictures = false;
  Future<StaffManagementOptions>? _staffOptions;
  Future<EmployeeCapabilities>? _catalogPermissions;

  SalesSection get section => widget.section;
  ErpApi get api => widget.api;
  LoginResult get employee => widget.employee;
  VoidCallback get onNewOrder => widget.onNewOrder;

  String get _token => employee.token;

  @override
  void initState() {
    super.initState();
    _loadCatalogPermissions();
  }

  @override
  void didUpdateWidget(covariant WorkspacePages oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.section != section ||
        oldWidget.api != api ||
        oldWidget.employee.token != _token) {
      _loadCatalogPermissions();
    }
  }

  void _loadCatalogPermissions() {
    _catalogPermissions = section == SalesSection.products
        ? api.employeeCapabilities(_token)
        : null;
    _catalogPermissions?.ignore();
  }

  Widget _entry(DocumentKind kind) => TabletAction(
    kind.title,
    primary: true,
    onPressed: () async {
      final created = await openDocumentEntry(
        context,
        kind: kind,
        api: api,
        employee: employee,
      );
      if (mounted && created == true) {
        setState(() => _revision++);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('已保存。')));
      }
    },
    icon: Icons.add,
  );

  Widget _records<T>({
    required String title,
    required String path,
    required String hint,
    required String empty,
    required T Function(Map<String, dynamic>) decode,
    required List<RecordColumn> columns,
    required List<Widget> Function(T) cells,
    Widget? action,
    bool compact = false,
    Color Function(T)? rowColor,
    Widget? legend,
    _Directory? directory,
    bool active = true,
    bool includeOrderFilters = false,
    Widget Function(T)? summaryRow,
    Set<int> alignEnd = const {},
    String? searchLabel,
    String initialQuery = '',
    Iterable<DocumentLine> Function(T item)? documentLines,
    DocumentListKind? documentKind,
    DocumentDetailTable<T>? detailTable,
    ValueChanged<T>? onOpen,
  }) => RecordList<T>(
    filterRevision: _revision + widget.refreshRevision,
    active: active,
    keywordAction: directory?.shortcut(api, _token),
    alignEnd: alignEnd,
    searchLabel: searchLabel,
    title: title,
    inlineCount: true,
    compact: compact,
    rowColor: rowColor,
    summaryRow: summaryRow,
    documentLines: documentLines,
    documentKind: documentKind,
    detailTable: detailTable,
    onOpen: onOpen,
    legend: legend,
    action: action,
    hint: hint,
    initialQuery: initialQuery,
    empty: empty,
    columns: columns,
    cells: cells,
    salesSource: includeOrderFilters || documentKind != null
        ? SalesListSource(
            api: api,
            token: _token,
            path: path,
            decode: decode,
            dateLabel: '订货日期',
            showOrderStatus: true,
          )
        : null,
    load: includeOrderFilters || documentKind != null
        ? null
        : (query, page) => api.list(
            token: _token,
            path: path,
            decode: decode,
            search: query,
            page: page,
          ),
  );

  late final _basket = DispatchBasket.forEmployee(api, employee);
  late Future<void> _basketLoad = _basket.load();

  bool _openingHomeRecord = false;
  Future<void> _openHomeRecord(
    HomeRecord item, {
    bool shipment = false,
    bool ship = false,
  }) async {
    if (_openingHomeRecord) return;
    final access = TabletAccess.of(context);
    if (access?.allows(shipment ? 'fulfillment' : 'orders') == false) return;
    if (access?.allows('fulfillment') == false) ship = false;
    _openingHomeRecord = true;
    try {
      if (shipment) {
        final sale = ShipmentRead.fromJson(
          await api.documentRequest(
            _token,
            ApiPath.shipmentsRetrieve(item.documentId),
          ),
        );
        if (mounted) {
          await showShipmentDetails(
            context,
            sale,
            api: api,
            token: _token,
            employee: employee,
            onChanged: _documentChanged,
          );
        }
        return;
      }
      final order = await api.order(_token, item.documentId);
      if (!mounted) return;
      if (ship) {
        if (order.pending <= 0) {
          _documentChanged();
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('该单已无待发数量，首页已刷新。')));
          return;
        }
        if (await shipHomeOrder(context, api, employee, order) == true) {
          _documentChanged();
        }
      } else {
        await showOrderDetails(
          context,
          order,
          api: api,
          token: _token,
          employee: employee,
          onChanged: _documentChanged,
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(requestFailure(error, '读取单据失败，请重试。'))),
        );
      }
    } finally {
      _openingHomeRecord = false;
    }
  }

  Widget _board(SalesDashboard data, Widget? resume) => SalesBoard(
    data: data,
    resume: resume,
    onList: (kind) async {
      final row = await chooseHomeRecord(context, api, _token, kind);
      if (row != null && mounted) {
        await _openHomeRecord(
          row,
          shipment: kind == HomeList.shipments,
          ship: kind.isDue && data.canShip,
        );
      }
    },
    onDue: (row) => _openHomeRecord(row, ship: data.canShip),
    onStyle: (item) {
      if (TabletAccess.of(context)?.permits('catalog') == false) return;
      showStyleDetails(
        context,
        api,
        _token,
        id: item.styleId,
        code: item.code,
        hasImage: item.hasImage,
      );
    },
    photo: (item) => StylePhoto(
      api: api,
      token: _token,
      id: item.styleId,
      label: item.code,
      available: item.hasImage,
      size: 38,
      thumbnail: true,
      expandable: false,
    ),
  );

  Widget _home() => FutureBuilder<void>(
    future: _basketLoad,
    builder: (context, snapshot) => ListenableBuilder(
      listenable: _basket,
      builder: (context, _) {
        final picks = _basket.items.values;
        final loading = snapshot.connectionState == ConnectionState.waiting;
        return SalesHome(
          key: ValueKey(_revision),
          loadSummary: () => api.summary(_token),
          board: _board,
          onOrder: onNewOrder,
          onSale: widget.onDirectSale,
          onStock: widget.onStock,
          onDispatch: () =>
              openOrderDispatch(context, api, employee, _documentChanged),
          restoring: widget.restoringDrafts || loading,
          tasks: [
            ...widget.homeTasks,
            if (TabletAccess.of(context)?.allows('fulfillment') != false &&
                !loading &&
                snapshot.hasError)
              ResumeTask(
                name: '配货列表',
                kind: '订货发货',
                state: '读取失败',
                warning: true,
                quantity: '—',
                action: '重新读取',
                icon: Icons.local_shipping_outlined,
                onOpen: () => setState(() {
                  _basketLoad = _basket.load();
                }),
              )
            else if (TabletAccess.of(context)?.allows('fulfillment') != false &&
                !loading &&
                picks.isNotEmpty)
              ResumeTask(
                name: '配货列表',
                kind: '订货发货',
                state: '待核对',
                quantity:
                    '${picks.length} 行 · ${picks.fold<int>(0, (sum, pick) => sum + pick.quantity)} 件',
                action: '继续配货',
                icon: Icons.local_shipping_outlined,
                onOpen: () => openOrderDispatch(
                  context,
                  api,
                  employee,
                  _documentChanged,
                  showBasketInitially: true,
                ),
              ),
          ],
        );
      },
    ),
  );

  Widget _workspace({required Widget child}) =>
      Padding(padding: pageInsets, child: child);

  @override
  Widget build(BuildContext context) => switch (section) {
    SalesSection.products => _products(),
    SalesSection.customers => _workspace(child: _customerList(context)),
    SalesSection.customerReceivables => _workspace(
      child: _customerReceivables(),
    ),
    SalesSection.suppliers => _workspace(child: _supplierList()),
    SalesSection.supplierPayables => _workspace(
      child: SupplierPayables(
        api: api,
        employee: employee,
        refreshRevision: _revision + widget.refreshRevision,
        onChanged: _documentChanged,
      ),
    ),
    SalesSection.orders => _workspace(child: _orders(context)),
    SalesSection.purchase => _workspace(child: _purchases(context)),
    SalesSection.returns => _returns(context),
    SalesSection.receipt => _workspace(child: _receipts(context)),
    SalesSection.work => _workspace(
      child: SampleWorkbench(
        initialCode: widget.scannedCode,
        key: ValueKey(_token),
        api: api,
        token: _token,
      ),
    ),
    SalesSection.production when TabletAccess.of(context)?.followUp != true =>
      const Center(child: Text('当前账号没有平板生产跟单权限')),
    SalesSection.production
        when !TabletAccess.of(context)!.tasks &&
            TabletAccess.of(context)!.menus == null =>
      _workspace(child: _production(context)),
    SalesSection.production => _workspace(
      child: ProductionFollowUp(api: api, token: _token, records: _production),
    ),
    SalesSection.staff => _workspace(child: _staff(context)),
    SalesSection.home => _home(),
    SalesSection.password => _settingsForm(
      widget.onChangePassword == null
          ? const SizedBox.shrink()
          : PasswordSettingsPanel(onChange: widget.onChangePassword!),
    ),
    SalesSection.appUpdate => _settingsForm(
      AppUpdatePanel(
        beforeInstall: widget.beforeAppUpdate,
        checkOnOpen: widget.checkForUpdateOnOpen,
      ),
    ),
    SalesSection.fulfillment => throw StateError(
      'Use the fulfillment route for sales orders',
    ),
  };

  Widget _settingsForm(Widget form) => ListView(
    padding: pageInsets,
    children: [
      Align(
        alignment: AlignmentDirectional.topStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SizedBox(width: double.infinity, child: form),
        ),
      ),
    ],
  );

  Widget _products() {
    final access = TabletAccess.of(context);
    bool allowed(String key) => access?.permits(key) ?? true;
    const labels = ['货品查询', '当前库存', '库存流水', '基本设置'];
    final tabs = [
      for (int i = 0; i < 3; i++)
        if (allowed(TabletAccess.products[i])) i,
      if (allowed('specialGoods') || allowed('labels')) 3,
    ];
    if (tabs.isEmpty) return const Center(child: Text('当前账号无权访问货品管理。'));
    if (!tabs.contains(_productTab)) _productTab = tabs.first;
    _productTabsOpened.removeWhere((i) => !tabs.contains(i));
    _productTabsOpened.add(_productTab);
    if (!allowed('specialGoods')) _basicTab = 1;
    if (!allowed('labels')) _basicTab = 0;
    if (access?.menus != null) {
      api.androidMenu =
          TabletAccess.products[_productTab == 3 ? 3 + _basicTab : _productTab];
    }
    return _workspace(
      child: Column(
        children: [
          SalesTabs(
            labels: [for (final tab in tabs) labels[tab]],
            action: _productTab == 0 ? _catalogActions() : null,
            selected: tabs.indexOf(_productTab),
            onSelect: (index) {
              final tab = tabs[index];
              if (_productTab == tab) return;
              FocusManager.instance.primaryFocus?.unfocus();
              setState(() {
                _productTab = tab;
                _productTabsOpened.add(tab);
              });
            },
          ),
          const SizedBox(height: 8),
          Expanded(
            child: IndexedStack(
              index: _productTab,
              sizing: StackFit.expand,
              children: [
                if (_productTabsOpened.contains(0))
                  GoodsCatalog(
                    api: api,
                    token: _token,
                    active: _productTab == 0,
                    pictures: _catalogPictures,
                    initialQuery: widget.scannedCode,
                    refreshRevision: _revision,
                  )
                else
                  const SizedBox.shrink(),
                if (_productTabsOpened.contains(1))
                  StockList(
                    api: api,
                    token: _token,
                    active: _productTab == 1,
                    showFiltersInitially: false,
                  )
                else
                  const SizedBox.shrink(),
                if (_productTabsOpened.contains(2))
                  StockMovementList(
                    api: api,
                    token: _token,
                    active: _productTab == 2,
                    keywordAction: _Directory.warehouse.shortcut(api, _token),
                  )
                else
                  const SizedBox.shrink(),
                if (_productTabsOpened.contains(3))
                  _basicTab == 0
                      ? SpecialGoodsSettings(
                          api: api,
                          token: _token,
                          onSelect: (tab) => setState(() => _basicTab = tab),
                        )
                      : LabelCategoryPanel(
                          api: api,
                          token: _token,
                          onSelect: (tab) => setState(() => _basicTab = tab),
                        ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _catalogActions() => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 8,
    children: [
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: false, label: Text('列表')),
          ButtonSegment(value: true, label: Text('图片')),
        ],
        selected: {_catalogPictures},
        showSelectedIcon: false,
        style: salesQuerySegmentStyle,
        onSelectionChanged: (value) =>
            setState(() => _catalogPictures = value.single),
      ),
      FutureBuilder<EmployeeCapabilities>(
        future: _catalogPermissions,
        builder: (context, snapshot) {
          final permissions =
              snapshot.data?.androidPermissions ??
              snapshot.data?.permissions ??
              const [];
          final canCreate =
              snapshot.connectionState == ConnectionState.done &&
              permissions.contains('product.view_style') &&
              permissions.contains('product.add_style');
          return canCreate
              ? _entry(DocumentKind.style)
              : const SizedBox.shrink();
        },
      ),
    ],
  );

  Future<void> _openReceivable(CustomerReceivable item) async {
    final created = await openCustomerReceipt(
      context,
      api,
      employee,
      item.id,
      workspace: WorkspaceDetails.maybeOf(context),
    );
    if (mounted && created == true) setState(() => _revision++);
  }

  Widget _customerReceivables() => CustomerBalanceList(
    revision: _revision + widget.refreshRevision,
    chooseCustomer: _Directory.customer.shortcut(api, _token),
    onRefresh: _documentChanged,
    onOpen: _openReceivable,
    load: (query, page) => api.list(
      token: _token,
      path: ApiPath.customersReceivablesList,
      decode: CustomerReceivable.fromJson,
      search: query,
      page: page,
    ),
  );

  Future<void> _openPartner<T>(
    T item, {
    required String title,
    required Future<({T item, bool canChange})> Function() load,
    required Widget Function(T) showFacts,
    required Future<T?> Function(BuildContext, T, VoidCallback) edit,
    bool startEditing = false,
  }) async {
    Future<({T? item, bool ruleChanged})> change(
      BuildContext context,
      T item,
    ) async {
      var ruleChanged = false;
      final result = await edit(context, item, () => ruleChanged = true);
      if (mounted && (result != null || ruleChanged)) {
        setState(() => _revision++);
      }
      return (item: result, ruleChanged: ruleChanged);
    }

    if (startEditing) {
      try {
        final record = await load();
        if (!mounted) return;
        if (!record.canChange) throw const ApiFailure(403, '没有编辑此档案的权限。');
        await change(context, record.item);
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(requestFailure(error, '档案读取失败，请重试。'))),
          );
        }
      }
      return;
    }

    Future<({T item, bool canChange})>? record;
    T? updated;
    await showDetailSurface(
      context,
      buildDetail: (close) => StatefulBuilder(
        builder: (context, refresh) => FutureBuilder(
          future: record ??= load(),
          builder: (context, snapshot) {
            final current = updated ?? snapshot.data?.item ?? item;
            final ready =
                snapshot.connectionState == ConnectionState.done &&
                snapshot.hasData;
            void reload() {
              if (!context.mounted) return;
              refresh(() {
                updated = null;
                record = null;
              });
            }

            final editButton = ready && snapshot.data!.canChange
                ? TabletAction(
                    '编辑',
                    primary: true,
                    icon: Icons.edit_outlined,
                    onPressed: () async {
                      final result = await change(context, current);
                      if (!context.mounted) return;
                      if (result.item != null) {
                        refresh(() => updated = result.item);
                      } else if (result.ruleChanged) {
                        reload();
                      }
                    },
                  )
                : null;
            final canViewPrices =
                ready && current is Customer && current.stylePrices != null;
            return DocumentDetailPage(
              title: title,
              close: close,
              headingActions: canViewPrices || editButton != null
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: [
                        if (canViewPrices)
                          TabletAction(
                            '客户约定价',
                            icon: Icons.price_change_outlined,
                            onPressed: () => openCustomerPrices(
                              context,
                              api,
                              _token,
                              customer: current,
                              onChanged: () {
                                _documentChanged();
                                reload();
                              },
                            ),
                          ),
                        ?editButton,
                      ],
                    )
                  : null,
              children: [
                if (snapshot.connectionState == ConnectionState.waiting)
                  const LinearProgressIndicator(minHeight: 2),
                if (snapshot.hasError)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      icon: const Icon(Icons.refresh),
                      onPressed: reload,
                      label: Text(requestFailure(snapshot.error!, '档案读取失败，重试')),
                    ),
                  ),
                if (ready && current is Customer)
                  CustomerPortalActions(
                    customer: current,
                    api: api,
                    token: _token,
                  ),
                showFacts(current),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _openCustomer(Customer item, {bool startEditing = false}) =>
      _openPartner(
        item,
        title: '客户详情',
        load: () => api.customerRecord(_token, item.id, includeInactive: true),
        showFacts: CustomerArchiveFacts.new,
        edit: (context, customer, onRuleChanged) => editCustomerRecord(
          context,
          api: api,
          token: _token,
          customer: customer,
          onRuleChanged: onRuleChanged,
        ),
        startEditing: startEditing,
      );

  Widget _customerList(BuildContext context) => CustomerArchiveList(
    revision: _revision + widget.refreshRevision,
    onOpen: _openCustomer,
    onEdit: _canChangeCustomer
        ? (customer) => _openCustomer(customer, startEditing: true)
        : null,
    manageTypes: TabletAction(
      '管理客户类型',
      icon: Icons.tune_rounded,
      onPressed: () =>
          openCustomerPrices(context, api, _token, onChanged: _documentChanged),
    ),
    create: _canCreateCustomer ? _entry(DocumentKind.customer) : null,
    includeInactive: _includeInactive,
    onScopeChanged: (value) {
      if (_includeInactive == value) return;
      setState(() {
        _includeInactive = value;
        _revision++;
      });
    },
    load: (query, page) => api.list(
      token: _token,
      path: ApiPath.customersList,
      decode: Customer.fromJson,
      search: query,
      page: page,
      query: {if (_includeInactive) 'include_inactive': 'true'},
      onCapabilities: ({required canCreate, required canChange}) {
        if (mounted &&
            (_canCreateCustomer != canCreate ||
                _canChangeCustomer != canChange)) {
          setState(() {
            _canCreateCustomer = canCreate;
            _canChangeCustomer = canChange;
          });
        }
      },
    ),
  );

  Future<void> _openSupplier(SupplierRead item, {bool startEditing = false}) =>
      _openPartner(
        item,
        title: '供应商详情',
        load: () => api.supplierRecord(_token, item.id, includeInactive: true),
        showFacts: SupplierArchiveFacts.new,
        edit: (context, supplier, _) => editSupplierRecord(
          context,
          api: api,
          token: _token,
          supplier: supplier,
        ),
        startEditing: startEditing,
      );

  Widget _supplierList() => SupplierArchiveList(
    revision: _revision + widget.refreshRevision,
    onOpen: _openSupplier,
    onEdit: _canChangeSupplier
        ? (supplier) => _openSupplier(supplier, startEditing: true)
        : null,
    create: _canCreateSupplier ? _entry(DocumentKind.supplier) : null,
    includeInactive: _includeInactiveSupplier,
    onScopeChanged: (value) {
      if (_includeInactiveSupplier == value) return;
      setState(() {
        _includeInactiveSupplier = value;
        _revision++;
      });
    },
    load: (query, page) => api.list(
      token: _token,
      path: ApiPath.suppliersList,
      decode: SupplierRead.fromJson,
      search: query,
      page: page,
      query: {if (_includeInactiveSupplier) 'include_inactive': 'true'},
      onCapabilities: ({required canCreate, required canChange}) {
        if (mounted &&
            (_canCreateSupplier != canCreate ||
                _canChangeSupplier != canChange)) {
          setState(() {
            _canCreateSupplier = canCreate;
            _canChangeSupplier = canChange;
          });
        }
      },
    ),
  );

  Widget _actions(DocumentOrigin source, SalesRecordAction action) =>
      DocumentActions(
        key: ValueKey(source.code),
        source: source,
        api: api,
        employee: employee,
        primaryAction: action,
      );

  Future<void> _openOrder(OrderRead item) async {
    try {
      final order = OrderRead.fromJson(
        await api.documentRequest(_token, ApiPath.ordersRetrieve(item.id)),
      );
      if (!mounted) return;
      await showOrderDetails(
        context,
        order,
        api: api,
        token: _token,
        employee: employee,
        onChanged: _documentChanged,
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(requestFailure(error, '订货单加载失败，请重试。'))),
        );
      }
    }
  }

  Widget _orderActions(BuildContext context, OrderRead order) => _actions(
    DocumentOrigin.order(order),
    SalesRecordAction(label: '详情', onPressed: () => _openOrder(order)),
  );

  Widget _orders(BuildContext context) => _records<OrderRead>(
    title: '销售订货',
    onOpen: _openOrder,
    alignEnd: orderBatchNumericColumns,
    documentKind: DocumentListKind.order,
    detailTable: orderDetailColumns(_documentPhoto),
    path: ApiPath.ordersList,
    hint: '搜索单号、客户或款号',
    empty: '暂无已确认订单。可点击「新增客户订货」。',
    decode: OrderRead.fromJson,
    initialQuery: widget.scannedCode,
    compact: true,
    rowColor: (item) => item.fulfillmentStatus.surface,
    legend: const OrderStatusLegend(),
    action: Wrap(
      spacing: 6,
      children: [
        if (TabletAccess.of(context)?.allows('fulfillment') != false)
          TabletAction(
            '订货发货',
            icon: Icons.local_shipping_outlined,
            onPressed: () =>
                openOrderDispatch(context, api, employee, _documentChanged),
          ),
        if (TabletAccess.of(context)?.allows('fulfillment') != false)
          TabletAction(
            '配货列表',
            icon: Icons.inventory_2_outlined,
            onPressed: () => openOrderDispatch(
              context,
              api,
              employee,
              _documentChanged,
              showBasketInitially: true,
            ),
          ),
        TabletAction(
          '新增客户订货',
          primary: true,
          icon: Icons.add,
          onPressed: onNewOrder,
        ),
      ],
    ),
    columns: orderBatchColumns,
    cells: (item) => orderBatchCells(item, _orderActions(context, item)),
  );

  Widget _documentPhoto(int? id, String code) => id == null
      ? const SizedBox.shrink()
      : StylePhoto(
          api: api,
          token: _token,
          id: id,
          label: '$code 款式图',
          size: 34,
        );

  Future<void> _openPurchase(PurchaseOrderRead selected) async {
    try {
      final item = PurchaseOrderRead.fromJson(
        await api.documentRequest(
          _token,
          ApiPath.purchasesRetrieve(selected.id),
        ),
      );
      if (!mounted) return;
      await showDetailSurface(
        context,
        buildDetail: (close) => DocumentDetailPage(
          title: '采购单 ${item.code}',
          close: close,
          status: item.isVoid == true
              ? '已停用'
              : item.isExecuted == true
              ? '已执行'
              : item.isExecuted == false
              ? '未执行'
              : null,
          modified: item.isModified == true,
          actions: DocumentActions(
            api: api,
            employee: employee,
            source: DocumentOrigin.purchase(item),
            inDetail: true,
            onChanged: _documentChanged,
            primaryAction: SalesRecordAction(label: "详情", onPressed: () {}),
          ),
          children: [
            facts(
              [
                ('供应商', item.supplierName),
                ('订货门店', item.storeName ?? '未指定'),
                ('采购日期', item.orderedOn),
                ('预计到货', item.dueOn),
              ],
              maxColumns: 3,
              fullWidthField: ('整单备注', item.notes ?? ''),
            ),
            DetailSectionTitle('采购明细', count: item.lines.length),
            PagedDocumentLines(
              lines: item.lines,
              builder: (visible) => SalesPanel(
                child: SalesGrid(
                  dataRowColor: item.isVoid == true ? salesDisabledRow : null,
                  alignEnd: const {3, 4},
                  columns: const [
                    (title: '款号', width: 112),
                    (title: '成衣颜色', width: 88),
                    (title: '纱线及辅料', width: 160),
                    (title: '数量', width: 100),
                    (title: '单价', width: 100),
                    (title: '明细备注', width: 145),
                  ],
                  rows: [
                    for (final line in visible)
                      [
                        SalesRecordText(line.garmentStyleCode),
                        SalesRecordText(line.garmentColor),
                        Text(line.item),
                        Text('${displayDecimal(line.quantity)} ${line.unit}'),
                        Text('¥${displayDecimal(line.unitPrice)}'),
                        Text(line.notes ?? ''),
                      ],
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(requestFailure(error, '采购单加载失败，请重试。'))),
        );
      }
    }
  }

  Widget _purchases(BuildContext context) => _records<PurchaseOrderRead>(
    title: '采购订货',
    alignEnd: const {4, 5, 6, 7},
    onOpen: _openPurchase,
    compact: true,
    documentKind: DocumentListKind.purchase,
    detailTable: purchaseDetailColumns,
    action: _entry(DocumentKind.purchase),
    path: ApiPath.purchasesList,
    hint: '采购单号 / 供应商 / 纱线及辅料',
    empty: '暂无采购订货。可点击「新增采购订货」。',
    decode: PurchaseOrderRead.fromJson,
    columns: const [
      (title: '批次', width: 138),
      (title: '日期', width: 96),
      (title: '供应商', width: 112),
      (title: '订货门店', width: 110),
      (title: '总数', width: 142),
      (title: '金额', width: 102),
      (title: '已入库', width: 142),
      (title: '待入库数', width: 142),
      (title: '入库状态', width: 94),
      (title: '交货日期', width: 98),
      (title: '整单备注', width: 152),
      (title: '操作', width: 86),
    ],
    cells: (item) => [
      documentNumber(DocumentOrigin.purchase(item)),
      SalesRecordText(item.orderedOn),
      SalesRecordText(item.supplierName),
      SalesRecordText(item.storeName ?? '未指定'),
      SalesRecordText(purchaseQuantities(item, (line) => line.quantity)),
      SalesRecordText.currency(item.totalAmount),
      SalesRecordText(
        purchaseQuantities(item, (line) => line.receivedQuantity),
      ),
      SalesRecordText(purchaseQuantities(item, (line) => line.pendingQuantity)),
      SalesRecordText(purchaseReceiptStatus(item)),
      SalesRecordText(item.dueOn),
      SalesRecordText(item.notes),
      _actions(
        DocumentOrigin.purchase(item),
        SalesRecordAction(label: '详情', onPressed: () => _openPurchase(item)),
      ),
    ],
  );

  Widget _returns(BuildContext context) =>
      _workspace(child: _salesReturns(context));

  Future<void> _openReturn(SalesReturnRead selected) async {
    try {
      final item = SalesReturnRead.fromJson(
        await api.documentRequest(
          _token,
          ApiPath.salesReturnsRetrieve(selected.id),
        ),
      );
      if (!mounted) return;
      await showDetailSurface(
        context,
        buildDetail: (close) => DocumentDetailPage(
          title: '退货单 ${item.code}',
          close: close,
          status: '已过账',
          modified: item.isModified == true,
          actions: DocumentShareButton(
            api: api,
            token: _token,
            document: item,
            onShared: _documentChanged,
          ),
          children: [
            facts(
              [
                (
                  '客户',
                  customerDocumentLabel(item.customerCode, item.customerName),
                ),
                ('退货类型', _returnTypeLabel(item)),
                ('入库仓库', item.warehouseName),
                (
                  '退货件数',
                  '${item.lines.fold(0, (sum, line) => sum + line.quantity)}',
                ),
                ('退货日期', displayDate(item.postedAt)),
                ('退货金额', '¥${displayDecimal(item.amount)}'),
                ('经手人', item.postedByName),
              ],
              maxColumns: 3,
              fullWidthField: ('整单备注', item.notes ?? ''),
            ),
            DetailSectionTitle('退货明细', count: item.lines.length),
            PagedDocumentLines(
              lines: item.lines,
              builder: (visible) => SalesPanel(
                child: SalesGrid(
                  alignEnd: const {2, 3, 4},
                  columns: const [
                    (title: '款号 / 品名', width: 160),
                    (title: '颜色 / 尺码', width: 110),
                    (title: '退货件数', width: 74),
                    (title: '单价', width: 88),
                    (title: '小计', width: 96),
                    (title: '明细备注', width: 145),
                  ],
                  rows: [
                    for (final line in visible)
                      [
                        Text(
                          [line.styleCode, line.styleName]
                              .whereType<String>()
                              .where((s) => s.isNotEmpty)
                              .join(' '),
                        ),
                        Text(
                          line.skuId == null
                              ? '特殊货品'
                              : '${line.color ?? ''} / ${line.size ?? ''}',
                        ),
                        Text('${line.quantity}'),
                        SalesRecordText.currency(line.unitPrice),
                        SalesRecordText.currency(
                          salesLineAmount(line.unitPrice, line.quantity),
                        ),
                        Text(line.notes ?? ''),
                      ],
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(requestFailure(error, '退货单加载失败，请重试。'))),
        );
      }
    }
  }

  String _returnTypeLabel(SalesReturnRead item) =>
      (item.returnType ?? ReturnType.regular).label;

  Widget _salesReturns(BuildContext context) => RecordList<SalesReturnRead>(
    filterRevision: _revision + widget.refreshRevision,
    title: '退货单列表',
    documentKind: DocumentListKind.salesReturn,
    action: _entry(DocumentKind.returns),
    onOpen: _openReturn,
    detailTable: DocumentDetailTable(
      const [
        (title: '退货单', width: 108),
        (title: '客户', width: 100),
        (title: '退货类型', width: 78),
        (title: '款号 / 品名', width: 142),
        (title: '颜色 / 尺码', width: 94),
        (title: '数量', width: 62),
        (title: '单价', width: 88),
        (title: '小计', width: 96),
        (title: '明细备注', width: 100),
      ],
      (item) => [
        for (final line in item.lines)
          () => [
            SalesRecordText(item.code, emphasized: true),
            SalesRecordText(
              customerDocumentLabel(item.customerCode, item.customerName),
            ),
            SalesRecordText(_returnTypeLabel(item)),
            SalesRecordText(documentItemName(line.styleCode, line.styleName)),
            SalesRecordText(
              line.skuId == null ? '特殊货品' : '${line.color} / ${line.size}',
            ),
            SalesRecordText('${line.quantity}'),
            SalesRecordText.currency(line.unitPrice),
            SalesRecordText.currency(
              salesLineAmount(line.unitPrice, line.quantity),
            ),
            SalesRecordText(line.notes),
          ],
      ],
      numericColumns: const [
        (title: '数量', width: 62),
        (title: '单价', width: 88),
        (title: '小计', width: 96),
      ],
    ),
    inlineCount: true,
    compact: true,
    hint: '退货单号 / 客户 / 款号',
    empty: '暂无销售退货单。',
    salesSource: SalesListSource(
      api: api,
      token: _token,
      path: ApiPath.salesReturnsList,
      decode: SalesReturnRead.fromJson,
      dateLabel: '退货日期',
      clerkLabel: '经手人',
    ),
    columns: const [
      (title: '客户 / 退货单', width: 158),
      (title: '退货类型', width: 82),
      (title: '入库仓库 / 经手人', width: 130),
      (title: '退货金额 / 件数', width: 126),
      (title: '退货日期 / 状态', width: 116),
      (title: '操作', width: 72),
    ],
    cells: (item) {
      final quantity =
          item.quantity ??
          item.lines.fold<int>(0, (sum, line) => sum + line.quantity);
      return [
        RecordIdentity(
          customerDocumentLabel(item.customerCode, item.customerName),
          item.code,
          annotation: item.isModified == true ? '已修改' : null,
        ),
        SalesRecordText(_returnTypeLabel(item)),
        RecordIdentity(
          item.warehouseName,
          item.postedByName,
          emphasized: false,
        ),
        RecordIdentity('¥${displayDecimal(item.amount)}', '退货 $quantity 件'),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(displayDate(item.postedAt)),
            const SalesStatusLabel(SalesDocumentStatus.posted),
          ],
        ),
        PostedDocumentActions(
          api: api,
          token: _token,
          code: item.code,
          path: ApiPath.salesReturnsRetrieve(item.id),
          previousNotes: item.notes,
          canEdit: item.canEditNotes,

          onPressed: () => _openReturn(item),
        ),
      ];
    },
  );

  Widget _receipts(BuildContext context) => RecordList<ReceiptRead>(
    filterRevision: _revision + widget.refreshRevision,
    inlineCount: true,
    title: '采购入库',
    alignEnd: const {5, 6, 7, 8},
    compact: true,
    documentKind: DocumentListKind.receipt,
    onOpen: _openReceipt,
    detailTable: receiptDetailColumns(_documentPhoto),
    action: _entry(DocumentKind.receipt),
    hint: '入库单号 / 厂家 / 来源单号 / 仓库 / 款号',
    empty: '暂无采购入库。可点击「新增采购入库」。',
    salesSource: SalesListSource(
      api: api,
      token: _token,
      path: ApiPath.receiptsList,
      decode: ReceiptRead.fromJson,
      dateLabel: '入库日期',
    ),
    columns: const [
      (title: '批次', width: 138),
      (title: '厂家', width: 122),
      (title: '入库仓库', width: 114),
      (title: '日期', width: 96),
      (title: '操作人', width: 105),
      (title: '总数', width: 74),
      (title: '总额', width: 102),
      (title: '已付', width: 102),
      (title: '未付', width: 102),
      (title: '来源单号', width: 142),
      (title: '整单备注', width: 152),
      (title: '操作', width: 86),
    ],
    cells: (item) => [
      documentNumber(DocumentOrigin.receipt(item)),
      SalesRecordText(item.supplierName),
      SalesRecordText(item.warehouseName),
      SalesRecordText(item.businessDate ?? displayDate(item.receivedAt)),
      SalesRecordText(item.operatorName),
      StockMovementQuantity(
        item.quantity ?? item.lines.fold(0, (sum, line) => sum + line.quantity),
      ),
      SalesRecordText.currency(item.totalAmount),
      SalesRecordText.currency(item.paidAmount),
      SalesRecordText.currency(item.outstandingAmount),
      SalesRecordText(item.sourceRef),
      SalesRecordText(item.notes),
      _actions(
        DocumentOrigin.receipt(item),
        SalesRecordAction(label: '详情', onPressed: () => _openReceipt(item)),
      ),
    ],
  );

  Future<void> _openReceipt(ReceiptRead selected) async {
    try {
      final item = ReceiptRead.fromJson(
        await api.documentRequest(
          _token,
          ApiPath.receiptsRetrieve(selected.id),
        ),
      );
      if (!mounted) return;
      await showDetailSurface(
        context,
        buildDetail: (close) => DocumentDetailPage(
          title: '入库单 ${item.code}',
          close: close,
          status: item.isVoid == true ? '已停用' : '已过账',
          modified: item.isModified == true,
          actions: DocumentActions(
            api: api,
            employee: employee,
            source: DocumentOrigin.receipt(item),
            inDetail: true,
            onChanged: _documentChanged,
            primaryAction: SalesRecordAction(label: '详情', onPressed: () {}),
          ),
          children: [
            facts(
              [
                ('厂家', item.supplierName ?? '—'),
                ('来源单号', item.sourceRef),
                ('仓库', item.warehouseName),
                ('入库日期', item.businessDate ?? displayDate(item.receivedAt)),
                ('操作人', item.operatorName ?? ''),
                (
                  '入库件数',
                  '${item.quantity ?? item.lines.fold<int>(0, (sum, line) => sum + line.quantity)}',
                ),
                ('入库金额', formatSaleMoney(salesCents(item.totalAmount))),
                if (item.paidAmount != null)
                  ('已付', formatSaleMoney(salesCents(item.paidAmount))),
                if (item.outstandingAmount != null)
                  ('未付', formatSaleMoney(salesCents(item.outstandingAmount))),
              ],
              maxColumns: 3,
              fullWidthField: ('整单备注', item.notes ?? ''),
            ),
            DetailSectionTitle('入库明细', count: item.lines.length),
            PagedDocumentLines(
              lines: item.lines,
              builder: (visible) => SalesPanel(
                child: SalesGrid(
                  dataRowColor: item.isVoid == true ? salesDisabledRow : null,
                  alignEnd: const {3, 4, 5},
                  columns: const [
                    (title: '款号', width: 96),
                    (title: '商品', width: 116),
                    (title: '颜色 / 尺码', width: 96),
                    (title: '入库量', width: 74),
                    (title: '单价', width: 88),
                    (title: '小计', width: 96),
                    (title: '明细备注', width: 116),
                  ],
                  rows: [
                    for (final line in visible)
                      [
                        Text(line.styleCode),
                        Text(line.styleName),
                        Text('${line.color} / ${line.size}'),
                        Text('${line.quantity}'),
                        SalesRecordText.currency(line.unitPrice),
                        SalesRecordText.currency(line.lineAmount),
                        Text(line.notes ?? ''),
                      ],
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(requestFailure(error, '入库单加载失败，请重试。'))),
        );
      }
    }
  }

  Widget _production(BuildContext context) => _records<ProgressNoteRead>(
    title: '订单跟单记录',
    onOpen: (item) => _openProgressNote(context, item),
    detailTable: DocumentDetailTable(
      const [
        (title: '订货单', width: 112),
        (title: '款号', width: 108),
        (title: '颜色 / 尺码', width: 96),
        (title: '商品状态', width: 75),
        (title: '跟单内容', width: 200),
        (title: '记录人', width: 78),
        (title: '记录日期', width: 100),
      ],
      (item) => [
        () => [
          SalesRecordText(item.orderCode, emphasized: true),
          SalesRecordText(item.styleCode),
          SalesRecordText('${item.color} / ${item.size}'),
          SalesRecordText(item.saleStatus?.label),
          Text(item.note, maxLines: 2, overflow: TextOverflow.ellipsis),
          SalesRecordText(item.author),
          SalesRecordText(displayDate(item.recordedAt)),
        ],
      ],
    ),
    action: TabletAccess.of(context)?.addNote == true
        ? _entry(DocumentKind.progress)
        : null,
    path: ApiPath.productionNotesList,
    searchLabel: '关键词',
    directory: _Directory.order,
    hint: '输入订货单号、款号或跟单内容',
    empty: '暂无跟单记录。可按已确认订货明细新增。',
    decode: ProgressNoteRead.fromJson,
    columns: const [
      (title: '订货单 / 款号色码', width: 172),
      (title: '进度记录', width: 245),
      (title: '记录人 / 日期', width: 112),
      (title: '操作', width: 65),
    ],
    cells: (item) => [
      RecordIdentity(
        item.orderCode,
        [
          '${item.styleCode} · ${item.color} / ${item.size}',
          ?item.saleStatus?.label,
        ].join(' · '),
      ),
      Text(item.note, maxLines: 2, overflow: TextOverflow.ellipsis),
      RecordIdentity(
        item.author,
        displayDate(item.recordedAt),
        emphasized: false,
      ),
      SalesRecordAction(
        label: '详情',
        onPressed: () => _openProgressNote(context, item),
      ),
    ],
  );

  void _openProgressNote(BuildContext context, ProgressNoteRead item) =>
      showRecordDetail(
        context,
        title: '跟单详情',
        expandInWorkspace: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            facts(
              [
                ('订货单', item.orderCode),
                ('款号 / 色码', '${item.styleCode} · ${item.color} / ${item.size}'),
                ('商品状态', item.saleStatus?.label ?? '—'),
                ('记录人', item.author),
                ('记录日期', displayDate(item.recordedAt)),
              ],
              maxColumns: 2,
              fullWidthField: ('跟单内容', item.note),
            ),
            if ((item.notes ?? '').isNotEmpty ||
                (item.lineNotes ?? '').isNotEmpty) ...[
              const SizedBox(height: 8),
              facts([
                if ((item.notes ?? '').isNotEmpty) ('整单备注', item.notes!),
                if ((item.lineNotes ?? '').isNotEmpty)
                  ('明细备注', item.lineNotes!),
              ]),
            ],
          ],
        ),
      );

  Future<void> _editEmployee(
    StaffManagementOptions options, {
    StaffManagementRead? item,
    bool focusWarehouse = false,
  }) async {
    final saved = await showEmployeeEditor(
      context,
      api: api,
      token: _token,
      options: options,
      employee: item,
      focusWarehouse: focusWarehouse,
    );
    if (!mounted || saved != true) return;
    setState(() => _revision++);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(item == null ? '员工已新增。' : '员工资料已保存。')),
    );
  }

  Future<void> _resetStaffPassword(StaffManagementRead item) async {
    final saved = await showStaffPasswordReset(
      context,
      employee: item.name.isEmpty
          ? item.username
          : '${item.name} · ${item.username}',
      onReset: (password) => api.resetStaffPassword(_token, item.id, password),
    );
    if (!mounted || saved != true) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('密码已重置，请员工使用新密码登录。')));
  }

  String _staffWarehouse(StaffManagementRead item) {
    final warehouse = item.defaultWarehouse;
    if (warehouse == null) return '未配置';
    return warehouse.active == false ? '${warehouse.name}（停用）' : warehouse.name;
  }

  String _staffPositions(StaffManagementRead item) {
    final names = [
      for (final position in item.positions ?? const <StaffPositionOption>[])
        position.name,
    ]..sort();
    return names.isEmpty ? '未分配' : names.join('、');
  }

  void _openStaffDetail(StaffManagementRead item) => showRecordDetail(
    context,
    title: '员工详情',
    expandInWorkspace: true,
    child: facts([
      ('员工账号', item.username),
      ('姓名', item.name),
      ('状态', item.isActive ? '启用' : '停用'),
      ('默认发货仓库', _staffWarehouse(item)),
      ('岗位', _staffPositions(item)),
    ], maxColumns: 2),
  );

  Widget _staff(BuildContext context) => FutureBuilder<StaffManagementOptions>(
    future: _staffOptions ??= api.staffManagementOptions(_token),
    builder: (context, snapshot) {
      final options = snapshot.data;
      return _records<StaffManagementRead>(
        title: '员工管理',
        onOpen: _openStaffDetail,
        path: ApiPath.staffList,
        hint: '员工账号 / 姓名',
        empty: '暂无员工账号。',
        decode: StaffManagementRead.fromJson,
        action: options?.canCreate == true
            ? TabletAction(
                '新增员工',
                primary: true,
                icon: Icons.add,
                onPressed: () => _editEmployee(options!),
              )
            : snapshot.hasError
            ? TabletAction(
                '重新加载员工操作',
                onPressed: () => setState(
                  () => _staffOptions = api.staffManagementOptions(_token),
                ),
              )
            : null,
        columns: const [
          (title: '员工账号', width: 130),
          (title: '姓名', width: 95),
          (title: '状态', width: 62),
          (title: '默认发货仓库', width: 140),
          (title: '岗位', width: 150),
          (title: '操作', width: 168),
        ],
        cells: (item) {
          final canEdit =
              options != null &&
              (item.canChangeName == true ||
                  item.canChangeDefaultWarehouse == true ||
                  item.canEditPositions == true ||
                  item.canChangeStatus == true);
          final canResetPassword = item.canResetPassword == true;
          return [
            Text(item.username),
            Text(item.name.isEmpty ? '—' : item.name),
            SettingBadge.active(item.isActive),
            if (options != null && item.canChangeDefaultWarehouse == true)
              Tooltip(
                message: '设置 ${item.username} 的默认发货仓库',
                child: InkWell(
                  key: ValueKey(('staff-warehouse', item.id)),
                  onTap: () =>
                      _editEmployee(options, item: item, focusWarehouse: true),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: kMinInteractiveDimension,
                    ),
                    child: Row(
                      spacing: 6,
                      children: [
                        Flexible(child: Text(_staffWarehouse(item))),
                        Text(
                          item.defaultWarehouse == null ? '设置' : '修改',
                          style: const TextStyle(
                            color: salesPrimary,
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              Text(_staffWarehouse(item)),
            Text(_staffPositions(item)),
            Wrap(
              spacing: 4,
              children: [
                if (canEdit)
                  SalesRecordAction(
                    label: '编辑员工',
                    onPressed: () => _editEmployee(options, item: item),
                  ),
                if (canResetPassword)
                  SalesRecordAction(
                    label: '重置密码',
                    onPressed: () => _resetStaffPassword(item),
                  ),
                if (!canEdit && !canResetPassword)
                  SalesRecordAction(
                    label: '详情',
                    onPressed: () => _openStaffDetail(item),
                  ),
              ],
            ),
          ];
        },
      );
    },
  );
}

Future<void> showOrderDetails(
  BuildContext context,
  OrderRead order, {
  LoginResult? employee,
  VoidCallback? onChanged,
  ErpApi? api,
  String? token,
}) async {
  final refundPending =
      api != null &&
      employee != null &&
      hasRecordedDeposit(order) &&
      await hasPendingOrderDepositRefund(api, employee, order.id);
  if (!context.mounted) return;
  final exportToken = employee?.token ?? token;
  final exportAction =
      TabletAccess.of(context)?.production == true &&
          api != null &&
          exportToken != null &&
          OrderProductionStyle.fromOrder(order).isNotEmpty
      ? OrderProductionExportButton(api: api, token: exportToken, order: order)
      : null;
  return showDetailSurface(
    context,
    buildDetail: (close) => DocumentDetailPage(
      title: '订货单 ${order.code}',
      close: close,
      status: order.fulfillmentStatus.label,
      modified: order.isModified == true,
      actions: api == null || employee == null || refundPending
          ? exportAction
          : DocumentActions(
              api: api,
              employee: employee,
              source: DocumentOrigin.order(order),
              inDetail: true,
              extraDetailAction: exportAction,
              onChanged: onChanged,
              primaryAction: SalesRecordAction(label: '详情', onPressed: () {}),
            ),
      children: [
        facts(
          [
            (
              '客户',
              customerDocumentLabel(order.customerCode, order.customerName),
            ),
            if (order.clerkName case final clerk? when clerk.isNotEmpty)
              ('店员', clerk),
            (
              '交货日期',
              order.multipleDueDates == true
                  ? '分款交期'
                  : order.summaryDueDate ?? order.dueDate ?? '',
            ),
            if (!order.lines.any((line) => line.orderType != null))
              ('订单类型', (order.orderType ?? OrderType.regular).label),
            ('付款方式', order.paymentMethod?.label ?? '未指定'),
            ('定标要求', order.labelRequirement ?? defaultLabelRequirement),
            ('订货 / 已发', '${order.ordered} / ${order.sent} 件'),
            if (hasRecordedDeposit(order)) ...[
              ('实收定金', formatSaleMoney(salesCents(order.depositPaidAmount))),
              (
                '定金收款方式',
                PaymentMethod.fromCode(order.depositPaymentMethod)?.label ??
                    '—',
              ),
              (
                '已退定金',
                formatSaleMoney(salesCents(order.depositRefundedAmount)),
              ),
              (
                '定金余额',
                formatSaleMoney(salesCents(order.depositRemainingAmount)),
              ),
            ],
            if (order.depositPercent != null)
              (
                '约定首付',
                '${displayDecimal(order.depositPercent)}% · ¥${displayDecimal(order.depositAmount ?? '—')}',
              ),
            if (order.paymentTermDays != null)
              ('付款周期', '订货日起 ${order.paymentTermDays} 天'),
            if (order.paymentDueOn != null) ('约定付款日期', order.paymentDueOn!),
          ],
          maxColumns: 3,
          fullWidthField: ('整单备注', order.notes ?? ''),
        ),
        if (api != null &&
            employee != null &&
            (order.canRefundDeposit == true || refundPending))
          Builder(
            builder: (detailContext) => Align(
              alignment: Alignment.centerRight,
              child: TabletAction(
                refundPending ? '核对退定金' : '退还定金',
                onPressed: () async {
                  final done = await showOrderDepositRefund(
                    detailContext,
                    api: api,
                    employee: employee,
                    order: order,
                  );
                  if (!detailContext.mounted) return;
                  final pending =
                      !done &&
                      await hasPendingOrderDepositRefund(
                        api,
                        employee,
                        order.id,
                      );
                  if (!detailContext.mounted ||
                      (!done && pending == refundPending)) {
                    return;
                  }
                  close();
                  onChanged?.call();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          done
                              ? '已登记退还定金，可重新打开订货单核对。'
                              : pending
                              ? '退款结果待核对，请在订单详情重试原请求。'
                              : '请重新打开订货单核对余额。',
                        ),
                      ),
                    );
                  }
                },
              ),
            ),
          ),
        for (final refund
            in order.depositRefunds ?? const <OrderDepositRefundRead>[]) ...[
          const DetailSectionTitle('退定金记录'),
          facts(
            [
              ('退还金额', formatSaleMoney(salesCents(refund.amount))),
              (
                '退款方式',
                PaymentMethod.fromCode(refund.paymentMethod)?.label ??
                    refund.paymentMethod,
              ),
              ('登记日期', displayDate(refund.recordedAt)),
              ('登记人', refund.recordedByName),
            ],
            maxColumns: 4,
            fullWidthField: ('退款原因', refund.reason),
          ),
        ],
        DetailSectionTitle('色码明细', count: order.lines.length),
        PagedDocumentLines(
          lines: order.lines,
          builder: (visible) {
            final styles = <String, List<OrderLineRead>>{};
            for (final line in visible) {
              if (line.specialName?.isNotEmpty != true) {
                styles.putIfAbsent(line.styleCode, () => []).add(line);
              }
            }
            final special = visible.where(
              (line) => line.specialName?.isNotEmpty == true,
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final lines in styles.values) ...[
                  const SizedBox(height: 8),
                  _OrderSizeTable(
                    lines: lines,
                    api: api,
                    token: token,
                    isVoid: order.isVoid == true,
                  ),
                ],
                if (special.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SalesPanel(
                    child: SalesGrid(
                      dataRowColor: order.isVoid == true
                          ? salesDisabledRow
                          : null,
                      compact: true,
                      alignEnd: const {1, 2, 3},
                      columns: const [
                        (title: '特殊货品', width: 172),
                        (title: '销售价', width: 90),
                        (title: '订货', width: 60),
                        (title: '待发', width: 60),
                        (title: '明细备注', width: 150),
                      ],
                      rows: [
                        for (final line in special)
                          [
                            Text(line.specialName!),
                            Text('¥${displayOrderUnitPrice(line.unitPrice)}'),
                            Text('${line.quantity}'),
                            Text(
                              '${order.isVoid == true ? 0 : line.quantity - line.sent}',
                            ),
                            Text(line.notes ?? ''),
                          ],
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    ),
  );
}

class _OrderSizeTable extends StatelessWidget {
  final bool isVoid;
  const _OrderSizeTable({
    required this.isVoid,
    required this.lines,
    this.api,
    this.token,
  });

  final List<OrderLineRead> lines;
  final ErpApi? api;
  final String? token;

  @override
  Widget build(BuildContext context) {
    final sizes = lines.map((line) => line.size).toSet();
    final colors = <String, Map<String, OrderLineRead>>{};
    for (final line in lines) {
      colors.putIfAbsent(line.color, () => {})[line.size] = line;
    }
    final style = lines.first;
    final api = this.api;
    final token = this.token;
    final styleId = style.styleId;
    return SalesPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              children: [
                if (api != null && token != null && styleId != null) ...[
                  StylePhoto(
                    api: api,
                    token: token,
                    id: styleId,
                    label: '${style.styleCode} 款式图',
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Text(
                    '${style.styleCode}  ${style.styleName}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (style.orderType case final type?) Text(type.label),
              ],
            ),
          ),
          SalesGrid(
            dataRowColor: isVoid ? salesDisabledRow : null,
            columns: [
              (title: '颜色 / 尺码', width: 100),
              for (final size in sizes) (title: size, width: 140),
            ],
            rows: [
              for (final row in colors.entries)
                [
                  Text(row.key),
                  for (final size in sizes)
                    if (row.value[size] case final line?)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '订货 ${line.quantity} · 待发 ${isVoid ? 0 : line.quantity - line.sent}',
                          ),
                          Text(
                            '¥${displayOrderUnitPrice(line.unitPrice)}',
                            style: const TextStyle(color: salesMuted),
                          ),
                          if (pricingSnapshotLabel(
                                base: line.baseUnitPrice,
                                agreedPrice: line.agreedUnitPrice,
                                tagName: line.customerPricingTag,
                                customerAdjustment:
                                    line.customerPriceAdjustment,
                                manualAdjustment: line.unitPriceAdjustment,
                                enteredPrice: line.enteredUnitPrice,
                                promotion: line.usePromotionPrice == true,
                              )
                              case final pricing?)
                            Text(pricing),
                          if (line.unitDiscountAmount != null &&
                              salesCents(line.unitDiscountAmount) !=
                                  BigInt.zero)
                            Text('每件优惠 ¥${displayDecimal(line.unitDiscountAmount)}'),
                          if (line.styleDueDate != null)
                            Text('本款交期 · ${line.styleDueDate}'),
                          if (line.sewWashLabel != null)
                            Text('踩洗唛 · ${line.sewWashLabel! ? '是' : '否'}'),
                          Text(
                            '件包 · ${line.independentPackaging == true ? '是' : '否'}',
                          ),
                          if (line.labelOverride != null)
                            Text('本款定标 · ${line.labelOverride}'),
                          if (orderMeasurementRequirements(
                                line.sizeRequirements,
                                line.measurementTables,
                              )
                              case final sizes when sizes.isNotEmpty)
                            Text('尺寸 · $sizes'),
                          if ((line.otherRequirements ?? '').isNotEmpty)
                            Text('其他 · ${line.otherRequirements}'),
                          if (line.notes case final notes?
                              when notes.isNotEmpty)
                            Text(
                              notes,
                              style: const TextStyle(color: salesMuted),
                            ),
                        ],
                      )
                    else
                      const Text('—', style: TextStyle(color: salesMuted)),
                ],
            ],
          ),
        ],
      ),
    );
  }
}

class OrderSummaryRow extends StatelessWidget {
  const OrderSummaryRow({
    super.key,
    required this.order,
    required this.actions,
    required this.onOpen,
  });
  final OrderRead order;
  final Widget actions;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final status = order.fulfillmentStatus;
    final amount = order.documentAmount;
    final secondary = text.bodySmall?.copyWith(color: salesMuted);
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              customerDocumentLabel(order.customerCode, order.customerName),
              style: text.titleMedium?.copyWith(
                color: salesInk,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (order.isVoid != true) SalesStatusLabel(status),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 12,
          runSpacing: 2,
          children: [
            Text(order.code, style: secondary),
            if (order.multipleDueDates == true)
              Text('分款交期', style: secondary)
            else if (order.summaryDueDate ?? order.dueDate case final due?
                when due.isNotEmpty)
              Text('交期 $due', style: secondary),
            if (order.isVoid == true) const DocumentStatusTag('已停用'),
            if (order.isModified == true) const DocumentStatusTag('已修改'),
          ],
        ),
      ],
    );
    final first = order.lines.firstOrNull;
    final firstName =
        order.firstStyleName ??
        (first?.specialName?.isNotEmpty == true
            ? first!.specialName
            : first?.styleName);
    final firstCode = order.firstStyleCode ?? first?.styleCode ?? '';
    final lineCount = order.lineCount ?? order.lines.length;
    final quantities = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          amount == null ? '—' : '¥${displayDecimal(amount)}',
          style: text.titleMedium?.copyWith(
            color: salesInk,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 4),
        Text('订 ${order.ordered} 件 · 待发 ${order.pending} 件', style: secondary),
      ],
    );
    return InkWell(
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: salesLine)),
        ),
        child: LayoutBuilder(
          builder: (context, bounds) {
            if (bounds.maxWidth < 410 ||
                MediaQuery.textScalerOf(context).scale(14) > 21) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  identity,
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: quantities,
                        ),
                      ),
                      actions,
                    ],
                  ),
                ],
              );
            }
            return Row(
              children: [
                Expanded(flex: 3, child: identity),
                if (bounds.maxWidth >= 740)
                  Expanded(
                    flex: 2,
                    child: lineCount == 0
                        ? const SizedBox.shrink()
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                firstName ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodyMedium?.copyWith(
                                  color: salesRailText,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                [
                                  if (firstCode.isNotEmpty) firstCode,
                                  '共 $lineCount 行明细',
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: secondary,
                              ),
                            ],
                          ),
                  ),
                const SizedBox(width: 12),
                quantities,
                const SizedBox(width: 16),
                actions,
              ],
            );
          },
        ),
      ),
    );
  }
}
