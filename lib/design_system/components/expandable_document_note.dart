import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;

import '../layouts/tablet_dialog.dart';
import '../../tablet_filter_panel.dart';

/// Keeps the text field's normal tap and selection gestures while also
/// recognizing a double tap directly on the editable text.
class ExpandableDocumentNote extends StatefulWidget {
  const ExpandableDocumentNote({
    super.key,
    required this.controller,
    required this.child,
    this.onChanged,
    this.enabled = true,
    this.limit = 1000,
    this.label = '整单备注',
  });

  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final bool enabled;
  final int limit;
  final String label;
  final Widget child;

  @override
  State<ExpandableDocumentNote> createState() => _ExpandableDocumentNoteState();
}

class _ExpandableDocumentNoteState extends State<ExpandableDocumentNote> {
  Duration? lastUp;
  Offset? lastPosition;
  Offset? down;
  bool open = false;

  Future<void> _expand() async {
    if (open || !widget.enabled) return;
    open = true;
    lastUp = null;
    var value = widget.controller.text;
    try {
      final result = await showDialog<String>(
        context: context,
        builder: (dialog) => TabletDialog(
          width: 580,
          title: Text(widget.label),
          content: SingleChildScrollView(
            child: TextFormField(
              autofocus: true,
              initialValue: value,
              minLines: 4,
              maxLines: 8,
              maxLength: widget.limit,
              keyboardType: TextInputType.multiline,
              onChanged: (text) => value = text,
            ),
          ),
          actions: [
            TabletAction('取消', onPressed: () => Navigator.pop(dialog)),
            TabletAction(
              '确定',
              primary: true,
              onPressed: () => Navigator.pop(dialog, value),
            ),
          ],
        ),
      );
      if (!mounted || result == null || result == widget.controller.text) {
        return;
      }
      widget.controller.value = TextEditingValue(
        text: result,
        selection: TextSelection.collapsed(offset: result.length),
      );
      widget.onChanged?.call(result);
    } finally {
      open = false;
    }
  }

  @override
  Widget build(BuildContext context) => Semantics(
    customSemanticsActions: widget.enabled
        ? {CustomSemanticsAction(label: '放大${widget.label}'): _expand}
        : null,
    child: Listener(
      onPointerDown: (e) =>
          down = e.buttons == kPrimaryButton ? e.position : null,
      onPointerCancel: (_) {
        lastUp = null;
        down = null;
      },
      onPointerUp: (e) {
        final start = down;
        down = null;
        if (!widget.enabled ||
            start == null ||
            (start - e.position).distance > kTouchSlop) {
          lastUp = null;
          return;
        }
        final previous = lastUp;
        if (previous != null &&
            e.timeStamp - previous <= kDoubleTapTimeout &&
            (e.position - lastPosition!).distance <= kDoubleTapSlop) {
          _expand();
        } else {
          lastUp = e.timeStamp;
          lastPosition = e.position;
        }
      },
      child: widget.child,
    ),
  );
}
