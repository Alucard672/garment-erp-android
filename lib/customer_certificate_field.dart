import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'customer_photo_picker.dart';
import 'sales_theme.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

class CustomerCertificateField extends StatefulWidget {
  const CustomerCertificateField({
    super.key,
    required this.label,
    required this.onChanged,
    this.icon = Icons.badge_outlined,
    this.initialImage,
    this.enabled = true,
  });

  final String label;
  final IconData icon;
  final String? initialImage;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  State<CustomerCertificateField> createState() =>
      _CustomerCertificateFieldState();
}

class _CustomerCertificateFieldState extends State<CustomerCertificateField> {
  Uint8List? _image;
  bool _selecting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialImage;
    if (initial != null && initial.isNotEmpty) _image = base64Decode(initial);
  }

  Future<void> _choose() async {
    setState(() {
      _selecting = true;
      _error = null;
    });
    try {
      final bytes = await chooseCustomerPhoto(context, widget.label);
      if (!mounted || !widget.enabled || bytes == null) return;
      setState(() => _image = bytes);
      widget.onChanged(base64Encode(bytes));
    } on PlatformException catch (error) {
      if (mounted) setState(() => _error = error.message ?? '读取图片失败，请重试。');
    } on MissingPluginException {
      if (mounted) setState(() => _error = '当前设备无法选取图片。');
    } finally {
      if (mounted) setState(() => _selecting = false);
    }
  }

  void _preview(Uint8List image) => showDialog<void>(
    context: context,
    builder: (context) => TabletDialog(
      title: Text(widget.label),
      width: 620,
      content: InteractiveViewer(
        child: Image.memory(image, fit: BoxFit.contain),
      ),
      actions: [TabletAction('关闭', onPressed: () => Navigator.pop(context))],
    ),
  );

  void _remove() {
    setState(() {
      _image = null;
      _error = null;
    });
    widget.onChanged('');
  }

  Widget _actions(Uint8List image, bool enabled) {
    final style = TextButton.styleFrom(
      minimumSize: const Size.square(kMinInteractiveDimension),
      padding: const EdgeInsets.symmetric(horizontal: 6),
    );
    return Wrap(
      spacing: 4,
      children: [
        Tooltip(
          message: '查看${widget.label}',
          child: TextButton(
            style: style,
            onPressed: enabled ? () => _preview(image) : null,
            child: const Text('查看'),
          ),
        ),
        TextButton(
          style: style,
          onPressed: enabled ? _choose : null,
          child: Text(_selecting ? '读取中…' : '更换图片'),
        ),
        TextButton(
          style: style.copyWith(
            foregroundColor: enabled
                ? const WidgetStatePropertyAll(salesErrorInk)
                : null,
          ),
          onPressed: enabled ? _remove : null,
          child: const Text('移除'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    final enabled = widget.enabled && !_selecting;
    final color = enabled ? salesPrimary : salesMuted;
    final heading = Row(
      spacing: 10,
      children: [
        Icon(
          image == null ? widget.icon : Icons.check_circle_outline,
          color: color,
          size: 22,
        ),
        Expanded(
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                widget.label,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              if (image == null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    if (!_selecting) Icon(Icons.add, size: 16, color: color),
                    Flexible(
                      child: Text(
                        _selecting ? '读取中…' : '选择图片',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
    return Material(
      color: image == null ? salesTableAlternate : salesIncomingSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(salesControlRadius),
        side: const BorderSide(color: salesLine),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: image == null && enabled ? _choose : null,
        child: Container(
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              heading,
              if (image != null) _actions(image, enabled),
              if (_error != null)
                Text(_error!, style: const TextStyle(color: salesErrorInk)),
            ],
          ),
        ),
      ),
    );
  }
}
