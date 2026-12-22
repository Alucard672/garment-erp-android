import 'package:flutter/material.dart';

import 'customer_certificate_field.dart';
import 'design_system/components/entry_feedback.dart';
import 'design_system/templates/sale_entry_toolbar.dart';
import 'tablet_filter_panel.dart';
import 'sales_theme.dart';

class CustomerArchivePage extends StatelessWidget {
  const CustomerArchivePage({
    super.key,
    required this.title,
    required this.onBack,
    required this.save,
    required this.editing,
    this.pending = false,
    this.error,
    required this.child,
  });

  final String title;
  final String? error;
  final VoidCallback? onBack;
  final TabletAction save;
  final bool editing, pending;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SaleEntryToolbar(
        title: title,
        editing: editing,
        pending: pending,
        back: TabletAction('返回', onPressed: onBack),
        save: save,
      ),
      if (error != null)
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 88),
          child: SingleChildScrollView(
            primary: false,
            child: EntryErrorBanner(error!),
          ),
        ),
      Expanded(
        child: ColoredBox(
          color: salesCanvas,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: child,
          ),
        ),
      ),
    ],
  );
}

class CustomerArchiveSection extends StatelessWidget {
  const CustomerArchiveSection({
    super.key,
    required this.title,
    required this.icon,
    required this.children,
    this.color = salesPaper,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Color color;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SalesPanel(
    color: color,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          spacing: 8,
          children: [
            Icon(icon, size: 18, color: salesPrimary),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: 4),
        ...children,
      ],
    ),
  );
}

/// The read and edit views keep the same grouping and reflow at the same width.
class CustomerArchivePanels extends StatelessWidget {
  const CustomerArchivePanels({
    super.key,
    required this.basic,
    required this.pricing,
    this.status,
  });

  final List<Widget> basic, pricing;
  final Widget? status;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      const gap = 10.0;
      final wide =
          bounds.maxWidth >= MediaQuery.textScalerOf(context).scale(790);
      final left = wide ? (bounds.maxWidth - gap) * .58 : bounds.maxWidth;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          SizedBox(
            width: left,
            child: CustomerArchiveSection(
              title: '基本信息',
              icon: Icons.person_outline_rounded,
              trailing: status,
              children: basic,
            ),
          ),
          SizedBox(
            width: wide ? bounds.maxWidth - left - gap : bounds.maxWidth,
            child: CustomerArchiveSection(
              title: '销售定价',
              icon: Icons.sell_outlined,
              color: salesTint,
              children: pricing,
            ),
          ),
        ],
      );
    },
  );
}

/// Supplier details and forms show just the fields supported by this archive.
class SupplierArchiveFields extends StatelessWidget {
  const SupplierArchiveFields({
    super.key,
    required this.code,
    required this.name,
    this.status,
  });

  final Widget code, name;
  final Widget? status;

  @override
  Widget build(BuildContext context) => CustomerArchiveSection(
    title: '基本信息',
    icon: Icons.factory_outlined,
    trailing: status,
    children: [
      CustomerArchiveGrid(minWidth: 268, children: [code, name]),
    ],
  );
}

/// Keep the same fields mounted while the window or text scale changes.
class CustomerArchiveGrid extends StatelessWidget {
  const CustomerArchiveGrid({
    super.key,
    required this.children,
    this.minWidth = 210,
  });
  final List<Widget> children;
  final double minWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      const gap = 16.0;
      final width =
          (bounds.maxWidth - gap * (children.length - 1)) / children.length;
      final inline = width >= MediaQuery.textScalerOf(context).scale(minWidth);
      return Wrap(
        spacing: gap,
        runSpacing: 4,
        children: [
          for (final child in children)
            SizedBox(width: inline ? width : bounds.maxWidth, child: child),
        ],
      );
    },
  );
}

class CustomerArchiveRow extends StatelessWidget {
  const CustomerArchiveRow(
    this.label, {
    super.key,
    required this.child,
    this.mandatory = false,
  });
  final String label;
  final Widget child;
  final bool mandatory;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context);
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: scale.scale(48)),
      child: Row(
        children: [
          SizedBox(
            width: scale.scale(label.length > 4 ? 84 : 68),
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: salesMuted,
                      fontSize: TabletUi.tableText,
                    ),
                  ),
                ),
                if (mandatory)
                  const Text(
                    ' *',
                    semanticsLabel: '必填',
                    style: TextStyle(color: salesErrorInk),
                  ),
              ],
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// Customer and supplier editors use the same field labels, validation and input style.
class CustomerArchiveInput extends StatelessWidget {
  const CustomerArchiveInput({
    super.key,
    required this.label,
    required this.maxLength,
    required this.enabled,
    this.controller,
    this.value,
    this.onChanged,
    this.keyboardType,
    this.check,
    this.required = false,
    this.hint,
  });

  final String label;
  final String? hint, value;
  final TextEditingController? controller;
  final int maxLength;
  final bool enabled, required;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final String? Function(String)? check;

  @override
  Widget build(BuildContext context) => CustomerArchiveRow(
    label,
    mandatory: required,
    child: Semantics(
      label: label,
      child: TextFormField(
        key: ValueKey(('customer-field', label)),
        controller: controller,
        initialValue: value,
        enabled: enabled,
        maxLength: maxLength,
        keyboardType: keyboardType,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          hintText: hint ?? (required ? '请输入$label' : '选填'),
          counterText: '',
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 5,
            vertical: 10,
          ),
          border: const UnderlineInputBorder(),
          enabledBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: salesLineStrong),
          ),
          focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: salesPrimary, width: 2),
          ),
          errorMaxLines: 3,
        ),
        onChanged: (text) => onChanged?.call(text.trim()),
        validator: (value) {
          final text = value?.trim() ?? '';
          if (required && text.isEmpty) return '请填写$label';
          return check?.call(text);
        },
      ),
    ),
  );
}

class CustomerCodeCheck extends StatelessWidget {
  const CustomerCodeCheck({
    super.key,
    required this.checking,
    required this.onPressed,
    this.status,
    this.available,
  });
  final bool checking;
  final VoidCallback? onPressed;
  final String? status;
  final bool? available;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Tooltip(
        message: '检查客户编号',
        child: TextButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.manage_search, size: 18),
          label: Text(checking ? '检查中…' : '检查客户编号'),
        ),
      ),
      if (status != null)
        SizedBox(
          width: MediaQuery.textScalerOf(context).scale(112),
          child: Text(
            status!,
            textAlign: TextAlign.center,
            semanticsLabel: '客户编号检查结果，$status',
            style: TextStyle(
              fontSize: TabletUi.tableText,
              color: available == true ? salesIncomingInk : salesErrorInk,
            ),
          ),
        ),
    ],
  );
}

class PartnerContacts extends StatelessWidget {
  const PartnerContacts({
    super.key,
    required this.contact,
    required this.phone,
    required this.wechat,
  });

  factory PartnerContacts.form({
    required bool enabled,
    TextEditingController Function(String)? controllerFor,
    String? contact,
    String? phone,
    String? wechat,
    void Function(String, String, String)? onEdit,
  }) {
    Widget input(String field, String label, String? initial) {
      final number = field == 'phone';
      return CustomerArchiveInput(
        label: label,
        hint: number ? '手机号或座机（选填）' : null,
        keyboardType: number ? TextInputType.phone : null,
        maxLength: number ? 32 : 64,
        enabled: enabled,
        controller: controllerFor?.call(field),
        value: controllerFor == null ? initial ?? '' : null,
        onChanged: (value) => onEdit?.call(field, value, initial ?? ''),
      );
    }

    return PartnerContacts(
      contact: input('contact', '联系人', contact),
      phone: input('phone', '联系电话', phone),
      wechat: input('wechat', '微信号', wechat),
    );
  }

  final Widget contact, phone, wechat;

  @override
  Widget build(BuildContext context) => CustomerArchiveSection(
    title: '联系方式',
    icon: Icons.contact_phone_outlined,
    children: [
      CustomerArchiveGrid(minWidth: 232, children: [contact, phone, wechat]),
    ],
  );
}

class CustomerAddresses extends StatelessWidget {
  const CustomerAddresses({
    super.key,
    required this.sample,
    required this.bulk,
    this.legacy,
  });
  final Widget sample, bulk;
  final Widget? legacy;

  @override
  Widget build(BuildContext context) => CustomerArchiveSection(
    title: '收货地址',
    icon: Icons.local_shipping_outlined,
    children: [
      CustomerArchiveGrid(minWidth: 268, children: [sample, bulk]),
      ?legacy,
    ],
  );
}

class CustomerCertificates extends StatelessWidget {
  const CustomerCertificates({
    super.key,
    required this.identityNumber,
    required this.creditCode,
    required this.enabled,
    this.identityImage,
    this.backImage,
    this.licenseImage,
    required this.onImage,
    required this.onBackImage,
    required this.onLicenseImage,
  });

  final Widget identityNumber, creditCode;
  final bool enabled;
  final String? identityImage, backImage, licenseImage;
  final ValueChanged<String> onImage, onBackImage, onLicenseImage;

  @override
  Widget build(BuildContext context) => CustomerArchiveSection(
    title: '证件资料',
    icon: Icons.badge_outlined,
    trailing: const Text(
      '选填',
      style: TextStyle(color: salesMuted, fontSize: TabletUi.tableText),
    ),
    children: [
      CustomerArchiveGrid(
        minWidth: 266,
        children: [identityNumber, creditCode],
      ),
      const SizedBox(height: 10),
      CustomerArchiveGrid(
        minWidth: 216,
        children: [
          CustomerCertificateField(
            label: '身份证人像面',
            enabled: enabled,
            initialImage: identityImage,
            onChanged: onImage,
          ),
          CustomerCertificateField(
            label: '身份证国徽面',
            enabled: enabled,
            initialImage: backImage,
            onChanged: onBackImage,
          ),
          CustomerCertificateField(
            label: '营业执照图片',
            icon: Icons.description_outlined,
            enabled: enabled,
            initialImage: licenseImage,
            onChanged: onLicenseImage,
          ),
        ],
      ),
    ],
  );
}
