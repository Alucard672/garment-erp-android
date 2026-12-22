import 'package:flutter/widgets.dart';

/// Only screens with an existing, employee-scoped draft format register here.
/// Capture before disposing the navigator so text controllers are still live.
mixin SessionDraftHost<T extends StatefulWidget> on State<T> {
  final _savers = <Future<void> Function()>{};

  static VoidCallback? register(
    BuildContext context,
    Future<void> Function() save,
  ) {
    final host = context.findAncestorStateOfType<SessionDraftHost>();
    if (host == null) return null;
    host._savers.add(save);
    return () => host._savers.remove(save);
  }

  Future<void> saveSessionDrafts() async {
    await Future.wait([for (final save in _savers.toList()) Future.sync(save)]);
  }
}
