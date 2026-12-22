import 'package:flutter/widgets.dart';
import 'package:garment_erp_android/tablet_access.dart';

Widget withProduction(BuildContext context, Widget? child) => TabletAccess(
  permissions: const {
    'production.show_tablet_production',
    'production.view_followuptask',
    'production.view_progressnote',
    'product.view_style',
    'product.view_styleworkrequirement',
  },
  child: child!,
);
