import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api.dart';
import 'dispatch_basket.dart';
import 'generated/api_schema.dart';
import 'record_pages.dart';
import 'sales_amount.dart';
import 'sales_theme.dart';
import 'style_details.dart';
import 'tablet_filter_panel.dart';
import 'tablet_dialog.dart';

typedef DispatchCheckout =
    Future<bool?> Function(
      BuildContext context,
      int orderId,
      Map<int, int> quantities,
    );

/// One checkout for all orders picked for this customer. The inner map is
/// keyed by order-line ID so matching SKUs with different prices stay separate.
typedef DispatchCustomerCheckout =
    Future<bool?> Function(
      BuildContext context,
      int customerId,
      Map<int, Map<int, int>> quantitiesByOrder,
    );

Future<bool?> showDispatchBasket(
  BuildContext context, {
  required DispatchBasket basket,
  ErpApi? api,
  LoginResult? employee,
  required DispatchCheckout checkout,
  DispatchCustomerCheckout? customerCheckout,
  required VoidCallback onShipped,
}) {
  final pageKey = GlobalKey<_DispatchBasketPageState>();
  Widget page([ValueChanged<bool?>? close]) => TabletEscapeScope(
    onEscape: () => pageKey.currentState?._back(),
    child: _DispatchBasketPage(
      key: pageKey,
      basket: basket,
      api: api,
      employee: employee,
      checkout: checkout,
      customerCheckout: customerCheckout,
      onShipped: onShipped,
      onClose: close,
    ),
  );

  final workspace = WorkspaceDetails.maybeOf(context);
  if (workspace != null) {
    return workspace.openEditor<bool>(
      (close) => page(close),
      confirmExit: () async => pageKey.currentState?._canClose != false,
    );
  }

  return Navigator.of(
    context,
    rootNavigator: true,
  ).push<bool>(MaterialPageRoute(builder: (_) => page()));
}

class _DispatchBasketPage extends StatefulWidget {
  const _DispatchBasketPage({
    super.key,
    this.onClose,
    required this.basket,
    this.api,
    this.employee,
    required this.checkout,
    this.customerCheckout,
    required this.onShipped,
  });

  final ValueChanged<bool?>? onClose;
  final DispatchBasket basket;
  final ErpApi? api;
  final LoginResult? employee;
  final DispatchCheckout checkout;
  final DispatchCustomerCheckout? customerCheckout;
  final VoidCallback onShipped;

  @override
  State<_DispatchBasketPage> createState() => _DispatchBasketPageState();
}

class _DispatchBasketPageState extends State<_DispatchBasketPage> {
  bool _byStyle = false;
  late Future<void> _restore = _reload();
  Future<void> _reload() async {
    await widget.basket.load();
    if (widget.api != null && widget.employee != null) {
      await widget.basket.refresh();
    }
    if (mounted) {
      _reviews.clear();
      _errors.clear();
    }
  }

  bool get _syncBlocked =>
      widget.basket.awaitingResult || widget.basket.syncError != null;
  bool get _allowEdit =>
      !_busy && !_syncBlocked && widget.basket.canManage != false;

  bool _busy = false;
  bool _checkingOut = false;
  bool get _canClose => !_busy || _checkingOut;
  final _removed = <({int index, DispatchSelection pick})>[];
  final _reviews =
      <int, ({int? orderId, String time, Map<int, DispatchLine> lines})>{};
  final _errors = <int, String>{};

  Future<void> _run(
    Future<void> Function() action, {
    bool checkingOut = false,
    int? customerId,
  }) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _checkingOut = checkingOut;
      _errors.remove(customerId);
    });
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      if (customerId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(requestFailure(error, '配货列表未更新，请重试。'))),
        );
      } else {
        _errors[customerId] = requestFailure(
          error,
          checkingOut ? '原单核对失败，请检查网络后重试。' : '刷新失败，保留原有数据，请重试。',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // Only a complete response can establish that a line is no longer pending.
  // Keep the original pick available for removal and pending request recovery.
  Future<void> _refresh(int customerId, int? orderId) => _run(() async {
    final employee = widget.employee!;
    final lines = <int, DispatchLine>{};
    for (var page = 1; ; page++) {
      final result = await widget.api!.dispatchLines(
        employee.token,
        page: page,
        query: {
          'dimension': orderId == null ? 'customer' : 'batch',
          'key': '${orderId ?? customerId}',
          if (employee.defaultWarehouse case final warehouse?)
            'warehouse_id': '${warehouse.id}',
        },
      );
      if (!mounted) return;
      for (final line in result.results) {
        if (line.customerId != customerId ||
            (orderId != null && line.orderId != orderId) ||
            lines.containsKey(line.orderLineId)) {
          throw const ApiFailure(409, '原单明细有变化，请重新刷新。');
        }
        lines[line.orderLineId] = line;
      }
      if (result.next == null) {
        if (lines.length != result.count) {
          throw const ApiFailure(409, '原单明细有变化，请重新刷新。');
        }
        break;
      }
      if (result.results.isEmpty || lines.length >= result.count) {
        throw const ApiFailure(409, '原单明细有变化，请重新刷新。');
      }
    }
    final now = DateTime.now().toUtc().add(const Duration(hours: 8));
    _reviews[customerId] = (
      orderId: orderId,
      time: now.toIso8601String().substring(5, 16).replaceFirst('T', ' '),
      lines: lines,
    );
  }, customerId: customerId);

  DispatchLine? _current(DispatchSelection pick) {
    final saved = pick.line;
    final review = _reviews[saved.customerId];
    final line = review == null ? saved : review.lines[saved.orderLineId];
    if (line == null ||
        line.pending < 1 ||
        line.customerId != saved.customerId ||
        line.orderId != saved.orderId ||
        (saved.skuId != null && line.skuId != saved.skuId) ||
        line.styleCode != saved.styleCode ||
        line.color != saved.color ||
        line.size != saved.size) {
      return null;
    }
    return line;
  }

  BigInt? _amount(Iterable<DispatchSelection> picks) {
    var total = BigInt.zero;
    for (final pick in picks) {
      final line = _current(pick);
      if (line == null || pick.quantity < 1 || pick.quantity > line.pending) {
        return null;
      }
      final price = signedSalesCents(line.unitPrice);
      if (price == null) return null;
      total += price * BigInt.from(pick.quantity);
    }
    return total;
  }

  Future<void> _change(DispatchSelection pick, int quantity) async {
    final line = _current(pick);
    if (pick.line.pickerId != null &&
        pick.line.pickerId != widget.employee?.employeeId &&
        quantity != pick.quantity) {
      if (quantity > pick.quantity) {
        throw const ApiFailure(400, '追加件数请由原配货人确认。');
      }
      final ok = await showDialog<bool>(
        context: context,
        builder: (dialog) => TabletDialog(
          title: const Text('调整他人的配货'),
          content: Text(
            '由 ${pick.line.pickerName ?? '其他员工'} 配货，数量从 ${pick.quantity} 件改为 $quantity 件，仍归原配货人。',
          ),
          actions: [
            TabletAction('取消', onPressed: () => Navigator.pop(dialog, false)),
            TabletAction(
              '确认调整',
              primary: true,
              onPressed: () => Navigator.pop(dialog, true),
            ),
          ],
        ),
      );
      if (!mounted || ok != true) return;
    }
    if (line == null ||
        quantity < 1 ||
        quantity > line.pending ||
        quantity == pick.quantity) {
      return;
    }
    await widget.basket.update((items) {
      if (items[line.orderLineId] != pick) {
        throw const ApiFailure(409, '本机配货已改变，请重新核对。');
      }
      items[line.orderLineId] = (line: line, quantity: quantity);
    });
  }

  Future<void> _input(
    DispatchSelection pick,
    DispatchLine line,
  ) => _run(() async {
    var value = pick.quantity;
    final quantity = await showDialog<int>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, update) {
          final valid = value >= 1 && value <= line.pending;
          return TabletDialog(
            title: const Text('修改配货数'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: 10,
                children: [
                  Text(
                    '${line.orderCode} · ${line.styleCode.isEmpty ? line.styleName : line.styleCode} ${_variant(line)}',
                  ),
                  TextFormField(
                    key: const ValueKey('basket-quantity-input'),
                    initialValue: '${pick.quantity}',
                    autofocus: true,
                    selectAllOnFocus: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: '配货数',
                      helperText: '待发 ${line.pending} 件',
                      errorText: valid ? null : '请输入 1 至 ${line.pending} 件',
                    ),
                    onChanged: (s) =>
                        update(() => value = int.tryParse(s) ?? 0),
                    onFieldSubmitted: (_) {
                      if (valid) Navigator.pop(dialog, value);
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TabletAction('取消', onPressed: () => Navigator.pop(dialog)),
              TabletAction(
                '确定',
                primary: true,
                onPressed: valid ? () => Navigator.pop(dialog, value) : null,
              ),
            ],
          );
        },
      ),
    );
    if (mounted && quantity != null) await _change(pick, quantity);
  });

  Future<void> _remove(DispatchSelection pick) => _run(() async {
    final id = pick.line.orderLineId;
    final other =
        pick.line.pickerId != null &&
        pick.line.pickerId != widget.employee?.employeeId;
    if (other) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (dialog) => TabletDialog(
          title: const Text('移出他人的配货'),
          content: Text(
            '这 ${pick.quantity} 件由 ${pick.line.pickerName ?? '其他员工'} 配货。移出后无法撤销，重新加入时会记录新的配货人。',
          ),
          actions: [
            TabletAction('取消', onPressed: () => Navigator.pop(dialog, false)),
            TabletAction('确认移出', onPressed: () => Navigator.pop(dialog, true)),
          ],
        ),
      );
      if (!mounted || ok != true) return;
    }
    var index = -1;
    await widget.basket.update((items) {
      if (items[id] != pick) return;
      index = items.keys.toList().indexOf(id);
      items.remove(id);
    });
    if (index >= 0 && !other) _removed.add((index: index, pick: pick));
  });

  Future<void> _undo() => _run(() async {
    final (:index, :pick) = _removed.last;
    final id = pick.line.orderLineId;
    final restored = pick.line.pickId == null
        ? pick
        : (
            line: DispatchLine.fromJson({
              ...pick.line.toJson(),
              'pick_id': null,
              'picked_quantity': null,
              'picker_id': null,
              'picker_name': null,
              'picked_at': null,
            }),
            quantity: pick.quantity,
          );
    await widget.basket.update((items) {
      if (items.containsKey(id)) return;
      final entries = items.entries.toList();
      entries.insert(index.clamp(0, entries.length), MapEntry(id, restored));
      items
        ..clear()
        ..addEntries(entries);
    });
    final customerId = pick.line.customerId;
    final reviewedOrder = _reviews[customerId]?.orderId;
    if (reviewedOrder != null && reviewedOrder != pick.line.orderId) {
      _reviews.remove(customerId);
    }
    _removed.removeLast();
  });

  Future<void> _register(
    int customerId,
    List<DispatchSelection> picks,
  ) => _run(() async {
    final count = picks
        .where((p) => p.line.pickId == null)
        .fold<int>(0, (qty, p) => qty + p.quantity);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => TabletDialog(
        title: const Text('登记本机配货'),
        content: Text(
          '确认是你本人为 ${picks.first.line.customerName} 配了这 $count 件？登记后，配货人为 ${widget.employee!.username}，发货后参与提成计算。',
        ),
        actions: [
          TabletAction('取消', onPressed: () => Navigator.pop(dialog, false)),
          TabletAction(
            '确认是本人配货',
            primary: true,
            onPressed: () => Navigator.pop(dialog, true),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await widget.basket.registerLegacy(customerId);
    _reviews.remove(customerId);
  }, customerId: customerId);

  Future<void> _ship(int customerId) => _run(
    () async {
      final byOrder = <int, Map<int, int>>{};
      for (final pick in widget.basket.items.values) {
        final line = pick.line;
        if (line.customerId != customerId) continue;
        (byOrder[line.orderId] ??= {})[line.orderLineId] = pick.quantity;
      }
      if (byOrder.isEmpty) return;
      final bool? shipped;
      if (byOrder.length == 1) {
        final order = byOrder.entries.single;
        shipped = await widget.checkout(context, order.key, order.value);
      } else if (widget.customerCheckout case final combined?) {
        shipped = await combined(context, customerId, byOrder);
      } else {
        throw const ApiFailure(400, '当前入口暂不支持合并发货，配货明细已保留。');
      }
      if (mounted && shipped == true) {
        _reviews.remove(customerId);
        _removed.removeWhere((item) => item.pick.line.customerId == customerId);
        widget.onShipped();
      }
    },
    checkingOut: true,
    customerId: customerId,
  );

  void _back([bool? keepPicking]) {
    if (_busy) return;
    final close = widget.onClose;
    if (close != null) {
      close(keepPicking);
    } else {
      Navigator.pop(context, keepPicking);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: widget.onClose != null || !_busy,
    child: Scaffold(
      appBar: AppBar(
        leading: TabletBackButton(onPressed: _busy ? null : _back),
        title: LayoutBuilder(
          builder: (context, box) => Row(
            children: [
              const Flexible(child: Text('配货列表')),
              if (box.maxWidth >
                  MediaQuery.textScalerOf(context).scale(250)) ...[
                const SizedBox(width: 16),
                const Text(
                  '待发货',
                  style: TextStyle(
                    fontSize: TabletUi.tableText,
                    fontWeight: FontWeight.normal,
                    color: salesMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          if (widget.api != null && widget.employee != null)
            IconButton(
              tooltip: '同步配货列表',
              icon: const Icon(Icons.sync),
              onPressed: _busy
                  ? null
                  : () => setState(() => _restore = _reload()),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: TabletAction(
              '继续选货',
              icon: Icons.add,
              onPressed: _busy ? null : () => _back(true),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<void>(
          future: _restore,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('配货列表读取失败。'),
                    TextButton(
                      onPressed: () => setState(() => _restore = _reload()),
                      child: const Text('重试'),
                    ),
                  ],
                ),
              );
            }
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            return ListenableBuilder(
              listenable: widget.basket,
              builder: _content,
            );
          },
        ),
      ),
    ),
  );

  Widget _content(BuildContext context, Widget? child) {
    if (widget.basket.accessDenied) {
      return Center(child: Text(widget.basket.syncError ?? '当前账号无权查看配货。'));
    }
    final customers = <int, List<DispatchSelection>>{};
    final orders = <int>{};
    final items = widget.basket.items.values;
    var total = 0;
    for (final pick in items) {
      (customers[pick.line.customerId] ??= []).add(pick);
      orders.add(pick.line.orderId);
      total += pick.quantity;
    }
    final styles = <String, List<DispatchSelection>>{};
    for (final pick in items) {
      final line = pick.line;
      final key = line.styleId != null
          ? 'style-${line.styleId}'
          : 'special-${line.styleCode}-${line.styleName}';
      (styles[key] ??= []).add(pick);
    }
    final groups = _byStyle
        ? styles.values.toList()
        : customers.values.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: salesPaper,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          child: Wrap(
            spacing: 12,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SegmentedButton<bool>(
                style: salesQuerySegmentStyle,
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: false, label: Text('按客户')),
                  ButtonSegment(value: true, label: Text('按款号')),
                ],
                selected: {_byStyle},
                onSelectionChanged: _busy
                    ? null
                    : (s) => setState(() => _byStyle = s.single),
              ),
              Text(
                '${customers.length} 位客户 · ${styles.length} 款 · $total 件',
                style: _strong,
              ),
              Text(widget.basket.online ? '仓库共享' : '本机记录', style: _muted),
              if (widget.basket.canManage == false)
                const Text('仅可查看', style: TextStyle(color: salesMuted)),
            ],
          ),
        ),
        if (_syncBlocked)
          Container(
            color: salesTint,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.basket.syncError ?? '有配货请求待核对。',
                    style: const TextStyle(color: salesErrorInk),
                  ),
                ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() => _restore = _reload()),
                  child: const Text('重新同步'),
                ),
              ],
            ),
          ),
        if (_busy &&
            TickerMode.valuesOf(context).enabled &&
            ModalRoute.isCurrentOf(context) == true)
          const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: orders.isEmpty
              ? const Center(child: Text('配货列表为空，点「继续选货」添加订货明细。'))
              : ListView.builder(
                  padding: pageInsets,
                  itemCount: groups.length,
                  itemBuilder: (_, index) => _byStyle
                      ? _basketStyle(groups[index])
                      : _basketCustomer(groups[index]),
                ),
        ),
        if (_removed.isNotEmpty) _undoBar(_removed.last.pick),
        if (orders.isNotEmpty)
          Container(
            decoration: const BoxDecoration(
              color: salesPaper,
              border: Border(top: BorderSide(color: salesLine)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              runSpacing: 4,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 22,
                  runSpacing: 4,
                  children: [
                    Text(
                      '${orders.length} 张订货单 · ${items.length} 行 · $total 件',
                      style: _strong,
                    ),
                    Text(
                      '预计货款  ${formatSaleMoney(_amount(items))}',
                      style: _strong.copyWith(
                        fontSize: TabletUi.workbenchTitle,
                      ),
                    ),
                  ],
                ),
                Text(
                  _byStyle
                      ? '切换到按客户核对发货'
                      : '${customers.length} 位客户 · 同一客户合并发货',
                  style: _muted,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _undoBar(DispatchSelection pick) {
    final line = pick.line;
    return Container(
      color: salesTint,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '已移出 ${line.orderCode} · ${line.styleCode.isEmpty ? line.styleName : line.styleCode} ${_variant(line)} · ${pick.quantity} 件',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(onPressed: _busy ? null : _undo, child: const Text('撤销')),
          TabletCloseButton(
            tooltip: '关闭移出提示',
            onPressed: _busy ? null : () => setState(_removed.clear),
          ),
        ],
      ),
    );
  }

  static final _strong = salesTableCellStyle.copyWith(
    color: salesPrimary,
    fontSize: TabletUi.body,
    fontWeight: FontWeight.w600,
  );
  static const _muted = TextStyle(
    color: salesMuted,
    fontSize: TabletUi.tableText,
  );

  Widget _basketStyle(List<DispatchSelection> picks) {
    final line = picks.first.line;
    final names = <int, String>{};
    final colors = <String, int>{};
    var total = 0;
    for (final pick in picks) {
      names[pick.line.customerId] = pick.line.customerName;
      final variant = _variant(pick.line);
      colors[variant] = (colors[variant] ?? 0) + pick.quantity;
      total += pick.quantity;
    }
    final scale =
        MediaQuery.textScalerOf(context).scale(TabletUi.body) / TabletUi.body;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SalesPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: salesTint,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text(
                    '${line.styleCode}  ${line.styleName}'.trim(),
                    style: _strong,
                  ),
                  Text('${names.length} 位客户 · 已配 $total 件', style: _strong),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
              child: Wrap(
                spacing: 20,
                runSpacing: 4,
                children: [
                  for (final entry in colors.entries)
                    Text('${entry.key}  ${entry.value} 件', style: _muted),
                ],
              ),
            ),
            LayoutBuilder(
              builder: (_, box) => _table(
                picks,
                box.maxWidth >= 800 * scale,
                scale.clamp(1.0, double.infinity),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _basketCustomer(List<DispatchSelection> picks) {
    final saved = picks.first.line;
    final id = saved.customerId;
    final orders = picks.map((pick) => pick.line.orderId).toSet();
    final combined = orders.length > 1;
    final needsRegistration =
        widget.basket.online && picks.any((p) => p.line.pickId == null);
    final actionId = combined ? 'customer-$id' : '${saved.orderId}';
    final first = picks.map(_current).nonNulls.firstOrNull ?? saved;
    final total = picks.fold(0, (sum, pick) => sum + pick.quantity);
    final reviewed = _reviews[id];
    final problem = _errors[id];
    final canRefresh = widget.api != null && widget.employee != null;
    final stale = picks.any((pick) => _current(pick) == null);
    final info = Wrap(
      spacing: 10,
      runSpacing: 3,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          first.customerName,
          style: const TextStyle(
            fontSize: TabletUi.title,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text('${orders.length} 张订货单', style: _muted),
      ],
    );
    final subtotal = Wrap(
      spacing: 12,
      runSpacing: 3,
      children: [
        Text('${picks.length} 行', style: _strong),
        Text('$total 件', style: _strong),
        Text(
          '预计 ${formatSaleMoney(_amount(picks))}',
          style: _strong.copyWith(color: salesInk),
        ),
      ],
    );
    return Padding(
      key: ValueKey('basket-customer-$id'),
      padding: const EdgeInsets.only(bottom: 10),
      child: SalesPanel(
        child: LayoutBuilder(
          builder: (context, box) {
            final scale =
                MediaQuery.textScalerOf(context).scale(TabletUi.tableText) /
                TabletUi.tableText;
            final wide =
                box.maxWidth >= 800 * scale.clamp(1.0, double.infinity);
            final dates = Text(
              [
                reviewed == null
                    ? (widget.basket.online
                          ? (needsRegistration ? '有本机记录待本人登记' : '已同步配货数量')
                          : '待发为本机快照')
                    : '${widget.employee?.defaultWarehouse?.name ?? '待发'} ${reviewed.time} 读取',
              ].join('  ·  '),
              style: const TextStyle(
                fontSize: TabletUi.caption,
                color: salesMuted,
              ),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 10, 6),
                  child: Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 3,
                          children: [info, dates, if (!wide) subtotal],
                        ),
                      ),
                      if (wide)
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: box.maxWidth * .4,
                          ),
                          child: subtotal,
                        ),
                      if (canRefresh)
                        IconButton(
                          key: ValueKey('basket-refresh-$actionId'),
                          tooltip: combined ? '刷新该客户待发' : '刷新本单待发',
                          constraints: const BoxConstraints.tightFor(
                            width: 48,
                            height: 48,
                          ),
                          onPressed: _busy
                              ? null
                              : () => _refresh(
                                  id,
                                  combined ? null : saved.orderId,
                                ),
                          icon: const Icon(Icons.refresh),
                        ),
                      SaleToolbarScope(
                        compact: false,
                        paddedTargets: true,
                        child: TabletAction(
                          needsRegistration
                              ? '登记配货'
                              : widget.basket.canShip == false
                              ? '无发货权限'
                              : '去发货',
                          key: ValueKey('ship-$actionId'),
                          primary: true,
                          onPressed: _busy || _syncBlocked
                              ? null
                              : needsRegistration
                              ? (_allowEdit ? () => _register(id, picks) : null)
                              : widget.basket.canShip == false
                              ? null
                              : () => _ship(id),
                        ),
                      ),
                    ],
                  ),
                ),
                if (problem != null || stale)
                  Container(
                    color: salesWarningSurface,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Text(
                      problem ?? '标黄行已无待发或原单有变，请移出后重新选货。如有待确认发货，请先核对原请求。',
                      style: const TextStyle(color: salesWarning),
                    ),
                  ),
                _table(picks, wide, scale.clamp(1.0, double.infinity)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _table(List<DispatchSelection> picks, bool wide, double scale) {
    final columns = <RecordColumn>[
      (title: _byStyle ? '客户' : '款号 / 货品', width: 186),
      (title: '颜色 / 尺码', width: 102),
      (title: '订货', width: 44),
      (title: '已发', width: 44),
      (title: '待发', width: 46),
      (title: '业务员', width: 65),
      (title: '配货人', width: 65),
      (title: '报错', width: 60),
      (title: '配货数', width: 144),
      (title: '移出', width: 56),
    ];
    final quantityColumn = wide ? columns.length - 2 : 1;
    return SalesGrid(
      compact: true,
      minHeadingHeight: 28,
      minRowHeight: 64,
      alignEnd: wide ? const {2, 3, 4} : const {},
      columns: wide
          ? [for (final c in columns) (title: c.title, width: c.width * scale)]
          : [
              (title: '款号 / 色码 · 数量', width: 232 * scale),
              (title: '配货数', width: 100 + 48 * scale),
              (title: '移出', width: 58 * scale),
            ],
      headerWidgets: {
        quantityColumn: const Center(
          child: Text('配货数', style: salesTableHeadingStyle),
        ),
        quantityColumn + 1: const Center(
          child: Text('移出', style: salesTableHeadingStyle),
        ),
      },
      rowKeys: [
        for (final p in picks) ValueKey('basket-row-${p.line.orderLineId}'),
      ],
      rowColors: [
        for (final p in picks)
          _current(p) == null ? salesDisabledRow : salesPaper,
      ],
      rows: [for (final p in picks) _cells(p, wide, scale)],
    );
  }

  String _variant(DispatchLine line) => [
    if (line.color.isNotEmpty) line.color,
    if (line.size.isNotEmpty) line.size,
  ].join(' / ');

  List<Widget> _cells(DispatchSelection pick, bool wide, double scale) {
    final current = _current(pick);
    final line = current ?? pick.line;
    final variant = _variant(line);
    final pending = current?.pending.toString() ?? '—';
    final sent = current?.sent.toString() ?? '—';
    final product = Row(
      spacing: 8,
      children: [
        const SizedBox(width: 2),
        if (line.styleId != null &&
            widget.api != null &&
            widget.employee != null)
          StylePhoto(
            api: widget.api!,
            token: widget.employee!.token,
            id: line.styleId!,
            label: '${line.styleCode} 款式图',
            size: 42,
          )
        else
          const SizedBox.square(
            dimension: 42,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: salesTableHeader,
                borderRadius: BorderRadius.all(Radius.circular(6)),
              ),
              child: Icon(Icons.image_outlined, color: salesMuted),
            ),
          ),
        Expanded(
          child: Tooltip(
            message: '${line.styleCode} ${line.styleName} $variant'.trim(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (line.styleCode.isNotEmpty)
                  Text(line.styleCode, style: _strong),
                Text(line.styleName),
                if (!wide) Text(variant),
              ],
            ),
          ),
        ),
      ],
    );
    final clerk = line.clerkName ?? pick.line.clerkName ?? '—';
    final report = _errorButton(pick, current != null);
    return [
      if (wide) ...[
        if (_byStyle) Text(line.customerName, style: _strong) else product,
        Text(variant),
        Text('${line.quantity}'),
        Text(sent),
        Text(pending, style: _strong),
        Text(clerk),
        Text(pick.line.pickerName ?? '本机待登记'),
        report,
      ] else
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              if (_byStyle)
                Text('${line.customerName} · $variant', style: _strong)
              else
                product,
              Text('配货人  ${pick.line.pickerName ?? '本机待登记'}', style: _muted),
              Text('业务员  $clerk', style: _muted),
              Row(children: [const Text('报错'), report]),
              Wrap(
                spacing: 10,
                runSpacing: 2,
                children: [
                  Text('订货 ${line.quantity}'),
                  Text('已发 $sent'),
                  Text('待发 $pending', style: _strong),
                ],
              ),
            ],
          ),
        ),
      Center(child: _stepper(pick, current, scale)),
      Center(
        child: IconButton(
          key: ValueKey('basket-remove-${line.orderLineId}'),
          tooltip: '移出配货',
          constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          padding: EdgeInsets.zero,
          onPressed: !_allowEdit ? null : () => _remove(pick),
          icon: const Icon(Icons.close, size: 18),
        ),
      ),
    ];
  }

  Widget _errorButton(DispatchSelection pick, bool valid) {
    final line = pick.line;
    final count = line.errorQuantity;
    final editable =
        valid &&
        line.pickId != null &&
        count != null &&
        widget.basket.canManage == true;
    return Tooltip(
      message: line.pickId == null
          ? '登记配货后可报错'
          : count == null
          ? '请升级服务端后同步'
          : count == 0
          ? '0 件，无配错'
          : '${line.errorReason} $count 件',
      child: TextButton(
        key: ValueKey('basket-error-${line.orderLineId}'),
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(48, 48),
        ),
        onPressed: editable && _allowEdit ? () => _report(pick) : null,
        child: Text(
          count == null ? '—' : '$count',
          style: (count ?? 0) > 0
              ? const TextStyle(
                  color: salesErrorInk,
                  fontWeight: FontWeight.bold,
                )
              : null,
        ),
      ),
    );
  }

  Future<void> _report(DispatchSelection pick) => _run(() async {
    final line = pick.line;
    const reasons = ['多配', '少配', '错款', '错色', '错码'];
    var quantity = line.errorQuantity;
    var reason = line.errorReason ?? '';
    var custom = reason.isNotEmpty && !reasons.contains(reason);
    var detail = custom ? reason : '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, refresh) {
          final ready =
              quantity != null && (quantity == 0 || reason.isNotEmpty);
          return TabletDialog(
            title: const Text('配货报错'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Text(
                  '${line.orderCode} · ${line.styleCode} ${_variant(line)} · 配货 ${pick.quantity} 件',
                ),
                TextFormField(
                  initialValue: '$quantity',
                  selectAllOnFocus: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(8),
                  ],
                  decoration: const InputDecoration(
                    labelText: '报错数量',
                    helperText: '0 表示没有配错，报错不改变配货数',
                  ),
                  onChanged: (v) => refresh(() => quantity = int.tryParse(v)),
                ),
                if ((quantity ?? 0) > 0) ...[
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final label in [...reasons, '自定义'])
                        ChoiceChip(
                          label: Text(label),
                          selected: custom ? label == '自定义' : reason == label,
                          onSelected: (_) => refresh(() {
                            custom = label == '自定义';
                            reason = custom ? detail : label;
                          }),
                        ),
                    ],
                  ),
                  if (custom)
                    TextFormField(
                      initialValue: detail,
                      maxLength: 80,
                      decoration: const InputDecoration(labelText: '自定义原因'),
                      onChanged: (v) =>
                          refresh(() => reason = detail = v.trim()),
                    ),
                ],
              ],
            ),
            actions: [
              TabletAction('取消', onPressed: () => Navigator.pop(dialog)),
              TabletAction(
                '保存',
                primary: true,
                onPressed: ready ? () => Navigator.pop(dialog, true) : null,
              ),
            ],
          );
        },
      ),
    );
    if (ok != true || !mounted) return;
    await widget.basket.update(
      (_) {},
      report: (
        pick: pick,
        quantity: quantity!,
        reason: quantity == 0 ? '' : reason,
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(quantity == 0 ? '已清除报错' : '已记录$reason $quantity 件'),
      ),
    );
  });

  Widget _stepper(DispatchSelection pick, DispatchLine? line, double scale) {
    final id = pick.line.orderLineId;
    final qty = pick.quantity;
    final other =
        pick.line.pickerId != null &&
        pick.line.pickerId != widget.employee?.employeeId;
    final max = other ? (line?.pending ?? 0).clamp(0, qty) : line?.pending ?? 0;
    final enabled =
        _allowEdit &&
        line != null &&
        (!widget.basket.online || pick.line.pickId != null);
    final invalid = qty <= 0 || qty > max;

    Widget button(bool plus) => IconButton(
      key: ValueKey('basket-${plus ? 'plus' : 'minus'}-$id'),
      tooltip: plus ? '增加配货数' : '减少配货数',
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      padding: EdgeInsets.zero,
      onPressed: enabled && (plus ? qty < max : qty > 1)
          ? () => _run(
              () => _change(pick, plus ? qty + 1 : (qty - 1).clamp(1, max)),
            )
          : null,
      icon: Icon(plus ? Icons.add : Icons.remove, size: 18),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          constraints: BoxConstraints(maxWidth: 96 + 40 * scale),
          decoration: BoxDecoration(
            border: Border.all(
              color: invalid ? salesErrorInk : salesLineStrong,
            ),
            borderRadius: BorderRadius.circular(salesControlRadius),
          ),
          child: Row(
            children: [
              button(false),
              Expanded(
                child: Material(
                  color: salesPaper,
                  child: InkWell(
                    key: ValueKey('basket-quantity-$id'),
                    onTap: enabled ? () => _input(pick, line) : null,
                    child: Container(
                      alignment: Alignment.center,
                      height: 48,
                      decoration: const BoxDecoration(
                        border: Border.symmetric(
                          vertical: BorderSide(color: salesLine),
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$qty',
                          semanticsLabel: '本次配货 $qty 件',
                          style: _strong.copyWith(
                            fontSize: TabletUi.title,
                            color: invalid ? salesErrorInk : salesPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              button(true),
            ],
          ),
        ),
        if (invalid)
          Text(
            line == null ? '已失效' : '最多 $max 件',
            style: const TextStyle(color: salesErrorInk),
          ),
      ],
    );
  }
}
