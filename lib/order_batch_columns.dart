import 'package:flutter/material.dart';

import 'document_actions.dart';
import 'document_origin.dart';
import 'document_share_data.dart' show customerDocumentLabel;
import 'generated/api_schema.dart';
import 'order_fulfillment.dart' show OrderQuantities;
import 'record_pages.dart';

const orderBatchNumericColumns = {6, 7, 8, 9, 10, 11, 12};

const orderBatchColumns = <RecordColumn>[
  (title: '类型', width: 68),
  (title: '批次', width: 96),
  (title: '订货日期', width: 86),
  (title: '交货日期', width: 86),
  (title: '编号+客户', width: 130),
  (title: '业务员', width: 94),
  (title: '已发', width: 56),
  (title: '未发', width: 56),
  (title: '总额', width: 112),
  (title: '已付', width: 112),
  (title: '成本', width: 112),
  (title: '利润', width: 112),
  (title: '数量', width: 60),
  (title: '发货状态', width: 102),
  (title: '付款方式', width: 84),
  (title: '整单备注', width: 152),
  (title: '操作', width: 82),
];

List<Widget> orderBatchCells(OrderRead item, Widget actions) => [
  SalesRecordText((item.orderType ?? OrderType.regular).label),
  documentNumber(DocumentOrigin.order(item)),
  SalesRecordText(displayDate(item.confirmedAt)),
  SalesRecordText(
    item.multipleDueDates == true
        ? '分款交期'
        : item.summaryDueDate ?? item.dueDate,
    emptyText: '',
  ),
  SalesRecordText(customerDocumentLabel(item.customerCode, item.customerName)),
  SalesRecordText(item.clerkName),
  SalesRecordText('${item.sent}'),
  SalesRecordText('${item.pending}'),
  SalesRecordText.currency(item.documentAmount),
  Tooltip(
    message: '实收定金减已退定金，含已抵扣部分',
    child: SalesRecordText.currency(item.paidAmount),
  ),
  Tooltip(
    message: '按各款最新样板核价计算，缺核价时不显示整单成本',
    child: SalesRecordText.currency(item.costAmount),
  ),
  Tooltip(
    message: '订货总额减整单成本',
    child: SalesRecordText.currency(item.profitAmount),
  ),
  SalesRecordText('${item.ordered}'),
  if (item.isVoid == true)
    const SalesRecordText(null)
  else
    SalesStatusLabel(item.fulfillmentStatus),
  SalesRecordText(item.paymentMethod?.label),
  SalesRecordText(item.notes),
  actions,
];
