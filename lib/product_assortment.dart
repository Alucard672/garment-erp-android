import 'tablet_access.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'api.dart';
import 'assortment_share_image.dart';
import 'generated/api_schema.dart';
import 'sales_theme.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

const _channel = MethodChannel('garment_erp/document_share');

enum AssortmentPrice {
  hidden('不展示价格'),
  regular('展示售价'),
  promotion('展示特价');

  const AssortmentPrice(this.label);
  final String label;
}

class AssortmentPricePicker extends StatelessWidget {
  const AssortmentPricePicker({
    super.key,
    required this.value,
    required this.onChanged,
    required this.missingPromotions,
  });

  final AssortmentPrice value;
  final ValueChanged<AssortmentPrice>? onChanged;
  final int missingPromotions;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 4,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      for (final option in AssortmentPrice.values)
        ChoiceChip(
          label: Text(option.label),
          selected: value == option,
          onSelected:
              onChanged == null ||
                  option == AssortmentPrice.promotion && missingPromotions > 0
              ? null
              : (_) => onChanged!(option),
        ),
      if (missingPromotions > 0)
        Text(
          '有 $missingPromotions 款未设特价',
          style: TextStyle(
            fontSize: TabletUi.tableText,
            color: value == AssortmentPrice.promotion
                ? salesErrorInk
                : salesMuted,
          ),
        ),
    ],
  );
}

Future<AssortmentShareRead?> prepareAssortmentShare(
  BuildContext context, {
  required ErpApi api,
  required String token,
  required List<int> styleIds,
  required String title,
  required int missingPromotions,
}) => showDialog<AssortmentShareRead>(
  context: context,
  barrierDismissible: false,
  builder: (_) => SaleToolbarScope(
    compact: false,
    paddedTargets: true,
    child: _ShareSetup(
      api: api,
      token: token,
      styleIds: styleIds,
      title: title,
      missingPromotions: missingPromotions,
    ),
  ),
);

class _ShareSetup extends StatefulWidget {
  const _ShareSetup({
    required this.api,
    required this.token,
    required this.styleIds,
    required this.title,
    required this.missingPromotions,
  });

  final ErpApi api;
  final String token;
  final List<int> styleIds;
  final String title;
  final int missingPromotions;

  @override
  State<_ShareSetup> createState() => _ShareSetupState();
}

class _ShareSetupState extends State<_ShareSetup> {
  ShareTemplate _template = ShareTemplate.customer;
  AssortmentPrice _price = AssortmentPrice.hidden;
  bool _busy = false;
  String? _error;
  String? _key;

  bool _processes = false,
      _fabrics = false,
      _accessories = false,
      _changed = false;
  Map<String, String> _prices = {};
  Set<int> _reports = {};

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    try {
      final data = SheetSections.fromJson(
        await widget.api.documentRequest(
          widget.token,
          ApiPath.assortmentSections,
        ),
      );
      if (!mounted || _changed || _busy || _key != null) return;
      setState(() {
        _processes =
            TabletAccess.of(context)?.production == true &&
            data.showProcesses == true;
        _fabrics = data.showFabrics ?? false;
        _accessories = data.showAccessories ?? false;
      });
    } on Exception {
      // Never opt into sharing additional details on failed loading.
    }
  }

  CustomerSheet get _sheet => CustomerSheet(
    showProcesses: _processes,
    showFabrics: _fabrics,
    showAccessories: _accessories,
    reportIds: _reports.toList(),
    prices: [
      for (final row in _prices.entries)
        SheetPrice(key: row.key, price: row.value),
    ],
  );

  Widget _choice(String label, bool value, ValueChanged<bool> update) =>
      FilterChip(
        label: Text(label),
        selected: value,
        onSelected: _busy
            ? null
            : (v) => setState(() {
                _changed = true;
                update(v);
                _prices.clear();
                _key = null;
                _error = null;
              }),
      );

  Future<void> _edit() async {
    setState(() {
      _busy = true;
      _changed = true;
      _error = null;
    });
    try {
      final preview = AssortmentQuoteRead.fromJson(
        await widget.api.documentRequest(
          widget.token,
          ApiPath.assortmentQuote,
          method: 'POST',
          body: AssortmentQuoteWrite(
            styleIds: widget.styleIds,
            showPrice: _price != AssortmentPrice.hidden,
            usePromotionPrice: _price == AssortmentPrice.promotion,
            customerSheet: CustomerSheet(
              showProcesses: _processes,
              showFabrics: _fabrics,
              showAccessories: _accessories,
            ),
          ).toJson(),
        ),
      );
      if (!mounted) return;
      final prices = {
        for (final row in preview.rows)
          if (_prices.containsKey(row.key)) row.key: _prices[row.key]!,
      };
      final reports = _reports.intersection(
        preview.reports.map((r) => r.id).toSet(),
      );
      final codes = {
        for (final row in preview.rows) row.code,
        for (final file in preview.reports) file.code,
      };
      var selected = codes.firstOrNull;
      final priceRevisions = <String, int>{};
      final garmentPrice = RegExp(r'^\d{1,8}(?:\.\d{1,2})?$');
      final detailPrice = RegExp(r'^\d{1,8}(?:\.\d{1,7})?$');
      String? error;
      final ok = await showTabletPageDialog<bool>(
        context,
        width: 720,
        height: 520,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, refresh) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        '本次报价与报告',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TabletAction('取消', onPressed: () => Navigator.pop(ctx)),
                    TabletAction(
                      '确定',
                      primary: true,
                      onPressed: () {
                        final invalid = preview.rows
                            .where(
                              (row) =>
                                  prices.containsKey(row.key) &&
                                  !(row.key.startsWith('style-')
                                          ? garmentPrice
                                          : detailPrice)
                                      .hasMatch(prices[row.key]!),
                            )
                            .firstOrNull;
                        if (invalid != null) {
                          refresh(() {
                            selected = invalid.code;
                            error = '请输入非负报价，整数最多 8 位，成衣最多 2 位小数，明细最多 7 位。';
                          });
                          return;
                        }
                        Navigator.pop(ctx, true);
                      },
                    ),
                  ],
                ),
              ),
              if (error != null)
                Text(error!, style: const TextStyle(color: salesErrorInk)),
              Expanded(
                child: Row(
                  children: [
                    if (codes.length > 1)
                      SizedBox(
                        width: 155,
                        child: ListView(
                          children: [
                            for (final code in codes)
                              ListTile(
                                title: Text(code),
                                selected: selected == code,
                                selectedTileColor: salesTableHeader,
                                onTap: () {
                                  FocusScope.of(ctx).unfocus();
                                  refresh(() => selected = code);
                                },
                              ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: ListView(
                        key: ValueKey(selected),
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        children: [
                          if (selected != null)
                            Text(
                              selected!,
                              style: const TextStyle(
                                fontSize: TabletUi.title,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          Text(
                            _price == AssortmentPrice.hidden
                                ? '成衣价格已隐藏。浅色为系统参考价，点取价或手填后才分享明细价。'
                                : '成衣留空沿用原价。明细浅色为系统参考价，点取价或手填后才分享。',
                          ),
                          for (final row in preview.rows.where(
                            (row) => row.code == selected,
                          ))
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                children: [
                                  Expanded(child: Text(row.label)),
                                  if (row.price.isNotEmpty &&
                                      !row.key.startsWith('style-'))
                                    TextButton(
                                      onPressed: () {
                                        FocusScope.of(ctx).unfocus();
                                        refresh(() {
                                          prices[row.key] = row.price;
                                          priceRevisions[row.key] =
                                              (priceRevisions[row.key] ?? 0) +
                                              1;
                                          error = null;
                                        });
                                      },
                                      child: const Text('取价'),
                                    ),
                                  SizedBox(
                                    width: 180,
                                    child: TextFormField(
                                      key: ValueKey((
                                        row.key,
                                        priceRevisions[row.key],
                                      )),
                                      initialValue: prices[row.key] ?? '',
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      decoration: InputDecoration(
                                        hintStyle: TextStyle(
                                          color: salesMuted.withValues(
                                            alpha: 0.72,
                                          ),
                                        ),
                                        hintText: row.price.isEmpty
                                            ? '不报价'
                                            : row.price,
                                        suffixIcon: Padding(
                                          padding: const EdgeInsets.only(
                                            right: 8,
                                          ),
                                          child: Text(
                                            '元/${row.unit}',
                                            style: const TextStyle(
                                              color: salesMuted,
                                            ),
                                          ),
                                        ),
                                        suffixIconConstraints:
                                            const BoxConstraints(),
                                        border: const OutlineInputBorder(),
                                      ),
                                      onChanged: (value) {
                                        if (value.trim().isEmpty) {
                                          prices.remove(row.key);
                                        } else {
                                          prices[row.key] = value.trim();
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const Divider(),
                          const Text(
                            '随款分享报告',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          if (!preview.reports.any(
                            (file) => file.code == selected,
                          ))
                            const Text('暂无附件'),
                          for (final file in preview.reports.where(
                            (file) => file.code == selected,
                          ))
                            CheckboxListTile(
                              title: Text('${file.code} · ${file.name}'),
                              value: reports.contains(file.id),
                              onChanged: (v) => refresh(() {
                                if (v == true) {
                                  reports.add(file.id);
                                } else {
                                  reports.remove(file.id);
                                }
                              }),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
      if (mounted && ok == true) {
        setState(() {
          _prices = prices;
          _reports = reports;
          _key = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = requestFailure(e, '报价资料加载失败，请重试。'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _select(ShareTemplate template, AssortmentPrice price) {
    if (_busy || (_template == template && _price == price)) return;
    setState(() {
      if (_template != template) _reports.clear();
      _prices.clear();
      _template = template;
      _price = price;
      _key = null;
      _error = null;
    });
  }

  Future<void> _publish() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final card = await publishAssortment(
        widget.api,
        widget.token,
        widget.styleIds,
        _key ??= newRequestKey(),
        template: _template,
        customerSheet: _template == ShareTemplate.customer ? _sheet : null,
        price: _price,
      );
      if (mounted) Navigator.pop(context, card);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = requestFailure(error, '分享链接生成失败，请重试。');
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: TabletDialog(
      title: Text(widget.title),
      width: 660,
      content: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .55,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              if (TabletAccess.of(context)?.production == true)
                SegmentedButton<ShareTemplate>(
                  style: salesQuerySegmentStyle.copyWith(
                    minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
                  ),
                  showSelectedIcon: false,
                  segments: [
                    for (final option in ShareTemplate.values)
                      ButtonSegment(value: option, label: Text(option.label)),
                  ],
                  selected: {_template},
                  onSelectionChanged: _busy
                      ? null
                      : (value) =>
                            _select(value.single, AssortmentPrice.hidden),
                ),
              if (_template == ShareTemplate.customer) ...[
                const Text(
                  '展示款号、款名、款图、颜色、尺码、品类和成分。',
                  textAlign: TextAlign.start,
                ),
                AssortmentPricePicker(
                  value: _price,
                  missingPromotions: widget.missingPromotions,
                  onChanged: _busy
                      ? null
                      : (price) => _select(_template, price),
                ),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (TabletAccess.of(context)?.production == true)
                      _choice('生产工序', _processes, (v) => _processes = v),
                    _choice('面料', _fabrics, (v) => _fabrics = v),
                    _choice('辅料', _accessories, (v) => _accessories = v),
                    TabletAction(
                      '修改报价 / 选择报告',
                      onPressed: _busy ? null : _edit,
                    ),
                  ],
                ),
                Text(
                  '已填 ${_prices.length} 项报价 · 已选 ${_reports.length} 份报告。切换价格或模块将清空报价。',
                ),
              ] else
                const Text(
                  '展示款号、款名、款图、颜色和尺码。\n生产资料含针型、工序、纱线、支数、克重、辅料和尺寸表。',
                  textAlign: TextAlign.start,
                ),
              Text(
                '持有链接的人均可在 7 天内查看，请核对接收人。',
                textAlign: TextAlign.start,
                style: TextStyle(
                  color: _template == ShareTemplate.production
                      ? salesWarning
                      : salesMuted,
                ),
              ),
              if (_error case final message?)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    message,
                    style: const TextStyle(color: salesErrorInk),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TabletAction(
          '取消',
          onPressed: _busy ? null : () => Navigator.pop(context),
        ),
        TabletAction(
          _busy ? '生成中…' : '生成链接',
          primary: true,
          onPressed: _busy ? null : _publish,
        ),
      ],
    ),
  );
}

Future<AssortmentShareRead> publishAssortment(
  ErpApi api,
  String token,
  List<int> styleIds,
  String requestKey, {
  CustomerSheet? customerSheet,
  ShareTemplate template = ShareTemplate.customer,
  AssortmentPrice price = AssortmentPrice.hidden,
}) async {
  final customer = template == ShareTemplate.customer;
  final result = await api.documentRequest(
    token,
    ApiPath.assortmentSharesCreate,
    method: 'POST',
    body: AssortmentShareWrite(
      styleIds: styleIds,
      requestKey: requestKey,
      shareTemplate: template,
      customerSheet: customer ? customerSheet : null,
      showPrice: customer && price != AssortmentPrice.hidden,
      usePromotionPrice: customer && price == AssortmentPrice.promotion
          ? true
          : null,
    ).toJson(),
  );
  final card = AssortmentShareRead.fromJson(result);
  if (customer && customerSheet != null && card.sheetConfirmed != true) {
    throw const ApiFailure(409, '服务端未确认客户款单，请检查服务版本。');
  }
  // Older servers only create customer links and omit the template field.
  if (card.shareTemplate != template &&
      !(customer && result['share_template'] == null)) {
    throw const ApiFailure(409, '服务端未确认所选分享模板，请检查服务版本后重试。');
  }
  final url = Uri.tryParse(card.url);
  if (url == null ||
      url.scheme != 'https' ||
      url.host.isEmpty ||
      url.userInfo.isNotEmpty) {
    throw const FormatException('货盘链接无效');
  }
  return card;
}

Future<void> showAssortmentShare(
  BuildContext context,
  AssortmentShareRead card, {
  Future<Uint8List?> Function()? loadThumbnail,
}) => showDialog<void>(
  context: context,
  builder: (_) => SaleToolbarScope(
    compact: false,
    paddedTargets: true,
    child: _AssortmentShare(card, loadThumbnail),
  ),
);

class _AssortmentShare extends StatefulWidget {
  const _AssortmentShare(this.card, this.loadThumbnail);

  final AssortmentShareRead card;
  final Future<Uint8List?> Function()? loadThumbnail;

  @override
  State<_AssortmentShare> createState() => _AssortmentShareState();
}

enum _Action { preview, copy, send, sendImage }

class _AssortmentShareState extends State<_AssortmentShare> {
  _Action? _pending;
  bool get _busy => _pending != null;
  String? _error;
  bool _copied = false;
  Uint8List? _image;
  late final Future<bool> _nativeShare = _checkNativeShare();

  Future<bool> _checkNativeShare() async {
    try {
      return await _channel.invokeMethod<bool>('isAssortmentShareConfigured') ==
          true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> _shareToWechat() async {
    final canSendCard = await _nativeShare;
    if (!mounted) return;
    final thumbnail = await widget.loadThumbnail?.call();
    if (!mounted || ModalRoute.isCurrentOf(context) != true) return;
    if (canSendCard) {
      await _channel.invokeMethod<void>('sendAssortmentLink', {
        'url': widget.card.url,
        'title': widget.card.title,
        'description': widget.card.description,
        'thumbnail': ?thumbnail,
      });
      return;
    }
    // A picture needs separate confirmation. Never send text in place of a card.
    final image = await renderAssortmentImage(
      widget.card,
      thumbnail: thumbnail,
    );
    if (mounted) setState(() => _image = image);
  }

  Future<void> _run(_Action action) async {
    if (_busy) return;
    setState(() {
      _pending = action;
      _copied = false;
      _error = null;
    });
    try {
      switch (action) {
        case _Action.copy:
          await Clipboard.setData(ClipboardData(text: widget.card.url));
          if (mounted) setState(() => _copied = true);
        case _Action.preview:
          await _channel.invokeMethod<void>('openAssortmentPage', {
            'url': widget.card.url,
          });
        case _Action.send:
          await _shareToWechat();
        case _Action.sendImage:
          await _channel.invokeMethod<void>('sendImages', {
            'pages': [_image!],
          });
      }
    } on MissingPluginException {
      if (mounted) setState(() => _error = '当前设备不支持此操作，请用微信扫码。');
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = action == _Action.copy
            ? '复制失败，请重试或用微信扫码。'
            : error.message ?? '无法打开微信，请重试或用手机扫码。';
      });
    } on Exception {
      if (mounted) setState(() => _error = '商品分享准备失败，请重试或用手机扫码。');
    } finally {
      if (mounted) setState(() => _pending = null);
    }
  }

  @override
  Widget build(BuildContext context) => TabletDialog(
    title: Text(
      _image == null
          ? (widget.card.shareTemplate ?? ShareTemplate.customer).label
          : widget.card.shareTemplate == ShareTemplate.production
          ? '分享生产资料图片'
          : '分享商品图片',
    ),
    width: 640,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        _AssortmentPreview(widget.card, _image),
        if (_copied)
          Semantics(liveRegion: true, child: const Text('链接已复制。粘贴到微信可发送普通链接。')),
        if (_error case final error?)
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    ),
    actions: _image != null
        ? [
            TabletAction(
              '返回扫码',
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      _image = null;
                      _error = null;
                    }),
            ),
            TabletAction(
              '发送图片到微信',
              primary: true,
              onPressed: _busy ? null : () => _run(_Action.sendImage),
            ),
          ]
        : [
            TabletAction(
              '关闭',
              onPressed: _busy ? null : () => Navigator.pop(context),
            ),
            TabletAction(
              '预览网页',
              onPressed: _busy ? null : () => _run(_Action.preview),
            ),
            TabletAction(
              '复制链接',
              onPressed: _busy ? null : () => _run(_Action.copy),
            ),
            TabletAction(
              _pending == _Action.send ? '准备中…' : '分享到微信',
              primary: true,
              onPressed: _busy ? null : () => _run(_Action.send),
            ),
          ],
  );
}

class _AssortmentPreview extends StatelessWidget {
  const _AssortmentPreview(this.card, this.image);

  final AssortmentShareRead card;
  final Uint8List? image;

  @override
  Widget build(BuildContext context) {
    final production = card.shareTemplate == ShareTemplate.production;
    final preview = image != null
        ? Image.memory(
            image!,
            width: 208,
            height: (MediaQuery.sizeOf(context).height * .42).clamp(180, 300),
            fit: BoxFit.contain,
            semanticLabel: production ? '带二维码的生产资料图片预览' : '带二维码的商品图片预览',
          )
        : QrImageView(
            data: card.url,
            semanticsLabel: production ? '微信扫码打开生产资料' : '微信扫码打开商品页',
            size: 208,
            padding: const EdgeInsets.all(20),
            backgroundColor: salesPaper,
            errorCorrectionLevel: QrErrorCorrectLevel.M,
            errorStateBuilder: (_, _) => const Center(
              child: Text('二维码生成失败，请复制链接。', textAlign: TextAlign.center),
            ),
          );
    final details = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(card.title, style: salesWorkbenchTitleStyle),
        Text(card.description),
        const Divider(height: 8, color: salesLine),
        if (image == null) ...[
          Text(production ? '用手机微信扫码打开生产资料' : '用手机微信扫码打开商品页'),
          const Text('点右上角「…」，选择「发送给朋友」'),
        ] else ...[
          const Text('此版本尚未开通微信卡片直发。要发卡片，请返回扫码。'),
          Text(production ? '发送图片后，长按识别二维码可查看生产资料。' : '发送图片后，客户可长按识别二维码查看商品。'),
        ],
        Text(
          assortmentExpiryText(card) ?? '链接有效期为 7 天',
          style: const TextStyle(color: salesMuted),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < 480
          ? Column(mainAxisSize: MainAxisSize.min, children: [preview, details])
          : Row(
              spacing: 12,
              children: [
                preview,
                Expanded(child: details),
              ],
            ),
    );
  }
}
