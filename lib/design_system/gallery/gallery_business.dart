import 'package:flutter/material.dart';

import '../../api.dart' show RecordLoader;
import '../../basic_settings_table.dart';
import '../../customer_archive_page.dart';
import '../../customer_archive_views.dart';
import '../../customer_pricing.dart';
import '../../list_filter_fields.dart';
import '../../dispatch_due_date.dart';
import '../../dispatch_quantity_pad.dart';
import '../../document_actions.dart' show DocumentDetailActions;
import '../../document_list_filters.dart' show DocumentListKind;
import '../../order_batch_columns.dart';
import '../../draft.dart';
import '../../generated/api_schema.dart';
import '../../garment_receipt_settlement.dart';
import '../../line_price_picker.dart';
import '../../order_style_inline_entry.dart';
import '../../partner_accounts.dart';
import '../../record_pages.dart';
import '../../receipt_sku_picker.dart';
import '../../sales_amount.dart';
import '../../sales_fields.dart';
import '../../sales_home.dart';
import '../../sales_dashboard.dart';
import '../../sales_shell.dart';
import '../../search_picker.dart';
import '../../shipment_settlement.dart';
import '../../size_matrix.dart';
import '../../stock_list.dart';
import '../../tablet_filter_panel.dart';
import '../business/document_indicators.dart';
import '../foundation/sales_theme.dart';
import '../layouts/tablet_dialog.dart';
import '../../order_draft_form.dart';
import '../../wheel_date.dart';
import '../templates/sale_entry_toolbar.dart';

part 'gallery_business_templates.dart';

const _customers = [
  Customer(id: 1, code: 'KH-01', name: '梧桐衣舍', pricingAdjustment: '0.00'),
  Customer(
    id: 2,
    code: 'KH-02',
    name: '南街服饰',
    pricingTagId: 1,
    pricingTagName: 'B类',
    pricingAdjustment: '3.00',
  ),
];
const _styles = [
  StyleDetail(
    id: 1,
    code: 'JS-1802',
    name: '棉麻衬衫',
    salePrice: '68.00',
    promotionPrice: '58.00',
    skus: [
      Sku(id: 1, color: '雾蓝', size: 'M'),
      Sku(id: 2, color: '雾蓝', size: 'L'),
      Sku(id: 3, color: '本白', size: 'M'),
      Sku(id: 4, color: '本白', size: 'L'),
    ],
  ),
  StyleDetail(
    id: 2,
    code: 'JS-2106',
    name: '圆领针织衫',
    salePrice: '96.00',
    skus: [
      Sku(id: 5, color: '烟灰', size: 'M'),
      Sku(id: 6, color: '烟灰', size: 'L'),
    ],
  ),
];
const _warehouse = WarehouseRead(id: 1, code: 'CK-01', name: '成衣仓');

OrderDraft _sampleDraft() => OrderDraft(
  customer: _customers.first,
  styles: [_styles.first],
  businessDate: '2026-04-18',
  warehouse: _warehouse,
  quantities: {1: 2, 4: 1},
  salePayments: {PaymentMethod.wechat: '100.00'},
);

Future<T?> _pick<T>(
  BuildContext context,
  String title,
  List<T> items,
  String Function(T) code,
  String Function(T) name,
) => showDialog<T>(
  context: context,
  builder: (_) => SearchPicker<T>(
    title: title,
    hint: '搜索编号或名称',
    label: name,
    code: code,
    load: (text, page) async {
      final query = text.toLowerCase();
      return (
        items: items
            .where(
              (item) =>
                  '${code(item)} ${name(item)}'.toLowerCase().contains(query),
            )
            .toList(),
        hasNext: false,
      );
    },
  ),
);

Future<Customer?> _pickCustomer(BuildContext context) =>
    _pick(context, '选择客户', _customers, (c) => c.code, (c) => c.name);
Future<StyleDetail?> _pickStyle(BuildContext context) =>
    _pick(context, '选择款号', _styles, (s) => s.code, (s) => s.name);

Widget _section(String title, Widget body) => Padding(
  padding: const EdgeInsets.only(bottom: 12),
  child: SalesPanel(
    padding: const EdgeInsets.all(12),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [SalesTitle(title), const SizedBox(height: 8), body],
    ),
  ),
);

class GalleryBusiness extends StatefulWidget {
  const GalleryBusiness({super.key});

  @override
  State<GalleryBusiness> createState() => _GalleryBusinessState();
}

class _GalleryBusinessState extends State<GalleryBusiness> {
  final _draft = _sampleDraft();
  final _paid = TextEditingController(text: '80.00');
  String _method = 'wechat';
  @override
  void dispose() {
    _paid.dispose();
    super.dispose();
  }

  var _style = _styles.first;

  Future<void> _chooseStyle() async {
    final result = await _pickStyle(context);
    if (!mounted || result == null) return;
    setState(() {
      _style = result;
      if (!_draft.styles.contains(result)) _draft.styles.add(result);
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _section(
        '客户与货品',
        DocumentFieldGrid(
          maxColumns: 2,
          fields: [
            SalesChoiceField(
              label: '客户',
              value: _draft.customer!.name,
              selected: true,
              icon: Icons.expand_more,
              onTap: () async {
                final result = await _pickCustomer(context);
                if (mounted && result != null) {
                  setState(() => _draft.customer = result);
                }
              },
            ),
            SalesChoiceField(
              label: '款号',
              value: '${_style.code} · ${_style.name}',
              selected: true,
              icon: Icons.search,
              onTap: _chooseStyle,
            ),
          ],
        ),
      ),
      _section(
        '颜色尺码矩阵',
        SizeMatrix(
          style: _style,
          quantities: _draft.quantities,
          lineNotes: _draft.lineNotes,
          onNoteChanged: (id, text) =>
              setState(() => _draft.lineNotes[id] = text),
          onChanged: (id, q) => setState(() => _draft.quantities[id] = q),
        ),
      ),
      _section(
        '成衣入库与退货计价',
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final returns in [false, true])
              TabletAction(
                returns ? '退货录款' : '采购录款',
                onPressed: () {
                  showTabletPageDialog<List<ReceiptSkuPick>>(
                    context,
                    height: 558,
                    builder: (_) => ReceiptSkuPicker(
                      style: Style(
                        id: _style.id,
                        code: _style.code,
                        name: _style.name,
                      ),
                      skus: _style.skus,
                      availableRows: 250,
                      returns: returns,
                    ),
                  );
                },
              ),
          ],
        ),
      ),
      _section(
        '成衣入库付款 · 合计 ¥204.00',
        SizedBox(
          width: 326,
          child: GarmentReceiptSettlement(
            amount: _paid,
            method: _method,
            onMethod: (value) => setState(() => _method = value),
            total: BigInt.from(20400),
          ),
        ),
      ),
      _section(
        '销售订货 · 实收定金',
        SizedBox(
          width: 352,
          child: OrderDepositEntry(
            draft: _draft,
            onChanged: (value, method) => setState(() {
              _draft.depositInput = value;
              _draft.depositMethod = method;
            }),
          ),
        ),
      ),
      _section(
        '金额与分项收款',
        DirectSaleSettlement(
          draft: _draft,
          onPaymentChanged: (method, input) =>
              setState(() => _draft.salePayments[method] = input),
        ),
      ),
      _section(
        '库存流水与单据状态',
        const Wrap(
          spacing: 18,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('入库'),
            StockMovementQuantity(12),
            Text('出库'),
            StockMovementQuantity(-3),
            SettingBadge.active(true),
            SettingBadge.active(false),
            DocumentStatusTag('已修改'),
            DocumentStatusTag('已停用'),
            DocumentShareMark(true),
            DocumentShareMark(false),
            DocumentEditMark(true),
            DocumentEditMark(false),
          ],
        ),
      ),
    ],
  );
}
