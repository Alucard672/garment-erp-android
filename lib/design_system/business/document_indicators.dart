import 'package:flutter/material.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart' show TIcons;

import '../foundation/sales_theme.dart';

class DocumentShareMark extends StatelessWidget {
  const DocumentShareMark(this.shared, {super.key});
  final bool shared;

  @override
  Widget build(BuildContext context) => shared
      ? const Tooltip(
          message: '已确认微信分享',
          child: Icon(
            TIcons.logo_wechat_stroke_filled,
            size: 20,
            color: Color(0xff07833e),
            semanticLabel: '已确认微信分享',
          ),
        )
      : const Text(
          '未分享',
          style: TextStyle(color: salesMuted, fontSize: TabletUi.caption),
        );
}

class DocumentEditMark extends StatelessWidget {
  const DocumentEditMark(this.modified, {super.key});
  final bool modified;

  @override
  Widget build(BuildContext context) => modified
      ? const Tooltip(
          message: '已修改',
          child: Text(
            '改',
            semanticsLabel: '已修改',
            style: TextStyle(color: salesErrorInk, fontWeight: FontWeight.bold),
          ),
        )
      : const Text(
          '—',
          semanticsLabel: '未修改',
          style: TextStyle(color: salesMuted),
        );
}
