import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'sales_theme.dart';
import 'tablet_filter_panel.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key, this.label = '款号或订货单号'});
  final String label;

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final _code = TextEditingController();
  bool _finished = false;
  bool _manual = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  bool _accept(String? value) {
    if (_finished || !mounted || ModalRoute.of(context)?.isCurrent != true) {
      return false;
    }
    final code = value?.trim() ?? '';
    final error = code.isEmpty
        ? '请输入${widget.label}。'
        : code.length > 48 || code.contains(RegExp(r'[\r\n\t]'))
        ? '请输入 48 个字符以内的单个${widget.label}。'
        : null;
    if (error != null) {
      if (_error != error) setState(() => _error = error);
      return false;
    }
    _finished = true;
    Navigator.of(context).pop(code);
    return true;
  }

  void _detect(BarcodeCapture capture) {
    if (_manual || _finished || !mounted) return;
    for (final barcode in capture.barcodes) {
      final code = barcode.rawValue;
      if (code != null && code.trim().isNotEmpty && _accept(code)) return;
    }
  }

  void _switchMode() {
    FocusScope.of(context).unfocus();
    setState(() {
      _manual = !_manual;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: TabletBackButton(onPressed: () => Navigator.maybePop(context)),
      title: Text(_manual ? '输入${widget.label}' : '扫码'),
      actions: [
        TextButton.icon(
          onPressed: _switchMode,
          icon: Icon(_manual ? Icons.qr_code_scanner : Icons.keyboard_outlined),
          label: Text(_manual ? '切换到扫码' : '手动输入'),
        ),
        const SizedBox(width: 12),
      ],
    ),
    body: SafeArea(
      child: _manual
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: SalesPanel(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            autofocus: true,
                            controller: _code,
                            autocorrect: false,
                            enableSuggestions: false,
                            textInputAction: TextInputAction.search,
                            decoration: InputDecoration(
                              labelText: widget.label,
                              errorText: _error,
                            ),
                            onChanged: (_) {
                              if (_error != null) setState(() => _error = null);
                            },
                            onSubmitted: _accept,
                          ),
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TabletAction(
                              '查询',
                              primary: true,
                              onPressed: () => _accept(_code.text),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            )
          : Column(
              children: [
                Expanded(
                  child: MobileScanner(
                    onDetect: _detect,
                    errorBuilder: (context, error) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          error.errorCode ==
                                  MobileScannerErrorCode.permissionDenied
                              ? '相机权限未开启。可在系统设置中开启，或点右上角「手动输入」。'
                              : '暂时无法打开相机，可点右上角「手动输入」。',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(_error ?? '将${widget.label}的条码对准相机。'),
                ),
              ],
            ),
    ),
  );
}
