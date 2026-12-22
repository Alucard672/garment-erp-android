import 'dart:async';
import 'package:flutter/material.dart';
import 'generated/api_schema.dart';
import 'order_style_inline_entry.dart';
import 'sales_amount.dart';
import 'sales_theme.dart';
import 'tablet_filter_panel.dart';
import 'tablet_dialog.dart';

typedef SaleStyleEntryBuilder =
    Widget Function(
      GlobalKey<OrderStyleInlineEntryState> key,
      Style style,
      String notes,
      VoidCallback onConfirmed,
      VoidCallback onCancelled,
    );

class SaleCodeEntry extends StatefulWidget {
  const SaleCodeEntry({
    super.key,
    required this.direct,
    required this.customerSelected,
    required this.onHistory,
    required this.load,
    required this.styleEntry,
    this.thumbnail,
    this.customerPriceAdjustment,
    this.agreedPrice,
    this.onClose,
    this.initialStyle,
    this.pickImage,
    this.customerName,
    this.confirmedTotal,
  });
  final VoidCallback? onClose;
  final Style? initialStyle;
  final Future<Style?> Function()? pickImage;
  final String? customerName;
  final Widget Function()? confirmedTotal;
  final bool direct, customerSelected;
  final String? customerPriceAdjustment;
  final String? Function(int styleId)? agreedPrice;
  final Widget Function(Style)? thumbnail;
  final SaleStyleEntryBuilder styleEntry;
  final Future<void> Function() onHistory;
  final Future<PaginatedStyleList> Function(String, int) load;
  @override
  State<SaleCodeEntry> createState() => SaleCodeEntryState();
}

class SaleCodeEntryState extends State<SaleCodeEntry> {
  final code = TextEditingController();
  final notes = TextEditingController();
  final focus = FocusNode();
  Timer? timer;
  Future<PaginatedStyleList>? results;
  int page = 1;
  bool keyboard = true, uppercase = true, large = false;
  bool showName = true, showPrice = true;
  late Style? selectedStyle = widget.initialStyle;
  var _styleKey = GlobalKey<OrderStyleInlineEntryState>();
  String? _lastConfirmedStyle;
  bool _showKeys = false;

  Future<bool> confirmExit() async =>
      _styleKey.currentState?.hasChanges != true ||
      await confirmDiscardChanges(context);

  Future<void> back({bool system = true}) async {
    if (_styleKey.currentState?.closePad() == true) return;
    if (selectedStyle != null) {
      if (!await confirmExit() || !mounted) return;
      if (widget.initialStyle != null) {
        _leaveImageEntry();
        return;
      }
      setState(() => selectedStyle = null);
    } else if (system && _showKeys) {
      setState(() => keyboard = false);
    } else if (widget.onClose case final close?) {
      close();
    } else if (!system) {
      Navigator.pop(context);
    }
  }

  void _leaveImageEntry() {
    if (widget.onClose case final close?) {
      close();
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _chooseImage() async {
    final pick = widget.pickImage;
    if (pick == null) return;
    final next = await pick();
    if (!mounted || next == null || next.id == selectedStyle?.id) return;
    if (!await confirmExit() || !mounted) return;
    _styleKey = GlobalKey<OrderStyleInlineEntryState>();
    select(next);
  }

  @override
  void initState() {
    super.initState();
    focus.addListener(_focusChanged);
  }

  void _focusChanged() => setState(() {});

  @override
  void dispose() {
    focus.removeListener(_focusChanged);
    timer?.cancel();
    code.dispose();
    notes.dispose();
    focus.dispose();
    super.dispose();
  }

  void search([int nextPage = 1, bool openExact = false]) {
    timer?.cancel();
    final query = code.text.trim();
    final request = query.isEmpty ? null : widget.load(query, nextPage);
    setState(() {
      page = nextPage;
      results = request;
    });
    if (openExact && request != null) {
      unawaited(
        request.then<void>(
          (data) {
            if (!mounted || results != request || selectedStyle != null) return;
            final exact = data.results
                .where((item) => item.code.toLowerCase() == query.toLowerCase())
                .firstOrNull;
            if (exact != null) select(exact);
          },
          onError: (Object _, StackTrace _) {
            // The results panel shows the error and offers a retry.
          },
        ),
      );
    }
  }

  void changed(String value) {
    timer?.cancel();
    setState(() => results = null);
    if (value.trim().isNotEmpty) {
      timer = Timer(const Duration(milliseconds: 220), search);
    }
  }

  void type(String key) {
    focus.requestFocus();
    final text = code.text;
    final selection = code.selection;
    var start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    if (key == '⌫') {
      if (start == end && start > 0) start--;
      key = '';
    }
    code.value = TextEditingValue(
      text: text.replaceRange(start, end, key),
      selection: TextSelection.collapsed(offset: start + key.length),
    );
    changed(code.text);
  }

  void select(Style style) {
    timer?.cancel();
    focus.unfocus();
    setState(() => selectedStyle = style);
  }

  void clear() {
    code.clear();
    notes.clear();
    selectedStyle = null;
    focus.requestFocus();
    search();
  }

  Widget keyRow(List<String> labels) => Expanded(
    child: Row(
      children: [
        for (final label in labels)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Material(
                color: switch (label) {
                  '换行' => salesPrimary,
                  '清除' || '⌫' || '隐藏' || '⇧' => salesPrimaryLight,
                  _ => salesPaper,
                },
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(salesControlRadius),
                  side: const BorderSide(color: salesLine),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    switch (label) {
                      case '隐藏':
                        setState(() => keyboard = false);
                      case '清除':
                        code.clear();
                        search();
                      case '换行':
                        search(1, true);
                      case '⇧':
                        setState(() => uppercase = !uppercase);
                      default:
                        type(label);
                    }
                  },
                  child: Center(
                    child: Text(
                      label,
                      style: TextStyle(
                        color: label == '换行' ? salesPaper : salesInk,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _notesField() => Expanded(
    child: TextField(
      key: const ValueKey('sale-code-notes'),
      controller: notes,
      maxLength: 500,
      decoration: const InputDecoration(isDense: true, counterText: ''),
    ),
  );

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) => _page(constraints));

  Widget _page(BoxConstraints viewport) {
    final compact =
        viewport.maxWidth < MediaQuery.textScalerOf(context).scale(640);
    final contentHeight =
        viewport.maxHeight -
        (Theme.of(context).appBarTheme.toolbarHeight ?? kToolbarHeight) -
        MediaQuery.viewPaddingOf(context).vertical;
    final useSystemKeyboard = compact || contentHeight <= 280;
    final showKeys = _showKeys =
        selectedStyle == null &&
        !useSystemKeyboard &&
        focus.hasFocus &&
        keyboard &&
        MediaQuery.viewInsetsOf(context).bottom == 0;
    final actions = [
      TabletAction('查询', primary: true, onPressed: () => search(1, true)),
      TabletAction('清除', onPressed: clear),
    ];
    void cancelStyle() {
      if (widget.initialStyle != null) {
        _leaveImageEntry();
      } else {
        setState(() => selectedStyle = null);
      }
    }

    Widget editor() {
      final data = MediaQuery.of(context);
      return MediaQuery(
        data: large
            ? data.copyWith(
                textScaler: data.textScaler.clamp(minScaleFactor: 1.3),
              )
            : data,
        child: widget.styleEntry(
          _styleKey,
          selectedStyle!,
          notes.text.trim(),
          () {
            _lastConfirmedStyle = selectedStyle!.code;
            if (widget.initialStyle != null) {
              _leaveImageEntry();
            } else {
              clear();
            }
          },
          cancelStyle,
        ),
      );
    }

    final inline = selectedStyle != null;
    final useIcons =
        viewport.maxWidth < MediaQuery.textScalerOf(context).scale(755);
    Future<void> changeCode() async {
      if (!await confirmExit() || !mounted) return;
      clear();
    }

    Widget tool(String label, IconData icon, VoidCallback onTap) => useIcons
        ? IconButton(
            tooltip: label,
            icon: Icon(icon),
            onPressed: onTap,
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          )
        : TextButton.icon(
            onPressed: onTap,
            icon: Icon(icon),
            label: Text(label),
            style: TextButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
          );
    void history() {
      if (widget.customerSelected) {
        widget.onHistory();
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('请先在单据中选择客户')));
      }
    }

    final embedded = widget.onClose != null;
    return PopScope(
      canPop: embedded || (!showKeys && selectedStyle == null),
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !embedded) back();
      },
      child: TabletEscapeScope(
        onEscape: embedded ? back : () => Navigator.maybePop(context),
        child: Scaffold(
          appBar: AppBar(
            toolbarHeight: 56,
            titleSpacing: 4,
            backgroundColor: salesPaper,
            shape: const Border(bottom: BorderSide(color: salesLine)),
            automaticallyImplyLeading: false,
            leading: TabletBackButton(onPressed: () => back(system: false)),
            title: Row(
              children: [
                Text(widget.direct ? '现货录款' : '订货录款'),
                if (!compact) ...[
                  const SizedBox(height: 20, child: VerticalDivider(width: 24)),
                  const Icon(Icons.people_outline, size: 17, color: salesMuted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Tooltip(
                      message: widget.customerName ?? '未选客户',
                      child: Text(
                        widget.customerName ?? '未选客户',
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: salesMuted),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              if (inline && useIcons)
                tool('款号查询', Icons.search, changeCode)
              else if (inline)
                SizedBox(
                  width: 180,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.search),
                    label: Text(
                      '款号  ${selectedStyle!.code}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: changeCode,
                  ),
                ),
              if (widget.pickImage != null)
                tool('图片选款', Icons.image_outlined, _chooseImage),
              tool('购买记录', Icons.history, history),
              PopupMenuButton<String>(
                tooltip: '显示设置',
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      const Icon(Icons.tune, size: 17, color: salesPrimary),
                      if (!useIcons)
                        const Text(
                          '显示设置',
                          style: TextStyle(color: salesPrimary),
                        ),
                    ],
                  ),
                ),
                itemBuilder: (_) => [
                  CheckedPopupMenuItem(
                    value: 'large',
                    checked: large,
                    child: const Text('放大字体'),
                  ),
                  if (!inline)
                    CheckedPopupMenuItem(
                      value: 'name',
                      checked: showName,
                      child: const Text('商品名称'),
                    ),
                  if (!inline)
                    CheckedPopupMenuItem(
                      value: 'price',
                      checked: showPrice,
                      child: const Text('单价'),
                    ),
                ],
                onSelected: (value) => setState(() {
                  if (value == 'name') {
                    showName = !showName;
                  } else if (value == 'large') {
                    large = !large;
                  } else {
                    showPrice = !showPrice;
                  }
                }),
              ),
            ],
          ),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, bounds) {
                return Column(
                  children: [
                    if (!inline)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
                        child: SalesPanel(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            spacing: 3,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                child: Row(
                                  spacing: 8,
                                  children: [
                                    const Text('款号'),
                                    Expanded(
                                      child: TextField(
                                        controller: code,
                                        focusNode: focus,
                                        autofocus: true,
                                        keyboardType: useSystemKeyboard
                                            ? TextInputType.text
                                            : TextInputType.none,
                                        onTap: () =>
                                            setState(() => keyboard = true),
                                        onChanged: changed,
                                        onSubmitted: (_) => search(1, true),
                                        decoration: const InputDecoration(
                                          prefixIcon: Icon(
                                            Icons.search,
                                            size: 18,
                                          ),
                                          prefixIconConstraints: BoxConstraints(
                                            minWidth: TabletUi.fieldHeight,
                                            minHeight: TabletUi.fieldHeight,
                                          ),
                                          hintText: '请输入款号',
                                          isDense: true,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                child: Row(
                                  spacing: 8,
                                  children: [
                                    if (widget.direct) const Text('备注'),
                                    if (widget.direct) _notesField(),
                                    ...actions,
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    Expanded(
                      child: selectedStyle != null
                          ? editor()
                          : results == null
                          ? Align(
                              alignment: Alignment.topLeft,
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: _lastConfirmedStyle == null
                                    ? null
                                    : Semantics(
                                        liveRegion: true,
                                        child: Wrap(
                                          spacing: 16,
                                          runSpacing: 4,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            Text(
                                              '已将 $_lastConfirmedStyle 加入草稿',
                                            ),
                                            ?widget.confirmedTotal?.call(),
                                          ],
                                        ),
                                      ),
                              ),
                            )
                          : FutureBuilder(
                              future: results,
                              builder: (_, snapshot) {
                                if (snapshot.connectionState !=
                                    ConnectionState.done) {
                                  return const Center(
                                    child: CircularProgressIndicator(),
                                  );
                                }
                                if (snapshot.hasError) {
                                  return Center(
                                    child: TextButton(
                                      onPressed: () => search(page),
                                      child: const Text('查询失败，点击重试'),
                                    ),
                                  );
                                }
                                final data = snapshot.requireData;
                                return ListView(
                                  children: [
                                    if (data.results.isEmpty)
                                      const ListTile(title: Text('没有符合条件的款号')),
                                    for (final item in data.results)
                                      Material(
                                        color: salesPaper,
                                        child: ListTile(
                                          shape: const Border(
                                            bottom: BorderSide(
                                              color: salesLine,
                                            ),
                                          ),
                                          leading: widget.thumbnail?.call(item),
                                          title: Text(
                                            item.code,
                                            style: TextStyle(
                                              fontSize: large
                                                  ? 24
                                                  : TabletUi.body,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          subtitle: showName
                                              ? Text(item.name)
                                              : null,
                                          trailing: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              if (showPrice)
                                                Text(
                                                  widget.agreedPrice?.call(
                                                        item.id,
                                                      ) ??
                                                      adjustedSalesPrice(
                                                        item.salePrice,
                                                        widget.customerPriceAdjustment ??
                                                            '0.00',
                                                        validateFinal: true,
                                                      ) ??
                                                      '—',
                                                  style: const TextStyle(
                                                    color: salesPrimary,
                                                    fontWeight: FontWeight.w600,
                                                    fontFeatures: [
                                                      FontFeature.tabularFigures(),
                                                    ],
                                                  ),
                                                ),
                                              const SizedBox(width: 8),
                                              const Icon(
                                                Icons.chevron_right,
                                                size: 18,
                                                color: salesMuted,
                                              ),
                                            ],
                                          ),
                                          onTap: () => select(item),
                                        ),
                                      ),
                                    if (page > 1 || data.next != null)
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          TextButton(
                                            onPressed: page > 1
                                                ? () => search(page - 1)
                                                : null,
                                            child: const Text('上一页'),
                                          ),
                                          TextButton(
                                            onPressed: data.next != null
                                                ? () => search(page + 1)
                                                : null,
                                            child: const Text('下一页'),
                                          ),
                                        ],
                                      ),
                                  ],
                                );
                              },
                            ),
                    ),
                    if (showKeys)
                      Container(
                        height: (bounds.maxHeight * .28).clamp(110, 190),
                        padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
                        decoration: const BoxDecoration(
                          color: salesTableHeader,
                          border: Border(
                            top: BorderSide(color: salesLineStrong),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 7,
                              child: Column(
                                children: [
                                  for (final row in [
                                    'QWERTYUIOP',
                                    'ASDFGHJKL',
                                    'ZXCVBNM',
                                  ])
                                    keyRow([
                                      ...(uppercase ? row : row.toLowerCase())
                                          .split(''),
                                      if (row == 'ZXCVBNM') '⇧',
                                    ]),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              flex: 3,
                              child: Column(
                                children: [
                                  for (final row in [
                                    ['7', '8', '9', '⌫'],
                                    ['4', '5', '6', '清除'],
                                    ['1', '2', '3', '换行'],
                                    ['-', '0', '.', '隐藏'],
                                  ])
                                    keyRow(row),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
