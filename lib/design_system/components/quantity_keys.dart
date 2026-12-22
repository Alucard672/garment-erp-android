import 'package:flutter/material.dart';

import '../foundation/sales_theme.dart';

/// Shared touch targets for the SKU matrix and order-line quantity editors.
class QuantityKeys extends StatelessWidget {
  const QuantityKeys({
    super.key,
    required this.onKey,
    required this.advance,
    this.dispatch = false,
    this.fillLabel = '填满',
  });
  final ValueChanged<String> onKey;
  final String advance, fillLabel;
  final bool dispatch;

  @override
  Widget build(BuildContext context) {
    Widget key(String text, {bool primary = false, int flex = 1}) {
      final numeric = text.length == 1;
      return Expanded(
        flex: flex,
        child: Material(
          color: primary
              ? salesPrimary
              : numeric
              ? salesTableAlternate
              : salesTint,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(salesControlRadius),
            side: BorderSide(color: primary ? salesPrimary : salesLine),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onKey(text),
            child: Center(
              child: Text(
                text == '填满' ? fillLabel : text,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: numeric ? TabletUi.workbenchTitle : TabletUi.body,
                  color: primary
                      ? salesPaper
                      : numeric
                      ? salesInk
                      : salesPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Expanded(
          flex: 3,
          child: Column(
            spacing: 6,
            children: [
              for (final start in const [1, 4, 7])
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 6,
                    children: [
                      for (var i = start; i < start + 3; i++) key('$i'),
                    ],
                  ),
                ),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 6,
                  children: dispatch
                      ? [key('0'), key('填满', flex: 2)]
                      : [key('-1'), key('0'), key('+1')],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Column(
            spacing: 6,
            children: [
              key('退格'),
              key('清空'),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [key(advance, primary: true)],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
