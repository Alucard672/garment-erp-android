import 'generated/api_schema.dart';

class DocumentOrigin {
  DocumentOrigin.order(OrderRead order)
    : this._(
        order,
        '订货单',
        ApiPath.ordersUpdate,
        ApiPath.ordersCopyTemplateRetrieve,
        ApiPath.ordersVoidCreate,
      );

  DocumentOrigin.receipt(ReceiptRead receipt)
    : this._(
        receipt,
        '入库单',
        ApiPath.receiptsUpdate,
        ApiPath.receiptsCopyTemplateRetrieve,
        ApiPath.receiptsVoidCreate,
      );

  DocumentOrigin.purchase(PurchaseOrderRead purchase)
    : this._(
        purchase,
        '采购单',
        ApiPath.purchasesUpdate,
        ApiPath.purchasesCopyTemplateRetrieve,
        ApiPath.purchasesVoidCreate,
      );

  DocumentOrigin.returnRequest(ReturnRequestRead request)
    : this._(
        request,
        '退货申请',
        ApiPath.returnsUpdate,
        ApiPath.returnsCopyTemplateRetrieve,
        ApiPath.returnsVoidCreate,
      );

  DocumentOrigin._(
    this.record,
    this.label,
    String Function(int) update,
    String Function(int) template,
    String Function(int) cancel,
  ) : updatePath = update(record.id),
      templatePath = template(record.id),
      voidPath = cancel(record.id);

  final LifecycleDocument record;
  final String label;
  final String updatePath;
  final String templatePath;
  final String voidPath;

  int get id => record.id;
  String get code => record.code;
  int? get revision => record.revision;
  bool get canEdit => record.canEdit == true;
  bool get canVoid => record.canVoid == true;
  bool get canCopy => record.canCopy == true;
  bool get canEditNotes => record.canEditNotes == true;
  bool get isModified => record.isModified == true;
  bool get isVoid => record.isVoid == true;
}
