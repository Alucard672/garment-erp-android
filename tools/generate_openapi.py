# /// script
# requires-python = ">=3.12"
# dependencies = ["pyyaml==6.0.3"]
# ///
"""Generate the Dart bindings used by this app from the API contract snapshot."""
from pathlib import Path
import re

import yaml


ROOT = Path(__file__).resolve().parent.parent
SCHEMA = yaml.safe_load((ROOT / "openapi/schema.yaml").read_text())
COMPONENTS = SCHEMA["components"]["schemas"]
MODELS = (
    "PortalGrantRead", "PortalRead", "PortalWrite", "ParcelRead", "ParcelPage", "ParcelWrite",
    "WorkNode", "SampleTask", "WorkPage", "ClaimStepWrite", "StepCompletionWrite", "StepDecision",
    "BomCostSnapshot", "ReceiptReference", "PurchasedColor", "YarnReportRead",
    "CustomerStylePrice", "CustomerStylePriceRead", "CustomerStylePriceWrite", "CustomerStylePricePage",
    "ReportRead", "ReportList", "SheetSections", "SheetPrice", "CustomerSheet", "QuoteRow", "AssortmentQuoteWrite", "AssortmentQuoteRead",
    "AssortmentShareRead", "AssortmentShareWrite",
    "WorkRequirementWrite", "PatchedWorkRequirementEdit", "PatchedStyleSalesWrite",
    "PhotoRead", "WorkRequirementRead", "WorkRequirementCollection", "WorkFollowUpRead",
    "OrderDepositCapabilities", "OrderDepositRefundWrite", "OrderDepositRefundRead", "ShipmentDepositRead",
    "ShipmentReservationSource", "ShipmentEvent", "ShipmentHistory", "DispatchGroup", "DispatchLine", "PaginatedDispatchLineList",
    "DispatchPickWrite", "DispatchPickItem", "DispatchPickPosted", "PaginatedDispatchPickReadList",
    "LabelCategory", "LabelCategorySettings", "RevisedLine", "SaleRevision", "SpecialGoodData", "FieldError", "ApiError", "LabelRequirements", "LoginRequest", "PasswordChange", "LoginResult", "EmployeeCapabilities", "DispatchWarehouse", "Customer", "CustomerPricingTagRead", "PaginatedCustomerPricingTagReadList", "CustomerReceivable", "Sku",
    "CustomerReceivableDetail", "ShipmentReceivable", "CustomerReceiptRead",
    "CustomerReceiptWrite", "ReceiptAllocation", "Style", "StyleDetail", "StyleSpecificationRead", "BomLineRead", "Measurement", "CareLabel",
    "ProfileRead", "StyleRouteRead", "ProcessSnapshot", "AttributeRead", "PersonnelRead", "SizeRowRead", "SizeCellRead", "SizeWeight", "SizeTableOptions",
    "PaginatedCustomerList", "PaginatedStyleList", "StyleCatalogRead",
    "OrderRead", "OrderLineRead", "OrderMeasurementTable", "OrderMeasurementRow", "OrderMeasurementEdit", "PaginatedOrderReadList", "PaymentBreakdown", "OrderItemWrite", "OrderWrite",
    "DictionaryEntry", "WarehouseRead", "PaginatedWarehouseReadList", "AvailabilityLine", "ShipmentAvailability",
    "OrderShipmentRevision", "PricedShipmentItemWrite", "ShipmentWrite", "CombinedShipmentWrite", "ShipmentItemWrite", "ShipmentPosted", "ShipmentRead", "DirectShipmentWrite", "PaginatedShipmentReadList",
    "PurchaseOrderRead", "PurchaseLineRead", "PurchaseUnitTotal", "PaginatedPurchaseOrderReadList",
    "ReturnRequestRead", "PaginatedReturnRequestReadList", "StockRead", "PaginatedStockReadList", "StockStyleRead",
    "FollowUpRead", "FollowUpDetail", "FollowUpOptions", "FollowUpVariant",
    "FollowUpWrite", "FollowUpComplete", "FollowUpResultData",
    "ProgressNoteRead", "PaginatedProgressNoteReadList", "StaffRead", "PaginatedStaffReadList",
    "StaffManagementRead", "StaffDefaultWarehouseWrite", "StaffManagementOptions", "StaffPasswordReset",
    "StaffCreateWrite", "StaffPositionOption", "StaffPositionSelectionWrite", "PatchedStaffEditWrite",
    "HomeDay", "HomeStyle", "HomeRecord", "HomeQueue", "SalesDashboard", "SalesSummary", "ShipmentLineRead", "StockMovementRead",
    "CustomerWrite", "CustomerIdentifiersRead", "CustomerCodeAvailability", "PurchaseWrite", "PurchaseItemWrite", "SupplierRead", "SupplierWrite", "StoreRead",
    "Material", "MaterialDetail", "MaterialProfileRead", "MaterialColorRead", "MaterialSpec",
    "SalesReturnRead", "SalesReturnWrite", "SalesReturnLineRead", "ReturnWrite", "ProgressWrite", "ReceiptRead", "ReceiptLineRead",
    "ReceiptWrite", "ReceiptLineWrite",
    "GarmentPayableCapabilities", "SupplierBalanceRead", "PaginatedSupplierBalanceReadList",
    "GarmentPayableRead", "PaginatedGarmentPayableReadList", "GarmentPayableDetail",
    "GarmentPaymentRead", "GarmentPaymentWrite", "GarmentPaymentReverse",
)
ENUMS = ("PaymentMethodEnum", "SaleStatusEnum", "OrderTypeEnum", "OrderLineTypeEnum", "ReturnTypeEnum", "ShareTemplateEnum")
COMPATIBLE_OPTIONAL_FIELDS = {
    "SalesSummary": {"dashboard"},
    "Customer": {"active", "pricing_adjustment"},
    "SupplierRead": {"active"},
    "Material": {"active"},
    "MaterialDetail": {"active", "yarn_reports"},
    "WarehouseRead": {"active"},
    "StaffManagementRead": {
        "can_change_default_warehouse", "can_change_positions", "positions",
        "can_change_name", "can_change_status", "can_edit_positions", "can_reset_password",
    },
    "StockRead": {"warehouse_id", "sku_id"},
    "StockMovementRead": {"source_document_code"},
    "CustomerReceivableDetail": {"return_amount"},
    "BomLineRead": {"material_has_image", "costing", "gross_quantity", "id", "material_type", "material_base_unit", "supplier_name"},
    "WorkRequirementCollection": {"may_create"},
    "Style": {"has_style_image", "sale_status", "is_new"},
    "StyleDetail": {"sales_version", "may_edit_sales", "can_mark_new", "is_new", "has_style_image", "active", "sale_status"},
    "StyleSpecificationRead": {"profile", "size_table", "has_style_image", "has_care_image", "style_image_ids", "size_options"},
    "CareLabel": {"template_name"},
    "OrderRead": {"multiple_due_dates", "summary_due_date", "deposit_refunded_amount", "deposit_refunds", "can_refund_deposit", "deposit_paid_amount", "deposit_remaining_amount", "deposit_payment_method", "order_type", "clerk_name", "clerk_id", "customer_id", "status", "label_requirement", "deposit_percent", "deposit_amount", "payment_term_days", "payment_due_on"},
    "OrderLineRead": {"sew_wash_label", "independent_packaging", "style_due_date", "use_promotion_price", "style_id", "special_name", "sale_status", "unit_discount_amount", "label_override", "size_requirements", "measurement_tables", "other_requirements", "order_type"},
    "DispatchLine": {"clerk_name", "deposit_paid_amount", "deposit_remaining_amount"},
    "ShipmentReceivable": {"deposit_applied_amount"},
    "ShipmentRead": {"deposit_applied_amount", "deposit_allocations", "is_combined", "warehouse_id", "order_id", "can_edit_order_lines", "can_edit_order_line_prices", "can_edit", "has_shared_version", "can_copy", "is_void", "replaces_code", "business_date", "is_direct", "customer_id", "clerk_id", "clerk_name", "payment_method", "receivable_amount",
                     "paid_amount", "gross_amount", "settled_amount", "outstanding_amount", "label_requirement", "payment_breakdown"},
    "ShipmentLineRead": {"source_order_id", "source_order_code", "use_promotion_price", "order_line_id", "style_id", "special_name", "sale_status", "reservation_sources"},
    "PurchaseOrderRead": {"total_amount"},
    "PurchaseLineRead": {"pending_quantity", "subtotal", "garment_color", "production_order_code", "receipt_warehouse_name",
                         "gross_received_quantity", "returned_quantity", "net_received_quantity"},
    "PurchaseUnitTotal": {"gross_received_quantity", "returned_quantity", "net_received_quantity"},
    "ReceiptRead": {"operator_name", "business_date", "warehouse_id", "is_production_receipt"},
    "ReceiptLineRead": {"style_id", "sku_id"},
    "StyleCatalogRead": {"sale_status", "is_new"},
    "ProgressNoteRead": {"sale_status"},
    "ReturnRequestRead": {"special_name"},
}


LIFECYCLE_FIELDS = ("id", "code", "notes", "share_confirmed_at", "revision", "is_void", "is_modified", "can_edit", "can_void", "can_copy", "can_edit_notes")
LIFECYCLE_MODELS = ("ReceiptRead", "OrderRead", "PurchaseOrderRead", "ReturnRequestRead")
for model in LIFECYCLE_MODELS:
    COMPATIBLE_OPTIONAL_FIELDS.setdefault(model, set()).update(
        {"is_void", "is_modified", "is_executed", "can_edit", "can_void", "can_copy", "can_edit_notes", "revision"}
    )


for model in ("ShipmentRead", "SalesReturnRead", "ReceiptRead", "CustomerReceiptRead"):
    COMPATIBLE_OPTIONAL_FIELDS.setdefault(model, set()).update({"is_modified", "can_edit_notes"})

# A test or older API can still return the document's name without its code.
for model in ("OrderRead", "ShipmentRead", "SalesReturnRead", "ReturnRequestRead"):
    COMPATIBLE_OPTIONAL_FIELDS.setdefault(model, set()).add("customer_code")


def string_enum_ref(schema):
    name = schema.get("$ref", "").split("/")[-1]
    values = COMPONENTS.get(name, {}).get("enum", [])
    return bool(values) and all(isinstance(value, str) for value in values)


def enum_name(schema):
    for option in schema.get("oneOf", [schema]):
        name = option.get("$ref", "").split("/")[-1]
        if name in ENUMS:
            return name
    return None


def dart_type(schema):
    if schema.get("additionalProperties") == {"type": "array", "items": {"type": "string"}}:
        return "Map<String, List<String>>"
    if schema.get("type") == "object" and schema.get("additionalProperties") == {"type": "string"}:
        return "Map<String, String>"
    if name := enum_name(schema):
        return name.removesuffix("Enum")
    if string_enum_ref(schema) or (schema.get("allOf") and all(map(string_enum_ref, schema["allOf"]))):
        return "String"
    if "$ref" in schema:
        return schema["$ref"].split("/")[-1]
    if schema.get("type") == "array":
        return f"List<{dart_type(schema['items'])}>"
    if schema.get("oneOf") and all(option.get("type") == "string" or string_enum_ref(option) or (schema.get("nullable") and option.get("$ref") == "#/components/schemas/NullEnum") for option in schema["oneOf"]):
        return "String"
    return {"integer": "int", "string": "String", "boolean": "bool"}[schema["type"]]


def decode(schema, expression):
    if schema.get("additionalProperties") == {"type": "array", "items": {"type": "string"}}:
        return f"({expression} as Map<String, dynamic>).map((key, value) => MapEntry(key, List<String>.from(value as List)))"
    if schema.get("type") == "object" and schema.get("additionalProperties") == {"type": "string"}:
        return f"Map<String, String>.from({expression} as Map)"
    if enum_name(schema):
        return f"{dart_type(schema)}.fromCode({expression} as String?)"
    if "$ref" in schema and not string_enum_ref(schema):
        return f"{dart_type(schema)}.fromJson({expression} as Map<String, dynamic>)"
    if schema.get("type") == "array":
        item = decode(schema["items"], "item")
        return f"({expression} as List<dynamic>).map((item) => {item}).toList(growable: false)"
    return f"{expression} as {dart_type(schema)}"


def camel_case(name):
    return re.sub(r"_(\w)", lambda match: match[1].upper(), name)


def generate_enum(name):
    component = COMPONENTS[name]
    labels = dict(re.findall(r"^\* `([^`]+)` - (.+)$", component["description"], re.M))
    dart_name = name.removesuffix("Enum")
    entries = [f"  {camel_case(code)}('{code}', '{labels[code]}')" for code in component["enum"]]
    return [
        f"enum {dart_name} {{", ",\n".join(entries) + ";", "",
        f"  const {dart_name}(this.code, this.label);",
        "  final String code;", "  final String label;", "",
        f"  static {dart_name}? fromCode(String? code) {{",
        "    for (final method in values) {",
        "      if (method.code == code) return method;",
        "    }", "    return null;", "  }", "}", "",
    ]


def generate_model(name):
    component = COMPONENTS[name]
    fields = {
        key: {**schema["allOf"][0], **schema} if len(schema.get("allOf", [])) == 1 else schema
        for key, schema in component["properties"].items()
    }
    if name == "PaginatedDispatchPickReadList":
        # Picks use DispatchLine with separate pagination metadata.
        assert COMPONENTS["DispatchPickRead"]["properties"] == COMPONENTS["DispatchLine"]["properties"]
        fields["results"] = {**fields["results"], "items": {"$ref": "#/components/schemas/DispatchLine"}}
    required = set(component.get("required", [])) - COMPATIBLE_OPTIONAL_FIELDS.get(name, set())
    interface = " implements LifecycleDocument" if name in LIFECYCLE_MODELS else ""
    class_name = "CatalogMaterial" if name == "Material" else name
    lines = [f"class {class_name}{interface} {{", f"  const {class_name}({{"]
    for key, schema in fields.items():
        optional = key not in required or schema.get("nullable")
        lines.append(f"    {'' if optional else 'required '}this.{camel_case(key)},")
    lines += ["  });", ""]
    for key, schema in fields.items():
        optional = key not in required or schema.get("nullable")
        if name in LIFECYCLE_MODELS and key in LIFECYCLE_FIELDS:
            lines.append("  @override")
        lines.append(f"  final {dart_type(schema)}{'?' if optional else ''} {camel_case(key)};")
    lines += ["", f"  factory {class_name}.fromJson(Map<String, dynamic> json) => {class_name}("]
    for key, schema in fields.items():
        expression = f"json['{key}']"
        value = decode(schema, expression)
        if key not in required or schema.get("nullable"):
            value = f"{expression} == null ? null : {value}"
        lines.append(f"    {camel_case(key)}: {value},")
    lines += ["  );", "", "  Map<String, dynamic> toJson() => {"]
    for key, schema in fields.items():
        field = camel_case(key)
        optional = key not in required or schema.get("nullable")
        if enum_name(schema):
            field += ("?" if optional else "") + ".code"
        elif "$ref" in schema and not string_enum_ref(schema):
            field += ("?" if optional else "") + ".toJson()"
        elif schema.get("type") == "array" and "$ref" in schema["items"] and not string_enum_ref(schema["items"]):
            field += ("?" if optional else "") + ".map((item) => item.toJson()).toList()"
        guard = f"if ({field} != null) " if name in {"OrderItemWrite", "RevisedLine"} and key in {"sku_id", "special_name", "special_code", "unit_price", "discount_percent", "sale_price"} else ""
        if name in {"OrderItemWrite", "RevisedLine"} and key in {
            "order_line_id", "unit_discount_amount", "unit_price_adjustment", "entered_unit_price", "expected_unit_price", "style_due_date", "sew_wash_label", "independent_packaging",
            "label_override", "size_requirements", "measurement_tables", "other_requirements", "order_type"
        }:
            guard = f"if ({field} != null) "
        if key in {"share_template", "use_promotion_price", "expected_pick_id", "pick_id"} and key not in required:
            guard = f"if ({field} != null) "
        if name in {"WorkRequirementWrite", "PatchedWorkRequirementEdit", "PatchedStyleSalesWrite", "SupplierWrite"} and key not in required:
            guard = f"if ({field} != null) "
        if name == "ReceiptWrite" and key in {"supplier_id", "paid_amount", "payment_method"}:
            guard = f"if ({field} != null) "
        if name == "SalesReturnWrite" and key == "return_type":
            guard = f"if ({field} != null) "
        if name == "CustomerWrite" and key in {"contact", "wechat", "pricing_tag_id", "identity_number", "unified_credit_code", "identity_image", "identity_back_image", "license_image"}:
            guard = f"if ({field} != null) "
        if key == "expected_deposit_applied_amount" and key not in required:
            guard = f"if ({field} != null) "
        if name == "OrderWrite" and key in {"order_type", "deposit_percent", "payment_term_days", "deposit_paid_amount", "deposit_payment_method"}:
            guard = f"if ({field} != null) "
        if name == "DirectShipmentWrite" and key in {"payment_breakdown", "debt_transfers"}:
            guard = f"if ({field} != null) "
        if name == "PurchaseItemWrite" and key in {"item", "unit", "material_id", "color_code", "garment_color"}:
            guard = f"if ({field} != null) "
        if name in {"DispatchPickItem", "AssortmentShareWrite", "AssortmentQuoteWrite", "CustomerSheet"} and key not in required:
            guard = f"if ({camel_case(key)} != null) "
        if key == "label_requirement" and key not in required:
            guard = f"if ({field} != null) "
        lines.append(f"    {guard}'{key}': {field},")
    lines += ["  };", "}", ""]
    return lines


lines = ["// Generated from openapi/schema.yaml. Do not edit.", "", "abstract final class ApiPath {"]
for path, methods in SCHEMA["paths"].items():
    for operation in methods.values():
        name = camel_case(operation["operationId"])
        if path_fields := re.findall(r"\{(\w+)\}", path):
            parameters = {p["name"]: p["schema"] for p in operation.get("parameters", []) if p["in"] == "path"}
            arguments = ", ".join(f"{dart_type(parameters[field])} {camel_case(field)}" for field in path_fields)
            template = re.sub(r"\{(\w+)\}", lambda match: "$" + camel_case(match[1]), path)
            lines.append(f"  static String {name}({arguments}) => '{template}';")
        else:
            lines.append(f"  static const {name} = '{path}';")
lines += ["}", ""]
for name in ENUMS:
    lines += generate_enum(name)
lines += ["abstract interface class LifecycleDocument {"]
for field in LIFECYCLE_FIELDS:
    schema = COMPONENTS["OrderRead"]["properties"][field]
    nullable = "" if field in {"id", "code"} else "?"
    lines.append(f"  {dart_type(schema)}{nullable} get {camel_case(field)};")
lines += ["}", ""]
for model in MODELS:
    lines += generate_model(model)
(ROOT / "lib/generated/api_schema.dart").write_text("\n".join(lines))
