import 'tablet_access.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_update_panel.dart';
import 'record_pages.dart';
import 'sales_theme.dart';
import 'tablet_filter_panel.dart';

enum SalesSection {
  home('首页'),
  products('款号'),
  customers('客户档案'),
  customerReceivables('客户账款'),
  suppliers('供应商档案'),
  supplierPayables('供应商账款'),
  orders('销售订货'),
  fulfillment('销售开单'),
  purchase('采购订货'),
  returns('退货管理'),
  receipt('采购入库'),
  work('员工工作台'),
  production('生产跟单'),
  staff('员工管理'),
  password('修改密码'),
  appUpdate('应用更新');

  const SalesSection(this.label);
  final String label;

  static final _orderCode = RegExp(
    r'^(?:SO-[0-9A-F]{14}|DH-[0-9]{6,})$',
    caseSensitive: false,
  );

  static SalesSection forScannedCode(String code) =>
      RegExp(r'^SYGD-[0-9]+$', caseSensitive: false).hasMatch(code.trim())
      ? work
      : _orderCode.hasMatch(code.trim())
      ? orders
      : products;
}

enum _SalesMenu {
  products('货品管理', Icons.checkroom_outlined, [SalesSection.products]),
  partners('往来管理', Icons.people_outline, [
    SalesSection.customers,
    SalesSection.customerReceivables,
    SalesSection.suppliers,
    SalesSection.supplierPayables,
  ]),
  purchase('采购管理', Icons.shopping_cart_outlined, [SalesSection.receipt]),
  orders('销售订货', Icons.assignment_outlined, [SalesSection.orders]),
  sales('销售开单', Icons.receipt_long_outlined, [SalesSection.fulfillment]),
  returns('退货管理', Icons.assignment_return_outlined, [SalesSection.returns]),
  work('员工工作台', Icons.assignment_ind_outlined, [SalesSection.work]),
  production('生产跟单', Icons.factory_outlined, [SalesSection.production]),
  settings('系统设置', Icons.settings_outlined, [
    SalesSection.staff,
    SalesSection.password,
    SalesSection.appUpdate,
  ]);

  const _SalesMenu(this.label, this.icon, this.sections);
  final String label;
  final IconData icon;
  final List<SalesSection> sections;

  List<SalesSection> visible(TabletAccess? access) => sections
      .where((s) => access?.menus == null || access!.allows(s.name))
      .toList();

  static _SalesMenu? of(SalesSection section) => switch (section) {
    SalesSection.home => null,
    // The legacy purchase viewer has no destination in the sales app.
    SalesSection.purchase => purchase,
    _ => values.firstWhere((menu) => menu.sections.contains(section)),
  };
}

class SalesShell extends StatelessWidget {
  const SalesShell({
    super.key,
    required this.section,
    required this.onNavigate,
    required this.onScan,
    required this.onLogout,
    required this.child,
    this.workspaceKey,
    this.updateNotice,
    this.onOpenGallery,
    this.homeIdentity,
    this.workEnabled = false,
  });

  final SalesSection section;
  final bool workEnabled;
  final ValueChanged<SalesSection> onNavigate;
  final VoidCallback? onScan;
  final VoidCallback? onLogout;
  final Widget child;
  final GlobalKey<WorkspaceDetailsState>? workspaceKey;
  final Widget? updateNotice;
  final VoidCallback? onOpenGallery;
  final String? homeIdentity;

  @override
  Widget build(BuildContext context) {
    final menu = _SalesMenu.of(section);
    final sections =
        menu?.visible(TabletAccess.of(context)) ?? const <SalesSection>[];
    final railWidth = TabletUi.railWidth(context);
    return Scaffold(
      backgroundColor: salesPaper,
      body: SafeArea(
        child: Row(
          children: [
            SizedBox(
              width: railWidth,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: salesRail,
                  border: Border(right: BorderSide(color: salesLine)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      color: salesRail,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 8,
                      ),
                      child: const Column(
                        children: [
                          SalesBrand(compact: true),
                          _InstalledVersion(),
                        ],
                      ),
                    ),
                    const Divider(
                      height: 1,
                      indent: 12,
                      endIndent: 12,
                      color: salesRailDivider,
                    ),
                    Expanded(
                      child: _SalesNavigation(
                        workEnabled: workEnabled,
                        section: section,
                        onNavigate: onNavigate,
                      ),
                    ),
                    const Divider(
                      height: 1,
                      indent: 12,
                      endIndent: 12,
                      color: salesRailDivider,
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: salesRailForeground,
                      ),
                      onPressed: onLogout,
                      icon: const Icon(Icons.logout, size: 16),
                      label: const Text('退出登录'),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (menu != null &&
                      menu.sections.length > 1 &&
                      sections.isNotEmpty)
                    SalesTabs(
                      labels: [for (final item in sections) item.label],
                      selected: sections.indexOf(section),
                      onSelect: (index) => onNavigate(sections[index]),
                      action:
                          menu == _SalesMenu.settings && onOpenGallery != null
                          ? TabletAction(
                              '组件展示中心',
                              icon: Icons.dashboard_outlined,
                              onPressed: onOpenGallery,
                            )
                          : null,
                    ),
                  Expanded(
                    child: WorkspaceDetails(
                      key: workspaceKey,
                      section: section,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (menu == null)
                            Container(
                              constraints: const BoxConstraints(minHeight: 56),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              decoration: const BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(color: salesLine),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Text(
                                    '销售工作台',
                                    style: salesWorkbenchTitleStyle,
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Text(
                                      homeIdentity ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: salesMuted),
                                    ),
                                  ),
                                  SaleToolbarScope(
                                    compact: false,
                                    paddedTargets: true,
                                    child: TabletAction(
                                      '扫码',
                                      onPressed: onScan,
                                      icon: Icons.qr_code_scanner,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ?updateNotice,
                          Expanded(
                            child: ColoredBox(color: salesCanvas, child: child),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InstalledVersion extends StatefulWidget {
  const _InstalledVersion();

  @override
  State<_InstalledVersion> createState() => _InstalledVersionState();
}

class _InstalledVersionState extends State<_InstalledVersion> {
  late final _version = _readVersion();

  Future<String?> _readVersion() async {
    try {
      final version = await AppUpdateSource.channel
          .invokeMapMethod<String, dynamic>('version');
      final name = version?['name'];
      return name is String && name.trim().isNotEmpty ? name.trim() : null;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<String?>(
    future: _version,
    builder: (context, snapshot) => snapshot.data == null
        ? const SizedBox.shrink()
        : Text(
            snapshot.data!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: salesRailForeground,
              fontSize: TabletUi.caption,
            ),
          ),
  );
}

class _SalesNavigation extends StatelessWidget {
  const _SalesNavigation({
    required this.workEnabled,
    required this.section,
    required this.onNavigate,
  });

  final SalesSection section;
  final bool workEnabled;
  final ValueChanged<SalesSection> onNavigate;

  @override
  Widget build(BuildContext context) {
    final active = _SalesMenu.of(section);
    final access = TabletAccess.of(context);
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
        children: [
          if (access?.allows('home') ?? true)
            _row(
              SalesSection.home.label,
              Icons.home_outlined,
              active == null,
              () => onNavigate(SalesSection.home),
            ),
          for (final menu in _SalesMenu.values)
            if (menu.visible(access).isNotEmpty &&
                (menu != _SalesMenu.work || workEnabled) &&
                (menu != _SalesMenu.production ||
                    TabletAccess.of(context)?.followUp == true)) ...[
              if (menu == _SalesMenu.orders || menu == _SalesMenu.settings)
                const Divider(
                  height: 14,
                  indent: 8,
                  endIndent: 8,
                  color: salesRailDivider,
                )
              else
                const SizedBox(height: 2),
              _row(menu.label, menu.icon, active == menu, () {
                if (active != menu) onNavigate(menu.visible(access).first);
              }),
            ],
        ],
      ),
    );
  }

  Widget _row(String label, IconData icon, bool selected, VoidCallback onTap) {
    final foreground = selected ? salesPrimary : salesRailForeground;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? salesRailSelection : Colors.transparent,
        borderRadius: BorderRadius.circular(salesControlRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 3,
                  height: selected ? 18 : 0,
                  decoration: BoxDecoration(
                    color: salesPrimary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      children: [
                        Icon(icon, size: 16, color: foreground),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: foreground,
                              fontSize: TabletUi.body,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const salesRailDivider = Color(0xff38574e);
