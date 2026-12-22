import 'package:flutter/material.dart';

import '../foundation/sales_theme.dart';

/// The gallery host supplies scrolling and the page title.
class GalleryFoundations extends StatelessWidget {
  const GalleryFoundations({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final input = theme.inputDecorationTheme;
    final disabledFill = WidgetStateProperty.resolveAs<Color?>(
      input.fillColor,
      {WidgetState.disabled},
    );
    final dialogShape = theme.dialogTheme.shape;
    final dialogRadius = dialogShape is RoundedRectangleBorder
        ? dialogShape.borderRadius.resolve(Directionality.of(context)).topLeft.x
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        _section(
          context,
          '品牌与文字',
          _palette([
            ('主操作', theme.colorScheme.primary),
            ('按下', salesPrimaryPressed),
            ('选中底色', salesPrimaryLight),
            ('主操作反白', theme.colorScheme.onPrimary),
            ('主要文字', salesInk),
            ('辅助文字', salesMuted),
            ('占位文字', salesPlaceholder),
            (
              '文本选区',
              theme.textSelectionTheme.selectionColor ?? salesPrimaryLight,
            ),
          ]),
        ),
        _section(
          context,
          '页面、表格与导航',
          _palette([
            ('页面背景', theme.scaffoldBackgroundColor),
            ('面板', salesPaper),
            ('表头', salesTableHeader),
            ('隔行底色', salesTableAlternate),
            ('分隔线', salesLine),
            ('强边界', salesLineStrong),
            (
              '输入轮廓',
              input.enabledBorder?.borderSide.color ?? salesInputOutline,
            ),
            ('输入焦点', input.focusedBorder?.borderSide.color ?? salesPrimary),
            ('禁用底色', disabledFill ?? salesCanvas),
            ('侧栏', salesRail),
            ('侧栏文字', salesRailForeground),
            ('选中菜单', salesRailSelection),
            ('表头文字', salesRailText),
          ]),
        ),
        _section(
          context,
          '反馈与业务状态',
          _palette([
            ('成功', salesSuccess),
            ('成功底色', salesSuccessLight),
            ('提示', SalesDocumentStatus.partial.ink),
            ('橙色提醒', salesOrange),
            ('提醒底色', salesOrangeLight),
            ('警告', salesWarning),
            ('警告底色', salesWarningSurface),
            ('错误', theme.colorScheme.error),
            ('入库文字', salesIncomingInk),
            ('入库底色', salesIncomingSurface),
            ('出库文字', salesOutgoingInk),
            ('出库底色', salesOutgoingSurface),
            ('编辑标题', salesEditHeader),
            ('编辑底色', salesEditTint),
            for (final status in SalesDocumentStatus.values) ...[
              ('${status.label}文字', status.ink),
              ('${status.label}底色', status.surface),
            ],
          ]),
        ),
        _section(
          context,
          '交货日期',
          _palette([
            ('普通订货文字', DispatchDueColors.regularInk),
            ('普通订货底色', DispatchDueColors.regularSurface),
            ('已逾期', DispatchDueColors.overdue),
            ('距交期 0–3 天', DispatchDueColors.withinThreeDays),
            ('距交期 4–6 天', DispatchDueColors.fourToSixDays),
            ('距交期 7–9 天', DispatchDueColors.sevenToNineDays),
            ('距交期 10 天及以上', DispatchDueColors.tenDaysOrMore),
          ]),
        ),
        _section(
          context,
          '字级与数字',
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text(
                '字体 · ${text.bodyMedium?.fontFamily ?? DefaultTextStyle.of(context).style.fontFamily ?? '系统默认'}',
              ),
              for (final (label, sample, style)
                  in <(String, String, TextStyle)>[
                    (
                      '经营首页主指标',
                      '128',
                      text.titleMedium!.copyWith(
                        fontSize: TabletUi.metric,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    ('页面标题', '销售开单', text.titleMedium!),
                    ('分组标题', '收款明细', text.titleSmall!),
                    ('正文与输入值', '靛青／A0001／¥1,208.50／−2', text.bodyMedium!),
                    ('按钮文字', '加入配货列表', text.labelLarge!),
                    ('表头', '商品与规格', salesTableHeadingStyle),
                    ('明细正文', '靛青 · A0001 · M', salesTableCellStyle),
                    (
                      '辅助标签',
                      '交货日期',
                      text.bodySmall!.copyWith(
                        fontSize: TabletUi.caption,
                        color: salesMuted,
                      ),
                    ),
                  ])
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$label · ${style.fontSize?.round()}sp',
                      style: text.bodySmall?.copyWith(color: salesMuted),
                    ),
                    Text(sample, style: style),
                  ],
                ),
              const Divider(),
              const Text('金额 · 等宽数字右对齐', style: salesTableHeadingStyle),
              for (final amount in ['¥1,111.11', '¥8,888.88', '−¥208.50'])
                Text(
                  amount,
                  textAlign: TextAlign.end,
                  style: salesTableCellStyle,
                ),
            ],
          ),
        ),
        _section(
          context,
          '间距',
          _Samples(
            children: [
              for (final (label, value) in const [
                ('表间', 4.0),
                ('组内', 8.0),
                ('面板', 12.0),
                ('模块', 16.0),
                ('宽页边距', 24.0),
              ])
                _sample(
                  label,
                  '${value.toInt()} dp',
                  SizedBox(
                    width: 36,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: value,
                        height: 8,
                        color: salesPrimary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        _section(
          context,
          '圆角',
          _Samples(
            children: [
              for (final (label, radius) in [
                ('表格交叉', 0.0),
                ('状态框', 4.0),
                ('输入与按钮', salesControlRadius),
                ('面板', salesPanelRadius),
                if (dialogRadius != null) ('主题弹窗', dialogRadius),
              ])
                _sample(
                  label,
                  '${radius.round()} dp',
                  _swatch(salesPrimaryLight, radius: radius),
                ),
            ],
          ),
        ),
        _section(
          context,
          '常用图标',
          _Samples(
            children: [
              for (final (label, icon, size) in const [
                ('查询', Icons.search, 16.0),
                ('筛选', Icons.tune, 16.0),
                ('选择日期', Icons.event_outlined, 16.0),
                ('冻结客户列', Icons.push_pin_outlined, 16.0),
                ('已修改', Icons.edit_outlined, 15.0),
                ('已确认分享', Icons.share_outlined, 15.0),
                ('货品管理', Icons.checkroom_outlined, 20.0),
                ('往来管理', Icons.people_outline, 20.0),
                ('销售订货', Icons.assignment_outlined, 20.0),
                ('销售开单', Icons.receipt_long_outlined, 20.0),
                ('退货管理', Icons.assignment_return_outlined, 20.0),
                ('系统设置', Icons.settings_outlined, 20.0),
              ])
                _sample(
                  label,
                  '${size.toInt()} dp',
                  SizedBox(
                    width: 32,
                    child: Icon(icon, size: size, color: salesRailText),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _section(BuildContext context, String title, Widget content) =>
      SalesPanel(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: Theme.of(context).textTheme.titleSmall),
            ),
            content,
          ],
        ),
      );

  Widget _palette(List<(String, Color)> entries) => _Samples(
    children: [
      for (final (label, color) in entries)
        _sample(
          label,
          '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}',
          _swatch(color),
        ),
    ],
  );

  Widget _swatch(Color color, {double radius = 4}) => Container(
    width: 32,
    height: 28,
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: salesLineStrong),
      borderRadius: BorderRadius.circular(radius),
    ),
  );

  Widget _sample(String label, String value, Widget preview) => Row(
    children: [
      ExcludeSemantics(child: preview),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label),
            Text(value, style: salesTableCellStyle.copyWith(color: salesMuted)),
          ],
        ),
      ),
    ],
  );
}

class _Samples extends StatelessWidget {
  const _Samples({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 12.0;
      final min =
          MediaQuery.textScalerOf(context).scale(TabletUi.body) * 9 + 48;
      final columns = ((constraints.maxWidth + gap) / (min + gap))
          .floor()
          .clamp(1, 5);
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}
