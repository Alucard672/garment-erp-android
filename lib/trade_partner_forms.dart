import 'package:flutter/material.dart';

import 'api.dart';
import 'basic_settings_table.dart';
import 'customer_archive_page.dart';
import 'customer_pricing.dart';
import 'design_system/components/entry_feedback.dart';
import 'generated/api_schema.dart';
import 'record_pages.dart' show WorkspaceDetails;
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

Future<Customer?> editCustomerRecord(
  BuildContext context, {
  required ErpApi api,
  required String token,
  required Customer customer,
  required VoidCallback onRuleChanged,
}) {
  Future<CustomerIdentifiersRead>? identifiers;
  var type = switch ((customer.pricingTagId, customer.pricingTagName)) {
    (final int id, final String name) => CustomerPricingTagRead(
      id: id,
      name: name,
      adjustmentAmount: customer.pricingAdjustment ?? '0.00',
    ),
    _ => null,
  };
  return _editRecord(
    context,
    title: '编辑客户',
    prefix: '客户',
    code: customer.code,
    name: customer.name,
    checkCode: (code) =>
        api.customerCodeAvailable(token, code, customerId: customer.id),
    archiveFields: (disabled, onEdit, code, name, checkCode) => [
      CustomerArchiveHeader(
        code: code,
        name: name,
        checkCode: checkCode,
        enabled: !disabled,
        api: api,
        token: token,
        value: type,
        onRuleChanged: onRuleChanged,
        onSelected: (value) {
          type = value;
          onEdit('pricing_tag_id', value?.id, customer.pricingTagId);
        },
      ),
      PartnerContacts.form(
        enabled: !disabled,
        contact: customer.contact,
        phone: customer.phone,
        wechat: customer.wechat,
        onEdit: onEdit,
      ),
      CustomerAddresses(
        sample: CustomerArchiveInput(
          label: '样衣地址',
          value: customer.sampleAddress ?? '',
          maxLength: 255,
          enabled: !disabled,
          onChanged: (value) =>
              onEdit('sample_address', value, customer.sampleAddress ?? ''),
        ),
        bulk: CustomerArchiveInput(
          label: '大货地址',
          value: customer.bulkAddress ?? '',
          maxLength: 255,
          enabled: !disabled,
          onChanged: (value) =>
              onEdit('bulk_address', value, customer.bulkAddress ?? ''),
        ),
        legacy: customer.address?.trim().isNotEmpty == true
            ? ExpansionTile(
                title: const Text('历史地址'),
                maintainState: true,
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 8),
                children: [
                  CustomerArchiveInput(
                    label: '原地址',
                    value: customer.address!,
                    maxLength: 255,
                    enabled: !disabled,
                    onChanged: (value) =>
                        onEdit('address', value, customer.address),
                  ),
                ],
              )
            : null,
      ),
      StatefulBuilder(
        builder: (context, refresh) => FutureBuilder(
          future: identifiers ??= api.customerIdentifiers(token, customer.id),
          builder: (context, snapshot) {
            final saved = snapshot.data;
            if (saved == null) {
              if (snapshot.hasError) {
                if (snapshot.error is ApiFailure &&
                    (snapshot.error as ApiFailure).status == 404) {
                  return const SizedBox.shrink();
                }
                return TextButton(
                  onPressed: disabled
                      ? null
                      : () => refresh(() => identifiers = null),
                  child: const Text('证件号码读取失败，重试'),
                );
              }
              return const LinearProgressIndicator(minHeight: 2);
            }
            return CustomerCertificates(
              enabled: !disabled,
              identityNumber: CustomerArchiveInput(
                label: '身份证号码',
                value: saved.identityNumber ?? '',
                maxLength: 18,
                enabled: !disabled,
                onChanged: (value) => onEdit(
                  'identity_number',
                  value,
                  saved.identityNumber ?? '',
                ),
              ),
              creditCode: CustomerArchiveInput(
                label: '营业执照',
                hint: '统一社会信用代码',
                value: saved.unifiedCreditCode ?? '',
                maxLength: 18,
                enabled: !disabled,
                onChanged: (value) => onEdit(
                  'unified_credit_code',
                  value,
                  saved.unifiedCreditCode ?? '',
                ),
              ),
              identityImage: saved.identityImage,
              backImage: saved.identityBackImage,
              licenseImage: saved.licenseImage,
              onImage: (value) =>
                  onEdit('identity_image', value, saved.identityImage ?? ''),
              onBackImage: (value) => onEdit(
                'identity_back_image',
                value,
                saved.identityBackImage ?? '',
              ),
              onLicenseImage: (value) =>
                  onEdit('license_image', value, saved.licenseImage ?? ''),
            );
          },
        ),
      ),
    ],
    save: (changes) => api.updateCustomerRecord(token, customer.id, changes),
  );
}

Future<SupplierRead?> editSupplierRecord(
  BuildContext context, {
  required ErpApi api,
  required String token,
  required SupplierRead supplier,
}) => _editRecord(
  context,
  title: '编辑供应商',
  prefix: '供应商',
  code: supplier.code,
  name: supplier.name,
  archiveFields: (disabled, onEdit, code, name, _) => [
    SupplierArchiveFields(
      code: code,
      name: name,
      status: supplier.active == null
          ? null
          : SettingBadge.active(supplier.active!),
    ),
    PartnerContacts.form(
      enabled: !disabled,
      contact: supplier.contact,
      phone: supplier.phone,
      wechat: supplier.wechat,
      onEdit: onEdit,
    ),
  ],
  save: (changes) => api.updateSupplierRecord(token, supplier.id, changes),
);

typedef _EditField =
    void Function(String field, Object? value, Object? initial);

Future<T?> _editRecord<T>(
  BuildContext context, {
  required String title,
  required String prefix,
  required String code,
  required String name,
  required Future<T> Function(Map<String, dynamic>) save,
  required List<Widget> Function(
    bool disabled,
    _EditField onEdit,
    Widget code,
    Widget name,
    Widget checkCode,
  )
  archiveFields,
  Future<bool> Function(String)? checkCode,
}) {
  final form = GlobalKey<FormState>();
  final changes = <String, dynamic>{};
  var saving = false;
  var confirmingExit = false;
  var checking = false;
  String? codeStatus;
  String? occupiedCode;
  bool? codeAvailable;
  String? error;
  Future<bool> confirmExit(BuildContext context) async {
    if (saving || confirmingExit || !context.mounted) return false;
    if (changes.isEmpty) return true;
    confirmingExit = true;
    try {
      return await confirmDiscardChanges(context);
    } finally {
      confirmingExit = false;
    }
  }

  Widget editor(
    BuildContext context, {
    ValueChanged<T?>? close,
  }) => StatefulBuilder(
    builder: (context, refresh) {
      Future<void> leave() async {
        if (close == null) {
          await Navigator.maybePop(context);
        } else if (await confirmExit(context) && context.mounted) {
          close(null);
        }
      }

      void onEdit(String field, Object? value, Object? initial) {
        refresh(() {
          if (value == initial) {
            changes.remove(field);
          } else {
            changes[field] = value;
          }
          error = null;
        });
      }

      final codeField = CustomerArchiveInput(
        label: '$prefix编号',
        value: code,
        maxLength: 48,
        required: true,
        enabled: !saving,
        onChanged: (value) {
          codeStatus = null;
          codeAvailable = null;
          occupiedCode = null;
          onEdit('code', value, code);
        },
        check: (value) => value == occupiedCode ? '此客户编号已存在，请换一个编号' : null,
      );
      final nameField = CustomerArchiveInput(
        label: '$prefix名称',
        value: name,
        maxLength: 120,
        required: true,
        enabled: !saving,
        onChanged: (value) => onEdit('name', value, name),
      );
      final check = checkCode == null
          ? const SizedBox.shrink()
          : CustomerCodeCheck(
              checking: checking,
              status: codeStatus,
              available: codeAvailable,
              onPressed:
                  saving ||
                      checking ||
                      (changes['code'] as String? ?? code).isEmpty
                  ? null
                  : () async {
                      final entered = changes['code'] as String? ?? code;
                      refresh(() {
                        checking = true;
                        codeStatus = null;
                      });
                      String message;
                      bool? available;
                      try {
                        available = await checkCode(entered);
                        message = available ? '此编号可用' : '此客户编号已存在';
                      } catch (error) {
                        message = requestFailure(error, '编号检查失败，请重试。');
                      }
                      if (!context.mounted) return;
                      refresh(() {
                        checking = false;
                        if ((changes['code'] as String? ?? code) == entered) {
                          codeStatus = message;
                          codeAvailable = available;
                          occupiedCode = available == false ? entered : null;
                        }
                      });
                    },
            );
      final content = Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: archiveFields(saving, onEdit, codeField, nameField, check),
        ),
      );
      final saveLabel = saving ? '保存中…' : '保存';
      final onSave = saving || changes.isEmpty
          ? null
          : () async {
              if (saving || !validateEntryForm(form.currentState!)) return;
              FocusScope.of(context).unfocus();
              refresh(() {
                saving = true;
                error = null;
              });
              try {
                final updated = await save(changes);
                if (!context.mounted) return;
                if (close != null) {
                  close(updated);
                } else {
                  Navigator.pop(context, updated);
                }
              } catch (e) {
                if (!context.mounted) return;
                refresh(() {
                  saving = false;
                  error = requestFailure(e, '保存档案失败，请重试。');
                });
              }
            };
      final body = CustomerArchivePage(
        title: title,
        editing: true,
        error: error,
        onBack: saving ? null : leave,
        save: TabletAction.documentSave(saveLabel, onPressed: onSave),
        child: content,
      );
      return close == null
          ? TabletFormExitGuard(
              dirty: changes.isNotEmpty,
              saving: saving,
              child: body,
            )
          : TabletEscapeScope(onEscape: leave, child: body);
    },
  );
  final workspace = WorkspaceDetails.maybeOf(context);
  if (workspace != null) {
    return workspace.openEditor<T>(
      (close) => editor(context, close: close),
      confirmExit: () => confirmExit(context),
    );
  }
  return Navigator.of(context).push<T>(
    MaterialPageRoute(
      builder: (context) => Scaffold(body: SafeArea(child: editor(context))),
    ),
  );
}
