import 'package:flutter/material.dart';

import '../../erp_environment.dart';
import '../foundation/sales_theme.dart';
import 'gallery_business.dart';
import 'gallery_controls.dart';
import 'gallery_foundations.dart';

/// Preview builds explicitly opt in; switching to production hides the entry.
bool enableDesignGallery(
  ErpEnvironment environment, {
  required String username,
  bool previewBuild = const bool.fromEnvironment('ERP_DESIGN_GALLERY'),
  String reviewers = const String.fromEnvironment(
    'ERP_DESIGN_GALLERY_REVIEWERS',
  ),
}) =>
    previewBuild &&
    environment != ErpEnvironment.production &&
    username.isNotEmpty &&
    reviewers.split(',').any((reviewer) => reviewer.trim() == username);

enum _Category {
  foundation('基础样式', Icons.palette_outlined),
  controls('按钮与输入', Icons.tune_outlined),
  table('筛选与表格', Icons.table_chart_outlined),
  overlays('导航与反馈', Icons.layers_outlined),
  business('业务组件', Icons.checkroom_outlined),
  templates('页面模板', Icons.dashboard_outlined);

  const _Category(this.label, this.icon);
  final String label;
  final IconData icon;
}

class DesignSystemGallery extends StatefulWidget {
  const DesignSystemGallery({super.key});

  @override
  State<DesignSystemGallery> createState() => _DesignSystemGalleryState();
}

class _DesignSystemGalleryState extends State<DesignSystemGallery> {
  var _selected = _Category.foundation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: TabletBackButton(onPressed: () => Navigator.maybePop(context)),
        title: const Text('组件展示中心'),
      ),
      body: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: MediaQuery.textScalerOf(
                context,
              ).scale(130).clamp(130, 220).toDouble(),
              decoration: const BoxDecoration(
                color: salesPaper,
                border: Border(right: BorderSide(color: salesLine)),
              ),
              child: ListView(
                padding: const EdgeInsets.all(8),
                children: [
                  for (final category in _Category.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Semantics(
                        selected: category == _selected,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            alignment: Alignment.centerLeft,
                            minimumSize: const Size(
                              0,
                              kMinInteractiveDimension,
                            ),
                            foregroundColor: category == _selected
                                ? salesPrimary
                                : salesMuted,
                            backgroundColor: category == _selected
                                ? salesPrimaryLight
                                : null,
                          ),
                          icon: Icon(category.icon, size: 18),
                          label: Text(category.label),
                          onPressed: () => setState(() => _selected = category),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                key: PageStorageKey(_selected),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      _selected.label,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 12),
                  switch (_selected) {
                    _Category.foundation => const GalleryFoundations(),
                    _Category.controls => const GalleryControls(),
                    _Category.table => const GalleryTable(),
                    _Category.overlays => const GalleryOverlays(),
                    _Category.business => const GalleryBusiness(),
                    _Category.templates => const GalleryTemplates(),
                  },
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
