import 'package:flutter/material.dart';

import 'design_system/components/quantity_keys.dart';
import 'sales_theme.dart';

/// A new source-line key starts in overwrite mode. Keep the entered quantity
/// in the form, so leaving the pad never loses an unfinished or invalid value.
class DispatchQuantityPad extends StatefulWidget {
  const DispatchQuantityPad({
    super.key,
    required this.title,
    required this.subtitle,
    required this.details,
    this.pendingLimit = false,
    required this.label,
    required this.maximum,
    required this.quantity,
    required this.onChanged,
    required this.onClose,
    required this.onNext,
  });

  final String title, subtitle, details, label;
  final int maximum, quantity;
  final bool pendingLimit;
  final ValueChanged<int> onChanged;
  final VoidCallback onClose;
  final VoidCallback? onNext;

  @override
  State<DispatchQuantityPad> createState() => _DispatchQuantityPadState();
}

class _DispatchQuantityPadState extends State<DispatchQuantityPad> {
  bool _replace = true;

  void _key(String key) {
    final n = widget.quantity;
    if (key == '下一行' || key == '完成') {
      if (n <= widget.maximum) (widget.onNext ?? widget.onClose)();
      return;
    }
    final value = switch (key) {
      '退格' => n ~/ 10,
      '清空' => 0,
      '填满' => widget.maximum,
      '-1' => n - 1,
      '+1' => n + 1,
      _ => (_replace ? 0 : n * 10) + int.parse(key),
    };
    if (value < 0 ||
        value > 99999999 ||
        (key == '+1' && value > widget.maximum)) {
      return;
    }
    _replace = key == '清空' || key == '填满' || key == '-1' || key == '+1';
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    final invalid = widget.quantity > widget.maximum;
    final accent = invalid ? salesErrorInk : salesPrimary;
    return Column(
      spacing: 8,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SalesPanel(
          color: salesTint,
          padding: const EdgeInsets.all(10),
          child: Column(
            spacing: 6,
            children: [
              Wrap(
                spacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Tooltip(
                    message: widget.title,
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: TabletUi.title,
                        fontWeight: FontWeight.w600,
                        color: salesPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Tooltip(
                    message: widget.subtitle,
                    child: Text(
                      widget.subtitle,
                      style: const TextStyle(fontSize: TabletUi.tableText),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              Row(
                spacing: 4,
                children: [
                  Expanded(
                    child: Text(
                      widget.details,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: TabletUi.tableText),
                    ),
                  ),
                  Text(
                    invalid
                        ? '超出 ${widget.quantity - widget.maximum} 件'
                        : widget.pendingLimit
                        ? '待发 ${widget.maximum} 件'
                        : '最多 ${widget.maximum} 件',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: accent,
                      fontSize: TabletUi.tableText,
                    ),
                  ),
                ],
              ),
              Material(
                color: salesPaper,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(salesControlRadius),
                  side: BorderSide(
                    color: invalid ? salesErrorInk : salesLineStrong,
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: '减少${widget.label}数',
                      constraints: const BoxConstraints.tightFor(
                        width: 48,
                        height: 48,
                      ),
                      onPressed: widget.quantity > 0 ? () => _key('-1') : null,
                      icon: const Icon(Icons.remove),
                    ),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${widget.quantity}',
                          style: TextStyle(
                            color: accent,
                            fontSize: TabletUi.workbenchTitle,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: '增加${widget.label}数',
                      constraints: const BoxConstraints.tightFor(
                        width: 48,
                        height: 48,
                      ),
                      onPressed: widget.quantity < widget.maximum
                          ? () => _key('+1')
                          : null,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SalesPanel(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${widget.label} · 件',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: widget.onClose,
                      icon: const Icon(Icons.keyboard_arrow_down),
                      label: const Text('收起键盘'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: QuantityKeys(
                    dispatch: true,
                    fillLabel: widget.pendingLimit
                        ? '填满待发 ${widget.maximum} 件'
                        : '填满',
                    onKey: _key,
                    advance: widget.onNext == null ? '完成' : '下一行',
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
