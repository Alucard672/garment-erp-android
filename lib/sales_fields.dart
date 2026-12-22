import 'package:flutter/material.dart';

import 'expandable_document_note.dart';
import 'generated/api_schema.dart';

import 'sales_theme.dart';
import 'tablet_filter_panel.dart';

const defaultWarehouseHelp = '请联系管理员设置默认发货仓库，设置后重新登录。';

String shipmentWarehouseLabel(
  WarehouseRead? warehouse,
  int? pendingWarehouseId,
) {
  if (pendingWarehouseId != null && pendingWarehouseId != warehouse?.id) {
    return '仓库 #$pendingWarehouseId';
  }
  return warehouse?.name ?? '未配置';
}

const orderNoteShortcuts = ['发样', '退样', '换色', '退货'];

String appendOrderNote(String current, String shortcut) {
  final note = current.trim();
  final next = note.isEmpty ? shortcut : '$note、$shortcut';
  return next.length <= 1000 ? next : current;
}

class SalesNoteField extends StatefulWidget {
  const SalesNoteField({
    super.key,
    required this.initialValue,
    required this.onChanged,
    this.compact = false,
    this.showShortcuts = false,
  });

  final String initialValue;
  final ValueChanged<String>? onChanged;
  final bool compact;
  final bool showShortcuts;

  @override
  State<SalesNoteField> createState() => _SalesNoteFieldState();
}

class _SalesNoteFieldState extends State<SalesNoteField> {
  late final _controller = TextEditingController(text: widget.initialValue);

  @override
  void didUpdateWidget(covariant SalesNoteField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue &&
        widget.initialValue != _controller.text) {
      _controller.text = widget.initialValue;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _add(String shortcut) {
    final note = appendOrderNote(_controller.text, shortcut);
    _controller.value = TextEditingValue(
      text: note,
      selection: TextSelection.collapsed(offset: note.length),
    );
    widget.onChanged?.call(note);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      _entry(context),
      if (widget.showShortcuts && widget.onChanged != null)
        Wrap(
          spacing: 4,
          children: [
            for (final shortcut in orderNoteShortcuts)
              TextButton(
                style: widget.compact
                    ? TextButton.styleFrom(
                        minimumSize: const Size(0, TabletUi.fieldHeight),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      )
                    : null,
                onPressed: () => _add(shortcut),
                child: Text(shortcut),
              ),
          ],
        ),
    ],
  );

  Widget _entry(BuildContext context) => SalesFieldSurface(
    label: '整单备注',
    compact: widget.compact,
    child: ExpandableDocumentNote(
      controller: _controller,
      enabled: widget.onChanged != null,
      onChanged: widget.onChanged,
      child: TextFormField(
        controller: _controller,
        enabled: widget.onChanged != null,
        onChanged: widget.onChanged,
        maxLength: 1000,
        decoration: const InputDecoration(
          hintText: '选填',
          counterText: '',
          filled: false,
          isCollapsed: true,
          contentPadding: EdgeInsets.zero,
          hintStyle: TextStyle(color: salesMuted, fontWeight: FontWeight.w500),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
        ),
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    ),
  );
}

class DocumentFieldGrid extends StatelessWidget {
  const DocumentFieldGrid({
    super.key,
    required this.fields,
    this.maxColumns = 6,
    this.wideFirstField = false,
  });

  final List<Widget> fields;
  final int maxColumns;
  final bool wideFirstField;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      const gap = TabletFilterPanel.gap;
      final minWidth = MediaQuery.textScalerOf(context).scale(138);
      final columns = bounds.maxWidth < 420
          ? 1
          : ((bounds.maxWidth + gap) / (minWidth + gap)).floor().clamp(
              1,
              maxColumns,
            );
      final expandFirst = wideFirstField && columns >= 3;
      final width =
          ((bounds.maxWidth - gap * (columns - 1)) /
                  (columns + (expandFirst ? 1 : 0)))
              .floorToDouble();
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final (index, field) in fields.indexed)
            SizedBox(
              width: expandFirst && index == 0 ? width * 2 : width,
              child: field,
            ),
        ],
      );
    },
  );
}

class InlineSalesFields extends InheritedWidget {
  const InlineSalesFields({
    super.key,
    required super.child,
    this.height = rowHeight,
    this.labelWidth = 80,
    this.saleEntry = false,
  });
  final double height;

  /// Zero puts the label above the value when there is little usable width.
  final double labelWidth;
  final bool saleEntry;
  static const rowHeight = TabletUi.fieldHeight;
  static const gap = 5.0;
  @override
  bool updateShouldNotify(InlineSalesFields oldWidget) =>
      oldWidget.height != height ||
      oldWidget.labelWidth != labelWidth ||
      oldWidget.saleEntry != saleEntry;
}

class OrderStyleTypeField extends StatelessWidget {
  const OrderStyleTypeField({
    super.key,
    required this.value,
    required this.onChanged,
    this.segmented = false,
  });

  final OrderLineType value;
  final ValueChanged<OrderLineType> onChanged;
  final bool segmented;

  @override
  Widget build(BuildContext context) => segmented
      ? Row(
          children: [
            const Text('本款类型', style: TextStyle(color: salesMuted)),
            const SizedBox(width: 10),
            Expanded(
              child: OrderEntryChoices(
                choices: {
                  for (final type in OrderLineType.values)
                    type: type.label,
                },
                value: value,
                onChanged: onChanged,
              ),
            ),
          ],
        )
      : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('本款订单类型'),
            Wrap(
              spacing: 4,
              children: [
                for (final type in OrderLineType.values)
                  ChoiceChip(
                    label: Text(type.label),
                    selected: value == type,
                    onSelected: (_) => onChanged(type),
                  ),
              ],
            ),
          ],
        );
}

/// Full-width tap targets for short mutually exclusive order options.
class OrderEntryChoices<T> extends StatelessWidget {
  const OrderEntryChoices({
    super.key,
    required this.choices,
    required this.value,
    required this.onChanged,
  });

  final Map<T, String> choices;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Material(
    clipBehavior: Clip.antiAlias,
    color: salesPaper,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: salesLineStrong),
      borderRadius: BorderRadius.circular(salesControlRadius),
    ),
    child: Row(
      children: [
        for (final (index, choice) in choices.entries.indexed) ...[
          if (index > 0)
            const SizedBox(height: 48, child: VerticalDivider(width: 1)),
          Expanded(
            child: Semantics(
              selected: choice.key == value,
              button: true,
              child: Ink(
                color: choice.key == value ? salesTint : salesPaper,
                child: InkWell(
                  onTap: () => onChanged(choice.key),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: kMinInteractiveDimension,
                    ),
                    child: Center(
                      child: Text(
                        choice.value,
                        style: TextStyle(
                          color: choice.key == value
                              ? salesPrimary
                              : salesMuted,
                          fontWeight: choice.key == value
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class SalesFieldSurface extends StatelessWidget {
  const SalesFieldSurface({
    super.key,
    required this.label,
    required this.child,
    this.onTap,
    this.compact = false,
    this.readOnlyValue = false,
  });

  final String label;
  final Widget child;
  final VoidCallback? onTap;
  final bool compact;
  final bool readOnlyValue;

  @override
  Widget build(BuildContext context) {
    final inline = context
        .dependOnInheritedWidgetOfExactType<InlineSalesFields>();
    final saleEntry = inline?.saleEntry ?? false;
    if (inline != null && inline.labelWidth > 0) {
      final smallLabel = inline.labelWidth <= 52;
      final displayLabel = smallLabel
          ? switch (label) {
              '默认发货仓库' => saleEntry ? '发货仓' : '默认\n发货仓库',
              '开单日期' when saleEntry => '日期',
              '定标要求' when saleEntry => '定标',
              '整单备注' when saleEntry => '备注',
              '收款金额（元）' => saleEntry ? '收款金额' : '收款金额\n（元）',
              _ => label,
            }
          : label;
      final row = Row(
        children: [
          SizedBox(
            width: MediaQuery.textScalerOf(context).scale(inline.labelWidth),
            child: Text(
              displayLabel,
              semanticsLabel: label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: salesMuted,
                fontSize: TabletUi.caption,
                height: saleEntry
                    ? 1.2
                    : smallLabel
                    ? 1.04
                    : 1.1,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(child: _field(context, inline: inline)),
        ],
      );
      return onTap == null
          ? row
          : GestureDetector(
              excludeFromSemantics: true,
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: row,
            );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: salesMuted,
            fontSize: TabletUi.caption,
          ),
        ),
        const SizedBox(height: 2),
        _field(context, inline: inline),
      ],
    );
  }

  Widget _field(BuildContext context, {InlineSalesFields? inline}) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    includeSemantics: false,
    child: Builder(
      builder: (context) {
        final focused = !readOnlyValue && Focus.of(context).hasFocus;
        final saleEntry = inline?.saleEntry ?? false;
        final baseText = Theme.of(context).textTheme.bodyMedium!;
        return Material(
          color: readOnlyValue
              ? saleEntry
                    ? Colors.transparent
                    : salesTableHeader
              : salesPaper,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(salesControlRadius),
            side: saleEntry && !focused
                ? BorderSide.none
                : BorderSide(
                    color: focused
                        ? salesPrimary
                        : readOnlyValue
                        ? salesTableHeader
                        : salesInputOutline,
                    width: focused ? 2 : 1,
                  ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: BoxConstraints(
                minHeight:
                    inline?.height ??
                    (compact ? TabletUi.fieldHeight : TabletUi.rowHeight),
                maxHeight: inline != null && inline.labelWidth > 0
                    ? inline.height
                    : double.infinity,
              ),
              padding: inline == null
                  ? const EdgeInsets.symmetric(horizontal: 6, vertical: 2)
                  : const EdgeInsets.symmetric(horizontal: 5),
              alignment: Alignment.centerLeft,
              child: saleEntry
                  ? DefaultTextStyle.merge(
                      style: baseText,
                      child: label == '整单备注'
                          ? DecoratedBox(
                              decoration: const BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(color: salesLineStrong),
                                ),
                              ),
                              child: child,
                            )
                          : child,
                    )
                  : child,
            ),
          ),
        );
      },
    ),
  );
}

class SalesChoiceField extends StatelessWidget {
  const SalesChoiceField({
    super.key,
    required this.label,
    required this.value,
    required this.selected,
    required this.icon,
    this.trailing,
    required this.onTap,
    this.compact = false,
  });

  final String label;
  final String value;
  final bool selected;
  final IconData icon;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    child: SalesFieldSurface(
      label: label,
      compact: compact,
      onTap: onTap,
      readOnlyValue: onTap == null,
      child: Row(
        children: [
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : selected
                    ? salesInk
                    : salesMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (onTap != null)
            trailing ?? Icon(icon, size: 16, color: salesPrimary),
        ],
      ),
    ),
  );
}
