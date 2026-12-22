import 'generated/api_schema.dart';
import 'sales_amount.dart';

List<(String, String)> orderRequirementFields({
  String? label,
  bool? sewWashLabel,
  bool? independentPackaging,
  String? dueDate,
  String? sizes,
  String? other,
}) => [
  if (dueDate != null && dueDate.isNotEmpty) ('约定交期', dueDate),
  if (sewWashLabel != null) ('踩洗唛', sewWashLabel ? '是' : '否'),
  if (independentPackaging != null) ('件包', independentPackaging ? '是' : '否'),
  if (label != null && label.trim().isNotEmpty) ('定标', label),
  if (sizes != null && sizes.trim().isNotEmpty) ('尺寸', sizes),
  if (other != null && other.trim().isNotEmpty) ('其他要求', other),
];

String orderMeasurementRequirements(
  String? text,
  List<OrderMeasurementTable>? measurements,
) => [
  if (text?.trim().isNotEmpty == true) text!.trim(),
  for (final table in measurements ?? const <OrderMeasurementTable>[])
    for (final row in table.rows)
      for (final edit in row.edits)
        [
          for (final (column, value) in row.values.indexed)
            if (!table.editableColumns.contains(column) && value.isNotEmpty)
              value,
          table.headings[edit.column],
          edit.value,
        ].join(' '),
].join('\n');

/// The SKU keeps its own terms when another style is entered or the header changes.
class OrderLineTerms {
  const OrderLineTerms({
    this.allowance = '0.00',
    this.labelOverride,
    this.sewWashLabel,
    this.independentPackaging = false,
    this.dueDate,
    this.sizeRequirements = '',
    this.measurementTables,
    this.otherRequirements = '',
  });

  final String allowance;
  final String? labelOverride;
  final bool? sewWashLabel;
  final bool independentPackaging;
  final String? dueDate;
  final String sizeRequirements;
  final List<OrderMeasurementTable>? measurementTables;
  final String otherRequirements;

  OrderLineTerms withAllowance(String value) => OrderLineTerms(
    allowance: value,
    sewWashLabel: sewWashLabel,
    independentPackaging: independentPackaging,
    dueDate: dueDate,
    labelOverride: labelOverride,
    sizeRequirements: sizeRequirements,
    measurementTables: measurementTables,
    otherRequirements: otherRequirements,
  );

  OrderLineTerms withStyleOptions({
    required bool? sewWashLabel,
    bool? independentPackaging,
    required String? dueDate,
  }) => OrderLineTerms(
    allowance: allowance,
    labelOverride: labelOverride,
    sewWashLabel: sewWashLabel,
    independentPackaging: independentPackaging ?? this.independentPackaging,
    dueDate: dueDate,
    sizeRequirements: sizeRequirements,
    measurementTables: measurementTables,
    otherRequirements: otherRequirements,
  );

  OrderLineTerms withLabel(String value) => OrderLineTerms(
    allowance: allowance,
    sewWashLabel: sewWashLabel,
    independentPackaging: independentPackaging,
    dueDate: dueDate,
    labelOverride: value,
    sizeRequirements: sizeRequirements,
    measurementTables: measurementTables,
    otherRequirements: otherRequirements,
  );

  String? priceAfter(String? original) {
    final price = salesCents(original);
    final reduction = salesCents(allowance);
    if (price == null || reduction == null || reduction > price) return null;
    return salesCentsText(price - reduction);
  }

  Map<String, dynamic> toJson() => {
    'unit_discount_amount': allowance,
    'label_override': labelOverride,
    if (sewWashLabel != null) 'sew_wash_label': sewWashLabel,
    'independent_packaging': independentPackaging,
    if (dueDate != null) 'style_due_date': dueDate,
    'size_requirements': sizeRequirements,
    if (measurementTables != null)
      'measurement_tables': measurementTables!
          .map((table) => table.toJson())
          .toList(),
    'other_requirements': otherRequirements,
  };

  factory OrderLineTerms.fromJson(Map<String, dynamic> json) => OrderLineTerms(
    allowance: json['unit_discount_amount'] as String? ?? '0.00',
    labelOverride: json['label_override'] as String?,
    sewWashLabel: json['sew_wash_label'] as bool?,
    independentPackaging: json['independent_packaging'] == true,
    dueDate: json['style_due_date'] as String?,
    sizeRequirements: json['size_requirements'] as String? ?? '',
    measurementTables: (json['measurement_tables'] as List?)
        ?.map(
          (table) =>
              OrderMeasurementTable.fromJson(table as Map<String, dynamic>),
        )
        .toList(),
    otherRequirements: json['other_requirements'] as String? ?? '',
  );
}
