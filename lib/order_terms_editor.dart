import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'display_decimal.dart';
import 'label_requirement.dart';
import 'generated/api_schema.dart';
import 'sales_theme.dart';
import 'sales_fields.dart';
import 'order_line_terms.dart';
import 'sales_amount.dart';
import 'tablet_dialog.dart';
import 'style_details.dart' show styleMeasurementData;
import 'record_pages.dart' show SalesGrid;
import 'tablet_filter_panel.dart';
import 'wheel_date.dart';

part 'order_measurement_editor.dart';

typedef OrderLineSelection = ({OrderLineTerms terms, String notes});
typedef OrderPaymentTerms = ({String? percent, int? days});

Future<OrderPaymentTerms?> editOrderPaymentTerms(
  BuildContext context, {
  required String? percent,
  required int? days,
  required String? amount,
}) async {
  var percentage = percent ?? '';
  var period = days?.toString() ?? '';
  final form = GlobalKey<FormState>();
  return showDialog<OrderPaymentTerms>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, refresh) {
        final rate = salesCents(percentage.trim());
        final cents = salesCents(amount);
        final agreed =
            rate == null || cents == null || rate > BigInt.from(10000)
            ? '—'
            : '¥${displayDecimal(salesCentsText((cents * rate + BigInt.from(5000)) ~/ BigInt.from(10000)))}';
        return TabletDialog(
          title: const Text('首付与付款周期'),
          content: SingleChildScrollView(
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  TextFormField(
                    initialValue: percentage,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: '约定首付比例',
                      suffixText: '%',
                    ),
                    onChanged: (v) => refresh(() => percentage = v),
                    validator: (v) => discountHundredths(v) == null
                        ? '请输入 0 到 100，最多两位小数'
                        : null,
                  ),
                  Text('约定首付金额　$agreed'),
                  TextFormField(
                    initialValue: period,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: '付款周期',
                      suffixText: '天',
                      helperText: '从订货日起算',
                    ),
                    onChanged: (v) => period = v,
                    validator: (v) =>
                        v != null &&
                            v.isNotEmpty &&
                            (int.tryParse(v) ?? 36501) > 36500
                        ? '请填写 0 到 36500 天'
                        : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () {
                if (!form.currentState!.validate()) return;
                Navigator.pop(context, (
                  percent: rate == null ? null : salesCentsText(rate),
                  days: int.tryParse(period),
                ));
              },
              child: const Text('确定'),
            ),
          ],
        );
      },
    ),
  );
}

class OrderAllowancePicker extends StatelessWidget {
  const OrderAllowancePicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.original,
    this.compact = false,
  });
  final String value;
  final String? original;
  final ValueChanged<String>? onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final price = salesCents(original);
    return PopupMenuButton<String>(
      tooltip: '选择单价优惠',
      enabled: onChanged != null,
      itemBuilder: (_) => [
        for (final n in const [
          0,
          1,
          2,
          3,
          4,
          5,
          6,
          8,
          10,
          15,
          20,
          25,
          30,
          40,
          50,
          75,
          100,
        ])
          if (price == null || BigInt.from(n * 100) <= price)
            PopupMenuItem(value: '$n', child: Text('¥$n')),
        const PopupMenuItem(value: 'custom', child: Text('自定义金额…')),
      ],
      onSelected: (choice) async {
        if (choice == 'custom') {
          var input = value;
          final form = GlobalKey<FormState>();
          final custom = await showDialog<String>(
            context: context,
            builder: (dialog) => TabletDialog(
              title: const Text('自定义单价优惠'),
              content: Form(
                key: form,
                child: TextFormField(
                  initialValue: value,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: '每件优惠（元）'),
                  onChanged: (v) => input = v.trim(),
                  validator: (v) {
                    final amount = salesCents(v?.trim());
                    if (amount == null) return '请输入非负金额，最多两位小数';
                    return price != null && amount > price ? '优惠不能超过原价' : null;
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialog),
                  child: const Text('取消'),
                ),
                FilledButton(
                  onPressed: () {
                    if (form.currentState!.validate()) {
                      Navigator.pop(dialog, input);
                    }
                  },
                  child: const Text('确定'),
                ),
              ],
            ),
          );
          if (!context.mounted || custom == null) return;
          choice = custom;
        }
        onChanged?.call(salesCentsText(salesCents(choice)!));
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                compact ? displayDecimal(value) : '单价优惠 ¥${displayDecimal(value)}',
                style: TextStyle(
                  color: salesPrimary,
                  fontSize: compact ? TabletUi.tableText : null,
                ),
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
}

class OrderRequirementsButton extends StatelessWidget {
  const OrderRequirementsButton({
    super.key,
    required this.selection,
    required this.headerLabel,
    required this.labels,
    required this.onChanged,
    this.loadSizes,
  });
  final OrderLineSelection selection;
  final String headerLabel;
  final LabelPageLoader labels;
  final Future<StyleSpecificationRead?> Function()? loadSizes;
  final ValueChanged<OrderLineSelection> onChanged;

  @override
  Widget build(BuildContext context) {
    final terms = selection.terms;
    final filled =
        selection.notes.isNotEmpty ||
        (terms.labelOverride != null &&
            terms.labelOverride != defaultLabelRequirement) ||
        terms.sewWashLabel == true ||
        terms.independentPackaging ||
        terms.dueDate != null ||
        terms.measurementTables?.isNotEmpty == true ||
        terms.sizeRequirements.isNotEmpty ||
        terms.otherRequirements.isNotEmpty;
    return TextButton.icon(
      icon: Icon(
        filled
            ? Icons.assignment_turned_in_outlined
            : Icons.assignment_outlined,
        size: 17,
      ),
      label: Text(filled ? '已填本款要求' : '本款要求'),
      onPressed: () async {
        final next = await editOrderLineTerms(
          context,
          initial: selection,
          headerLabel: headerLabel,
          labels: labels,
          loadSizes: loadSizes,
        );
        if (context.mounted && next != null) onChanged(next);
      },
    );
  }
}

List<String> orderSizeSuggestions(StyleSpecificationRead? spec) => {
  for (final row in spec?.sizeTable ?? const <SizeRowRead>[])
    ...orderSizeRowSuggestions(row, spec?.sizeOptions?.unit ?? 'cm'),
  for (final row in spec?.measurements ?? const <Measurement>[])
    orderMeasurementSuggestion(row),
}.toList();

List<String> orderSizeRowSuggestions(SizeRowRead row, String unit) {
  final suggestions = <String>[];
  final tolerance = row.tolerance == null ? '' : ' ±${row.tolerance}$unit';
  for (final cell in row.values) {
    final measures = [
      if (cell.beforeWash != null) '洗前 ${cell.beforeWash}$unit',
      if (cell.afterWash != null) '洗后 ${cell.afterWash}$unit',
    ];
    if (measures.isNotEmpty) {
      suggestions.add(
        '${cell.size} ${row.point} ${measures.join('、')}$tolerance',
      );
    }
  }
  if (row.sampleSize != null || row.patternSize != null) {
    suggestions.add(
      [
            row.point,
            if (row.patternSize != null) '纸样 ${row.patternSize}$unit',
            if (row.sampleSize != null) '样版 ${row.sampleSize}$unit',
          ].join(' ') +
          tolerance,
    );
  }
  return suggestions;
}

String orderMeasurementSuggestion(Measurement row) {
  final tolerance = row.tolerance == null ? '' : ' ±${row.tolerance}cm';
  return '${row.size} ${row.point} ${row.value}cm$tolerance';
}

Future<OrderLineSelection?> editOrderLineTerms(
  BuildContext context, {
  required OrderLineSelection initial,
  required String headerLabel,
  required LabelPageLoader labels,
  Future<StyleSpecificationRead?> Function()? loadSizes,
  Widget? orderTypeField,
  String? initialOrderDate,
}) {
  final fields = GlobalKey<OrderLineRequirementsFieldsState>();
  final withSizes =
      loadSizes != null || initial.terms.measurementTables?.isNotEmpty == true;
  return showTabletPageDialog<OrderLineSelection>(
    context,
    width: withSizes ? 1280 : 600,
    height: 720,
    barrierDismissible: false,
    builder: (dialog) => Scaffold(
      backgroundColor: salesPaper,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: OrderLineRequirementsFields(
              key: fields,
              orderTypeField: orderTypeField,
              showDueDate: orderTypeField != null,
              initialOrderDate: initialOrderDate,
              initial: initial,
              headerLabel: headerLabel,
              labels: labels,
              loadSizes: loadSizes,
            ),
          ),
          const Divider(height: 1),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: 8,
                children: [
                  TabletAction('取消', onPressed: () => Navigator.pop(dialog)),
                  TabletAction(
                    '确定',
                    primary: true,
                    onPressed: () {
                      final input = fields.currentState!;
                      if (input.validate()) {
                        Navigator.pop(dialog, input.selection);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Local fields for a single round of style entry or a single line dialog.
/// Unconfirmed edits never reach the draft or the next round of entry.
class OrderLineEdits {
  OrderLineEdits(this.original)
    : notes = TextEditingController(text: original.notes),
      other = TextEditingController(text: original.terms.otherRequirements),
      tables = original.terms.measurementTables;

  final OrderLineSelection original;
  final TextEditingController notes;
  final TextEditingController other;
  List<OrderMeasurementTable>? tables;

  bool get changed =>
      notes.text.trim() != original.notes.trim() ||
      other.text.trim() != original.terms.otherRequirements.trim() ||
      !identical(tables, original.terms.measurementTables);

  void dispose() {
    notes.dispose();
    other.dispose();
  }
}

/// One touch target for the label and track. State is also given in text,
/// so the three line requirements are readable without relying on colour.
class OrderRequirementSwitch extends StatelessWidget {
  const OrderRequirementSwitch({
    super.key,
    required this.title,
    required this.value,
    required this.vertical,
    required this.onChanged,
  });

  final String title;
  final bool value, vertical;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    void toggle() => onChanged(!value);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 155);
    final label = Text(
      title,
      style: TextStyle(
        color: value ? salesPrimary : salesInk,
        fontWeight: value ? FontWeight.w600 : FontWeight.w500,
      ),
    );
    final track = AnimatedContainer(
      duration: duration,
      width: 48,
      height: 26,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: value ? salesPrimary : salesLine,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Stack(
        children: [
          Align(
            alignment: value ? Alignment.centerLeft : Alignment.centerRight,
            child: SizedBox(
              width: 22,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value ? '是' : '否',
                  style: TextStyle(
                    color: value ? salesPaper : salesMuted,
                    fontSize: TabletUi.tableText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          AnimatedAlign(
            duration: duration,
            curve: Curves.easeOut,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: const SizedBox.square(
              dimension: 20,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: salesPaper,
                ),
              ),
            ),
          ),
        ],
      ),
    );
    return Semantics(
      label: title,
      toggled: value,
      onTap: toggle,
      excludeSemantics: true,
      child: InkWell(
        onTap: toggle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: vertical
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: [label, track],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 6,
                    children: [
                      Flexible(child: label),
                      track,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class OrderLineRequirementsFields extends StatefulWidget {
  const OrderLineRequirementsFields({
    super.key,
    required this.initial,
    required this.headerLabel,
    required this.labels,
    this.loadSizes,
    this.showSizeTable = false,
    this.orderTypeField,
    this.inlineEdits,
    this.sizes = const [],
    this.showDueDate = false,
    this.initialOrderDate,
    this.specification,
  });

  final OrderLineSelection initial;
  final String headerLabel;
  final LabelPageLoader labels;
  final Future<StyleSpecificationRead?> Function()? loadSizes;
  final bool showSizeTable;
  final Widget? orderTypeField;
  final OrderLineEdits? inlineEdits;
  final List<String> sizes;
  final bool showDueDate;
  final String? initialOrderDate;
  final StyleSpecificationRead? specification;

  @override
  State<OrderLineRequirementsFields> createState() =>
      OrderLineRequirementsFieldsState();
}

class OrderLineRequirementsFieldsState
    extends State<OrderLineRequirementsFields> {
  late final _localEdits = OrderLineEdits(widget.initial);
  OrderLineEdits get _edits => widget.inlineEdits ?? _localEdits;
  TextEditingController get notes => _edits.notes;
  late bool? _sewWashLabel = widget.initial.terms.sewWashLabel;
  late bool _packaging = widget.initial.terms.independentPackaging;
  late String? _dueDate = widget.initial.terms.dueDate;
  bool _invalidDueDate = false;
  late final size = TextEditingController(
    text: widget.initial.terms.sizeRequirements,
  );
  bool loadingSizes = false;
  String? sizeFeedback;
  late final _previousLabel =
      widget.initial.terms.labelOverride ?? widget.headerLabel;
  late bool _labelRequired = _previousLabel != defaultLabelRequirement;
  late String? _selectedLabel = _previousLabel == defaultLabelRequirement
      ? null
      : _previousLabel;
  bool _changedLabel = false;
  bool _missingLabel = false;

  final _measurements = GlobalKey<_OrderMeasurementInputsState>();
  Future<StyleSpecificationRead?>? _tableRequest;
  bool _viewingMeasurements = false;

  void _switchView(bool measurements) {
    FocusScope.of(context).unfocus();
    setState(() => _viewingMeasurements = measurements);
  }

  bool get labelChanged => _changedLabel;
  List<OrderMeasurementTable>? get _confirmedTables => _edits.tables;

  bool get hasEditedMeasurements => _confirmedTables?.isNotEmpty == true;

  Future<void> editMeasurements() async {
    final edits = _edits;
    final table = GlobalKey<_OrderMeasurementInputsState>();
    final confirmed = await showTabletPageDialog<bool>(
      context,
      width: 920,
      height: 604,
      barrierDismissible: false,
      builder: (dialog) => Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('本款尺寸'),
          actions: [TabletCloseButton(onPressed: () => Navigator.pop(dialog))],
        ),
        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('调整只用于本单，红字为改动值。每次加减 0.5，也可直接输入。'),
                    const SizedBox(height: 12),
                    _OrderMeasurementInputs(
                      key: table,
                      initial: _confirmedTables,
                      specification: widget.specification,
                      sizes: widget.sizes,
                      onImport: null,
                    ),
                  ],
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  spacing: 8,
                  children: [
                    TabletAction('取消', onPressed: () => Navigator.pop(dialog)),
                    TabletAction.documentSave(
                      '确认尺寸',
                      onPressed: () {
                        final editor = table.currentState;
                        if (editor == null || !editor.validate()) return;
                        edits.tables = editor.snapshot;
                        Navigator.pop(dialog, true);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (mounted && confirmed == true) setState(() {});
  }

  bool validate() {
    final missing = _labelRequired && _selectedLabel == null;
    if (_missingLabel != missing) setState(() => _missingLabel = missing);
    final due = parseBusinessDate(_dueDate ?? '');
    final invalid =
        widget.showDueDate &&
        _dueDate != null &&
        (due == null || due.isBefore(_firstDueDate));
    if (invalid != _invalidDueDate) setState(() => _invalidDueDate = invalid);
    final validTable = _measurements.currentState?.validate() ?? true;
    if (!widget.showSizeTable && (missing || invalid || !validTable)) {
      _switchView(!missing && !invalid);
    }
    return !missing && !invalid && validTable;
  }

  @override
  void dispose() {
    size.dispose();
    if (widget.inlineEdits == null) _localEdits.dispose();
    super.dispose();
  }

  OrderLineSelection get selection => (
    terms: OrderLineTerms(
      allowance: widget.initial.terms.allowance,
      sewWashLabel: _sewWashLabel,
      independentPackaging: _packaging,
      dueDate: _dueDate,
      labelOverride: !_changedLabel
          ? widget.initial.terms.labelOverride
          : _labelRequired
          ? _selectedLabel
          : defaultLabelRequirement,
      sizeRequirements: size.text.trim(),
      measurementTables: widget.showSizeTable
          ? _confirmedTables
          : _measurements.currentState == null
          ? widget.initial.terms.measurementTables
          : _measurements.currentState!.snapshot,
      otherRequirements: _edits.other.text.trim(),
    ),
    notes: notes.text.trim(),
  );

  @override
  Widget build(BuildContext context) {
    if (widget.showSizeTable) return _fields();
    return LayoutBuilder(
      builder: (context, bounds) {
        final hasTable = widget.loadSizes != null || hasEditedMeasurements;
        final scale = (MediaQuery.textScalerOf(context).scale(12) / 12).clamp(
          1.0,
          2.0,
        );
        // Allow for both steppers, the measurement method and row actions.
        final split = hasTable && bounds.maxWidth >= 1160 * scale;
        final tableVisible = hasTable && (split || _viewingMeasurements);
        final formWidth = split ? 400.0 * scale : bounds.maxWidth;
        final tableWidth = split
            ? bounds.maxWidth - formWidth - 1
            : bounds.maxWidth;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '本款要求',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (hasTable && !split)
                    SizedBox(
                      width: 220,
                      child: OrderEntryChoices(
                        choices: const {false: '明细', true: '尺寸表'},
                        value: _viewingMeasurements,
                        onChanged: _switchView,
                      ),
                    ),
                  if (split)
                    const Text(
                      '尺寸调整仅用于本单，红字表示改动值。',
                      style: TextStyle(color: salesMuted),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Keep both editors mounted while switching tabs or resizing.
                  Offstage(
                    offstage: tableVisible && !split,
                    child: SizedBox(
                      width: formWidth,
                      child: SingleChildScrollView(
                        primary: false,
                        padding: const EdgeInsets.all(16),
                        child: _fields(),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: split ? 1 : 0,
                    child: const ColoredBox(color: salesLine),
                  ),
                  Offstage(
                    offstage: !tableVisible,
                    child: SizedBox(
                      width: tableWidth,
                      child: SingleChildScrollView(
                        primary: false,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child:
                            tableVisible ||
                                _tableRequest != null ||
                                hasEditedMeasurements
                            ? _detailTable()
                            : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _detailTable() {
    if (hasEditedMeasurements) return _sizeTable(null);
    final load = widget.loadSizes!;
    return FutureBuilder<StyleSpecificationRead?>(
      future: _tableRequest ??= Future.sync(load),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return TextButton(
            onPressed: () => setState(() => _tableRequest = Future.sync(load)),
            child: const Text('尺寸表读取失败，点击重试'),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const LinearProgressIndicator();
        }
        return _sizeTable(snapshot.data);
      },
    );
  }

  Widget _fields() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        ?widget.orderTypeField,
        if (!widget.showSizeTable)
          TextFormField(
            controller: notes,
            maxLength: 500,
            decoration: const InputDecoration(
              labelText: '明细备注',
              counterText: '',
            ),
          ),
        if (!widget.showSizeTable)
          Wrap(
            spacing: 4,
            runSpacing: 3,
            children: [
              for (final tag in const ['发样', '补样', '拍照样', '换色'])
                ActionChip(
                  label: Text(tag),
                  onPressed: () {
                    final current = notes.text.trim();
                    if (current.split('、').contains(tag)) return;
                    final joined = [
                      if (current.isNotEmpty) current,
                      tag,
                    ].join('、');
                    if (joined.length <= 500) {
                      notes.value = TextEditingValue(
                        text: joined,
                        selection: TextSelection.collapsed(
                          offset: joined.length,
                        ),
                      );
                    }
                  },
                ),
            ],
          ),
        _inlineFlags(),
        if (_labelRequired)
          InlineSalesFields(
            height: 48,
            labelWidth: 56,
            child: SalesChoiceField(
              label: '定标要求',
              value: _selectedLabel ?? '请选择定标要求',
              icon: Icons.expand_more,
              selected: _selectedLabel != null,
              onTap: () async {
                final result = await chooseLabelPage(
                  context,
                  selected: _selectedLabel ?? '',
                  requireLabel: true,
                  load: widget.labels,
                );
                if (mounted && result != null) {
                  setState(() {
                    _selectedLabel = result;
                    _changedLabel = true;
                    _missingLabel = false;
                  });
                }
              },
            ),
          ),
        if (_missingLabel)
          Semantics(
            liveRegion: true,
            child: Text(
              '定标时必须选择具体要求。',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (widget.showDueDate)
          InlineSalesFields(
            height: 48,
            labelWidth: 56,
            child: Builder(
              builder: (anchor) => SalesChoiceField(
                label: '约定交期',
                value: _dueDate ?? '选填',
                selected: _dueDate != null,
                icon: Icons.event_outlined,
                trailing: _dueDate == null
                    ? null
                    : IconButton(
                        tooltip: '清除交货日期',
                        icon: const Icon(Icons.cancel_outlined),
                        constraints: const BoxConstraints.tightFor(
                          width: 48,
                          height: 48,
                        ),
                        onPressed: () => setState(() {
                          _dueDate = null;
                          _invalidDueDate = false;
                        }),
                      ),
                onTap: () => _pickDueDate(anchor),
              ),
            ),
          ),
        if (_invalidDueDate)
          const Text('交期不能早于订货日期。', style: TextStyle(color: salesErrorInk)),
        if (!widget.showSizeTable) _sizeInput(),
        TextFormField(
          controller: _edits.other,
          maxLength: 500,
          minLines: widget.showSizeTable ? 2 : 1,
          maxLines: widget.showSizeTable ? 3 : 1,
          decoration: InputDecoration(
            labelText: '其他要求',
            counterText: '',
            contentPadding: widget.showSizeTable
                ? const EdgeInsets.symmetric(horizontal: 12, vertical: 10)
                : null,
          ),
        ),
      ],
    );
  }

  DateTime get _firstDueDate =>
      parseBusinessDate(widget.initialOrderDate ?? '') ?? DateTime(2000);

  Future<void> _pickDueDate(BuildContext anchor) async {
    final date = await showWheelDatePicker(
      anchor,
      initial: parseBusinessDate(_dueDate ?? ''),
      firstDate: _firstDueDate,
      lastDate: DateTime(2200, 12, 31),
    );
    if (date == null || !mounted) return;
    setState(() {
      _dueDate = date.toIso8601String().split('T').first;
      _invalidDueDate = false;
    });
  }

  Widget _inlineFlags() => LayoutBuilder(
    builder: (context, constraints) {
      final font = MediaQuery.textScalerOf(context).scale(TabletUi.body);
      final singleColumn = constraints.maxWidth < 3 * (4 * font + 6);
      final vertical =
          !singleColumn && constraints.maxWidth < 3 * (3 * font + 64);
      Widget choice(String title, bool value, ValueChanged<bool> onChanged) =>
          OrderRequirementSwitch(
            key: ValueKey(('order-requirement', title)),
            title: title,
            value: value,
            vertical: vertical,
            onChanged: onChanged,
          );
      final fields = [
        choice(
          '踩洗唛',
          _sewWashLabel ?? false,
          (v) => setState(() => _sewWashLabel = v),
        ),
        choice('定标', _labelRequired, _setLabelRequired),
        choice('件包', _packaging, (v) => setState(() => _packaging = v)),
      ];
      return Material(
        color: salesPrimaryLight.withValues(alpha: .44),
        borderRadius: BorderRadius.circular(salesControlRadius),
        clipBehavior: Clip.antiAlias,
        child: singleColumn
            ? Column(children: fields)
            : Row(
                children: [
                  for (final (index, field) in fields.indexed) ...[
                    if (index > 0)
                      const SizedBox(
                        height: 22,
                        child: VerticalDivider(
                          width: 1,
                          color: salesLineStrong,
                        ),
                      ),
                    Expanded(child: field),
                  ],
                ],
              ),
      );
    },
  );

  void _setLabelRequired(bool required) {
    if (required == _labelRequired) return;
    setState(() {
      _labelRequired = required;
      _changedLabel = true;
      _missingLabel = false;
    });
  }

  Widget _sizeTable(StyleSpecificationRead? specification) =>
      _OrderMeasurementInputs(
        key: _measurements,
        initial: widget.initial.terms.measurementTables,
        specification: specification,
        sizes: widget.sizes,
        onImport: widget.showSizeTable ? null : _appendSize,
      );

  Widget _sizeInput() => TextFormField(
    controller: size,
    minLines: 1,
    maxLines: 2,
    maxLength: 500,
    decoration: InputDecoration(
      isDense: true,
      suffixIcon: widget.loadSizes == null
          ? null
          : IconButton(
              tooltip: '带入商品尺寸',
              onPressed: loadingSizes ? null : _pickSize,
              icon: const Icon(Icons.straighten),
            ),
      helperText: sizeFeedback,
      labelText: '尺寸要求',
      counterText: '',
    ),
  );

  void _appendSize(String picked) {
    if (size.text.split('\n').contains(picked)) return;
    final next = [
      if (size.text.trim().isNotEmpty) size.text.trim(),
      picked,
    ].join('\n');
    if (next.characters.length > 500) {
      setState(() => sizeFeedback = '尺寸要求最多 500 字，请精简后再带入。');
      return;
    }
    if (sizeFeedback != null) setState(() => sizeFeedback = null);
    size.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
  }

  Future<void> _pickSize() async {
    setState(() {
      loadingSizes = true;
      sizeFeedback = null;
    });
    try {
      final values = orderSizeSuggestions(
        await (_tableRequest ??= Future.sync(widget.loadSizes!)),
      );
      if (!mounted) return;
      if (values.isEmpty) {
        setState(() => sizeFeedback = '这款商品暂无尺寸记录，可直接填写。');
        return;
      }
      final picked = await showDialog<String>(
        context: context,
        builder: (dialog) => TabletDialog.choices(
          title: const Text('选择商品尺寸'),
          children: [
            for (final value in values)
              ListTile(
                title: Text(value),
                onTap: () => Navigator.pop(dialog, value),
              ),
          ],
        ),
      );
      if (!mounted || picked == null) return;
      _appendSize(picked);
    } catch (_) {
      if (mounted) {
        setState(() {
          _tableRequest = null;
          sizeFeedback = '尺寸资料读取失败，可重试或直接填写。';
        });
      }
    } finally {
      if (mounted) setState(() => loadingSizes = false);
    }
  }
}
