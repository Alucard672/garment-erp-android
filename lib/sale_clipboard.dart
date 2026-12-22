import 'api.dart';
import 'draft.dart';
import 'generated/api_schema.dart';

typedef SaleClipboardLine = ({
  String code,
  String color,
  String size,
  int quantity,
});

List<SaleClipboardLine> parseSaleClipboard(String text) {
  final result = <SaleClipboardLine>[];
  for (final (index, line) in text.split(RegExp(r'\r?\n')).indexed) {
    if (line.trim().isEmpty) continue;
    final fields = line.split('\t').map((field) => field.trim()).toList();
    if (fields.length == 4 &&
        fields[0] == '款号' &&
        fields[1] == '颜色' &&
        fields[2] == '尺码' &&
        fields[3] == '数量' &&
        result.isEmpty) {
      continue;
    }
    final quantity = fields.length == 4 ? int.tryParse(fields[3]) : null;
    if (quantity == null ||
        quantity < 1 ||
        quantity > 99999999 ||
        fields.take(3).any((value) => value.isEmpty)) {
      throw FormatException('第 ${index + 1} 行应为款号、颜色、尺码、数量，数量须为正整数。');
    }
    result.add((
      code: fields[0],
      color: fields[1],
      size: fields[2],
      quantity: quantity,
    ));
  }
  if (result.isEmpty) throw const FormatException('请先粘贴货品明细。');
  if (result.length > maxSaleLines) {
    throw const FormatException('一次最多粘贴 $maxSaleLines 行明细。');
  }
  return result;
}

Future<
  ({
    List<StyleDetail> styles,
    List<({int styleId, int skuId, int quantity})> rows,
  })
>
resolveSaleClipboard(
  ErpApi api,
  String token,
  OrderDraft draft,
  List<SaleClipboardLine> lines,
) async {
  if (draft.saleLineCount + lines.length > maxSaleLines) {
    throw const FormatException('明细最多可录入 $maxSaleLines 行。');
  }
  final known = {
    for (final style in draft.styles) style.code.toLowerCase(): style,
  };
  final styles = <StyleDetail>[];
  final rows = <({int styleId, int skuId, int quantity})>[];
  for (final line in lines) {
    final code = line.code.toLowerCase();
    var style = known[code];
    if (style == null) {
      var page = 1;
      while (style == null) {
        final result = await api.styles(token, line.code, page);
        final match = result.results
            .where((item) => item.code.toLowerCase() == code)
            .firstOrNull;
        if (match != null) {
          style = await api.style(token, match.id);
          break;
        }
        if (result.next == null) {
          throw FormatException('没有找到款号 ${line.code}。');
        }
        page++;
      }
      known[code] = style;
      styles.add(style);
    }
    final sku = style.skus
        .where(
          (item) =>
              item.color.toLowerCase() == line.color.toLowerCase() &&
              item.size.toLowerCase() == line.size.toLowerCase(),
        )
        .firstOrNull;
    final label = '${line.code} ${line.color} / ${line.size}';
    if (sku == null) throw FormatException('没有找到规格 $label。');
    rows.add((styleId: style.id, skuId: sku.id, quantity: line.quantity));
  }
  return (styles: styles, rows: rows);
}
