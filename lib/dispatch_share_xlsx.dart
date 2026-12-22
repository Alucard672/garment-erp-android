import 'dart:typed_data';

import 'dispatch_share_data.dart';
import 'export_workbook.dart';

/// The photo map contains PNG thumbnails keyed by source order line ID.
Uint8List buildDispatchWorkbook(
  DispatchShareData data,
  Map<int, Uint8List> photos,
) => buildExportWorkbook(
  name: '欠单明细',
  title: data.title,
  subtitle: '明细查询时间 ${data.queriedText}',
  columns: DispatchShareData.columns,
  widths: const [16, 13, 14, 14, 13, 10, 11, 11, 17],
  entries: [
    for (final row in data.rows)
      (
        values: data.values(
          row,
          hasPhoto: photos[row.line.orderLineId] != null,
        ),
        photo: photos[row.line.orderLineId],
      ),
  ],
  summary: [
    ['合计', '', '', '', '', '', data.ordered, data.pending, data.packed],
    if (data.needsReview) ['有明细的已加入配货数超过未发数，请核对'],
  ],
);
