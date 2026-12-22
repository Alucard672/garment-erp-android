import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart' as td;

import '../foundation/sales_theme.dart';
import '../../tablet_filter_panel.dart';

/// Centered workspace for a searchable table or a multi-step entry form.
Future<T?> showTabletPageDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  double width = 1040,
  double height = 620,
  bool barrierDismissible = true,
  Color? barrierColor,
}) => showDialog<T>(
  context: context,
  barrierDismissible: barrierDismissible,
  barrierColor: barrierColor,
  builder: (context) => Dialog(
    constraints: const BoxConstraints(),
    insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    clipBehavior: Clip.antiAlias,
    child: SizedBox(width: width, height: height, child: builder(context)),
  ),
);

/// TDesign dialog with room for tablet forms and a footer above the keyboard.
class TabletDialog extends StatelessWidget {
  const TabletDialog({
    super.key,
    required this.title,
    required this.content,
    this.width = 440,
    this.actions = const [],
  });

  TabletDialog.choices({
    super.key,
    required this.title,
    required List<Widget> children,
  }) : width = 440,
       actions = const [],
       content = Column(
         mainAxisSize: MainAxisSize.min,
         crossAxisAlignment: CrossAxisAlignment.stretch,
         children: children,
       );

  final Widget title;
  final Widget content;
  final double width;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dialogTheme =
        theme.extension<td.TDialogThemeData>() ?? const td.TDialogThemeData();
    return Padding(
      padding: MediaQuery.viewInsetsOf(context),
      child: Center(
        child: Theme(
          data: theme.copyWith(
            extensions: [
              ...theme.extensions.values.where(
                (e) => e is! td.TDialogThemeData,
              ),
              dialogTheme.copyWith(
                width: width,
                backgroundColor: salesPaper,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                titleTextStyle: theme.textTheme.titleMedium,
                contentTextStyle: theme.textTheme.bodyMedium,
              ),
            ],
          ),
          child: td.TDialog(
            title: Align(
              alignment: AlignmentDirectional.centerStart,
              child: title,
            ),
            content: content,
            actionsWidget: actions.isEmpty
                ? null
                : Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: salesTableAlternate,
                      border: Border(top: BorderSide(color: salesLine)),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 8,
                      runSpacing: 4,
                      children: actions,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

Future<bool> confirmDiscardChanges(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialog) => TabletDialog(
        title: const Text('放弃未保存的修改？'),
        content: const Text('本次修改尚未保存，离开后将丢失。'),
        actions: [
          TabletAction('继续编辑', onPressed: () => Navigator.pop(dialog, false)),
          TabletAction(
            '放弃修改',
            primary: true,
            destructive: true,
            onPressed: () => Navigator.pop(dialog, true),
          ),
        ],
      ),
    ) ??
    false;

/// Applies the same exit decision to toolbar, system and modal-barrier dismissals.
/// Toolbar cancel/back actions must call Navigator.maybePop; successful saves pop their result.
class TabletFormExitGuard extends StatefulWidget {
  const TabletFormExitGuard({
    super.key,
    required this.dirty,
    required this.saving,
    required this.child,
  });
  final bool dirty, saving;
  final Widget child;

  @override
  State<TabletFormExitGuard> createState() => _TabletFormExitGuardState();
}

class _TabletFormExitGuardState extends State<TabletFormExitGuard> {
  bool _confirming = false;

  Future<void> _handleBack(bool popped, Object? result) async {
    if (popped || widget.saving || _confirming) return;
    _confirming = true;
    try {
      final discard = await confirmDiscardChanges(context);
      if (mounted &&
          discard &&
          !widget.saving &&
          ModalRoute.isCurrentOf(context) == true) {
        Navigator.pop(context, result);
      }
    } finally {
      _confirming = false;
    }
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: !widget.saving && !widget.dirty,
    onPopInvokedWithResult: _handleBack,
    child: TabletEscapeScope(
      onEscape: () => Navigator.maybePop(context),
      child: widget.child,
    ),
  );
}

/// Lets a hardware keyboard dismiss the current layer after the input method.
class TabletEscapeScope extends StatelessWidget {
  const TabletEscapeScope({
    super.key,
    required this.onEscape,
    required this.child,
  });

  final VoidCallback onEscape;
  final Widget child;

  @override
  Widget build(BuildContext context) => FocusScope(
    autofocus: true,
    onKeyEvent: (_, event) {
      if (event.logicalKey != LogicalKeyboardKey.escape ||
          event is! KeyDownEvent ||
          ModalRoute.isCurrentOf(context) != true) {
        return KeyEventResult.ignored;
      }
      final focus = FocusManager.instance.primaryFocus;
      final input = focus?.context
          ?.findAncestorStateOfType<EditableTextState>();
      final value = input?.widget.controller.value;
      if (value != null &&
          value.isComposingRangeValid &&
          !value.composing.isCollapsed) {
        return KeyEventResult.skipRemainingHandlers;
      }
      // Dialog and Scaffold may consume MediaQuery's insets before this scope.
      if (View.of(context).viewInsets.bottom > 0 && input != null) {
        focus?.unfocus();
      } else {
        onEscape();
      }
      return KeyEventResult.handled;
    },
    child: child,
  );
}
