import 'package:flutter/widgets.dart';

/// Session-scoped navigation. API authorization still applies to every operation.
class TabletAccess extends InheritedWidget {
  const TabletAccess({
    super.key,
    required this.permissions,
    this.legacySummary = false,
    this.menus,
    required super.child,
  });
  final Set<String> permissions;

  static TabletAccess? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TabletAccess>();

  final bool legacySummary;
  // null 表示未拆分的历史岗位，空集合表示没有安卓入口。
  final Set<String>? menus;
  bool permits(String key) => menus?.contains(key) ?? true;

  static const products = [
    'catalog',
    'stock',
    'movements',
    'specialGoods',
    'labels',
  ];
  static const queues = ['mine', 'claim', 'rework', 'review'];
  static const productionTabs = [
    'progress',
    'notes',
    'collaboration',
    'tracking',
  ];

  String? firstMenu(String section) {
    if (menus == null) return null;
    final keys = switch (section) {
      'products' => products,
      'work' => queues,
      'production' => productionTabs,
      _ => [section],
    };
    return keys.where(permits).firstOrNull;
  }

  bool allows(String section) {
    if (section == 'purchase') return false;
    if (menus != null) return firstMenu(section) != null;
    if (section == 'work') return samples;
    if (section == 'production') return followUp;
    return true;
  }

  bool get salesSummary =>
      legacySummary ||
      permissions.containsAll({
        'sales.view_order',
        'fulfillment.view_shipment',
      });
  bool get production =>
      permissions.contains('production.show_tablet_production');
  bool get tasks =>
      permits('progress') &&
      production &&
      permissions.contains('production.view_followuptask');
  bool get notes =>
      permits('notes') &&
      production &&
      permissions.contains('production.view_progressnote');
  bool get followUp =>
      menus == null ? tasks || notes : productionTabs.any(permits);
  bool get addNote =>
      notes &&
      permissions.containsAll({
        'production.add_progressnote',
        'sales.view_order',
      });
  bool get workRequirements =>
      production &&
      permissions.contains('product.view_style') &&
      permissions.any(
        const {
          'product.view_styleworkrequirement',
          'production.view_productionorder',
          'product.change_style',
          'product.change_styleworkrequirement',
          'production.change_productionorder',
          'product.add_styleworkfollowup',
        }.contains,
      );
  bool get samples =>
      permissions.containsAll({
        'sample.view_sampleround',
        'design.view_designbrief',
      }) &&
      (permissions.contains('sample.add_samplestepcompletion') ||
          permissions.contains('sample.review_sampleround'));

  @override
  bool updateShouldNotify(TabletAccess oldWidget) =>
      menus != oldWidget.menus ||
      permissions != oldWidget.permissions ||
      legacySummary != oldWidget.legacySummary;
}
