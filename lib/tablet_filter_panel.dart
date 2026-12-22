import 'package:flutter/material.dart';
import 'sales_theme.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart' as td;

/// Shared landscape filter geometry. Field labels live above the input.
class TabletFilterPanel extends StatelessWidget {
  const TabletFilterPanel({
    super.key,
    required this.fields,
    required this.actions,
    this.error,
    this.inlineActions = false,
    this.alignActionsEnd = true,
    this.compactFields = true,
  });

  final List<Widget> fields;
  final List<Widget> actions;
  final String? error;
  final bool inlineActions;
  final bool alignActionsEnd;
  final bool compactFields;
  static const gap = 8.0;
  static const fieldHeight = TabletUi.fieldHeight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scale = MediaQuery.textScalerOf(context);
    final spacing = compactFields ? 4.0 : gap;
    final height = compactFields
        ? CompactFilterBox.fieldHeight(context)
        : fieldHeight + (scale.scale(14) - 14).clamp(0, 36);
    final inputs = [
      for (final field in fields)
        if (compactFields && field is! CompactFilterBox)
          CompactFilterBox(child: field)
        else
          field,
    ];
    final tokens =
        theme.extension<td.TThemeData>() ?? td.TThemeData.defaultData();
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: const BorderSide(color: salesInputOutline),
    );
    return Theme(
      data: theme.copyWith(
        visualDensity: VisualDensity.standard,
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          constraints: BoxConstraints.tightFor(height: height),
          isDense: false,
          filled: true,
          fillColor: tokens.bgColorContainer,
          border: compactFields ? InputBorder.none : outline,
          enabledBorder: compactFields ? InputBorder.none : outline,
          focusedBorder: compactFields
              ? InputBorder.none
              : outline.copyWith(
                  borderSide: const BorderSide(color: salesPrimary, width: 2),
                ),
          hintStyle: theme.textTheme.bodyMedium?.copyWith(
            color: tokens.textColorPlaceholder,
          ),
        ),
      ),
      child: Padding(
        padding: compactFields
            ? const EdgeInsets.fromLTRB(10, 4, 10, 7)
            : const EdgeInsets.fromLTRB(12, 5, 12, 10),
        child: LayoutBuilder(
          builder: (context, bounds) {
            // Reserve space for a six-character value and its dropdown icon at large type.
            final minWidth =
                112.0 +
                (scale.scale(TabletUi.body) - TabletUi.body).clamp(0, 36) * 8;
            final actionWidth =
                60.0 +
                (scale.scale(TabletUi.body) - TabletUi.body).clamp(0, 30) * 3;
            if (inlineActions) {
              final columns =
                  ((bounds.maxWidth + spacing) / (minWidth + spacing))
                      .floor()
                      .clamp(1, 7);
              final width =
                  (bounds.maxWidth - spacing * (columns - 1)) / columns;
              final anchorActions =
                  actions.length * (actionWidth + spacing) - spacing;
              final occupied = fields.length % columns;
              final remaining = bounds.maxWidth - occupied * (width + spacing);
              final actionsSpace = remaining >= anchorActions
                  ? remaining
                  : bounds.maxWidth;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: spacing,
                children: [
                  Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    crossAxisAlignment: WrapCrossAlignment.end,
                    children: [
                      for (final field in inputs)
                        SizedBox(width: width, child: field),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: alignActionsEnd
                              ? actionsSpace
                              : anchorActions.clamp(0.0, bounds.maxWidth),
                          minWidth: alignActionsEnd ? actionsSpace : 0,
                        ),
                        child: Wrap(
                          alignment: alignActionsEnd
                              ? WrapAlignment.end
                              : WrapAlignment.start,
                          spacing: spacing,
                          runSpacing: spacing,
                          children: [
                            for (final action in actions)
                              SizedBox(height: height, child: action),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (error != null)
                    Text(
                      error!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                ],
              );
            }
            // Short lists can keep the actions and every filter on one line.
            if (fields.length <= 7) {
              final minField = minWidth - 12;
              final actionsWidth =
                  actions.length * (actionWidth + gap) +
                  (actions.length > 1 ? 24 : 0);
              final inline =
                  bounds.maxWidth >=
                  fields.length * (minField + gap) + actionsWidth;
              final columns = ((bounds.maxWidth + gap) / (minWidth + gap))
                  .floor()
                  .clamp(1, fields.length);
              final width = (bounds.maxWidth - gap * (columns - 1)) / columns;
              final controls = Wrap(
                spacing: gap,
                runSpacing: gap,
                alignment: WrapAlignment.end,
                children: [
                  for (final action in actions)
                    SizedBox(height: height, child: action),
                ],
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: gap,
                children: [
                  if (inline)
                    Row(
                      spacing: gap,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (fields.length == 1) ...[
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 320,
                                ),
                                child: inputs.single,
                              ),
                            ),
                          ),
                        ] else
                          for (final field in inputs) Expanded(child: field),
                        for (final action in actions)
                          SizedBox(height: height, child: action),
                      ],
                    )
                  else ...[
                    Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      children: [
                        for (final field in inputs)
                          SizedBox(width: width, child: field),
                      ],
                    ),
                    controls,
                  ],
                  if (error != null)
                    Text(
                      error!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                ],
              );
            }
            final wide = bounds.maxWidth >= 6 * (minWidth + gap) + actionWidth;
            final available = bounds.maxWidth - (wide ? actionWidth + gap : 0);
            final columns = ((available + gap) / (minWidth + gap))
                .floor()
                .clamp(1, 6);
            final width = (available - gap * (columns - 1)) / columns;
            final rows = <Widget>[];
            for (var start = 0; start < fields.length; start += columns) {
              final index = start ~/ columns;
              rows.add(
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final field in inputs.skip(start).take(columns)) ...[
                      if (field != inputs[start]) const SizedBox(width: gap),
                      SizedBox(width: width, child: field),
                    ],
                    if (wide && index < actions.length) ...[
                      const Spacer(),
                      SizedBox(
                        width: actionWidth,
                        height: height,
                        child: actions[index],
                      ),
                    ],
                  ],
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: gap,
              children: [
                ...rows,
                if (!wide || rows.length < 2)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    spacing: gap,
                    children: [
                      for (final b in actions.skip(wide ? rows.length : 0))
                        SizedBox(width: actionWidth, height: height, child: b),
                    ],
                  ),
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class CompactFilterBox extends StatelessWidget {
  const CompactFilterBox({super.key, required this.child, this.trailing});
  final Widget child;
  final Widget? trailing;

  static bool contains(BuildContext context) =>
      context.findAncestorWidgetOfExactType<CompactFilterBox>() != null;

  // Text layout rounds each line independently, including at fractional font scales.
  static double valueHeight(BuildContext context) =>
      (MediaQuery.textScalerOf(context).scale(TabletUi.body) *
              (17 / TabletUi.body))
          .ceilToDouble();

  static double fieldHeight(BuildContext context) =>
      (MediaQuery.textScalerOf(context).scale(TabletUi.caption) *
              (13 / TabletUi.caption))
          .ceilToDouble() +
      valueHeight(context) +
      4;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = theme.textTheme.bodyMedium!.copyWith(
      fontSize: TabletUi.body,
      height: 1.2,
      fontWeight: FontWeight.w400,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final frame = Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      child: Builder(
        builder: (context) {
          final focused = Focus.of(context).hasFocus;
          return ConstrainedBox(
            constraints: BoxConstraints(minHeight: fieldHeight(context)),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: salesPaper,
                border: Border.all(
                  color: focused ? salesPrimary : salesLineStrong,
                  width: focused ? 2 : 1,
                  strokeAlign: BorderSide.strokeAlignInside,
                ),
                borderRadius: BorderRadius.circular(salesControlRadius),
              ),
              child: Theme(
                data: theme.copyWith(
                  textTheme: theme.textTheme.copyWith(
                    bodyMedium: value,
                    bodyLarge: value,
                    titleMedium: value,
                  ),
                  inputDecorationTheme: theme.inputDecorationTheme.copyWith(
                    constraints: BoxConstraints.tightFor(
                      height: valueHeight(context),
                    ),
                    filled: false,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 7),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    hintStyle: value.copyWith(color: salesPlaceholder),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 2,
                  ),
                  child: child,
                ),
              ),
            ),
          );
        },
      ),
    );
    return trailing == null
        ? frame
        : Row(
            children: [
              Expanded(child: frame),
              trailing!,
            ],
          );
  }
}

class SaleToolbarScope extends InheritedWidget {
  const SaleToolbarScope({
    super.key,
    required this.compact,
    this.paddedTargets = false,
    required super.child,
  });
  final bool compact;
  final bool paddedTargets;
  @override
  bool updateShouldNotify(SaleToolbarScope oldWidget) =>
      oldWidget.compact != compact || oldWidget.paddedTargets != paddedTargets;
}

/// Main and secondary actions in the tablet sales workspace.
class TabletAction extends StatelessWidget {
  const TabletAction(
    this.label, {
    super.key,
    required this.onPressed,
    this.primary = false,
    this.destructive = false,
    this.icon,
  }) : _documentSave = false;

  const TabletAction.documentSave(
    this.label, {
    super.key,
    required this.onPressed,
    this.icon,
  }) : primary = true,
       destructive = false,
       _documentSave = true;

  final String label;
  final VoidCallback? onPressed;
  final bool primary;
  final bool _documentSave;
  final bool destructive;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<SaleToolbarScope>();
    final compact = scope?.compact ?? false;
    final padded = _documentSave || (scope?.paddedTargets ?? false);
    final scheme = Theme.of(context).colorScheme;
    final style = padded
        ? tabletButtonStyle.copyWith(
            tapTargetSize: MaterialTapTargetSize.padded,
            foregroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.disabled)) return salesMuted;
              return primary
                  ? scheme.onPrimary
                  : destructive
                  ? scheme.error
                  : salesInk;
            }),
            backgroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.disabled)) return salesCanvas;
              if (states.contains(WidgetState.pressed)) {
                return primary ? salesPrimaryPressed : salesTint;
              }
              return primary ? scheme.primary : salesPaper;
            }),
            side: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.focused)) {
                return BorderSide(
                  width: 2,
                  color: primary ? scheme.onPrimary : scheme.primary,
                );
              }
              return BorderSide(
                color: primary && onPressed != null
                    ? scheme.primary
                    : salesLineStrong,
              );
            }),
          )
        : tabletButtonStyle;
    return td.TButton(
      size: td.TButtonSize.small,
      style: _documentSave
          ? style.copyWith(
              minimumSize: const WidgetStatePropertyAll(
                Size(
                  TabletUi.documentSaveMinWidth,
                  TabletUi.documentSaveHeight,
                ),
              ),
            )
          : style,
      variant: primary ? td.TButtonVariant.fill : td.TButtonVariant.outline,
      colorPreset: destructive
          ? td.TButtonColorPreset.danger
          : primary
          ? td.TButtonColorPreset.primary
          : td.TButtonColorPreset.defaultTheme,
      icon: icon == null || compact ? null : Icon(icon, size: 15),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}

class RecordColumnSwitch extends StatelessWidget {
  const RecordColumnSwitch({
    super.key,
    required this.allColumns,
    required this.onPressed,
  });

  final bool allColumns;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    icon: Icon(
      allColumns ? Icons.compress : Icons.view_column_outlined,
      size: 14,
    ),
    label: Text(allColumns ? '常用列' : '全部列'),
    onPressed: onPressed,
  );
}

/// Product searches and frequent actions share a row on landscape tablets.
class CatalogQueryBar extends StatelessWidget {
  const CatalogQueryBar({
    super.key,
    required this.keyword,
    required this.quickFilter,
    this.extraFilter,
    this.actions = const [],
    required this.applied,
    required this.onToggle,
    required this.onRemove,
    this.panel,
  });

  final Widget keyword, quickFilter;
  final Widget? extraFilter;
  final List<TabletAction> actions;
  final Map<String, String> applied;
  final VoidCallback onToggle;
  final ValueChanged<String> onRemove;
  final Widget? panel;

  // Small landscape windows use the results area while editing advanced filters.
  Widget compactPanel(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: Scrollbar(
          child: SingleChildScrollView(
            primary: false,
            child: Column(
              children: [
                TabletFilterPanel(
                  fields: [keyword, quickFilter, ?extraFilter],
                  actions: const [],
                  inlineActions: true,
                ),
                ?panel,
              ],
            ),
          ),
        ),
      ),
      const Divider(height: 1),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: SaleToolbarScope(
          compact: false,
          paddedTargets: true,
          child: Row(
            spacing: 8,
            children: [
              TabletAction('取消', onPressed: onToggle),
              const Spacer(),
              ...actions.take(2).toList().reversed,
            ],
          ),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final expanded = panel != null;
    final filter = TabletAction(
      expanded
          ? '取消'
          : applied.isEmpty
          ? '筛选'
          : '筛选 (${applied.length})',
      icon: expanded ? Icons.expand_less : Icons.tune,
      onPressed: onToggle,
    );
    final fieldHeight = CompactFilterBox.fieldHeight(context);
    final scale = MediaQuery.textScalerOf(context).scale(TabletUi.body);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: LayoutBuilder(
            builder: (context, bounds) {
              const gap = 8.0;
              final width = bounds.maxWidth;
              final quickFields = [quickFilter, ?extraFilter];
              final quickWidth = (104 + scale * 4).clamp(0.0, width);
              // Leave room for a single applied chip. Longer selections can
              // wrap as one horizontally scrollable strip.
              final reserveChip = !expanded && applied.length == 1;
              final searchWidth =
                  (width -
                          (reserveChip ? 112 : 0) -
                          quickFields.length * (quickWidth + gap) -
                          (actions.length + 1) * (46 + scale * 3))
                      .clamp((90 + scale * 5).clamp(0.0, 324.0), 324.0)
                      .clamp(0.0, width);
              final split =
                  searchWidth + quickFields.length * (quickWidth + gap) > width;
              return SaleToolbarScope(
                compact: false,
                paddedTargets: true,
                child: Wrap(
                  spacing: gap,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: split ? width : searchWidth,
                      child: CompactFilterBox(child: keyword),
                    ),
                    for (final field in quickFields)
                      SizedBox(
                        width: quickWidth,
                        height: fieldHeight,
                        child: CompactFilterBox(child: field),
                      ),
                    Semantics(expanded: expanded, child: filter),
                    ...actions,
                    if (!expanded && applied.isNotEmpty)
                      SingleChildScrollView(
                        primary: false,
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          spacing: 6,
                          children: [
                            for (final entry in applied.entries)
                              InputChip(
                                label: Text(entry.value),
                                deleteButtonTooltipMessage: '移除${entry.value}',
                                deleteIcon: const Icon(Icons.close, size: 15),
                                onDeleted: () => onRemove(entry.key),
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.primaryContainer,
                                side: BorderSide.none,
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        ?panel,
      ],
    );
  }
}
