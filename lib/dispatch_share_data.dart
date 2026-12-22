import 'dispatch_basket.dart';
import 'generated/api_schema.dart';

typedef DispatchShareRow = ({DispatchLine line, int packed});

class DispatchShareData {
  DispatchShareData({
    required this.customer,
    required this.queriedAt,
    required Iterable<DispatchShareRow> rows,
  }) : rows = List.unmodifiable(rows);

  static Iterable<DispatchLine> selectedPage(
    Iterable<DispatchLine> page,
    Iterable<int> selectedIds,
    String customerKey,
  ) {
    final ids = selectedIds.toSet();
    return page.where(
      (line) =>
          line.customerId.toString() == customerKey &&
          ids.contains(line.orderLineId),
    );
  }

  final String customer;
  final DateTime queriedAt;
  final List<DispatchShareRow> rows;

  String get title => '$customer｜欠单明细';
  String get queriedText => _chinaTime(queriedAt);

  static String _chinaTime(DateTime time) => time
      .toUtc()
      .add(const Duration(hours: 8))
      .toIso8601String()
      .replaceFirst('T', ' ')
      .substring(0, 16);
  String fileName(DateTime generatedAt) {
    final safeName = customer
        .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '_')
        .trim();
    return '${String.fromCharCodes(safeName.runes.take(48))}-欠单明细-${_chinaTime(generatedAt).substring(0, 10)}.xlsx';
  }

  int get ordered => rows.fold(0, (total, row) => total + row.line.quantity);
  int get pending => rows.fold(0, (total, row) => total + row.line.pending);
  int get packed => rows.fold(0, (total, row) => total + row.packed);
  bool get needsReview => rows.any((row) => row.packed > row.line.pending);

  static const columns = [
    '款号',
    '款式图片',
    '订货日期',
    '交货日期',
    '颜色',
    '尺码',
    '订货数',
    '未发数',
    '已加入配货数',
  ];

  List<Object> values(DispatchShareRow row, {required bool hasPhoto}) => [
    row.line.styleCode,
    hasPhoto ? '' : '—',
    row.line.orderDate,
    row.line.dueDate ?? '—',
    row.line.color,
    row.line.size,
    row.line.quantity,
    row.line.pending,
    row.packed,
  ];

  factory DispatchShareData.fromBasket({
    required String customer,
    required DateTime queriedAt,
    required Iterable<DispatchLine> lines,
    required Map<int, DispatchSelection> items,
  }) => DispatchShareData(
    customer: customer,
    queriedAt: queriedAt,
    rows: lines.map(
      (line) => (line: line, packed: items[line.orderLineId]?.quantity ?? 0),
    ),
  );
}
