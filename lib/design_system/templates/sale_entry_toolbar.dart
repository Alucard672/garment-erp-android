import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../foundation/sales_theme.dart';
import '../../tablet_filter_panel.dart';

/// Shared by sales, customer orders, garment receipts and sales returns.
class SaleEntryToolbar extends StatelessWidget {
  const SaleEntryToolbar({
    super.key,
    required this.title,
    required this.editing,
    required this.save,
    required this.back,
    this.tools = const [],
    this.more = const [],
    this.priorityTool,
    this.pending = false,
    this.compactSale = false,
    this.onToggleDensity,
  });

  final String title;
  final bool editing, pending, compactSale;
  final TabletAction save, back;
  final List<TabletAction> tools, more;

  /// An action from [tools] that stays on the toolbar even in a narrow window.
  final TabletAction? priorityTool;
  final VoidCallback? onToggleDensity;

  @override
  Widget build(BuildContext context) {
    final buttonStyle = tabletButtonStyle.textStyle!.resolve({})!;
    final titleStyle = Theme.of(context).textTheme.titleMedium!.copyWith(
      color: editing ? salesEditHeader : salesInk,
    );
    final scaler = MediaQuery.textScalerOf(context);
    double measure(String label, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final width = painter.width.ceilToDouble();
      painter.dispose();
      return width;
    }

    const gap = 4.0;
    const iconSpace = 21.0;
    double toolWidth(TabletAction action) => math.max(
      TabletUi.actionMinWidth,
      measure(action.label, buttonStyle) +
          16 +
          (action.icon == null ? 0 : iconSpace),
    );
    Widget toolButton(TabletAction action, {bool tinted = false}) => SizedBox(
      width: toolWidth(action),
      child: TextButton(
        style: TextButton.styleFrom(
          textStyle: buttonStyle,
          minimumSize: const Size(0, kMinInteractiveDimension),
          padding: EdgeInsets.zero,
          foregroundColor: salesPrimary,
          backgroundColor: tinted ? salesCanvas : null,
        ),
        onPressed: action.onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (action.icon != null) ...[
              Icon(action.icon, size: 16),
              const SizedBox(width: 5),
            ],
            Text(action.label),
          ],
        ),
      ),
    );
    final density = TabletAction(
      compactSale ? '舒适行高' : '紧凑行高',
      onPressed: onToggleDensity,
    );
    const menuLabel = TabletAction(
      '更多',
      icon: Icons.expand_more,
      onPressed: null,
    );
    final status = pending
        ? '待核对'
        : editing
        ? '编辑中'
        : '未提交';
    final statusStyle = TextStyle(
      fontSize: TabletUi.caption,
      fontWeight: FontWeight.w500,
      color: pending || editing ? salesEditHeader : salesPrimary,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: editing ? salesEditTint : salesPaper,
        border: const Border(bottom: BorderSide(color: salesLine)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final titleWidth = math.min(
              measure(title, titleStyle),
              constraints.maxWidth * .48,
            );
            final fixedWidth =
                math.max(
                  TabletUi.documentSaveMinWidth,
                  measure(save.label, buttonStyle) +
                      2 * TabletUi.actionPaddingX,
                ) +
                toolWidth(back) +
                gap;
            // An entry without overflow actions must not reserve a blank menu.
            final toolSpace = tools.fold<double>(
              0,
              (total, tool) => total + toolWidth(tool) + gap,
            );
            final dividerWidth = tools.isNotEmpty || more.isNotEmpty
                ? gap + 1
                : 0.0;
            final needsMenu =
                more.isNotEmpty ||
                onToggleDensity != null ||
                titleWidth + 12 + fixedWidth + dividerWidth + toolSpace >
                    constraints.maxWidth;
            final pinned = priorityTool;
            final pinnedWidth = pinned == null ? 0.0 : toolWidth(pinned) + gap;
            final requiredWidth =
                fixedWidth +
                dividerWidth +
                pinnedWidth +
                (needsMenu ? toolWidth(menuLabel) + gap : 0);
            final stacked =
                constraints.maxWidth < titleWidth + 12 + requiredWidth;
            var available =
                constraints.maxWidth -
                requiredWidth -
                (stacked ? 0 : titleWidth + 12);
            final statusWidth = measure(status, statusStyle) + 20;
            final showStatus =
                !stacked &&
                available >=
                    statusWidth + (needsMenu ? 0 : toolSpace - pinnedWidth);
            if (showStatus) available -= statusWidth;
            final showDensity =
                onToggleDensity != null &&
                !stacked &&
                available >= toolWidth(density) + 8;
            if (showDensity) available -= toolWidth(density) + 8;
            final visible = <TabletAction>{?pinned};
            for (final tool in tools) {
              if (visible.contains(tool)) continue;
              final needed = gap + toolWidth(tool);
              if (available >= needed) {
                visible.add(tool);
                available -= needed;
              }
            }
            final entries = [
              ...tools.where((tool) => !visible.contains(tool)),
              if (!showDensity && onToggleDensity != null) density,
              ...more,
            ];
            final menu = MenuAnchor(
              menuChildren: [
                for (final entry in entries)
                  MenuItemButton(
                    onPressed: entry.onPressed,
                    style: const ButtonStyle(
                      minimumSize: WidgetStatePropertyAll(
                        Size(0, kMinInteractiveDimension),
                      ),
                    ),
                    child: Text(entry.label, style: buttonStyle),
                  ),
              ],
              builder: (context, controller, child) => toolButton(
                TabletAction(
                  menuLabel.label,
                  icon: menuLabel.icon,
                  onPressed: entries.any((entry) => entry.onPressed != null)
                      ? () => controller.isOpen
                            ? controller.close()
                            : controller.open()
                      : null,
                ),
              ),
            );
            final titleLabel = Tooltip(
              message: title,
              excludeFromSemantics: true,
              child: Text(
                title,
                style: titleStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                semanticsLabel: '$title，$status',
              ),
            );
            final actions = [
              for (final tool in tools.where(visible.contains))
                toolButton(tool),
              if (entries.isNotEmpty) menu,
              if (entries.isNotEmpty || visible.isNotEmpty)
                const SizedBox(height: 18, child: VerticalDivider(width: 1)),
              toolButton(back),
            ];
            if (stacked) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: titleLabel),
                      const SizedBox(width: 12),
                      save,
                    ],
                  ),
                  Wrap(spacing: gap, children: actions),
                ],
              );
            }
            return Row(
              children: [
                SizedBox(width: titleWidth, child: titleLabel),
                if (showStatus) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: pending || editing
                          ? salesWarningSurface
                          : salesSummarySurface,
                      borderRadius: BorderRadius.circular(salesControlRadius),
                    ),
                    child: Text(status, style: statusStyle),
                  ),
                ],
                if (showDensity) ...[
                  const SizedBox(width: 8),
                  toolButton(density, tinted: true),
                ],
                const Spacer(),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: gap,
                  children: [...actions, save],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
