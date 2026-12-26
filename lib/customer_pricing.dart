import 'package:flutter/material.dart';

import 'display_decimal.dart';
import 'api.dart';
import 'customer_archive_page.dart';
import 'generated/api_schema.dart';
import 'list_filter_fields.dart';
import 'sales_amount.dart';
import 'sales_theme.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

String customerTypeName(Customer customer) => customer.pricingTagName ?? '未设置';

String customerPriceRuleAmount(String? adjustment) {
  final cents = signedSalesCents(adjustment) ?? BigInt.zero;
  return '${displayDecimal(signedSalesCentsText(cents))} 元/件';
}

String customerPricingLabel(Customer customer) =>
    '${customerTypeName(customer)}（${customerPriceRuleAmount(customer.pricingAdjustment)}）';

class CustomerArchiveHeader extends StatefulWidget {
  const CustomerArchiveHeader({
    super.key,
    required this.api,
    required this.token,
    required this.value,
    required this.onSelected,
    required this.code,
    required this.name,
    required this.checkCode,
    required this.enabled,
    this.onRuleChanged,
  });

  final ErpApi api;
  final String token;
  final CustomerPricingTagRead? value;
  final ValueChanged<CustomerPricingTagRead?> onSelected;
  final VoidCallback? onRuleChanged;
  final Widget code, name, checkCode;
  final bool enabled;

  @override
  State<CustomerArchiveHeader> createState() => _CustomerArchiveHeaderState();
}

class _CustomerArchiveHeaderState extends State<CustomerArchiveHeader> {
  Future<({bool canCreate, bool canChange})>? _capabilities;

  Future<({bool canCreate, bool canChange})> _loadCapabilities() async {
    final result = await widget.api.customerPricingTags(widget.token, '', 1);
    return (canCreate: result.canCreate, canChange: result.canChange);
  }

  bool _opening = false;
  String? _error;

  Future<CustomerPricingTagRead> _currentRule(
    CustomerPricingTagRead rule,
  ) async {
    if (rule.active != null) return rule;
    var page = 1;
    while (true) {
      final result = await widget.api.customerPricingTags(
        widget.token,
        rule.name,
        page++,
        includeInactive: true,
      );
      for (final item in result.page.results) {
        if (item.id == rule.id) return item;
      }
      if (result.page.next == null) {
        throw const ApiFailure(404, '客户类型已变更，请重新打开客户资料。');
      }
    }
  }

  Future<void> _manage(CustomerPricingTagRead? value) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _opening = true;
      _error = null;
    });
    try {
      final rule = value == null ? null : await _currentRule(value);
      if (!mounted) return;
      final saved = await showDialog<CustomerPricingTagRead>(
        context: context,
        barrierDismissible: false,
        builder: (_) => CustomerPriceRuleDialog(
          api: widget.api,
          token: widget.token,
          rule: rule,
        ),
      );
      if (mounted && saved != null) {
        widget.onRuleChanged?.call();
        widget.onSelected(saved);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = requestFailure(error, '读取价格规则失败，请重试。'));
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    final disabled = !widget.enabled || _opening;
    final type = IgnorePointer(
      ignoring: disabled,
      child: MenuButtonTheme(
        data: MenuButtonThemeData(
          style: TextButton.styleFrom(
            minimumSize: const Size(168, kMinInteractiveDimension),
          ),
        ),
        child: ListFilterLookup<CustomerPricingTagRead>(
          label: '客户类型',
          showLabel: false,
          allowEmpty: value != null,
          allLabel: '未设置',
          selectionOnly: true,
          value: value,
          name: (tag) => tag.name,
          code: (tag) => customerPriceRuleAmount(tag.adjustmentAmount),
          sameSelection: (a, b) => a.id == b.id,
          onSelected: widget.onSelected,
          load: (query, page) async {
            final result = await widget.api.customerPricingTags(
              widget.token,
              query,
              page,
            );
            return (
              items: result.page.results,
              hasNext: result.page.next != null,
            );
          },
        ),
      ),
    );
    return FutureBuilder(
      future: _capabilities ??= _loadCapabilities(),
      builder: (context, snapshot) => CustomerArchiveOverview(
        code: widget.code,
        checkCode: widget.checkCode,
        name: widget.name,
        type: type,
        adjustment: value?.active == false ? null : value?.adjustmentAmount,
        newType: snapshot.data?.canCreate == true
            ? TextButton.icon(
                icon: const Icon(Icons.add, size: 16),
                onPressed: disabled ? null : () => _manage(null),
                label: const Text('新建类型'),
              )
            : null,
        editType: value != null && snapshot.data?.canChange == true
            ? TextButton.icon(
                icon: const Icon(Icons.tune_rounded, size: 16),
                onPressed: disabled ? null : () => _manage(value),
                label: const Text('修改价格规则'),
              )
            : null,
        feedback: [
          if (_error != null)
            Text(_error!, style: const TextStyle(color: salesErrorInk)),
          if (snapshot.hasError)
            TextButton(
              onPressed: disabled
                  ? null
                  : () => setState(() => _capabilities = null),
              child: Text(requestFailure(snapshot.error!, '客户类型加载失败，重试')),
            ),
        ],
      ),
    );
  }
}

class CustomerArchiveOverview extends StatelessWidget {
  const CustomerArchiveOverview({
    super.key,
    required this.code,
    required this.checkCode,
    required this.name,
    required this.type,
    required this.adjustment,
    this.newType,
    this.editType,
    this.feedback = const [],
  });

  final Widget code, checkCode, name, type;
  final Widget? newType, editType;
  final String? adjustment;
  final List<Widget> feedback;

  @override
  Widget build(BuildContext context) => CustomerArchivePanels(
    basic: [
      Row(
        spacing: 10,
        children: [
          Expanded(child: code),
          checkCode,
        ],
      ),
      name,
    ],
    pricing: [
      Row(
        spacing: 8,
        children: [
          Expanded(child: CustomerArchiveRow('客户类型', child: type)),
          ?newType,
        ],
      ),
      ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: MediaQuery.textScalerOf(context).scale(48),
        ),
        child: Row(
          spacing: 8,
          children: [
            Expanded(
              child: Text(
                '每件调价 ${customerPriceRuleAmount(adjustment)}',
                style: customerAdjustmentStyle(adjustment),
              ),
            ),
            ?editType,
          ],
        ),
      ),
      ...feedback,
    ],
  );
}

TextStyle customerAdjustmentStyle(String? adjustment) {
  final cents = signedSalesCents(adjustment) ?? BigInt.zero;
  return TextStyle(
    color: cents.isNegative
        ? salesInfoInk
        : cents == BigInt.zero
        ? salesMuted
        : salesOutgoingInk,
    fontWeight: FontWeight.w600,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

class CustomerPriceRuleDialog extends StatefulWidget {
  const CustomerPriceRuleDialog({
    super.key,
    required this.api,
    required this.token,
    this.rule,
  });

  final ErpApi api;
  final String token;
  final CustomerPricingTagRead? rule;

  @override
  State<CustomerPriceRuleDialog> createState() => _PriceRuleDialogState();
}

class _PriceRuleDialogState extends State<CustomerPriceRuleDialog> {
  final _form = GlobalKey<FormState>();
  late String _name = widget.rule?.name ?? '';
  late final _amount = TextEditingController(
    text: widget.rule?.adjustmentAmount ?? '0.00',
  );
  var _requestKey = newRequestKey();
  (String, String)? _pending;
  var _saving = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  BigInt? get _cents => signedSalesCents(_amount.text.trim());
  bool get _disabled => _saving || _pending != null;

  Widget _stepButton(int delta) {
    final current = _amount.text.trim().isEmpty ? BigInt.zero : _cents;
    final next = current == null ? null : current + BigInt.from(delta * 100);
    return IconButton(
      tooltip: delta > 0 ? '每件加 1 元' : '每件减 1 元',
      style: IconButton.styleFrom(
        minimumSize: const Size.square(kMinInteractiveDimension),
        foregroundColor: salesPrimary,
        backgroundColor: salesTint,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(salesControlRadius),
        ),
      ),
      onPressed: _disabled || next == null || next.abs().toString().length > 10
          ? null
          : () {
              final text = signedSalesCentsText(next);
              setState(() {
                _amount.value = TextEditingValue(
                  text: text,
                  selection: TextSelection.collapsed(offset: text.length),
                );
                _error = null;
              });
            },
      icon: Icon(delta > 0 ? Icons.add : Icons.remove),
    );
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final values = _pending ?? (_name, salesCentsText(_cents!));
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await widget.api.saveCustomerPricingRule(
        widget.token,
        id: widget.rule?.id,
        name: values.$1,
        amount: values.$2,
        requestKey: _requestKey,
      );
      if (mounted) Navigator.pop(context, saved);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        if (widget.rule == null &&
            (e is! ApiFailure || e.status == 401 || e.status >= 500)) {
          _pending = values;
        } else {
          _pending = null;
          _requestKey = newRequestKey();
        }
        _error = requestFailure(e, '价格规则保存失败，请重试。');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final rule = widget.rule;
    return TabletFormExitGuard(
      dirty:
          _name != (rule?.name ?? '') ||
          _cents != signedSalesCents(rule?.adjustmentAmount ?? '0.00'),
      saving: _saving,
      child: TabletDialog(
        title: Text(rule == null ? '新建客户类型' : '修改价格规则'),
        content: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                if (rule != null)
                  const Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: salesWarning,
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '保存后会更新使用此类型的所有客户的价格规则。',
                          textAlign: TextAlign.start,
                          style: TextStyle(color: salesWarning),
                        ),
                      ),
                    ],
                  ),
                if (rule?.active == false) const Text('此类型已停用，启用后才会按规则调价。'),
                TextFormField(
                  initialValue: _name,
                  enabled: !_disabled,
                  maxLength: 80,
                  decoration: const InputDecoration(
                    labelText: '类型名称',
                    counterText: '',
                  ),
                  onChanged: (value) => setState(() => _name = value.trim()),
                  validator: (_) => _name.isEmpty ? '请输入类型名称' : null,
                ),
                Row(
                  spacing: 8,
                  children: [
                    _stepButton(-1),
                    Expanded(
                      child: TextFormField(
                        controller: _amount,
                        enabled: !_disabled,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        keyboardType: const TextInputType.numberWithOptions(
                          signed: true,
                          decimal: true,
                        ),
                        style: Theme.of(context).textTheme.titleMedium,
                        textAlign: TextAlign.center,
                        decoration: const InputDecoration(
                          labelText: '每件调价（元）',
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 12,
                          ),
                          errorMaxLines: 3,
                        ),
                        onChanged: (_) => setState(() => _error = null),
                        validator: (_) {
                          final cents = _cents;
                          return cents == null ||
                                  cents.abs().toString().length > 10
                              ? '请输入有效金额，最多两位小数'
                              : null;
                        },
                      ),
                    ),
                    _stepButton(1),
                  ],
                ),
                Text(
                  '每次调整 1 元，也可直接输入正负金额。',
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: salesMuted),
                ),
                if (_error != null)
                  Text(_error!, style: const TextStyle(color: salesErrorInk)),
              ],
            ),
          ),
        ),
        actions: [
          TabletAction(
            '取消',
            onPressed: _saving ? null : () => Navigator.maybePop(context),
          ),
          TabletAction(
            _saving
                ? '保存中…'
                : _pending != null
                ? '重试保存'
                : '保存规则',
            primary: true,
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
    );
  }
}

String? pricingSnapshotLabel({
  required String? base,
  String? agreedPrice,
  required String? tagName,
  required String? customerAdjustment,
  required String? manualAdjustment,
  String? enteredPrice,
  bool promotion = false,
}) {
  final tag = signedSalesCents(customerAdjustment) ?? BigInt.zero;
  final manual = signedSalesCents(manualAdjustment) ?? BigInt.zero;
  final agreement = !promotion && agreedPrice != null;
  final customerPrice = adjustedSalesPrice(base, customerAdjustment ?? '0.00');
  if (!agreement &&
      enteredPrice == null &&
      (base == null ||
          (tagName == null && tag == BigInt.zero && manual == BigInt.zero))) {
    return null;
  }
  return [
    if (base != null) '${promotion ? '特价' : '标价'} ¥${displayDecimal(base)}',
    if (agreement)
      '客户约定价 ¥${displayDecimal(agreedPrice)}'
    else if (enteredPrice != null && customerPrice != null)
      '原客户价 ¥${displayDecimal(customerPrice)}'
    else if (tagName != null || tag != BigInt.zero)
      '${tagName ?? '客户类型'} ${displayDecimal(signedSalesCentsText(tag))}',
    if (enteredPrice != null) '手输单价 ¥${displayDecimal(enteredPrice)}',
    if (manual != BigInt.zero) '调价 ${displayDecimal(signedSalesCentsText(manual))}',
  ].join(' · ');
}

class UnitPriceAdjustmentPicker extends StatelessWidget {
  const UnitPriceAdjustmentPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.taggedPrice,
    this.compact = false,
  });

  final String? value;
  final ValueChanged<String>? onChanged;
  final String? taggedPrice;
  final bool compact;

  static const _presets = ['-5', '-3', '-2', '-1', '0', '+1', '+2', '+3', '+5'];

  bool _valid(String value) {
    final cents = signedSalesCents(value);
    return cents != null &&
        cents.abs().toString().length <= 10 &&
        (taggedPrice == null ||
            adjustedSalesPrice(taggedPrice, value, validateFinal: true) !=
                null);
  }

  @override
  Widget build(BuildContext context) {
    final cents = signedSalesCents(value) ?? BigInt.zero;
    final amount = signedSalesCentsText(cents);
    return PopupMenuButton<String>(
      tooltip: '调整单价',
      enabled: onChanged != null,
      itemBuilder: (_) => [
        for (final preset in _presets)
          if (_valid(preset))
            PopupMenuItem(value: preset, child: Text('$preset 元/件')),
        const PopupMenuItem(value: 'custom', child: Text('自定义调价…')),
      ],
      onSelected: (choice) async {
        if (choice == 'custom') {
          final custom = await _customAdjustment(context, amount);
          if (!context.mounted || custom == null) return;
          choice = custom;
        }
        onChanged?.call(salesCentsText(signedSalesCents(choice)!));
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Flexible(
              child: Text(
                compact ? displayDecimal(amount) : '调价 ${displayDecimal(amount)}',
                style: salesTableCellStyle.copyWith(color: salesPrimary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.arrow_drop_down, color: salesPrimary, size: 18),
          ],
        ),
      ),
    );
  }

  Future<String?> _customAdjustment(BuildContext context, String initial) {
    final form = GlobalKey<FormState>();
    var input = initial;
    return showDialog<String>(
      context: context,
      builder: (context) => TabletDialog(
        title: const Text('每件调整金额'),
        content: Form(
          key: form,
          child: TextFormField(
            initialValue: initial,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(
              signed: true,
              decimal: true,
            ),
            decoration: const InputDecoration(
              labelText: '每件调价（元）',
              helperText: '正数加价，负数减价',
            ),
            onChanged: (value) => input = value.trim(),
            validator: (value) {
              final text = value?.trim() ?? '';
              if (signedSalesCents(text) == null) return '请输入金额，最多两位小数';
              return _valid(text) ? null : '金额超出范围，成交单价须为非负';
            },
          ),
        ),
        actions: [
          TabletAction('取消', onPressed: () => Navigator.pop(context)),
          TabletAction(
            '确定',
            primary: true,
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(context, input);
            },
          ),
        ],
      ),
    );
  }
}
