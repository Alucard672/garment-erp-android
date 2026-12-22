import 'package:flutter/material.dart';
import 'tablet_filter_panel.dart';

import 'api.dart';
import 'sales_theme.dart';
import 'tablet_dialog.dart';

class PasswordSettingsPanel extends StatefulWidget {
  const PasswordSettingsPanel({super.key, required this.onChange});

  final Future<void> Function(String current, String next) onChange;

  @override
  State<PasswordSettingsPanel> createState() => _PasswordSettingsPanelState();
}

class _PasswordSettingsPanelState extends State<PasswordSettingsPanel> {
  final _form = GlobalKey<FormState>();
  final current = TextEditingController();
  final next = TextEditingController();
  final confirmation = TextEditingController();
  bool saving = false;
  String? error;

  @override
  void dispose() {
    current.dispose();
    next.dispose();
    confirmation.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving) return;
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      error = null;
      saving = true;
    });
    try {
      await widget.onChange(current.text, next.text);
      if (!mounted) return;
      _form.currentState!.reset();
      current.clear();
      next.clear();
      confirmation.clear();
    } catch (failure) {
      if (mounted) {
        setState(() => error = requestFailure(failure, '修改密码失败，请检查网络后重试。'));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget passwordField(
    String label,
    TextEditingController controller,
    String hint,
  ) => _PasswordField(
    label: label,
    controller: controller,
    enabled: !saving,
    autofillHints: [hint],
    matches: controller == confirmation ? next : null,
    onSubmit: controller == confirmation ? save : null,
  );

  @override
  Widget build(BuildContext context) {
    return SalesPanel(
      padding: const EdgeInsets.all(12),
      child: Align(
        alignment: Alignment.topLeft,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Form(
            key: _form,
            child: AutofillGroup(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  passwordField('当前密码', current, AutofillHints.password),
                  const SizedBox(height: 10),
                  passwordField('新密码', next, AutofillHints.newPassword),
                  const SizedBox(height: 10),
                  passwordField(
                    '确认新密码',
                    confirmation,
                    AutofillHints.newPassword,
                  ),
                  const SizedBox(height: 12),
                  const Text('保存后，所有设备都需使用新密码登录。'),
                  if (error != null)
                    Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  const SizedBox(height: 12),
                  TabletAction(
                    saving ? '正在保存…' : '修改密码',
                    primary: true,
                    onPressed: saving ? null : save,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<bool?> showStaffPasswordReset(
  BuildContext context, {
  required String employee,
  required Future<void> Function(String password) onReset,
}) => showDialog<bool>(
  context: context,
  barrierDismissible: false,
  builder: (_) =>
      _StaffPasswordResetDialog(employee: employee, onReset: onReset),
);

class _StaffPasswordResetDialog extends StatefulWidget {
  const _StaffPasswordResetDialog({
    required this.employee,
    required this.onReset,
  });

  final String employee;
  final Future<void> Function(String password) onReset;

  @override
  State<_StaffPasswordResetDialog> createState() =>
      _StaffPasswordResetDialogState();
}

class _StaffPasswordResetDialogState extends State<_StaffPasswordResetDialog> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onReset(_password.text);
      if (!mounted) return;
      _password.clear();
      _confirmation.clear();
      Navigator.pop(context, true);
    } catch (failure) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = requestFailure(failure, '重置密码失败，请重试。');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final height =
        MediaQuery.sizeOf(context).height -
        MediaQuery.viewInsetsOf(context).bottom;
    return TabletFormExitGuard(
      dirty: _password.text.isNotEmpty || _confirmation.text.isNotEmpty,
      saving: _saving,
      child: TabletDialog(
        title: const Text('重置密码'),
        content: SizedBox(
          width: 400,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: (height - 160).clamp(64.0, 300.0),
            ),
            child: SingleChildScrollView(
              child: Form(
                key: _form,
                onChanged: () => setState(() {}),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    Text(widget.employee),
                    const Text('保存后，该员工需要使用新密码重新登录。'),
                    _PasswordField(
                      label: '新密码',
                      controller: _password,
                      enabled: !_saving,
                    ),
                    _PasswordField(
                      label: '确认新密码',
                      controller: _confirmation,
                      matches: _password,
                      enabled: !_saving,
                      onSubmit: _save,
                    ),
                    if (_error case final error?)
                      Text(
                        error,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        actions: [
          TabletAction(
            '取消',
            onPressed: _saving ? null : () => Navigator.maybePop(context),
          ),
          TabletAction(
            _saving ? '正在重置…' : '确认重置',
            primary: true,
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
    );
  }
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({
    required this.label,
    required this.controller,
    required this.enabled,
    this.matches,
    this.autofillHints,
    this.onSubmit,
  });

  final String label;
  final TextEditingController controller;
  final bool enabled;
  final TextEditingController? matches;
  final List<String>? autofillHints;
  final VoidCallback? onSubmit;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _visible = false;

  @override
  void didUpdateWidget(_PasswordField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) _visible = false;
  }

  @override
  Widget build(BuildContext context) => TextFormField(
    autovalidateMode: AutovalidateMode.onUserInteractionIfError,
    validator: (value) {
      if (value == null || value.isEmpty) return '请填写${widget.label}。';
      if (widget.matches != null && value != widget.matches!.text) {
        return '两次输入的新密码不一致。';
      }
      return null;
    },
    controller: widget.controller,
    enabled: widget.enabled,
    obscureText: !_visible,
    enableSuggestions: false,
    autocorrect: false,
    autofillHints: widget.autofillHints,
    textInputAction: widget.onSubmit == null
        ? TextInputAction.next
        : TextInputAction.done,
    onFieldSubmitted: widget.onSubmit == null
        ? null
        : (_) => widget.onSubmit!(),
    decoration: InputDecoration(
      labelText: widget.label,
      suffixIcon: IconButton(
        tooltip: '${_visible ? '隐藏' : '显示'}${widget.label}',
        onPressed: widget.enabled
            ? () => setState(() => _visible = !_visible)
            : null,
        icon: Icon(
          _visible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          size: 19,
        ),
      ),
    ),
  );
}
