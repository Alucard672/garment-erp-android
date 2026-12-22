import 'package:flutter/material.dart';

import '../foundation/sales_theme.dart';

/// Wait for inline error text to lay out before scrolling to the first field.
bool validateEntryForm(FormState form) {
  final invalid = form.validateGranularly();
  if (invalid.isNotEmpty) {
    final first = invalid.first;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (first.mounted) {
        Scrollable.ensureVisible(first.context, alignment: .4);
      }
    });
    return false;
  }
  return true;
}

class EntryErrorBanner extends StatelessWidget {
  const EntryErrorBanner(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      width: double.infinity,
      color: Theme.of(context).colorScheme.errorContainer,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: salesErrorInk, size: 17),
          const SizedBox(width: 7),
          Expanded(
            child: Text(message, style: const TextStyle(color: salesErrorInk)),
          ),
        ],
      ),
    ),
  );
}
