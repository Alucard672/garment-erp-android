import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'display_decimal.dart';
import 'api.dart' show RecordLoader;
import 'basic_settings_table.dart';
import 'customer_archive_page.dart';
import 'customer_pricing.dart';
import 'generated/api_schema.dart';
import 'list_filter_fields.dart';
import 'record_pages.dart';
import 'sales_amount.dart';
import 'sales_theme.dart';
import 'tablet_filter_panel.dart';

class CustomerArchiveList extends StatelessWidget {
  const CustomerArchiveList({
    super.key,
    required this.load,
    required this.revision,
    required this.includeInactive,
    required this.onScopeChanged,
    required this.onOpen,
    this.onEdit,
    this.create,
    this.manageTypes,
  });

  final RecordLoader<Customer> load;
  final int revision;
  final bool includeInactive;
  final ValueChanged<bool> onScopeChanged;
  final ValueChanged<Customer> onOpen;
  final ValueChanged<Customer>? onEdit;
  final Widget? create, manageTypes;

  static const _columns = <RecordColumn>[
    (title: '客户 / 编号', width: 143),
    (title: '联系方式', width: 150),
    (title: '客户类型', width: 70),
    (title: '调价（元/件）', width: 100),
    (title: '收货地址', width: 184),
    (title: '状态', width: 58),
    (title: '操作', width: 122),
  ];
  static const _stackedColumns = <RecordColumn>[
    (title: '客户 / 联系方式', width: 143),
    (title: '类型 / 调价', width: 88),
    (title: '收货地址', width: 123),
    (title: '状态', width: 52),
    (title: '操作', width: 90),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      // Keep the search, page and scroll position when switching column sets.
      final stacked = _stackColumns(context, bounds.maxWidth, _columns);
      return RecordList<Customer>(
        title: '客户档案',
        filterRevision: revision,
        inlineCount: true,
        searchLabel: '客户搜索',
        hint: _searchHint,
        queryToolbar: (keyword) => _ArchiveToolbar(
          entity: '客户',
          keyword: keyword,
          includeInactive: includeInactive,
          onScopeChanged: onScopeChanged,
          actions: [?manageTypes, ?create],
        ),
        load: load,
        empty: create == null ? '暂无客户。' : '暂无客户。可点击「新增客户」。',
        onOpen: onOpen,
        columns: stacked ? _stackedColumns : _columns,
        alignEnd: stacked ? const {1} : const {3},
        cells: (customer) => _cells(customer, stacked),
      );
    },
  );

  List<Widget> _cells(Customer customer, bool stacked) {
    final cents = signedSalesCents(customer.pricingAdjustment) ?? BigInt.zero;
    final sample = customer.sampleAddress?.trim() ?? '';
    final bulk = customer.bulkAddress?.trim() ?? '';
    final legacy = customer.address?.trim() ?? '';
    final contacts = _ContactSummary(
      customer.contact,
      customer.phone,
      customer.wechat,
    );
    final identity = RecordIdentity(customer.name, customer.code);
    final type = Text(
      customerTypeName(customer),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
    final adjustment = Text(
      displayDecimal(signedSalesCentsText(cents)),
      style: customerAdjustmentStyle(customer.pricingAdjustment),
    );
    return [
      if (stacked) ...[
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [identity, if (contacts.hasValue) contacts],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [type, adjustment],
        ),
      ] else ...[
        identity,
        contacts,
        type,
        adjustment,
      ],
      Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (sample.isNotEmpty) _LabeledLine('样衣', sample),
            if (bulk.isNotEmpty) _LabeledLine('大货', bulk),
            if (sample.isEmpty && bulk.isEmpty)
              if (legacy.isNotEmpty)
                _LabeledLine('历史', legacy)
              else
                const Text('—', style: TextStyle(color: salesMuted)),
          ],
        ),
      ),
      _status(customer.active),
      _archiveActions(customer, onOpen, onEdit),
    ];
  }
}

class SupplierArchiveList extends StatelessWidget {
  const SupplierArchiveList({
    super.key,
    required this.load,
    required this.revision,
    required this.includeInactive,
    required this.onScopeChanged,
    required this.onOpen,
    this.onEdit,
    this.create,
  });

  final RecordLoader<SupplierRead> load;
  final int revision;
  final bool includeInactive;
  final ValueChanged<bool> onScopeChanged;
  final ValueChanged<SupplierRead> onOpen;
  final ValueChanged<SupplierRead>? onEdit;
  final Widget? create;

  static const _columns = <RecordColumn>[
    (title: '供应商 / 编号', width: 196),
    (title: '联系人', width: 90),
    (title: '联系电话', width: 118),
    (title: '微信号', width: 140),
    (title: '状态', width: 64),
    (title: '操作', width: 122),
  ];
  static const _stackedColumns = <RecordColumn>[
    (title: '供应商 / 编号', width: 154),
    (title: '联系方式', width: 156),
    (title: '状态', width: 60),
    (title: '操作', width: 110),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final stacked = _stackColumns(context, bounds.maxWidth, _columns);
      return RecordList<SupplierRead>(
        title: '供应商档案',
        filterRevision: revision,
        inlineCount: true,
        searchLabel: '供应商搜索',
        hint: _searchHint,
        queryToolbar: (keyword) => _ArchiveToolbar(
          entity: '供应商',
          keyword: keyword,
          includeInactive: includeInactive,
          onScopeChanged: onScopeChanged,
          actions: [?create],
        ),
        load: load,
        empty: create == null ? '暂无供应商。' : '暂无供应商。可点击「新增供应商」。',
        onOpen: onOpen,
        columns: stacked ? _stackedColumns : _columns,
        cells: (item) => [
          RecordIdentity(item.name, item.code),
          if (stacked)
            _ContactSummary(item.contact, item.phone, item.wechat)
          else
            for (final field in [item.contact, item.phone, item.wechat])
              Text(
                field?.trim().isNotEmpty == true ? field! : '—',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          _status(item.active),
          _archiveActions(item, onOpen, onEdit),
        ],
      );
    },
  );
}

const _searchHint = '名称、编号、联系人、电话或微信号';

bool _stackColumns(
  BuildContext context,
  double width,
  List<RecordColumn> columns,
) =>
    width <
    MediaQuery.textScalerOf(
      context,
    ).scale(columns.fold<double>(0, (total, col) => total + col.width));

class _ContactSummary extends StatelessWidget {
  const _ContactSummary(this.contact, this.phone, this.wechat);
  final String? contact, phone, wechat;

  bool get hasValue =>
      [contact, phone, wechat].any((value) => value?.isNotEmpty == true);

  @override
  Widget build(BuildContext context) {
    if (!hasValue) return const Text('—');
    final hasName = contact?.isNotEmpty == true;
    final hasNumber = phone?.isNotEmpty == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasName || hasNumber)
          Row(
            spacing: 5,
            children: [
              if (hasName)
                Flexible(
                  child: Text(
                    contact!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              if (hasNumber)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.textScalerOf(context).scale(108),
                  ),
                  child: Text(
                    phone!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
        if (wechat?.isNotEmpty == true) _LabeledLine('微信', wechat!),
      ],
    );
  }
}

class _ArchiveToolbar extends StatelessWidget {
  const _ArchiveToolbar({
    required this.entity,
    required this.keyword,
    required this.includeInactive,
    required this.onScopeChanged,
    required this.actions,
  });
  final String entity;
  final Widget keyword;
  final bool includeInactive;
  final ValueChanged<bool> onScopeChanged;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final options = {false: '仅启用$entity', true: '全部$entity（含停用）'};
      final scale = MediaQuery.textScalerOf(context);
      final scope = CompactFilterBox(
        child: ListFilterSelect<bool>(
          label: '档案范围',
          value: includeInactive,
          valueText: options[includeInactive]!,
          options: options,
          onSelected: onScopeChanged,
        ),
      );
      final fields = Row(
        spacing: 8,
        children: [
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: scale.scale(300) + kMinInteractiveDimension,
              ),
              child: keyword,
            ),
          ),
          SizedBox(width: scale.scale(164), child: scope),
        ],
      );
      final buttons = Wrap(spacing: 8, children: actions);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: SaleToolbarScope(
          compact: false,
          paddedTargets: true,
          child: actions.isEmpty
              ? fields
              : bounds.maxWidth < scale.scale(580) + kMinInteractiveDimension
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [fields, buttons],
                )
              : Row(
                  spacing: 8,
                  children: [
                    Expanded(child: fields),
                    buttons,
                  ],
                ),
        ),
      );
    },
  );
}

Widget _archiveActions<T>(
  T item,
  ValueChanged<T> onOpen,
  ValueChanged<T>? onEdit,
) => TextButtonTheme(
  data: TextButtonThemeData(
    style: TextButton.styleFrom(
      minimumSize: const Size.square(kMinInteractiveDimension),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      textStyle: tabletButtonStyle.textStyle!.resolve({}),
      foregroundColor: salesPrimary,
    ),
  ),
  child: Wrap(
    spacing: 4,
    children: [
      TextButton(onPressed: () => onOpen(item), child: const Text('详情')),
      if (onEdit case final edit?)
        TextButton(onPressed: () => edit(item), child: const Text('编辑')),
    ],
  ),
);

Widget _status(bool? active) =>
    active == null ? const Text('—') : SettingBadge.active(active);

class SupplierArchiveFacts extends StatelessWidget {
  const SupplierArchiveFacts(this.supplier, {super.key});
  final SupplierRead supplier;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 10,
    children: [
      SupplierArchiveFields(
        status: _status(supplier.active),
        code: _CopyField('供应商编号', supplier.code, compact: true),
        name: CustomerArchiveRow(
          '供应商名称',
          child: Text(
            supplier.name,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
      ),
      _contactFacts(supplier.contact, supplier.phone, supplier.wechat),
    ],
  );
}

class _LabeledLine extends StatelessWidget {
  const _LabeledLine(this.kind, this.value);
  final String kind, value;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 6,
    children: [
      Text(
        kind,
        style: const TextStyle(fontSize: TabletUi.caption, color: salesMuted),
      ),
      Expanded(
        child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    ],
  );
}

class CustomerArchiveFacts extends StatelessWidget {
  const CustomerArchiveFacts(this.customer, {super.key});
  final Customer customer;

  @override
  Widget build(BuildContext context) {
    final legacy = customer.address?.trim() ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        CustomerArchivePanels(
          status: _status(customer.active),
          basic: [
            CustomerArchiveRow(
              '客户名称',
              child: Text(
                customer.name,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            CustomerArchiveRow('客户编号', child: Text(customer.code)),
          ],
          pricing: [
            CustomerArchiveRow(
              '客户类型',
              child: Text(
                customerTypeName(customer),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            CustomerArchiveRow(
              '每件调价',
              child: Text(
                customerPriceRuleAmount(customer.pricingAdjustment),
                style: Theme.of(context).textTheme.titleLarge?.merge(
                  customerAdjustmentStyle(customer.pricingAdjustment),
                ),
              ),
            ),
          ],
        ),
        _contactFacts(customer.contact, customer.phone, customer.wechat),
        CustomerAddresses(
          sample: _CopyField('样衣地址', customer.sampleAddress),
          bulk: _CopyField('大货地址', customer.bulkAddress),
          legacy: legacy.isEmpty ? null : _CopyField('历史地址', legacy),
        ),
      ],
    );
  }
}

Widget _contactFacts(String? contact, String? phone, String? wechat) =>
    PartnerContacts(
      contact: _CopyField('联系人', contact, compact: true),
      phone: _CopyField('联系电话', phone, compact: true),
      wechat: _CopyField('微信号', wechat, compact: true),
    );

class _CopyField extends StatelessWidget {
  const _CopyField(this.label, this.value, {this.compact = false});
  final bool compact;
  final String label;
  final String? value;

  Future<void> _copy(BuildContext context, String text) async {
    String message;
    try {
      await Clipboard.setData(ClipboardData(text: text));
      message = '已复制$label';
    } on PlatformException {
      message = '复制失败，请重试';
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 1)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final text = value?.trim() ?? '';
    return CustomerArchiveRow(
      label,
      child: text.isEmpty
          ? const Text('未填写', style: TextStyle(color: salesMuted))
          : Row(
              children: [
                Flexible(
                  fit: compact ? FlexFit.loose : FlexFit.tight,
                  child: Text(text),
                ),
                IconButton(
                  constraints: const BoxConstraints.tightFor(
                    width: 48,
                    height: 48,
                  ),
                  tooltip: '复制$label',
                  icon: const Icon(
                    Icons.copy_outlined,
                    size: 17,
                    color: salesPrimary,
                  ),
                  onPressed: () => _copy(context, text),
                ),
              ],
            ),
    );
  }
}
