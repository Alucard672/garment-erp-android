import 'display_decimal.dart';
import 'tablet_access.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart' as td;

import 'api.dart';
import 'customer_price_directory.dart';
import 'generated/api_schema.dart';
import 'record_pages.dart';
import 'product_assortment.dart';
import 'style_work_requirements.dart';
import 'report_preview.dart';
import 'sales_theme.dart';
import 'stock_list.dart';
import 'style_sales.dart';
import 'style_sales_editor.dart';
import 'sales_amount.dart';
import 'tablet_filter_panel.dart';

class StylePhoto extends StatefulWidget {
  const StylePhoto({
    super.key,
    required this.api,
    required this.token,
    required this.id,
    required this.label,
    this.kind = 'style_image',
    this.imageId,
    this.available,
    this.size = 48,
    this.thumbnail = false,
    this.expandable = true,
  });

  final ErpApi api;
  final String token;
  final int id;
  final String label;
  final String kind;
  final String? imageId;
  final bool? available;
  final double size;
  final bool expandable;
  final bool thumbnail;

  @override
  State<StylePhoto> createState() => _StylePhotoState();
}

class _StylePhotoState extends State<StylePhoto> {
  Future<Uint8List?>? _photo;
  bool get _isThumbnail => widget.thumbnail || widget.size <= 48;

  @override
  void didUpdateWidget(StylePhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.id != oldWidget.id ||
        widget.api != oldWidget.api ||
        widget.token != oldWidget.token ||
        widget.kind != oldWidget.kind ||
        widget.imageId != oldWidget.imageId ||
        widget.size != oldWidget.size ||
        widget.thumbnail != oldWidget.thumbnail ||
        widget.available != oldWidget.available) {
      _photo = null;
    }
  }

  void _showImage() {
    final photo = widget;
    final label = photo.label;
    Future<Uint8List?>? original;
    Future<Uint8List?> loadOriginal() => photo.api.styleImage(
      photo.token,
      photo.id,
      kind: photo.kind,
      imageId: photo.imageId,
    );
    showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: salesCanvas,
        child: SafeArea(
          child: Column(
            children: [
              AppBar(
                automaticallyImplyLeading: false,
                title: Text(label),
                actions: [
                  TabletCloseButton(
                    tooltip: '关闭大图',
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: StatefulBuilder(
                    builder: (context, update) => FutureBuilder<Uint8List?>(
                      future: original ??= loadOriginal(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(child: td.TLoading());
                        }
                        final bytes = snapshot.data;
                        if (snapshot.hasError) {
                          return Center(
                            child: TextButton.icon(
                              onPressed: () => update(() => original = null),
                              icon: const Icon(Icons.refresh),
                              label: const Text('原图加载失败，点击重试'),
                            ),
                          );
                        }
                        if (bytes == null) {
                          return const Center(child: Text('暂无图片。'));
                        }
                        return InteractiveViewer(
                          maxScale: 5,
                          child: Center(
                            child: Image(
                              image: ResizeImage(
                                MemoryImage(bytes),
                                width: 2048,
                                height: 2048,
                                policy: ResizeImagePolicy.fit,
                              ),
                              fit: BoxFit.contain,
                              semanticLabel: label,
                              errorBuilder: (_, _, _) => const Text('图片加载失败。'),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: widget.available == false
        ? null
        : _photo ??= widget.api.styleImage(
            widget.token,
            widget.id,
            kind: widget.kind,
            imageId: widget.imageId,
            thumbnail: _isThumbnail,
          ),
    builder: (context, snapshot) {
      final bytes = snapshot.connectionState == ConnectionState.done
          ? snapshot.data
          : null;
      return SizedBox.square(
        dimension: widget.size,
        child: Material(
          color: salesTint,
          borderRadius: BorderRadius.circular(7),
          clipBehavior: Clip.antiAlias,
          child: bytes == null
              ? Tooltip(
                  message: switch (snapshot.connectionState) {
                    ConnectionState.waiting => '图片加载中',
                    _ => snapshot.hasError ? '点击重试 ${widget.label}' : '暂无图片',
                  },
                  child: snapshot.hasError
                      ? InkWell(
                          onTap: () => setState(() => _photo = null),
                          child: const Icon(Icons.refresh, color: salesMuted),
                        )
                      : widget.size <= 48
                      ? const Icon(Icons.image_outlined, color: salesMuted)
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.image_outlined, color: salesMuted),
                            const SizedBox(height: 6),
                            Text(
                              snapshot.connectionState ==
                                      ConnectionState.waiting
                                  ? '正在加载款式图…'
                                  : '暂无款式图',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: salesMuted),
                            ),
                          ],
                        ),
                )
              : InkWell(
                  onTap: widget.expandable ? _showImage : null,
                  child: Tooltip(
                    message: widget.expandable
                        ? '放大 ${widget.label}'
                        : widget.label,
                    child: Image.memory(
                      bytes,
                      fit: BoxFit.contain,
                      semanticLabel: widget.label,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.broken_image_outlined,
                        color: salesMuted,
                      ),
                    ),
                  ),
                ),
        ),
      );
    },
  );
}

Future<void> showStyleDetails(
  BuildContext context,
  ErpApi api,
  String token, {
  required int id,
  required String code,
  bool? hasImage,
  ValueChanged<StyleDetail>? onUpdated,
}) {
  return showRecordDetail(
    context,
    title: '款式 $code',
    maxWidth: 960,
    scrollBody: false,
    child: _StyleDetails(
      api: api,
      token: token,
      id: id,
      hasImage: hasImage,
      onUpdated: onUpdated,
    ),
  );
}

class _StyleDetails extends StatefulWidget {
  const _StyleDetails({
    required this.api,
    required this.token,
    required this.id,
    this.hasImage,
    this.onUpdated,
  });

  final ErpApi api;
  final String token;
  final int id;
  final bool? hasImage;
  final ValueChanged<StyleDetail>? onUpdated;

  @override
  State<_StyleDetails> createState() => _StyleDetailsState();
}

class _StyleDetailsState extends State<_StyleDetails> {
  late Future<StyleDetail> _request = _loadStyle();
  int _tab = 0;
  bool _openedWork = false;
  static const _workTab = 5;

  Future<StyleDetail> _loadStyle() => widget.api.style(widget.token, widget.id);

  Future<void> _shareStyle(StyleDetail style) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final card = await prepareAssortmentShare(
        context,
        api: widget.api,
        token: widget.token,
        styleIds: [style.id],
        title: '分享 ${style.code}',
        missingPromotions: style.hasPromotion ? 0 : 1,
      );
      if (!mounted || card == null) return;
      await showAssortmentShare(
        context,
        card,
        loadThumbnail: () => widget.api.assortmentThumbnail(card.url, 0),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  bool _sharing = false;

  @override
  Widget build(BuildContext context) => FutureBuilder<StyleDetail>(
    future: _request,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(requestFailure(snapshot.error!, '款式加载失败。')),
              const SizedBox(height: 12),
              TabletAction(
                '重试',
                onPressed: () => setState(() {
                  _request = _loadStyle();
                }),
              ),
            ],
          ),
        );
      }

      final style = snapshot.data;
      if (style == null) {
        return const Center(child: td.TLoading());
      }
      final access = TabletAccess.of(context);
      final tabs = <int, String>{
        0: '基础资料',
        1: '颜色尺码',
        2: '尺寸表',
        3: '洗护与标签',
        if (access?.production == true) 4: '工序与工艺',
        if (access?.workRequirements == true) _workTab: '生产要求',
        6: '附件',
      };
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: salesPaper,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Expanded(
                    child: SalesTabs(
                      labels: tabs.values.toList(),
                      selected: tabs.keys.toList().indexOf(_tab),
                      onSelect: (index) {
                        final tab = tabs.keys.elementAt(index);
                        FocusScope.of(context).unfocus();
                        setState(() {
                          _tab = tab;
                          if (tab == _workTab) _openedWork = true;
                        });
                      },
                    ),
                  ),
                  TabletAction(
                    '分享商品',
                    icon: Icons.share_outlined,
                    onPressed: _sharing ? null : () => _shareStyle(style),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (_tab == 6)
                  _Reports(api: widget.api, token: widget.token, id: style.id)
                else if (_tab != _workTab)
                  ListView(
                    key: PageStorageKey(('style', style.id, _tab)),
                    padding: const EdgeInsets.all(12),
                    children: switch (_tab) {
                      0 => _overview(style),
                      1 => [
                        _skuTable(
                          style,
                          (sku) => showSkuMovements(
                            context,
                            api: widget.api,
                            token: widget.token,
                            title: '${style.code} · ${sku.color} / ${sku.size}',
                            skuId: sku.id,
                          ),
                        ),
                      ],
                      2 => styleMeasurementTables(style.specification),
                      3 => _careDetails(style),
                      4 => _processDetails(style.specification?.profile),
                      _ => const [],
                    },
                  ),
                // Load only on first visit. Keep unsaved text and in-flight saves when checking other tabs.
                if (_openedWork && access?.workRequirements == true)
                  Offstage(
                    offstage: _tab != _workTab,
                    child: ListView(
                      key: PageStorageKey(('style', style.id, _workTab)),
                      primary: false,
                      padding: const EdgeInsets.all(12),
                      children: [
                        StyleWorkRequirements(
                          api: widget.api,
                          token: widget.token,
                          styleId: style.id,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    },
  );

  List<Widget> _overview(StyleDetail style) {
    final spec = style.specification;
    final profile = spec?.profile;
    final attributes = {
      for (final entry in profile?.attributes ?? const <AttributeRead>[])
        entry.attribute: entry.label,
    };
    final personnel = {
      for (final person in profile?.personnel ?? const <PersonnelRead>[])
        person.role: person.name,
    };
    final phase = StyleSaleState.read(style.saleStatus, style.isNew);
    final weight = _nonEmpty(profile?.pieceWeightGrams);
    final baseSize = _nonEmpty(profile?.weightBaseSize);
    final photos = _StylePhotos(
      api: widget.api,
      token: widget.token,
      id: style.id,
      code: style.code,
      available: spec?.hasStyleImage ?? style.hasStyleImage ?? widget.hasImage,
      ids: spec?.styleImageIds ?? const [],
    );
    final summary = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Row(
          children: [
            Expanded(child: Text(style.name, style: salesWorkbenchTitleStyle)),
            TabletAction(
              '客户约定价',
              icon: Icons.price_change_outlined,
              onPressed: _sharing
                  ? null
                  : () => openCustomerPrices(
                      context,
                      widget.api,
                      widget.token,
                      style: style,
                    ),
            ),
            if (style.mayEditSales == true && style.salesVersion != null)
              TabletAction(
                '销售设置',
                icon: Icons.edit_outlined,
                onPressed: _sharing ? null : () => _editSales(style),
              ),
          ],
        ),
        SalesPanel(
          color: style.active == false ? salesDisabledRow : salesSummarySurface,
          padding: const EdgeInsets.all(12),
          child: _Fields([
            (
              '启用状态',
              switch (style.active) {
                true => '启用',
                false => '停用',
                null => null,
              },
            ),
            ('销售状态', phase?.label),
            ('销售价', formatSaleMoney(salesCents(style.salePrice))),
            ('特价', formatSaleMoney(salesCents(style.promotionPrice))),
          ], columns: 4),
        ),
        SalesPanel(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              _Fields([
                (
                  '款式分类',
                  switch (style.styleKind) {
                    'basic' => '基础款',
                    'design' => '设计款',
                    _ => '待补充',
                  },
                ),
                ('品类', _nonEmpty(style.category) ?? attributes['category']),
                ('成分', style.composition),
                ('季节', attributes['season']),
                ('年份', profile?.year?.toString()),
                ('针型', attributes['gauge']),
                (
                  '单件克重',
                  weight == null
                      ? null
                      : '${_grams(weight)} 克${baseSize == null ? '' : '（$baseSize）'}',
                ),
                ('洗水工艺', profile?.washProcess),
                ('上架日期', profile?.launchDate),
              ], columns: 4),
              if (_nonEmpty(profile?.precautions) case final precautions?)
                _Fields([('注意事项', precautions)], columns: 1),
            ],
          ),
        ),
      ],
    );
    return [
      LayoutBuilder(
        builder: (context, constraints) {
          final scale =
              MediaQuery.textScalerOf(context).scale(TabletUi.body) /
              TabletUi.body;
          if (constraints.maxWidth < 560 * scale) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                Center(child: SizedBox(width: 208, child: photos)),
                summary,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 14,
            children: [
              SizedBox(
                width: (constraints.maxWidth * .275).clamp(160.0, 252.0),
                child: photos,
              ),
              Expanded(child: summary),
            ],
          );
        },
      ),
      _section(
        '颜色与尺码',
        SalesPanel(
          padding: const EdgeInsets.all(12),
          child: _Fields([
            ('颜色组', style.skus.map((sku) => sku.color).toSet().join('、')),
            ('尺码组', style.skus.map((sku) => sku.size).toSet().join('、')),
          ], columns: 2),
        ),
      ),
      _section(
        '商品档案',
        SalesPanel(
          padding: const EdgeInsets.all(12),
          child: _Fields([
            ('品牌', attributes['brand']),
            ('波段', attributes['wave']),
            ('等级', attributes['grade']),
            (
              '针型类别',
              switch (profile?.seamType) {
                'seamed' => '有缝',
                'seamless' => '无缝',
                _ => null,
              },
            ),
            ('缝盘（套口针型）', profile?.linkingGauge),
            if (profile?.sizeWeights?.isNotEmpty == true)
              (
                '各尺码克重',
                profile!.sizeWeights!
                    .map((row) => '${row.size} · ${_grams(row.grams)} 克')
                    .join('、'),
              ),
            ('备注', profile?.remark),
          ]),
        ),
      ),
      _section(
        '人员信息',
        SalesPanel(
          padding: const EdgeInsets.all(12),
          child: _Fields([
            ('设计师', personnel['designer']),
            ('设计助理', personnel['design_assistant']),
            ('制版师', personnel['pattern_maker']),
            ('工艺师', personnel['technician']),
          ]),
        ),
      ),
    ];
  }

  Future<void> _editSales(StyleDetail style) async {
    final next = await editStyleSales(context, widget.api, widget.token, style);
    if (!mounted || next == null) return;
    setState(() {
      _request = Future.value(next);
    });
    widget.onUpdated?.call(next);
  }

  List<Widget> _processDetails(ProfileRead? profile) {
    final route = profile?.processRoute;
    return [
      facts([
        if (route != null && route.flowName.isNotEmpty)
          ('来源工序流', route.flowName),
        (
          '工序顺序',
          route == null || route.steps.isEmpty
              ? '尚未设置工序'
              : route.steps
                    .map((step) => '${step.code} · ${step.name}')
                    .join(' → '),
        ),
        ('制作要求', profile?.processInstructions ?? ''),
      ]),
    ];
  }

  List<Widget> _careDetails(StyleDetail style) {
    final spec = style.specification;
    final profile = spec?.profile;
    final care = spec?.careLabel;
    return [
      if (spec?.hasCareImage == true) ...[
        Align(
          alignment: Alignment.centerLeft,
          child: StylePhoto(
            api: widget.api,
            token: widget.token,
            id: style.id,
            kind: 'care_image',
            label: '${style.code} 洗水唛图',
            size: 196,
          ),
        ),
        const SizedBox(height: 12),
      ],
      facts([
        ('模板', care?.templateName ?? ''),
        ('洗涤方式', care?.care ?? ''),
        ('执行标准', care?.executionStandard ?? ''),
        ('安全类别', care?.safetyCategory ?? ''),
        ('安全技术类别', care?.safetyTechnicalCategory ?? ''),
        ('纱线成分', care?.fabricComposition ?? ''),
        ('里料成分', care?.liningComposition ?? ''),
        ('填充物', care?.filling ?? ''),
        ('纤维成分', care?.composition ?? ''),
        ('洗水标', care?.washMarks?.join('、') ?? ''),
        ('其他标注', care?.remark ?? ''),
        ('洗水工艺', profile?.washProcess ?? ''),
      ]),
    ];
  }
}

class _StylePhotos extends StatefulWidget {
  const _StylePhotos({
    required this.api,
    required this.token,
    required this.id,
    required this.code,
    required this.available,
    required this.ids,
  });
  final ErpApi api;
  final String token, code;
  final int id;
  final bool? available;
  final List<String> ids;

  @override
  State<_StylePhotos> createState() => _StylePhotosState();
}

class _StylePhotosState extends State<_StylePhotos> {
  int _index = 0;

  StylePhoto _photo(String? imageId, double size, {bool preview = false}) =>
      StylePhoto(
        key: ValueKey((imageId, preview)),
        api: widget.api,
        token: widget.token,
        id: widget.id,
        imageId: imageId,
        label: '${widget.code} 款式图',
        available: imageId == null ? widget.available : true,
        size: size,
        expandable: !preview,
        thumbnail: preview,
      );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final ids = widget.ids;
      final selected = ids.elementAtOrNull(_index) ?? ids.firstOrNull;
      return Column(
        spacing: 8,
        children: [
          _photo(selected, box.maxWidth),
          if (ids.length > 1)
            SizedBox(
              height: 50,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: ids.length,
                separatorBuilder: (_, _) => const SizedBox(width: 5),
                itemBuilder: (context, index) => Semantics(
                  selected: selected == ids[index],
                  label: '第 ${index + 1} 张款式图',
                  button: true,
                  child: InkWell(
                    onTap: () => setState(() => _index = index),
                    child: Container(
                      width: 50,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(salesPanelRadius),
                        border: Border.all(
                          color: selected == ids[index]
                              ? salesPrimary
                              : salesLine,
                          width: 2,
                        ),
                      ),
                      child: _photo(ids[index], 46, preview: true),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _Fields extends StatelessWidget {
  const _Fields(this.entries, {this.columns = 3});
  final int columns;

  final List<(String, String?)> entries;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const spacing = 16.0;
      final width = constraints.maxWidth;
      final scale =
          MediaQuery.textScalerOf(context).scale(TabletUi.body) / TabletUi.body;
      final count = ((width + spacing) / (116 * scale)).floor().clamp(
        1,
        columns,
      );
      final fieldWidth = (width - (count - 1) * spacing) / count;
      return Wrap(
        spacing: spacing,
        runSpacing: 12,
        children: [
          for (final (label, value) in entries)
            SizedBox(
              width: fieldWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: TabletUi.tableText,
                      color: salesMuted,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _nonEmpty(value) ?? '—',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

String _grams(String value) => displayDecimal(value);

String? _nonEmpty(String? value) =>
    value?.trim().isNotEmpty == true ? value : null;

Widget _skuTable(StyleDetail style, ValueChanged<Sku> onOpen) {
  if (style.skus.isEmpty) return _empty('暂无颜色尺码。');
  return SalesPanel(
    child: SalesGrid(
      columns: const [
        (title: '颜色', width: 130),
        (title: '尺码', width: 90),
        (title: '批发单价', width: 110),
        (title: '操作', width: 100),
      ],
      alignEnd: const {2},
      rows: [
        for (final sku in style.skus)
          [
            for (final (i, value) in [
              sku.color,
              sku.size,
              sku.wholesalePrice == null ? '—' : '¥${displayDecimal(sku.wholesalePrice)}',
            ].indexed)
              InkWell(
                onTap: () => onOpen(sku),
                child: Container(
                  alignment: i == 2
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  constraints: const BoxConstraints(minHeight: 40),
                  child: Text(value),
                ),
              ),
            SalesRecordAction(label: '库存流水', onPressed: () => onOpen(sku)),
          ],
      ],
    ),
  );
}

List<Widget> styleMeasurementTables(StyleSpecificationRead? spec) {
  final tables = styleMeasurementData(spec);
  if (tables.isEmpty) return [_empty('暂无尺寸资料。')];
  return [for (final table in tables) styleMeasurementTable(table)];
}

List<OrderMeasurementTable> styleMeasurementData(StyleSpecificationRead? spec) {
  final sizes = spec?.sizeTable ?? [];
  final measurements = spec?.measurements ?? [];
  final options = spec?.sizeOptions;
  final unit = options?.unit ?? 'cm';
  final template = options?.templateName ?? '';
  return [
    if (sizes.isNotEmpty)
      _sizeTableData(
        sizes,
        options?.columns,
        template.isEmpty ? '尺寸表（$unit）' : '尺寸表（$unit） · $template',
      ),
    if (measurements.isNotEmpty)
      OrderMeasurementTable(
        title: sizes.isEmpty ? '尺寸表（cm）' : '原尺寸记录（cm）',
        headings: const ['尺码', '测量部位', '标准尺寸', '允许偏差 ±'],
        editableColumns: const [2, 3],
        rows: [
          for (final row in measurements)
            _measurementRow([row.size, row.point, row.value, row.tolerance]),
        ],
      ),
  ];
}

OrderMeasurementRow _measurementRow(List<String?> values) =>
    OrderMeasurementRow(
      values: [for (final value in values) value ?? ''],
      edits: const [],
    );

OrderMeasurementTable _sizeTableData(
  List<SizeRowRead> rows,
  List<String>? settings,
  String title,
) {
  final sizes = {
    for (final row in rows)
      for (final cell in row.values) cell.sizeId: cell.size,
  };
  final columns =
      settings?.toSet() ??
      {
        'method',
        'grade_delta',
        'before_wash',
        'after_wash',
        'tolerance',
        if (rows.any((row) => row.patternSize != null)) 'pattern_size',
        if (rows.any((row) => row.sampleSize != null)) 'sample_size',
      };
  final headings = <(String, double)>[
    ('测量部位', 100),
    if (columns.contains('method')) ('测量方法', 120),
    if (columns.contains('grade_delta')) ('档差', 65),
    if (columns.contains('pattern_size')) ('纸样尺寸', 80),
    if (columns.contains('sample_size')) ('样版值', 73),
    if (columns.contains('before_wash'))
      for (final size in sizes.values) ('$size 洗水前', 89),
    if (columns.contains('after_wash'))
      for (final size in sizes.values) ('$size 洗水后', 89),
    if (columns.contains('tolerance')) ('公差', 68),
  ];
  return OrderMeasurementTable(
    title: title,
    headings: [for (final (title, _) in headings) title],
    rows: rows.map((row) {
      final cells = {for (final cell in row.values) cell.sizeId: cell};
      return _measurementRow([
        row.point,
        if (columns.contains('method')) row.method,
        if (columns.contains('grade_delta')) row.gradeDelta,
        if (columns.contains('pattern_size')) row.patternSize,
        if (columns.contains('sample_size')) row.sampleSize,
        if (columns.contains('before_wash'))
          for (final id in sizes.keys) cells[id]?.beforeWash,
        if (columns.contains('after_wash'))
          for (final id in sizes.keys) cells[id]?.afterWash,
        if (columns.contains('tolerance')) row.tolerance,
      ]);
    }).toList(),
    editableColumns: [
      for (var i = columns.contains('method') ? 2 : 1; i < headings.length; i++)
        i,
    ],
  );
}

Widget styleMeasurementTable(
  OrderMeasurementTable table, {
  Widget Function(int row, int column)? editableCell,
  Widget Function(int row)? rowAction,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 8),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 6,
    children: [
      Text(table.title, style: const TextStyle(color: salesMuted)),
      _table(
        [
          for (final title in table.headings)
            (
              title,
              switch (title) {
                '测量方法' => 120,
                '测量部位' => 100,
                '尺码' || '公差' => 70,
                _ => 92,
              },
            ),
        ],
        [for (final row in table.rows) row.values],
        numeric: table.editableColumns.toSet(),
        rowAction: rowAction,
        editableCell: editableCell,
      ),
    ],
  ),
);

Widget _table(
  List<(String, double)> headings,
  List<List<String?>> rows, {
  Set<int> numeric = const {},
  Widget Function(int)? rowAction,
  Widget Function(int row, int column)? editableCell,
}) => SalesPanel(
  child: SalesGrid(
    compact: rowAction != null || editableCell != null,
    columns: [
      for (final (title, width) in headings) (title: title, width: width),
      if (rowAction != null) (title: '操作', width: 72),
    ],
    alignEnd: numeric,
    rows: [
      for (final (rowIndex, row) in rows.indexed)
        [
          for (final (index, value) in row.indexed)
            if (editableCell != null && numeric.contains(index))
              editableCell(rowIndex, index)
            else
              Text(
                value?.isNotEmpty == true
                    ? (numeric.contains(index) ? displayDecimal(value) : value!)
                    : '—',
                style: numeric.contains(index)
                    ? const TextStyle(
                        fontFeatures: [FontFeature.tabularFigures()],
                      )
                    : null,
              ),
          if (rowAction != null) rowAction(rowIndex),
        ],
    ],
  ),
);

Widget _section(String title, Widget content) => Padding(
  padding: const EdgeInsets.only(top: 16),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: TabletUi.title,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 8),
      content,
    ],
  ),
);

Widget _empty(String message) => SalesPanel(
  padding: const EdgeInsets.all(12),
  child: Text(message, style: const TextStyle(color: salesMuted)),
);

class _Reports extends StatefulWidget {
  const _Reports({required this.api, required this.token, required this.id});
  final ErpApi api;
  final String token;
  final int id;
  @override
  State<_Reports> createState() => _ReportsState();
}

class _ReportsState extends State<_Reports> {
  late Future<Map<String, dynamic>> future = load();
  Future<Map<String, dynamic>> load() =>
      widget.api.documentRequest(widget.token, ApiPath.styleReports(widget.id));
  int? selected;
  int? opening;
  String? error;

  Future<void> open(ReportRead file) async {
    setState(() {
      opening = file.id;
      error = null;
    });
    try {
      final bytes = await widget.api.reportContent(widget.token, file.id);
      if (!mounted) return;
      await const MethodChannel(
        'garment_erp/document_share',
      ).invokeMethod<void>('viewReport', {'data': bytes, 'mime': file.mime});
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is PlatformException
              ? '请安装支持该文档的阅读器。'
              : requestFailure(e, '打开附件失败，请重试。'),
        );
      }
    } finally {
      if (mounted) setState(() => opening = null);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: future,
    builder: (context, state) {
      if (state.hasError) {
        return TextButton(
          onPressed: () => setState(() => future = load()),
          child: const Text('附件加载失败，点击重试'),
        );
      }
      if (!state.hasData) return const Center(child: td.TLoading());
      final files = ReportList.fromJson(state.requireData).reports;
      if (files.isEmpty) return _empty('暂无附件。');
      final file = files.firstWhere(
        (f) => f.id == selected,
        orElse: () => files.firstWhere(canPreview, orElse: () => files.first),
      );
      return Column(
        children: [
          Material(
            color: salesPaper,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  const Icon(Icons.description_outlined, color: salesMuted),
                  const SizedBox(width: 10),
                  Expanded(
                    child: files.length == 1
                        ? Text(file.name, overflow: TextOverflow.ellipsis)
                        : DropdownButton<int>(
                            isExpanded: true,
                            underline: const SizedBox.shrink(),
                            value: file.id,
                            items: [
                              for (final f in files)
                                DropdownMenuItem(
                                  value: f.id,
                                  child: Text(
                                    f.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: opening != null
                                ? null
                                : (v) => setState(() {
                                    selected = v;
                                    error = null;
                                  }),
                          ),
                  ),
                  if (!file.mime.startsWith('image/'))
                    TextButton.icon(
                      icon: const Icon(Icons.open_in_new),
                      onPressed: opening == null ? () => open(file) : null,
                      label: Text(opening == null ? '其他应用打开' : '打开中…'),
                    ),
                ],
              ),
            ),
          ),
          if (error != null)
            Text(error!, style: const TextStyle(color: salesErrorInk)),
          Expanded(
            child: canPreview(file)
                ? ReportPreview(
                    key: ValueKey(file.id),
                    file: file,
                    load: () => widget.api.reportContent(widget.token, file.id),
                  )
                : const Center(child: Text('请使用右上角的「其他应用打开」查看此文档。')),
          ),
        ],
      );
    },
  );
}
