import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart' as td;

import 'api.dart';
import 'employee_warehouse.dart';
import 'generated/api_schema.dart';
import 'sales_theme.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

Future<bool?> showEmployeeEditor(
  BuildContext context, {
  required ErpApi api,
  required String token,
  required StaffManagementOptions options,
  StaffManagementRead? employee,
  bool focusWarehouse = false,
}) => showDialog<bool>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _EmployeeEditor(
    api: api,
    token: token,
    options: options,
    employee: employee,
    focusWarehouse: focusWarehouse,
  ),
);

class _EmployeeEditor extends StatefulWidget {
  const _EmployeeEditor({
    required this.api,
    required this.token,
    required this.options,
    this.employee,
    required this.focusWarehouse,
  });

  final ErpApi api;
  final String token;
  final StaffManagementOptions options;
  final StaffManagementRead? employee;
  final bool focusWarehouse;

  @override
  State<_EmployeeEditor> createState() => _EmployeeEditorState();
}

class _EmployeeEditorState extends State<_EmployeeEditor> {
  late final _username = TextEditingController(text: widget.employee?.username);
  late final _name = TextEditingController(text: widget.employee?.name);
  final _password = TextEditingController();
  late final _assignable = {
    for (final position in _positionOptions) position.id,
  };
  late final _initial = {
    for (final position
        in widget.employee?.positions ?? const <StaffPositionOption>[])
      if (_assignable.contains(position.id)) position.id,
  };
  late final _selected = {..._initial};
  late WarehouseRead? _warehouse = widget.employee?.defaultWarehouse;
  late bool _active = widget.employee?.isActive ?? true;
  String? _requestKey;
  String? _error;
  bool _saving = false;
  final _warehouseKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.focusWarehouse && _canEditWarehouse) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final field = _warehouseKey.currentContext;
        if (field != null) {
          Scrollable.ensureVisible(
            field,
            alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _username.dispose();
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  void _edited() {
    _requestKey = null;
    _error = null;
  }

  bool get _canEditName =>
      widget.employee == null || widget.employee!.canChangeName == true;

  bool get _canEditWarehouse =>
      widget.employee == null ||
      widget.employee!.canChangeDefaultWarehouse == true;

  List<StaffPositionOption> get _positionOptions =>
      widget.employee == null || widget.employee!.canEditPositions == true
      ? widget.options.assignablePositions
      : const [];

  PatchedStaffEditWrite _changes(StaffManagementRead employee) =>
      PatchedStaffEditWrite(
        name: _canEditName && _name.text.trim() != employee.name
            ? _name.text.trim()
            : null,
        warehouseId:
            _canEditWarehouse && _warehouse?.id != employee.defaultWarehouse?.id
            ? _warehouse?.id
            : null,
        positionIds: !setEquals(_initial, _selected)
            ? (_selected.toList()..sort())
            : null,
        isActive:
            employee.canChangeStatus == true && _active != employee.isActive
            ? _active
            : null,
      );

  Widget _warehouseField() => EmployeeWarehouseField(
    key: _warehouseKey,
    api: widget.api,
    token: widget.token,
    warehouse: _warehouse,
    onSelected: (value) => setState(() {
      _warehouse = value;
      _edited();
    }),
  );

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    final employee = widget.employee;
    final positions = _selected.toList()..sort();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (employee == null) {
        await widget.api.createStaff(
          widget.token,
          StaffCreateWrite(
            requestKey: _requestKey ??= newRequestKey(),
            username: _username.text.trim(),
            name: _name.text.trim(),
            password: _password.text,
            warehouseId: _warehouse!.id,
            positionIds: positions,
          ),
        );
      } else {
        await widget.api.editStaff(
          widget.token,
          employee.id,
          _changes(employee),
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = requestFailure(error, '保存员工资料失败，请重试。');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final employee = widget.employee;
    final creating = employee == null;
    final dirty = employee == null
        ? _username.text.trim().isNotEmpty ||
              _name.text.trim().isNotEmpty ||
              _password.text.isNotEmpty ||
              _warehouse != null ||
              _selected.isNotEmpty
        : _changes(employee).toJson().values.any((value) => value != null);
    final canSave =
        !_saving &&
        (creating
            ? _username.text.trim().isNotEmpty &&
                  _password.text.isNotEmpty &&
                  _warehouse != null
            : dirty);
    final positionOptions = _positionOptions;
    final fixed = [
      for (final role in employee?.positions ?? const <StaffPositionOption>[])
        if (!_assignable.contains(role.id)) role,
    ];
    final availableHeight =
        MediaQuery.sizeOf(context).height -
        MediaQuery.viewInsetsOf(context).bottom;
    return TabletFormExitGuard(
      dirty: dirty,
      saving: _saving,
      child: TabletDialog(
        width: 620,
        title: Text(creating ? '新增员工' : '编辑员工'),
        content: SizedBox(
          width: 560,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: (availableHeight - 160).clamp(64.0, 430.0),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _username,
                          enabled: creating && !_saving,
                          decoration: const InputDecoration(labelText: '员工账号'),
                          textInputAction: TextInputAction.next,
                          onChanged: (_) => setState(_edited),
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _name,
                          enabled: _canEditName && !_saving,
                          decoration: const InputDecoration(
                            labelText: '姓名（选填）',
                          ),
                          textInputAction: TextInputAction.next,
                          onChanged: (_) => setState(_edited),
                        ),
                      ),
                    ],
                  ),
                  if (creating)
                    TextField(
                      controller: _password,
                      enabled: !_saving,
                      obscureText: true,
                      enableSuggestions: false,
                      autocorrect: false,
                      decoration: const InputDecoration(labelText: '初始密码'),
                      onChanged: (_) => setState(_edited),
                    ),
                  if (_canEditWarehouse)
                    IgnorePointer(
                      ignoring: _saving,
                      child: widget.focusWarehouse
                          ? SalesPanel(
                              color: salesTint,
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                spacing: 6,
                                children: [
                                  _warehouseField(),
                                  const Text(
                                    '该员工重新登录后，新的默认发货仓库生效。',
                                    style: TextStyle(color: salesPrimary),
                                  ),
                                ],
                              ),
                            )
                          : _warehouseField(),
                    )
                  else
                    Text('默认发货仓库  ${_warehouse?.name ?? '未配置'}'),
                  if (employee != null)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('启用员工账号'),
                      subtitle: Text(_active ? '已启用' : '停用时会结束该员工的登录会话。'),
                      value: _active,
                      onChanged: !_saving && employee.canChangeStatus == true
                          ? (active) => setState(() {
                              _active = active;
                              _edited();
                            })
                          : null,
                    ),
                  Text(
                    '岗位（可多选）',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (positionOptions.isEmpty && fixed.isEmpty)
                    const Text('暂无可分配岗位。', style: TextStyle(color: salesMuted)),
                  for (final role in positionOptions)
                    td.TCheckbox(
                      title: role.name,
                      value: _selected.contains(role.id),
                      showDivider: false,
                      onChanged: _saving
                          ? null
                          : (checked) => setState(() {
                              if (checked == true) {
                                _selected.add(role.id);
                              } else {
                                _selected.remove(role.id);
                              }
                              _edited();
                            }),
                    ),
                  for (final role in fixed)
                    td.TCheckbox(
                      title: role.name,
                      value: true,
                      showDivider: false,
                      subTitle: '当前账号无权调整',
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
        actions: [
          TabletAction(
            '取消',
            onPressed: _saving ? null : () => Navigator.maybePop(context),
          ),
          TabletAction(
            _saving
                ? '正在保存…'
                : creating
                ? '创建员工'
                : '保存修改',
            primary: true,
            onPressed: canSave ? _save : null,
          ),
        ],
      ),
    );
  }
}
