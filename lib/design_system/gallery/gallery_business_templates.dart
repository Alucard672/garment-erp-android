part of 'gallery_business.dart';

enum _Template {
  sale('销售开单', Icons.receipt_long_outlined, '选款、录入数量与分项收款'),
  orderStyle('订货同页录款', Icons.grid_view, '切换约定价与特价，核对客户类型优惠'),
  shell('全局工作台外壳', Icons.space_dashboard_outlined, '侧栏导航与模块切换'),
  home('经营首页', Icons.home_outlined, '订货、销售与件数'),
  orderBatch('订货批次查询', Icons.view_week_outlined, '固定客户和左侧列，横滑查看金额'),
  query('全宽查询表', Icons.table_chart_outlined, '查询款号、查看商品'),
  dispatch('订货发货左右栏', Icons.local_shipping_outlined, '按客户查看交期与待发明细'),
  customerList('客户列表与详情', Icons.people_outline, '搜索客户、查看类型调价和收货地址'),
  customer('客户档案录入', Icons.person_add_alt_outlined, '试填客户资料，切换客户类型查看调价'),
  supplier('供应商档案', Icons.factory_outlined, '筛选和查看供应商，试填新增与编辑'),
  receivables('客户账款', Icons.call_received, '搜索客户，分别核对本页待收款和客户结余'),
  payables('供应商账款', Icons.call_made, '搜索供应商，核对本页应付、已付和未付'),
  form('双列表单', Icons.view_column_outlined, '客户、日期与备注'),
  detail('单据详情', Icons.description_outlined, '单号、状态与色码明细'),
  statistics('统计页', Icons.analytics_outlined, '件数、销售额与实收'),
  settings('基本设置', Icons.tune_outlined, '特殊货品与定标要求');

  const _Template(this.title, this.icon, this.description);
  final String title, description;
  final IconData icon;
}

class GalleryTemplates extends StatelessWidget {
  const GalleryTemplates({super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('本地样例，可试填。关闭后重置。'),
      const SizedBox(height: 8),
      LayoutBuilder(
        builder: (context, box) {
          final columns =
              box.maxWidth >= MediaQuery.textScalerOf(context).scale(520)
              ? 2
              : 1;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final page in _Template.values)
                SizedBox(
                  width: (box.maxWidth - (columns - 1) * 8) / columns,
                  child: SalesPanel(
                    child: ListTile(
                      leading: Icon(page.icon, color: salesPrimary),
                      title: Text(
                        page.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      subtitle: Text(page.description),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openTemplate(context, page),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ],
  );
}

Future<void> _openTemplate(BuildContext context, _Template page) =>
    Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => _TemplatePage(page: page)));

class _TemplatePage extends StatefulWidget {
  const _TemplatePage({required this.page});
  final _Template page;
  @override
  State<_TemplatePage> createState() => _TemplatePageState();
}

class _TemplatePageState extends State<_TemplatePage> {
  final _draft = _sampleDraft();
  var _tab = 0;
  var _entryNumber = 0;
  var _shell = SalesSection.home;
  var _dispatchCustomer = 0;
  bool _allColumns = false;
  bool _compactSale = false;
  bool _sampleDisabled = false;
  final _picked = <int, int>{};
  int? _editingPick;

  Future<void> _chooseCustomer() async {
    final result = await _pickCustomer(context);
    if (mounted && result != null) setState(() => _draft.customer = result);
  }

  Future<void> _chooseDate(BuildContext anchor) async {
    final result = await showWheelDatePicker(
      anchor,
      initial: parseBusinessDate(_draft.businessDate ?? ''),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
    );
    if (mounted && result != null) {
      setState(
        () => _draft.businessDate = displayDate(result.toIso8601String()),
      );
    }
  }

  Future<void> _chooseGoods(int index) async {
    final style = await _pickStyle(context);
    if (!mounted || style == null) return;
    final quantities = <int, int>{};
    final apply = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (_, update) => TabletDialog(
          width: 610,
          title: Text('${style.code} · ${style.name}'),
          content: SizeMatrix(
            style: style,
            quantities: quantities,
            showLineNotes: false,
            onChanged: (id, value) => update(() => quantities[id] = value),
          ),
          actions: [
            TabletAction('取消', onPressed: () => Navigator.pop(dialog)),
            TabletAction(
              '应用数量',
              primary: true,
              onPressed: () => Navigator.pop(dialog, true),
            ),
          ],
        ),
      ),
    );
    if (!mounted || apply != true) return;
    quantities.removeWhere((_, quantity) => quantity <= 0);
    if (quantities.isEmpty) return;
    if (_draft.saleLineCount + quantities.length > maxSaleLines) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('明细最多可录入 $maxSaleLines 行。')));
      return;
    }
    setState(() {
      if (!_draft.styles.contains(style)) _draft.styles.add(style);
      _draft.insertSaleSkus(index, quantities);
    });
  }

  late final _pickStyleAction = TabletAction(
    '图片选款',
    icon: Icons.image_outlined,
    onPressed: () => _chooseGoods(_draft.saleRows.length),
  );

  Widget _sale(BuildContext context) => Column(
    children: [
      SaleEntryToolbar(
        title: '销售开单 · 本地试填',
        editing: false,
        compactSale: _compactSale,
        onToggleDensity: () => setState(() => _compactSale = !_compactSale),
        save: const TabletAction.documentSave('保存并记账', onPressed: null),
        back: TabletAction('返回', onPressed: () => Navigator.pop(context)),
        priorityTool: _pickStyleAction,
        tools: [_pickStyleAction],
        more: [
          TabletAction(
            '查看明细',
            onPressed: () => showTabletPageDialog<void>(
              context,
              builder: (dialog) => Scaffold(
                appBar: AppBar(
                  automaticallyImplyLeading: false,
                  title: const Text('本单明细'),
                  actions: [
                    TabletCloseButton(onPressed: () => Navigator.pop(dialog)),
                  ],
                ),
                body: ListView(padding: pageInsets, children: [_detail()]),
              ),
            ),
          ),
        ],
      ),
      Expanded(
        child: ListView(
          padding: pageInsets,
          children: [
            OrderDraftForm(
              draft: _draft,
              direct: true,
              compactSale: _compactSale,
              defaultWarehouse: _warehouse,
              onPickCustomer: _chooseCustomer,
              onClearCustomer: () => setState(() => _draft.customer = null),
              onPickClerk: () async {
                final staff = await _pick(
                  context,
                  '选择经手人',
                  const [
                    StaffRead(id: 1, username: 'EX01', name: '示例店员'),
                    StaffRead(id: 2, username: 'EX02', name: '示例主管'),
                  ],
                  (staff) => staff.username,
                  (staff) => staff.name,
                );
                if (mounted && staff != null) {
                  setState(() => _draft.clerk = staff);
                }
              },
              onClearClerk: () => setState(() => _draft.clerk = null),
              onPickLabelRequirement: () async {
                final label = await _pick(
                  context,
                  '选择定标要求',
                  const ['不踩标', '领口定标'],
                  (_) => '',
                  (item) => item,
                );
                if (mounted && label != null) {
                  setState(() => _draft.labelRequirement = label);
                }
              },
              onPickBusinessDate: _chooseDate,
              onPickDueDate: null,
              onPickPaymentMethod: null,
              onChooseGoods: _chooseGoods,
              onPickPriceMode: (style, sku, lineKey) async {
                final choice = await pickLinePrice(
                  context,
                  _draft,
                  style,
                  sku,
                  lineKey: lineKey,
                );
                if (!mounted || choice == null) return;
                setState(
                  () => _draft.setSkuPriceMode(
                    lineKey,
                    promotion: choice.promotion,
                    manual: choice.manual,
                    enteredPrice: choice.enteredPrice,
                  ),
                );
              },
              onNotesChanged: (s) => setState(() => _draft.notes = s),
              onQuantityChanged: (id, q) =>
                  setState(() => _draft.quantities[id] = q),
              onLineNotesChanged: (id, s) =>
                  setState(() => _draft.lineNotes[id] = s),
              onPaymentChanged: (method, s) =>
                  setState(() => _draft.salePayments[method] = s),
              onRemoveSku: (style, sku, lineKey) =>
                  setState(() => _draft.removeSaleSkus({lineKey})),
            ),
          ],
        ),
      ),
      DirectSaleTotals(draft: _draft, compact: _compactSale),
    ],
  );

  Widget _detail() => DocumentDetailPage(
    title: '销售单 XS-示例',
    status: _sampleDisabled ? '已停用' : '已保存',
    actions: DocumentDetailActions(
      destructive: TabletAction(
        _sampleDisabled ? '重置样例' : '停用样例',
        destructive: !_sampleDisabled,
        onPressed: () => setState(() => _sampleDisabled = !_sampleDisabled),
      ),
      children: [
        TabletAction(
          '编辑',
          primary: true,
          onPressed: _sampleDisabled
              ? null
              : () => _openTemplate(context, _Template.sale),
        ),
      ],
    ),
    close: () => Navigator.pop(context),
    children: [
      facts([
        ('客户', _draft.customer?.name ?? '未选择客户'),
        ('业务日期', _draft.businessDate!),
        ('销售件数', '${_draft.total} 件'),
        ('销售金额（元）', _draft.estimatedAmount ?? '—'),
      ], maxColumns: 3),
      DetailSectionTitle('色码明细'),
      for (final style in _draft.styles)
        SalesPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${style.code} · ${style.name}'),
              SizeMatrix(
                style: style,
                quantities: _draft.quantities,
                showLineNotes: false,
                editable: false,
                onChanged: (_, _) {},
              ),
            ],
          ),
        ),
    ],
  );

  bool _adminPreview = false;

  Widget _orderBatch() => RecordList<OrderRead>(
    key: ValueKey(_adminPreview),
    title: '订货批次查询',
    hint: '',
    empty: '暂无订货单',
    inlineCount: true,
    compact: true,
    documentKind: DocumentListKind.order,
    queryToolbar: (_) => Align(
      alignment: Alignment.centerLeft,
      child: TabletAction(
        _adminPreview ? '切换到员工示例' : '切换到管理员示例',
        onPressed: () => setState(() => _adminPreview = !_adminPreview),
      ),
    ),
    columns: orderBatchColumns,
    alignEnd: orderBatchNumericColumns,
    cells: (item) => orderBatchCells(item, const SizedBox.shrink()),
    load: (_, _) async => (
      items: [
        OrderRead(
          id: 1,
          code: 'DH-000001',
          confirmedAt: '2026-12-10',
          summaryDueDate: '2026-12-18',
          customerCode: _customers.first.code,
          customerName: _customers.first.name,
          clerkName: '示例店员',
          orderedQuantity: 50,
          sentQuantity: 12,
          lines: const [],
          totalAmount: '3400.00',
          paidAmount: '680.00',
          canViewOrderCosts: _adminPreview,
          costAmount: _adminPreview ? '2100.00' : null,
          profitAmount: _adminPreview ? '1300.00' : null,
        ),
      ],
      count: 1,
      hasNext: false,
    ),
  );

  Widget _query() => RecordList<StyleDetail>(
    title: '货品查询',
    hint: '输入款号或货品名称',
    empty: '没有匹配的样例货品。',
    compact: true,
    showSequence: true,
    searchLabel: '关键词',
    action: RecordColumnSwitch(
      allColumns: _allColumns,
      onPressed: () => setState(() => _allColumns = !_allColumns),
    ),
    columns: [
      (title: '款号', width: 125),
      (title: '商品名称', width: 180),
      (title: '单价（元）', width: 108),
      if (_allColumns) ...[
        (title: '颜色', width: 130),
        (title: '尺码', width: 112),
        (title: '规格数', width: 72),
      ],
    ],
    alignEnd: {2, if (_allColumns) 5},
    cells: (item) => [
      Text(item.code),
      Text(item.name),
      SalesRecordText.currency(item.salePrice),
      if (_allColumns) ...[
        SalesRecordText(item.skus.map((sku) => sku.color).toSet().join('、')),
        SalesRecordText(item.skus.map((sku) => sku.size).toSet().join('、')),
        SalesRecordText('${item.skus.length}'),
      ],
    ],
    load: (text, page) async {
      final found = _styles
          .where(
            (s) => '${s.code} ${s.name}'.toLowerCase().contains(
              text.trim().toLowerCase(),
            ),
          )
          .toList();
      return (
        items: found.skip(page - 1).take(1).toList(),
        count: found.length,
        hasNext: page < found.length,
      );
    },
    onOpen: (item) => showDialog<void>(
      context: context,
      builder: (dialog) => TabletDialog(
        title: Text('${item.code} · ${item.name}'),
        content: SizeMatrix(
          style: item,
          quantities: _draft.quantities,
          showLineNotes: false,
          editable: false,
          onChanged: (_, _) {},
        ),
        actions: [TabletAction('关闭', onPressed: () => Navigator.pop(dialog))],
      ),
    ),
  );

  Widget _dispatch() {
    final customer = _customers[_dispatchCustomer];
    final style = _styles[_dispatchCustomer];
    final details = _section(
      customer.name,
      SalesGrid(
        compact: true,
        columns: const [
          (title: '选择', width: 55),
          (title: '交货日期', width: 110),
          (title: '款号', width: 105),
          (title: '颜色 / 尺码', width: 115),
          (title: '待发件数', width: 85),
          (title: '本次配货', width: 96),
        ],
        alignEnd: const {4},
        rows: [
          for (final (index, sku) in style.skus.indexed)
            [
              Checkbox(
                value: _picked.containsKey(sku.id),
                semanticLabel: '${sku.color} ${sku.size}',
                onChanged: (checked) => setState(() {
                  if (checked == true) {
                    _picked[sku.id] = index + 1;
                  } else {
                    _picked.remove(sku.id);
                  }
                }),
              ),
              DispatchDueDate(
                index.isEven ? '2026-04-26' : '2026-04-21',
                now: DateTime.utc(2026, 4, 18),
              ),
              Text(style.code),
              Text('${sku.color} / ${sku.size}'),
              Text('${index + 1}'),
              TabletAction(
                '${_picked[sku.id] ?? 0} 件',
                onPressed: () => setState(() => _editingPick = index),
              ),
            ],
        ],
      ),
    );
    final groups = _section(
      '按客户',
      Column(
        children: [
          for (final (i, item) in _customers.indexed)
            ListTile(
              dense: true,
              selected: i == _dispatchCustomer,
              selectedTileColor: salesTint,
              title: Text(item.name),
              onTap: () => setState(() => _dispatchCustomer = i),
            ),
          Padding(padding: pageInsets, child: Text('已选 ${_picked.length} 行')),
        ],
      ),
    );
    if (_editingPick case final i?) {
      final sku = style.skus[i];
      final scale =
          MediaQuery.textScalerOf(context).scale(TabletUi.body) / TabletUi.body;
      final pad = SizedBox(
        width: 270 * scale.clamp(1, 1.6),
        height: 440 * scale.clamp(1, 2),
        child: DispatchQuantityPad(
          key: ValueKey(sku.id),
          title: '${style.code} · ${sku.color} / ${sku.size}',
          subtitle: 'DH-001',
          details: '在库 0 ｜ 在产 36',
          pendingLimit: true,
          label: '本次配货',
          maximum: i + 1,
          quantity: _picked[sku.id] ?? 0,
          onChanged: (n) => setState(() {
            if (n == 0) {
              _picked.remove(sku.id);
            } else {
              _picked[sku.id] = n;
            }
          }),
          onClose: () => setState(() => _editingPick = null),
          onNext: i + 1 == style.skus.length
              ? null
              : () => setState(() => _editingPick = i + 1),
        ),
      );
      return LayoutBuilder(
        builder: (_, box) => box.maxWidth < 900 * scale
            ? Column(children: [pad, details])
            : Row(
                spacing: 10,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: details),
                  pad,
                ],
              ),
      );
    }
    return LayoutBuilder(
      builder: (_, bounds) => bounds.maxWidth < 650
          ? Column(children: [groups, details])
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 185, child: groups),
                const SizedBox(width: 8),
                Expanded(child: details),
              ],
            ),
    );
  }

  Widget _customerList() {
    const samples = [
      Customer(
        id: 1,
        code: 'KH-01',
        name: '青禾衣舍',
        contact: '顾店长',
        phone: '0571-00000000',
        wechat: 'demo_shop',
        active: true,
        pricingTagName: '品牌',
        pricingAdjustment: '-2.50',
        sampleAddress: '杭州 · 样衣展厅',
        bulkAddress: '杭州 · 成衣仓',
      ),
      Customer(
        id: 2,
        code: 'KH-02',
        name: '南街服饰',
        active: true,
        pricingTagName: '档口',
        pricingAdjustment: '3.00',
      ),
      Customer(id: 3, code: 'KH-03', name: '北街女装', active: false),
    ];
    return CustomerArchiveList(
      revision: _tab,
      includeInactive: _tab == 1,
      onScopeChanged: (all) => setState(() => _tab = all ? 1 : 0),
      load: (query, _) async {
        final items = samples
            .where(
              (c) =>
                  (_tab == 1 || c.active == true) &&
                  [
                    c.name,
                    c.code,
                    c.contact,
                    c.phone,
                    c.wechat,
                  ].any((field) => field?.contains(query) == true),
            )
            .toList();
        return (items: items, count: items.length, hasNext: false);
      },
      onOpen: (customer) => showDetailSurface(
        context,
        buildDetail: (close) => DocumentDetailPage(
          title: '客户详情',
          close: close,
          children: [CustomerArchiveFacts(customer)],
        ),
      ),
    );
  }

  int _balanceRevision = 0;
  void _refreshBalances() => setState(() => _balanceRevision++);

  RecordLoader<T> _sampleBalances<T>(List<T> rows, String Function(T) label) =>
      (query, _) async {
        final term = query.trim().toLowerCase();
        final items = rows
            .where((row) => label(row).toLowerCase().contains(term))
            .toList();
        return (items: items, count: items.length, hasNext: false);
      };

  void _showBalance(List<(String, String)> fields) => showDetailSurface(
    context,
    buildDetail: (close) => DocumentDetailPage(
      title: '${widget.page.title} · 只读样例',
      close: close,
      children: [facts(fields, maxColumns: 2)],
    ),
  );

  Widget _customerBalances() => CustomerBalanceList(
    revision: _balanceRevision,
    onRefresh: _refreshBalances,
    load: _sampleBalances<CustomerReceivable>(const [
      CustomerReceivable(
        id: 1,
        code: 'KH-01',
        name: '青禾衣舍',
        receivableAmount: '1250.60',
      ),
      CustomerReceivable(
        id: 2,
        code: 'KH-02',
        name: '南街服饰',
        receivableAmount: '-68.50',
      ),
      CustomerReceivable(
        id: 3,
        code: 'KH-03',
        name: '北街女装',
        receivableAmount: '300.00',
      ),
    ], (c) => '${c.code} ${c.name} 0571-0000000${c.id}'),
    onOpen: (customer) {
      final net = signedSalesCents(customer.receivableAmount)!;
      _showBalance([
        ('客户名称', customer.name),
        ('客户编号', customer.code),
        (net.isNegative ? '客户结余' : '待收款', formatSaleMoney(net.abs())),
      ]);
    },
  );

  Widget _supplierBalances() => SupplierBalanceList(
    revision: _balanceRevision,
    onRefresh: _refreshBalances,
    load: _sampleBalances<SupplierBalanceRead>(const [
      SupplierBalanceRead(
        supplierId: 1,
        supplierCode: 'GY-1',
        supplierName: '南街制衣',
        receiptCount: 2,
        totalAmount: '2400.00',
        paidAmount: '1600.50',
        outstandingAmount: '799.50',
      ),
      SupplierBalanceRead(
        supplierId: 2,
        supplierCode: 'GY-2',
        supplierName: '北街纺织',
        receiptCount: 1,
        totalAmount: '380.00',
        paidAmount: '380.00',
        outstandingAmount: '0.00',
      ),
    ], (s) => '${s.supplierCode} ${s.supplierName}'),
    onOpen: (supplier) => _showBalance([
      ('供应商名称', supplier.supplierName),
      ('供应商编号', supplier.supplierCode),
      ('入库单数', '${supplier.receiptCount}'),
      ('应付', formatSaleMoney(salesCents(supplier.totalAmount))),
      ('已付', formatSaleMoney(salesCents(supplier.paidAmount))),
      ('未付', formatSaleMoney(salesCents(supplier.outstandingAmount))),
    ]),
  );

  int _supplierRevision = 0;
  bool _includeInactiveSuppliers = false;
  late final _suppliers = {
    1: const SupplierRead(
      id: 1,
      code: 'GY-1',
      name: '南街制衣',
      contact: '吴师傅',
      phone: '0571-00000001',
      wechat: 'demo_factory',
      active: true,
    ),
    2: const SupplierRead(id: 2, code: 'GY-2', name: '北街纺织', active: false),
  };

  Widget _supplierList() => SupplierArchiveList(
    revision: _supplierRevision,
    includeInactive: _includeInactiveSuppliers,
    onScopeChanged: (all) => setState(() {
      _includeInactiveSuppliers = all;
      _supplierRevision++;
    }),
    load: (query, _) async {
      final items = _suppliers.values
          .where(
            (s) =>
                (_includeInactiveSuppliers || s.active == true) &&
                [
                  s.name,
                  s.code,
                  s.contact,
                  s.phone,
                  s.wechat,
                ].any((field) => field?.contains(query) == true),
          )
          .toList();
      return (items: items, count: items.length, hasNext: false);
    },
    onOpen: (supplier) => showDetailSurface(
      context,
      buildDetail: (close) => DocumentDetailPage(
        title: '供应商详情',
        close: close,
        children: [SupplierArchiveFacts(supplier)],
      ),
    ),
    onEdit: _supplierForm,
    create: TabletAction(
      '新增供应商',
      icon: Icons.add,
      primary: true,
      onPressed: _supplierForm,
    ),
  );

  Future<void> _supplierForm([SupplierRead? supplier]) async {
    final form = GlobalKey<FormState>();
    final id = supplier?.id ?? _suppliers.length + 1;
    final active = supplier?.active ?? true;
    var code = supplier?.code ?? '';
    var name = supplier?.name ?? '';
    final contacts = {
      'contact': supplier?.contact ?? '',
      'phone': supplier?.phone ?? '',
      'wechat': supplier?.wechat ?? '',
    };
    final saved = await showTabletPageDialog<SupplierRead>(
      context,
      builder: (dialog) => CustomerArchivePage(
        title: supplier == null ? '新增供应商 · 本地试填' : '编辑供应商 · 本地试填',
        editing: supplier != null,
        onBack: () => Navigator.pop(dialog),
        save: TabletAction.documentSave(
          '保存到样例',
          onPressed: () {
            if (!form.currentState!.validate()) return;
            Navigator.pop(
              dialog,
              SupplierRead(
                id: id,
                code: code.isEmpty ? 'GY-$id' : code,
                name: name,
                contact: contacts['contact'],
                phone: contacts['phone'],
                wechat: contacts['wechat'],
                active: active,
              ),
            );
          },
        ),
        child: Form(
          key: form,
          child: Column(
            spacing: 10,
            children: [
              SupplierArchiveFields(
                status: supplier == null ? null : SettingBadge.active(active),
                code: CustomerArchiveInput(
                  label: '供应商编号',
                  maxLength: 48,
                  enabled: true,
                  value: code,
                  hint: supplier == null ? '留空自动生成' : null,
                  required: supplier != null,
                  onChanged: (value) => code = value,
                ),
                name: CustomerArchiveInput(
                  label: '供应商名称',
                  maxLength: 120,
                  enabled: true,
                  required: true,
                  value: name,
                  onChanged: (value) => name = value,
                ),
              ),
              PartnerContacts.form(
                enabled: true,
                contact: contacts['contact'],
                phone: contacts['phone'],
                wechat: contacts['wechat'],
                onEdit: (key, value, _) => contacts[key] = value,
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || saved == null) return;
    setState(() {
      _suppliers[id] = saved;
      _supplierRevision++;
    });
  }

  Widget _customerForm() {
    const types = {0: '未设置', 1: '档口', 2: '品牌'};
    const adjustments = ['0.00', '-2.50', '3.00'];
    Widget field(
      String label,
      int limit, {
      bool mandatory = false,
      bool enabled = true,
    }) => CustomerArchiveInput(
      label: label,
      maxLength: limit,
      enabled: enabled,
      required: mandatory,
    );

    return Column(
      spacing: 10,
      children: [
        CustomerArchiveOverview(
          code: field('客户编号', 48, mandatory: true),
          checkCode: const CustomerCodeCheck(checking: false, onPressed: null),
          name: field('客户名称', 120, mandatory: true),
          type: ListFilterSelect<int>(
            label: '客户类型',
            showLabel: false,
            value: _tab,
            valueText: types[_tab]!,
            options: types,
            onSelected: (index) => setState(() => _tab = index),
          ),
          adjustment: adjustments[_tab],
        ),
        PartnerContacts.form(enabled: true),
        CustomerAddresses(sample: field('样衣地址', 255), bulk: field('大货地址', 255)),
        // 本地样例不收集证件信息，也不打开系统选图。
        CustomerCertificates(
          enabled: false,
          identityNumber: field('身份证号码', 18, enabled: false),
          creditCode: field('营业执照', 18, enabled: false),
          onImage: (_) {},
          onBackImage: (_) {},
          onLicenseImage: (_) {},
        ),
      ],
    );
  }

  Widget _form() => _section(
    '单据信息',
    DocumentFieldGrid(
      maxColumns: 2,
      fields: [
        SalesChoiceField(
          label: '客户',
          value: _draft.customer!.name,
          selected: true,
          icon: Icons.expand_more,
          onTap: _chooseCustomer,
        ),
        Builder(
          builder: (anchor) => SalesChoiceField(
            label: '开单日期',
            value: _draft.businessDate!,
            selected: true,
            icon: Icons.calendar_today_outlined,
            onTap: () => _chooseDate(anchor),
          ),
        ),
        TextFormField(
          initialValue: _draft.notes,
          decoration: const InputDecoration(labelText: '整单备注'),
          onChanged: (value) => _draft.notes = value,
        ),
      ],
    ),
  );

  Widget _statistics() => _section(
    '销售统计',
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('统计日期  ${_draft.businessDate!}'),
        const SizedBox(height: 8),
        SalesGrid(
          compact: true,
          columns: const [
            (title: '付款方式', width: 150),
            (title: '实收（元）', width: 138),
          ],
          alignEnd: const {1},
          rows: [
            for (final method in directSalePaymentMethods)
              [
                Text(method.label),
                SalesRecordText.currency(_draft.salePayments[method] ?? '0.00'),
              ],
          ],
        ),
      ],
    ),
  );

  Widget _home() => SalesHome(
    board: (data, resume) => SalesBoard(
      data: data,
      resume: resume,
      onList: (kind) => _openTemplate(
        context,
        kind == HomeList.orders ? _Template.orderBatch : _Template.dispatch,
      ),
      onDue: (_) => _openTemplate(context, _Template.dispatch),
      onStyle: (_) => _openTemplate(context, _Template.query),
      photo: (_) => const Icon(Icons.checkroom_outlined),
    ),
    loadSummary: () async => SalesSummary(
      dashboard: SalesDashboard(
        days: [
          for (var d = 1; d <= 14; d++)
            HomeDay(
              date: '2026-12-${d.toString().padLeft(2, '0')}',
              ordered: d * 5,
              sent: d * 3,
              orders: 2,
              shipments: 1,
            ),
        ],
        canViewStyles: true,
        canShip: true,
        styles: const [
          HomeStyle(
            styleId: 1,
            code: 'JS-1802',
            name: '棉麻衬衫',
            hasImage: false,
            quantity: 42,
          ),
        ],
        overdue: const HomeQueue(orders: 0, quantity: 0, rows: []),
        today: HomeQueue(
          orders: 1,
          quantity: 28,
          rows: [
            HomeRecord(
              documentId: 1,
              code: 'DH-000001',
              customer: _customers.first.name,
              date: '2026-12-14',
              quantity: 28,
            ),
          ],
        ),
        tomorrow: const HomeQueue(orders: 0, quantity: 0, rows: []),
      ),
      orderCount: 12,
      ordered: 70,
      shipmentCount: 6,
      sent: 34,
    ),
    onOrder: () => _openTemplate(context, _Template.orderStyle),
    onSale: () => _openTemplate(context, _Template.sale),
    onStock: () => _openTemplate(context, _Template.query),
    onDispatch: () => _openTemplate(context, _Template.dispatch),
    tasks: [
      ResumeTask(
        name: _customers.first.name,
        kind: '现货销售',
        icon: Icons.receipt_long_outlined,
        state: '本机草稿',
        quantity: '${_draft.total} 件',
        action: '继续开单',
        onOpen: () => _openTemplate(context, _Template.sale),
      ),
    ],
  );

  Future<StyleDetail> _sampleStyle() async {
    const colors = ['雾蓝', '本白', '烟灰', '栗棕'];
    const sizes = ['S', 'M', 'L', 'XL', 'XXL'];
    return StyleDetail(
      id: 1,
      code: 'JS-1802',
      name: '棉麻衬衫',
      salePrice: '68.00',
      promotionPrice: '58.00',
      skus: [
        for (final (i, color) in colors.indexed)
          for (final (j, size) in sizes.indexed)
            Sku(id: i * sizes.length + j + 1, color: color, size: size),
      ],
    );
  }

  Widget _settings() => BasicSettingsTable(
    tab: _tab,
    onSelect: (i) => setState(() => _tab = i),
    body: SettingsDataTable(
      columns: _tab == 0
          ? const [
              (title: '编号', width: 125),
              (title: '名称', width: 140),
              (title: '扣款方式', width: 130),
            ]
          : const [(title: '定标要求', width: 180)],
      rows: _tab == 0
          ? const [
              [Text('FREIGHT'), Text('运费'), Text('正数 · 加收')],
              [Text('ROUND'), Text('抹零'), Text('负数 · 抵扣')],
            ]
          : const [
              [Text('不踩标')],
              [Text('领口定标')],
            ],
    ),
  );

  Widget _shellBody() {
    if (_shell == SalesSection.products) return _query();
    return SalesTitle(_shell.label);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.page == _Template.sale) {
      return Scaffold(body: SafeArea(child: _sale(context)));
    }
    final content = switch (widget.page) {
      _Template.shell => SalesShell(
        section: _shell,
        onNavigate: (s) => setState(() => _shell = s),
        onScan: null,
        onLogout: null,
        homeIdentity: '示例店员  ·  成衣仓',
        child: _shell == SalesSection.home
            ? _home()
            : Padding(padding: pageInsets, child: _shellBody()),
      ),
      _Template.home => _home(),
      _Template.customerList => Padding(
        padding: pageInsets,
        child: _customerList(),
      ),
      _Template.supplier => Padding(
        padding: pageInsets,
        child: _supplierList(),
      ),
      _Template.receivables => Padding(
        padding: pageInsets,
        child: _customerBalances(),
      ),
      _Template.payables => Padding(
        padding: pageInsets,
        child: _supplierBalances(),
      ),
      _Template.orderStyle => OrderStyleInlineEntry(
        key: ValueKey(_entryNumber),
        load: _sampleStyle,
        availableRows: 250,
        headerLabel: '不踩标',
        initialOrderType: OrderLineType.order,
        loadLabels: (_) async => (
          items: const [LabelCategory(id: 1, name: '侧缝标')],
          count: 1,
          hasNext: false,
        ),
        customerPriceAdjustment: '-3.00',
        agreedPrice: '64.00',
        onCancel: () => Navigator.maybePop(context),
        onConfirm: (_, result) {
          final total = result.added.values.fold(
            0,
            (sum, quantity) => sum + quantity,
          );
          setState(() => _entryNumber++);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('样例款已确认 · $total 件，可继续独立录入')));
        },
      ),
      _Template.detail => _detail(),
      _Template.query => _query(),
      _Template.orderBatch => _orderBatch(),
      _Template.settings => Padding(padding: pageInsets, child: _settings()),
      _ => ListView(
        padding: pageInsets,
        children: [
          switch (widget.page) {
            _Template.statistics => _statistics(),
            _Template.dispatch => _dispatch(),
            _Template.customer => _customerForm(),
            _Template.form => _form(),
            _ => const SizedBox.shrink(),
          },
        ],
      ),
    };
    return Scaffold(
      appBar: AppBar(
        leading: TabletBackButton(onPressed: () => Navigator.maybePop(context)),
        title: Text('${widget.page.title} · 本地样例'),
      ),
      body: SafeArea(child: content),
    );
  }
}
