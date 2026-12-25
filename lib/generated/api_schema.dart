// Generated from openapi/schema.yaml. Do not edit.

abstract final class ApiPath {
  static const assistantRetrieve = '/api/v1/assistant/';
  static const assistantUpdate = '/api/v1/assistant/';
  static const assistantBindingRetrieve = '/api/v1/assistant/binding/';
  static const assistantBindingCreate = '/api/v1/assistant/binding/';
  static const assistantCustomerServiceRetrieve =
      '/api/v1/assistant/customer-service/';
  static const assistantCustomerServiceCreate =
      '/api/v1/assistant/customer-service/';
  static const assistantCustomerServiceUpdate =
      '/api/v1/assistant/customer-service/';
  static const assistantCustomerServiceCallbackRetrieve =
      '/api/v1/assistant/customer-service/callback/';
  static const assistantCustomerServiceCallbackCreate =
      '/api/v1/assistant/customer-service/callback/';
  static const assistantTestCreate = '/api/v1/assistant/test/';
  static const assortmentSharesCreate = '/api/v1/assortment-shares/';
  static const assortmentSections =
      '/api/v1/assortment-shares/customer-options/';
  static const assortmentQuote = '/api/v1/assortment-shares/customer-options/';
  static const authCapabilitiesRetrieve = '/api/v1/auth/capabilities/';
  static const authDispatchWarehouseRetrieve =
      '/api/v1/auth/dispatch-warehouse/';
  static const authLoginCreate = '/api/v1/auth/login/';
  static const authLogoutCreate = '/api/v1/auth/logout/';
  static const authPasswordCreate = '/api/v1/auth/password/';
  static const changeLogsList = '/api/v1/change-logs/';
  static const colorCardsList = '/api/v1/color-cards/';
  static const colorCardsCreate = '/api/v1/color-cards/';
  static String colorCardsRetrieve(String id) => '/api/v1/color-cards/$id/';
  static String colorCardsUpdate(String id) => '/api/v1/color-cards/$id/';
  static String colorCardsFavoritePartialUpdate(String id) =>
      '/api/v1/color-cards/$id/favorite/';
  static String colorCardsImagesRetrieve(String id, int imageId) =>
      '/api/v1/color-cards/$id/images/$imageId/';
  static String colorCardsStylesList(String id) =>
      '/api/v1/color-cards/$id/styles/';
  static const colorCardsRecognizeCreate = '/api/v1/color-cards/recognize/';
  static const confirmedYarnsList = '/api/v1/confirmed-yarns/';
  static const confirmedYarnsCreate = '/api/v1/confirmed-yarns/';
  static String confirmedYarnsRetrieve(int id) =>
      '/api/v1/confirmed-yarns/$id/';
  static const customerPricingTagsList = '/api/v1/customer-pricing-tags/';
  static const customerPricingTagsCreate = '/api/v1/customer-pricing-tags/';
  static String customerPricingTagsPartialUpdate(int id) =>
      '/api/v1/customer-pricing-tags/$id/';
  static String customerPricingTagsAvailabilityPartialUpdate(int id) =>
      '/api/v1/customer-pricing-tags/$id/availability/';
  static const customerReceiptsList = '/api/v1/customer-receipts/';
  static String customerReceiptsRetrieve(int id) =>
      '/api/v1/customer-receipts/$id/';
  static String customerReceiptsHistoryRetrieve(int id) =>
      '/api/v1/customer-receipts/$id/history/';
  static String customerReceiptsNotesPartialUpdate(int id) =>
      '/api/v1/customer-receipts/$id/notes/';
  static const customerStylePricesList = '/api/v1/customer-style-prices/';
  static const customerStylePricesSave = '/api/v1/customer-style-prices/';
  static const customersList = '/api/v1/customers/';
  static const customersCreate = '/api/v1/customers/';
  static String customerPortalRead(int customerId) =>
      '/api/v1/customers/$customerId/portal/';
  static String customerPortalSave(int customerId) =>
      '/api/v1/customers/$customerId/portal/';
  static String customerParcelsList(int customerId) =>
      '/api/v1/customers/$customerId/portal/parcels/';
  static String customerParcelsSave(int customerId) =>
      '/api/v1/customers/$customerId/portal/parcels/';
  static String customersRetrieve(int id) => '/api/v1/customers/$id/';
  static String customersPartialUpdate(int id) => '/api/v1/customers/$id/';
  static String customersAvailabilityPartialUpdate(int id) =>
      '/api/v1/customers/$id/availability/';
  static String customersIdentifiersRetrieve(int id) =>
      '/api/v1/customers/$id/identifiers/';
  static String customersReceivableDetail(int id) =>
      '/api/v1/customers/$id/receivables/';
  static String customersRecordReceipt(int id) =>
      '/api/v1/customers/$id/receivables/';
  static const customersCodeAvailabilityRetrieve =
      '/api/v1/customers/code-availability/';
  static const customersReceivablesList = '/api/v1/customers/receivables/';
  static const departmentsList = '/api/v1/departments/';
  static const departmentsCreate = '/api/v1/departments/';
  static String departmentsRetrieve(int id) => '/api/v1/departments/$id/';
  static String departmentsPartialUpdate(int id) => '/api/v1/departments/$id/';
  static String departmentsAvailabilityPartialUpdate(int id) =>
      '/api/v1/departments/$id/availability/';
  static const designBriefsList = '/api/v1/design-briefs/';
  static const designBriefsCreate = '/api/v1/design-briefs/';
  static String designBriefsRetrieve(int id) => '/api/v1/design-briefs/$id/';
  static String designBriefsHistoryRetrieve(int id) =>
      '/api/v1/design-briefs/$id/history/';
  static String designBriefsImageRetrieve(int id) =>
      '/api/v1/design-briefs/$id/image/';
  static String designBriefsReviseCreate(int id) =>
      '/api/v1/design-briefs/$id/revise/';
  static String designBriefsRevisionsList(int id) =>
      '/api/v1/design-briefs/$id/revisions/';
  static String designBriefsRevisionsImageRetrieve(int id, String revision) =>
      '/api/v1/design-briefs/$id/revisions/$revision/image/';
  static String designBriefsSubmitForSamplingCreate(int id) =>
      '/api/v1/design-briefs/$id/submit-for-sampling/';
  static String designBriefsSupplementCreate(int id) =>
      '/api/v1/design-briefs/$id/supplement/';
  static const designBriefsCapabilitiesRetrieve =
      '/api/v1/design-briefs/capabilities/';
  static const designBriefsSelectionCreate = '/api/v1/design-briefs/selection/';
  static const designPlansList = '/api/v1/design-plans/';
  static const designPlansCreate = '/api/v1/design-plans/';
  static String designPlansRetrieve(int id) => '/api/v1/design-plans/$id/';
  static String designPlansAttachBriefCreate(int id) =>
      '/api/v1/design-plans/$id/attach-brief/';
  static String designPlansHistoryRetrieve(int id) =>
      '/api/v1/design-plans/$id/history/';
  static String designPlansReviseCreate(int id) =>
      '/api/v1/design-plans/$id/revise/';
  static String designPlansSampleDeliveriesRetrieve(int id) =>
      '/api/v1/design-plans/$id/sample-deliveries/';
  static String designPlansSampleDeliveriesCreate(int id) =>
      '/api/v1/design-plans/$id/sample-deliveries/';
  static String designPlansSampleDeliverySummaryRetrieve(int id) =>
      '/api/v1/design-plans/$id/sample-delivery-summary/';
  static const designPlansCapabilitiesRetrieve =
      '/api/v1/design-plans/capabilities/';
  static const designReferencePresetsList = '/api/v1/design-reference-presets/';
  static const designReferencePresetsCreate =
      '/api/v1/design-reference-presets/';
  static const dispatchCommissionsList = '/api/v1/dispatch-commissions/';
  static String dispatchCommissionsLinesList(int dayId) =>
      '/api/v1/dispatch-commissions/$dayId/lines/';
  static const dispatchGroupsList = '/api/v1/dispatch-groups/';
  static const dispatchLinesList = '/api/v1/dispatch-lines/';
  static const dispatchPicksList = '/api/v1/dispatch-picks/';
  static const dispatchPicksCreate = '/api/v1/dispatch-picks/';
  static const dispatchRatesRetrieve = '/api/v1/dispatch-rates/';
  static const dispatchRatesCreate = '/api/v1/dispatch-rates/';
  static const finishedGoodsReworksList = '/api/v1/finished-goods-reworks/';
  static const finishedGoodsReworksCreate = '/api/v1/finished-goods-reworks/';
  static String finishedGoodsReworksRetrieve(int id) =>
      '/api/v1/finished-goods-reworks/$id/';
  static String finishedGoodsReworksHistoryRetrieve(int id) =>
      '/api/v1/finished-goods-reworks/$id/history/';
  static String finishedGoodsReworksReinspectionsCreate(int id) =>
      '/api/v1/finished-goods-reworks/$id/reinspections/';
  static const garmentPayablesList = '/api/v1/garment-payables/';
  static String garmentPayablesRetrieve(int id) =>
      '/api/v1/garment-payables/$id/';
  static String garmentPayablesHistoryRetrieve(int id) =>
      '/api/v1/garment-payables/$id/history/';
  static String garmentPayablesPaymentsCreate(int id) =>
      '/api/v1/garment-payables/$id/payments/';
  static String garmentPayablesReversePaymentCreate(int id) =>
      '/api/v1/garment-payables/$id/reverse-payment/';
  static const garmentPayablesCapabilitiesRetrieve =
      '/api/v1/garment-payables/capabilities/';
  static const inventoryCountsList = '/api/v1/inventory-counts/';
  static const inventoryCountsCreate = '/api/v1/inventory-counts/';
  static String inventoryCountsRetrieve(int id) =>
      '/api/v1/inventory-counts/$id/';
  static String inventoryCountsHistoryRetrieve(int id) =>
      '/api/v1/inventory-counts/$id/history/';
  static String inventoryCountsLinesList(int id) =>
      '/api/v1/inventory-counts/$id/lines/';
  static String inventoryCountsNotesPartialUpdate(int id) =>
      '/api/v1/inventory-counts/$id/notes/';
  static String inventoryCountsSummaryRetrieve(int id) =>
      '/api/v1/inventory-counts/$id/summary/';
  static const inventoryTransfersList = '/api/v1/inventory-transfers/';
  static const inventoryTransfersCreate = '/api/v1/inventory-transfers/';
  static String inventoryTransfersRetrieve(int id) =>
      '/api/v1/inventory-transfers/$id/';
  static String inventoryTransfersHistoryRetrieve(int id) =>
      '/api/v1/inventory-transfers/$id/history/';
  static String inventoryTransfersLinesList(int id) =>
      '/api/v1/inventory-transfers/$id/lines/';
  static String inventoryTransfersNotesPartialUpdate(int id) =>
      '/api/v1/inventory-transfers/$id/notes/';
  static String inventoryTransfersSummaryRetrieve(int id) =>
      '/api/v1/inventory-transfers/$id/summary/';
  static const labelCategoriesList = '/api/v1/label-categories/';
  static const labelCategoriesCreate = '/api/v1/label-categories/';
  static String labelCategoriesPartialUpdate(int id) =>
      '/api/v1/label-categories/$id/';
  static const labelCategoriesPagesList = '/api/v1/label-categories/pages/';
  static const labelRequirementsRetrieve = '/api/v1/label-requirements/';
  static const labelRequirementsPagesList = '/api/v1/label-requirements/pages/';
  static const listImageSourcesCreate = '/api/v1/list-image-sources/';
  static const materialBalancesList = '/api/v1/material-balances/';
  static const materialMovementsList = '/api/v1/material-movements/';
  static String materialMovementsRetrieve(int id) =>
      '/api/v1/material-movements/$id/';
  static String materialMovementsHistoryRetrieve(int id) =>
      '/api/v1/material-movements/$id/history/';
  static String materialMovementsNotesPartialUpdate(int id) =>
      '/api/v1/material-movements/$id/notes/';
  static const materialMovementsIssueCreate =
      '/api/v1/material-movements/issue/';
  static const materialMovementsIssueBatchCreate =
      '/api/v1/material-movements/issue-batch/';
  static String materialMovementsReceiptBatchesHistoryRetrieve(int id) =>
      '/api/v1/material-movements/receipt-batches/$id/history/';
  static String materialMovementsReceiptBatchesRetrieve(int receiptId) =>
      '/api/v1/material-movements/receipt-batches/$receiptId/';
  static const materialMovementsReceiveCreate =
      '/api/v1/material-movements/receive/';
  static const materialMovementsReceiveBatchCreate =
      '/api/v1/material-movements/receive-batch/';
  static const materialMovementsReturnCreate =
      '/api/v1/material-movements/return/';
  static const materialMovementsReturnToSupplierCreate =
      '/api/v1/material-movements/return-to-supplier/';
  static const materialMovementsSampleYarnReceiptsRetrieve =
      '/api/v1/material-movements/sample-yarn-receipts/';
  static const materialRequisitionsList = '/api/v1/material-requisitions/';
  static const materialRequisitionsCreate = '/api/v1/material-requisitions/';
  static String materialRequisitionsRetrieve(int id) =>
      '/api/v1/material-requisitions/$id/';
  static String materialRequisitionsHistoryRetrieve(int id) =>
      '/api/v1/material-requisitions/$id/history/';
  static const materialRequisitionsDispatchPlanList =
      '/api/v1/material-requisitions/dispatch-plan/';
  static const materialResidualChecksList = '/api/v1/material-residual-checks/';
  static const materialResidualChecksCreate =
      '/api/v1/material-residual-checks/';
  static String materialResidualChecksRetrieve(int id) =>
      '/api/v1/material-residual-checks/$id/';
  static String materialResidualChecksApproveCreate(int id) =>
      '/api/v1/material-residual-checks/$id/approve/';
  static String materialResidualChecksHistoryRetrieve(int id) =>
      '/api/v1/material-residual-checks/$id/history/';
  static const materialResidualsList = '/api/v1/material-residuals/';
  static const materialsList = '/api/v1/materials/';
  static const materialsCreate = '/api/v1/materials/';
  static String materialsRetrieve(int id) => '/api/v1/materials/$id/';
  static String materialsAccessoryOptionsUpdate(int id) =>
      '/api/v1/materials/$id/accessory-options/';
  static String materialsColorImagesRetrieve(int id, String imageId) =>
      '/api/v1/materials/$id/color-images/$imageId/';
  static String materialsColorsUpdate(int id) =>
      '/api/v1/materials/$id/colors/';
  static String materialsEditUpdate(int id) => '/api/v1/materials/$id/edit/';
  static String materialsHistoryRetrieve(int id) =>
      '/api/v1/materials/$id/history/';
  static String materialsImageRetrieve(int id) =>
      '/api/v1/materials/$id/image/';
  static String materialsStatusPartialUpdate(int id) =>
      '/api/v1/materials/$id/status/';
  static const materialsPromoteSampleCreate =
      '/api/v1/materials/promote-sample/';
  static const materialsRegisterSampleCreate =
      '/api/v1/materials/register-sample/';
  static const materialsSampleImageRetrieve = '/api/v1/materials/sample-image/';
  static const materialsSamplesList = '/api/v1/materials/samples/';
  static const materialsYarnReportRetrieve = '/api/v1/materials/yarn-report/';
  static const operationLogsList = '/api/v1/operation-logs/';
  static const ordersList = '/api/v1/orders/';
  static const ordersCreate = '/api/v1/orders/';
  static String ordersRetrieve(int id) => '/api/v1/orders/$id/';
  static String ordersUpdate(int id) => '/api/v1/orders/$id/';
  static String ordersAvailabilityRetrieve(int id) =>
      '/api/v1/orders/$id/availability/';
  static String ordersConfirmShareCreate(int id) =>
      '/api/v1/orders/$id/confirm-share/';
  static String ordersCopyTemplateRetrieve(int id) =>
      '/api/v1/orders/$id/copy-template/';
  static String ordersFinishedReservationsRetrieve(int id) =>
      '/api/v1/orders/$id/finished-reservations/';
  static String ordersFinishedReservationsCreate(int id) =>
      '/api/v1/orders/$id/finished-reservations/';
  static String ordersHistoryRetrieve(int id) => '/api/v1/orders/$id/history/';
  static String ordersNotesPartialUpdate(int id) => '/api/v1/orders/$id/notes/';
  static String ordersRefundDepositCreate(int id) =>
      '/api/v1/orders/$id/refund-deposit/';
  static String ordersReleaseFinishedReservationCreate(int id) =>
      '/api/v1/orders/$id/release-finished-reservation/';
  static String ordersShipCreate(int id) => '/api/v1/orders/$id/ship/';
  static String ordersVoidCreate(int id) => '/api/v1/orders/$id/void/';
  static const ordersDepositCapabilitiesRetrieve =
      '/api/v1/orders/deposit-capabilities/';
  static const ordersLinesList = '/api/v1/orders/lines/';
  static const ordersSummariesList = '/api/v1/orders/summaries/';
  static const ordersWithDepositCreate = '/api/v1/orders/with-deposit/';
  static const pendingPurchasesList = '/api/v1/pending-purchases/';
  static const pendingPurchasesCapabilitiesRetrieve =
      '/api/v1/pending-purchases/capabilities/';
  static const pendingPurchasesCreatePurchasesCreate =
      '/api/v1/pending-purchases/create-purchases/';
  static const positionsList = '/api/v1/positions/';
  static const positionsCreate = '/api/v1/positions/';
  static String positionsRetrieve(int id) => '/api/v1/positions/$id/';
  static String positionsPartialUpdate(int id) => '/api/v1/positions/$id/';
  static String positionsEmployeesList(int id) =>
      '/api/v1/positions/$id/employees/';
  static const positionsOptionsRetrieve = '/api/v1/positions/options/';
  static const processDispatchReturnsList = '/api/v1/process-dispatch-returns/';
  static const processDispatchReturnsCreate =
      '/api/v1/process-dispatch-returns/';
  static String processDispatchReturnsRetrieve(int id) =>
      '/api/v1/process-dispatch-returns/$id/';
  static String processDispatchReturnsHistoryRetrieve(int id) =>
      '/api/v1/process-dispatch-returns/$id/history/';
  static String processDispatchReturnsVoidCreate(int id) =>
      '/api/v1/process-dispatch-returns/$id/void/';
  static const processDispatchesList = '/api/v1/process-dispatches/';
  static const processDispatchesCreate = '/api/v1/process-dispatches/';
  static String processDispatchesRetrieve(int id) =>
      '/api/v1/process-dispatches/$id/';
  static String processDispatchesHistoryRetrieve(int id) =>
      '/api/v1/process-dispatches/$id/history/';
  static String processDispatchesNotesPartialUpdate(int id) =>
      '/api/v1/process-dispatches/$id/notes/';
  static const processDispatchesBatchCreate =
      '/api/v1/process-dispatches/batch/';
  static const processFlowsList = '/api/v1/process-flows/';
  static const processFlowsCreate = '/api/v1/process-flows/';
  static String processFlowsRetrieve(int id) => '/api/v1/process-flows/$id/';
  static String processFlowsPartialUpdate(int id) =>
      '/api/v1/process-flows/$id/';
  static String processFlowsAvailabilityPartialUpdate(int id) =>
      '/api/v1/process-flows/$id/availability/';
  static const processReceiptsList = '/api/v1/process-receipts/';
  static const processReceiptsCreate = '/api/v1/process-receipts/';
  static String processReceiptsRetrieve(int id) =>
      '/api/v1/process-receipts/$id/';
  static String processReceiptsHistoryRetrieve(int id) =>
      '/api/v1/process-receipts/$id/history/';
  static String processReceiptsNotesPartialUpdate(int id) =>
      '/api/v1/process-receipts/$id/notes/';
  static const processReceiptsBatchCreate = '/api/v1/process-receipts/batch/';
  static const processingFactoriesList = '/api/v1/processing-factories/';
  static const processingFactoriesCreate = '/api/v1/processing-factories/';
  static String processingFactoriesRetrieve(int id) =>
      '/api/v1/processing-factories/$id/';
  static String processingFactoriesPartialUpdate(int id) =>
      '/api/v1/processing-factories/$id/';
  static String processingFactoriesAvailabilityPartialUpdate(int id) =>
      '/api/v1/processing-factories/$id/availability/';
  static const processingFeePayablesList = '/api/v1/processing-fee-payables/';
  static String processingFeePayablesRetrieve(int id) =>
      '/api/v1/processing-fee-payables/$id/';
  static String processingFeePayablesHistoryRetrieve(int id) =>
      '/api/v1/processing-fee-payables/$id/history/';
  static String processingFeePayablesPaymentsCreate(int id) =>
      '/api/v1/processing-fee-payables/$id/payments/';
  static String processingFeePayablesRegisterOpeningCreate(int id) =>
      '/api/v1/processing-fee-payables/$id/register-opening/';
  static String processingFeePayablesReversePaymentCreate(int id) =>
      '/api/v1/processing-fee-payables/$id/reverse-payment/';
  static const processingFeePayablesCapabilitiesRetrieve =
      '/api/v1/processing-fee-payables/capabilities/';
  static const processingFeeStatementsList =
      '/api/v1/processing-fee-statements/';
  static const processingFeeStatementsCreate =
      '/api/v1/processing-fee-statements/';
  static String processingFeeStatementsRetrieve(int id) =>
      '/api/v1/processing-fee-statements/$id/';
  static String processingFeeStatementsConfirmCreate(int id) =>
      '/api/v1/processing-fee-statements/$id/confirm/';
  static String processingFeeStatementsHistoryRetrieve(int id) =>
      '/api/v1/processing-fee-statements/$id/history/';
  static String processingFeeStatementsVoidCreate(int id) =>
      '/api/v1/processing-fee-statements/$id/void/';
  static const processingFeeStatementsCapabilitiesRetrieve =
      '/api/v1/processing-fee-statements/capabilities/';
  static const processingFeeStatementsFactoriesList =
      '/api/v1/processing-fee-statements/factories/';
  static const processingFeeStatementsSetRateCreate =
      '/api/v1/processing-fee-statements/set-rate/';
  static const processingFeeStatementsSourcesList =
      '/api/v1/processing-fee-statements/sources/';
  static const productionDashboardRetrieve = '/api/v1/production-dashboard/';
  static String productionDashboardList(String key) =>
      '/api/v1/production-dashboard/$key/';
  static const productionDemandList = '/api/v1/production-demand/';
  static String productionDemandRetrieve(int id) =>
      '/api/v1/production-demand/$id/';
  static const productionDemandSealOptionsRetrieve =
      '/api/v1/production-demand/seal-options/';
  static const productionFollowUpsList = '/api/v1/production-follow-ups/';
  static const productionFollowUpsCreate = '/api/v1/production-follow-ups/';
  static String productionFollowUpsRetrieve(int id) =>
      '/api/v1/production-follow-ups/$id/';
  static String productionFollowUpsCompleteCreate(int id) =>
      '/api/v1/production-follow-ups/$id/complete/';
  static String productionFollowUpsHistoryRetrieve(int id) =>
      '/api/v1/production-follow-ups/$id/history/';
  static const productionFollowUpsCapabilitiesRetrieve =
      '/api/v1/production-follow-ups/capabilities/';
  static const productionNotesList = '/api/v1/production-notes/';
  static const productionNotesCreate = '/api/v1/production-notes/';
  static String productionNotesRetrieve(int id) =>
      '/api/v1/production-notes/$id/';
  static String productionNotesHistoryRetrieve(int id) =>
      '/api/v1/production-notes/$id/history/';
  static const productionOrdersList = '/api/v1/production-orders/';
  static const productionOrdersCreate = '/api/v1/production-orders/';
  static String productionOrdersRetrieve(int id) =>
      '/api/v1/production-orders/$id/';
  static String productionOrdersUpdate(int id) =>
      '/api/v1/production-orders/$id/';
  static String productionOrdersCopyTemplateRetrieve(int id) =>
      '/api/v1/production-orders/$id/copy-template/';
  static String productionOrdersHistoryRetrieve(int id) =>
      '/api/v1/production-orders/$id/history/';
  static String productionOrdersMaterialCoverageRetrieve(int id) =>
      '/api/v1/production-orders/$id/material-coverage/';
  static String productionOrdersMaterialCoveragePurchaseCheckRetrieve(int id) =>
      '/api/v1/production-orders/$id/material-coverage/purchase-check/';
  static String productionOrdersMaterialCoverageReleaseCreate(int id) =>
      '/api/v1/production-orders/$id/material-coverage/release/';
  static String productionOrdersMaterialCoverageReserveCreate(int id) =>
      '/api/v1/production-orders/$id/material-coverage/reserve/';
  static String productionOrdersMaterialCoverageWarehousesList(int id) =>
      '/api/v1/production-orders/$id/material-coverage/warehouses/';
  static String productionOrdersMaterialRequirementsRetrieve(int id) =>
      '/api/v1/production-orders/$id/material-requirements/';
  static String productionOrdersNotesPartialUpdate(int id) =>
      '/api/v1/production-orders/$id/notes/';
  static String productionOrdersOutsourcingRetrieve(int id) =>
      '/api/v1/production-orders/$id/outsourcing/';
  static String productionOrdersTrackerPartialUpdate(int id) =>
      '/api/v1/production-orders/$id/tracker/';
  static String productionOrdersVoidCreate(int id) =>
      '/api/v1/production-orders/$id/void/';
  static const productionOrdersAssignTrackerCreate =
      '/api/v1/production-orders/assign-tracker/';
  static const productionOrdersAssignmentOptionsList =
      '/api/v1/production-orders/assignment-options/';
  static const productionOrdersStyleOptionsList =
      '/api/v1/production-orders/style-options/';
  static const productionProcessesList = '/api/v1/production-processes/';
  static const productionProcessesCreate = '/api/v1/production-processes/';
  static String productionProcessesRetrieve(int id) =>
      '/api/v1/production-processes/$id/';
  static String productionProcessesPartialUpdate(int id) =>
      '/api/v1/production-processes/$id/';
  static String productionProcessesAvailabilityPartialUpdate(int id) =>
      '/api/v1/production-processes/$id/availability/';
  static const productionProcessesRequirementPresetsList =
      '/api/v1/production-processes/requirement-presets/';
  static const productionReworksList = '/api/v1/production-reworks/';
  static const productionReworksCreate = '/api/v1/production-reworks/';
  static String productionReworksRetrieve(int id) =>
      '/api/v1/production-reworks/$id/';
  static String productionReworksHistoryRetrieve(int id) =>
      '/api/v1/production-reworks/$id/history/';
  static String productionReworksReinspectCreate(int id) =>
      '/api/v1/production-reworks/$id/reinspect/';
  static String productionReworksVoidCreate(int id) =>
      '/api/v1/production-reworks/$id/void/';
  static String productionReworksVoidReinspectionCreate(int id) =>
      '/api/v1/production-reworks/$id/void-reinspection/';
  static const productionReworksReinspectionsList =
      '/api/v1/production-reworks/reinspections/';
  static String productionReworksReinspectionsRetrieve(int reinspectionId) =>
      '/api/v1/production-reworks/reinspections/$reinspectionId/';
  static const productionReworksSourcesRetrieve =
      '/api/v1/production-reworks/sources/';
  static const purchasesList = '/api/v1/purchases/';
  static const purchasesCreate = '/api/v1/purchases/';
  static String purchasesRetrieve(int id) => '/api/v1/purchases/$id/';
  static String purchasesUpdate(int id) => '/api/v1/purchases/$id/';
  static String purchasesConfirmShareCreate(int id) =>
      '/api/v1/purchases/$id/confirm-share/';
  static String purchasesCopyTemplateRetrieve(int id) =>
      '/api/v1/purchases/$id/copy-template/';
  static String purchasesHistoryRetrieve(int id) =>
      '/api/v1/purchases/$id/history/';
  static String purchasesNotesPartialUpdate(int id) =>
      '/api/v1/purchases/$id/notes/';
  static String purchasesVoidCreate(int id) => '/api/v1/purchases/$id/void/';
  static const purchasesLinesList = '/api/v1/purchases/lines/';
  static const purchasesRecognizeCreate = '/api/v1/purchases/recognize/';
  static const purchasesSummariesList = '/api/v1/purchases/summaries/';
  static const quoteStylesList = '/api/v1/quote-styles/';
  static String quoteStylesRetrieve(int id) => '/api/v1/quote-styles/$id/';
  static const quotesList = '/api/v1/quotes/';
  static const quotesCreate = '/api/v1/quotes/';
  static String quotesRetrieve(int id) => '/api/v1/quotes/$id/';
  static String quotesArchiveCreate(int id) => '/api/v1/quotes/$id/archive/';
  static String quotesReviseCreate(int id) => '/api/v1/quotes/$id/revise/';
  static const quotesPreviewCreate = '/api/v1/quotes/preview/';
  static const receiptsList = '/api/v1/receipts/';
  static const receiptsCreate = '/api/v1/receipts/';
  static String receiptsRetrieve(int id) => '/api/v1/receipts/$id/';
  static String receiptsUpdate(int id) => '/api/v1/receipts/$id/';
  static String receiptsConfirmShareCreate(int id) =>
      '/api/v1/receipts/$id/confirm-share/';
  static String receiptsCopyTemplateRetrieve(int id) =>
      '/api/v1/receipts/$id/copy-template/';
  static String receiptsHistoryRetrieve(int id) =>
      '/api/v1/receipts/$id/history/';
  static String receiptsNotesPartialUpdate(int id) =>
      '/api/v1/receipts/$id/notes/';
  static String receiptsVoidCreate(int id) => '/api/v1/receipts/$id/void/';
  static const receiptsFromProductionCreate =
      '/api/v1/receipts/from-production/';
  static const receiptsLinesList = '/api/v1/receipts/lines/';
  static const receiptsProductionSourcesList =
      '/api/v1/receipts/production-sources/';
  static const receiptsSummariesList = '/api/v1/receipts/summaries/';
  static String reportContent(int reportId) =>
      '/api/v1/report-content/$reportId/';
  static const returnsList = '/api/v1/returns/';
  static const returnsCreate = '/api/v1/returns/';
  static String returnsRetrieve(int id) => '/api/v1/returns/$id/';
  static String returnsUpdate(int id) => '/api/v1/returns/$id/';
  static String returnsConfirmShareCreate(int id) =>
      '/api/v1/returns/$id/confirm-share/';
  static String returnsCopyTemplateRetrieve(int id) =>
      '/api/v1/returns/$id/copy-template/';
  static String returnsHistoryRetrieve(int id) =>
      '/api/v1/returns/$id/history/';
  static String returnsNotesPartialUpdate(int id) =>
      '/api/v1/returns/$id/notes/';
  static String returnsVoidCreate(int id) => '/api/v1/returns/$id/void/';
  static const salesHomeRecordsList = '/api/v1/sales-home-records/';
  static const salesReturnsList = '/api/v1/sales-returns/';
  static const salesReturnsCreate = '/api/v1/sales-returns/';
  static String salesReturnsRetrieve(int id) => '/api/v1/sales-returns/$id/';
  static String salesReturnsConfirmShareCreate(int id) =>
      '/api/v1/sales-returns/$id/confirm-share/';
  static String salesReturnsHistoryRetrieve(int id) =>
      '/api/v1/sales-returns/$id/history/';
  static String salesReturnsNotesPartialUpdate(int id) =>
      '/api/v1/sales-returns/$id/notes/';
  static const salesReturnsLinesList = '/api/v1/sales-returns/lines/';
  static const salesReturnsSummariesList = '/api/v1/sales-returns/summaries/';
  static const salesSummaryRetrieve = '/api/v1/sales-summary/';
  static const sampleCostSheetsList = '/api/v1/sample-cost-sheets/';
  static const sampleCostSheetsCreate = '/api/v1/sample-cost-sheets/';
  static String sampleCostSheetsRetrieve(int id) =>
      '/api/v1/sample-cost-sheets/$id/';
  static String sampleCostSheetsHistoryRetrieve(int id) =>
      '/api/v1/sample-cost-sheets/$id/history/';
  static const sampleLoansList = '/api/v1/sample-loans/';
  static const sampleLoansCreate = '/api/v1/sample-loans/';
  static String sampleLoansRetrieve(int id) => '/api/v1/sample-loans/$id/';
  static String sampleLoansHistoryRetrieve(int id) =>
      '/api/v1/sample-loans/$id/history/';
  static const sampleReturnsList = '/api/v1/sample-returns/';
  static const sampleReturnsCreate = '/api/v1/sample-returns/';
  static String sampleReturnsRetrieve(int id) => '/api/v1/sample-returns/$id/';
  static String sampleReturnsHistoryRetrieve(int id) =>
      '/api/v1/sample-returns/$id/history/';
  static const sampleRoundsList = '/api/v1/sample-rounds/';
  static const sampleRoundsCreate = '/api/v1/sample-rounds/';
  static String sampleRoundsRetrieve(int id) => '/api/v1/sample-rounds/$id/';
  static String sampleRoundsAssignStepCreate(int id) =>
      '/api/v1/sample-rounds/$id/assign-step/';
  static String sampleRoundsAssignmentOptionsRetrieve(int id) =>
      '/api/v1/sample-rounds/$id/assignment-options/';
  static String sampleRoundsAttemptsPhotoRetrieve(int id, String attemptId) =>
      '/api/v1/sample-rounds/$id/attempts/$attemptId/photo/';
  static String sampleRoundsClaimStepCreate(int id) =>
      '/api/v1/sample-rounds/$id/claim-step/';
  static String sampleRoundsCompleteRemainingStepsCreate(int id) =>
      '/api/v1/sample-rounds/$id/complete-remaining-steps/';
  static String sampleRoundsCompleteStepCreate(int id) =>
      '/api/v1/sample-rounds/$id/complete-step/';
  static String sampleRoundsDecideSealCreate(int id) =>
      '/api/v1/sample-rounds/$id/decide-seal/';
  static String sampleRoundsDecideStepCreate(int id) =>
      '/api/v1/sample-rounds/$id/decide-step/';
  static String sampleRoundsHistoryRetrieve(int id) =>
      '/api/v1/sample-rounds/$id/history/';
  static String sampleRoundsRequestSealCreate(int id) =>
      '/api/v1/sample-rounds/$id/request-seal/';
  static String sampleRoundsReviewCreate(int id) =>
      '/api/v1/sample-rounds/$id/review/';
  static String sampleRoundsSalesSyncCreate(int id) =>
      '/api/v1/sample-rounds/$id/sales-sync/';
  static String sampleRoundsSpecificationRetrieve(int id) =>
      '/api/v1/sample-rounds/$id/specification/';
  static const sampleRoundsCapabilitiesRetrieve =
      '/api/v1/sample-rounds/capabilities/';
  static const sampleRoundsWorkbenchRetrieve =
      '/api/v1/sample-rounds/workbench/';
  static const sampleRoundsWorkflowAssignmentOptionsRetrieve =
      '/api/v1/sample-rounds/workflow-assignment-options/';
  static const sampleStockList = '/api/v1/sample-stock/';
  static const sampleStockCreate = '/api/v1/sample-stock/';
  static String sampleStockRetrieve(int id) => '/api/v1/sample-stock/$id/';
  static String sampleStockHistoryRetrieve(int id) =>
      '/api/v1/sample-stock/$id/history/';
  static const sampleStockCapabilitiesRetrieve =
      '/api/v1/sample-stock/capabilities/';
  static const sampleStockSourcesList = '/api/v1/sample-stock/sources/';
  static const sampleWorkflowsList = '/api/v1/sample-workflows/';
  static const sampleWorkflowsCreate = '/api/v1/sample-workflows/';
  static String sampleWorkflowsRetrieve(int id) =>
      '/api/v1/sample-workflows/$id/';
  static String sampleWorkflowsPartialUpdate(int id) =>
      '/api/v1/sample-workflows/$id/';
  static const shipmentsList = '/api/v1/shipments/';
  static String shipmentsRetrieve(int id) => '/api/v1/shipments/$id/';
  static String shipmentsConfirmShareCreate(int id) =>
      '/api/v1/shipments/$id/confirm-share/';
  static String shipmentsDisableCreate(int id) =>
      '/api/v1/shipments/$id/disable/';
  static String shipmentsHistoryRetrieve(int id) =>
      '/api/v1/shipments/$id/history/';
  static String shipmentsNotesPartialUpdate(int id) =>
      '/api/v1/shipments/$id/notes/';
  static String shipmentsReviseCreate(int id) =>
      '/api/v1/shipments/$id/revise/';
  static String shipmentsReviseOrderLinesCreate(int id) =>
      '/api/v1/shipments/$id/revise-order-lines/';
  static const shipmentsCombinedCreate = '/api/v1/shipments/combined/';
  static const shipmentsDirectCreate = '/api/v1/shipments/direct/';
  static const shipmentsLinesList = '/api/v1/shipments/lines/';
  static const shipmentsSummariesList = '/api/v1/shipments/summaries/';
  static const specialGoodsList = '/api/v1/special-goods/';
  static const specialGoodsCreate = '/api/v1/special-goods/';
  static String specialGoodsRetrieve(int id) => '/api/v1/special-goods/$id/';
  static String specialGoodsUpdate(int id) => '/api/v1/special-goods/$id/';
  static String specialGoodsPartialUpdate(int id) =>
      '/api/v1/special-goods/$id/';
  static const staffList = '/api/v1/staff/';
  static const staffCreate = '/api/v1/staff/';
  static String staffRetrieve(int id) => '/api/v1/staff/$id/';
  static String staffPartialUpdate(int id) => '/api/v1/staff/$id/';
  static String staffDefaultWarehouseUpdate(int id) =>
      '/api/v1/staff/$id/default-warehouse/';
  static String staffPositionsRetrieve(int id) =>
      '/api/v1/staff/$id/positions/';
  static String staffPositionsUpdate(int id) => '/api/v1/staff/$id/positions/';
  static String staffPositionsPartialUpdate(int id) =>
      '/api/v1/staff/$id/positions/';
  static String staffResetPasswordCreate(int id) =>
      '/api/v1/staff/$id/reset-password/';
  static const staffClerksList = '/api/v1/staff/clerks/';
  static const staffOptionsRetrieve = '/api/v1/staff/options/';
  static const stockList = '/api/v1/stock/';
  static const stockMovementsList = '/api/v1/stock-movements/';
  static String stockMovementsFinishedReworksRetrieve(int movementId) =>
      '/api/v1/stock-movements/$movementId/finished-reworks/';
  static String stockMovementsReleaseToSharedRetrieve(int movementId) =>
      '/api/v1/stock-movements/$movementId/release-to-shared/';
  static String stockMovementsReleaseToSharedCreate(int movementId) =>
      '/api/v1/stock-movements/$movementId/release-to-shared/';
  static String stockMovementsRetrieve(int id) =>
      '/api/v1/stock-movements/$id/';
  static const stockSnapshotsList = '/api/v1/stock-snapshots/';
  static const stockStylesList = '/api/v1/stock/styles/';
  static const storesList = '/api/v1/stores/';
  static const storesCreate = '/api/v1/stores/';
  static String storesRetrieve(int id) => '/api/v1/stores/$id/';
  static String storesPartialUpdate(int id) => '/api/v1/stores/$id/';
  static String storesAvailabilityPartialUpdate(int id) =>
      '/api/v1/stores/$id/availability/';
  static const styleDictionaryList = '/api/v1/style-dictionary/';
  static const styleDictionaryCreate = '/api/v1/style-dictionary/';
  static String styleDictionaryRetrieve(int id) =>
      '/api/v1/style-dictionary/$id/';
  static String styleDictionaryPartialUpdate(int id) =>
      '/api/v1/style-dictionary/$id/';
  static String styleDictionaryAvailabilityPartialUpdate(int id) =>
      '/api/v1/style-dictionary/$id/availability/';
  static String styleReports(int styleId) => '/api/v1/style-reports/$styleId/';
  static String uploadReport(int styleId) => '/api/v1/style-reports/$styleId/';
  static const styleTemplatesList = '/api/v1/style-templates/';
  static const styleTemplatesCreate = '/api/v1/style-templates/';
  static String styleTemplatesRetrieve(int id) =>
      '/api/v1/style-templates/$id/';
  static String styleTemplatesPartialUpdate(int id) =>
      '/api/v1/style-templates/$id/';
  static String styleTemplatesAvailabilityPartialUpdate(int id) =>
      '/api/v1/style-templates/$id/availability/';
  static String styleWorkPhotosRetrieve(String photoId) =>
      '/api/v1/style-work-photos/$photoId/';
  static String styleWorkRequirementsPartialUpdate(int id) =>
      '/api/v1/style-work-requirements/$id/';
  static String styleWorkFollowUpsList(int id) =>
      '/api/v1/style-work-requirements/$id/follow-ups/';
  static String styleWorkFollowUpsCreate(int id) =>
      '/api/v1/style-work-requirements/$id/follow-ups/';
  static const styleWorkTemplatesList = '/api/v1/style-work-templates/';
  static const styleWorkTemplatesCreate = '/api/v1/style-work-templates/';
  static const stylesList = '/api/v1/styles/';
  static const stylesCreate = '/api/v1/styles/';
  static String stylesRetrieve(int id) => '/api/v1/styles/$id/';
  static String stylesEditUpdate(int id) => '/api/v1/styles/$id/edit/';
  static String stylesHistoryRetrieve(int id) => '/api/v1/styles/$id/history/';
  static String stylesImagesRetrieve(int id, String kind) =>
      '/api/v1/styles/$id/images/$kind/';
  static String stylesProcessImagesRetrieve(int id, String imageId) =>
      '/api/v1/styles/$id/process-images/$imageId/';
  static String stylesSalesSettingsPartialUpdate(int id) =>
      '/api/v1/styles/$id/sales-settings/';
  static String stylesStatusPartialUpdate(int id) =>
      '/api/v1/styles/$id/status/';
  static String stylesStyleImagesRetrieve(int id, String imageId) =>
      '/api/v1/styles/$id/style-images/$imageId/';
  static String styleWorkRequirementsList(int styleId) =>
      '/api/v1/styles/$styleId/work-requirements/';
  static String styleWorkRequirementsCreate(int styleId) =>
      '/api/v1/styles/$styleId/work-requirements/';
  static const stylesCatalogList = '/api/v1/styles/catalog/';
  static const supplierBalancesList = '/api/v1/supplier-balances/';
  static const suppliersList = '/api/v1/suppliers/';
  static const suppliersCreate = '/api/v1/suppliers/';
  static String suppliersRetrieve(int id) => '/api/v1/suppliers/$id/';
  static String suppliersPartialUpdate(int id) => '/api/v1/suppliers/$id/';
  static String suppliersAvailabilityPartialUpdate(int id) =>
      '/api/v1/suppliers/$id/availability/';
  static const warehousesList = '/api/v1/warehouses/';
  static const warehousesCreate = '/api/v1/warehouses/';
  static String warehousesRetrieve(int id) => '/api/v1/warehouses/$id/';
  static String warehousesPartialUpdate(int id) => '/api/v1/warehouses/$id/';
  static String warehousesAvailabilityPartialUpdate(int id) =>
      '/api/v1/warehouses/$id/availability/';
}

enum PaymentMethod {
  cash('cash', '现金'),
  wechat('wechat', '微信'),
  alipay('alipay', '支付宝'),
  card('card', '刷卡'),
  bankTransfer('bank_transfer', '汇款'),
  unpaid('unpaid', '未付');

  const PaymentMethod(this.code, this.label);
  final String code;
  final String label;

  static PaymentMethod? fromCode(String? code) {
    for (final method in values) {
      if (method.code == code) return method;
    }
    return null;
  }
}

enum SaleStatus {
  onSale('on_sale', '正常'),
  sellThrough('sell_through', '售完不补'),
  offSale('off_sale', '下架'),
  orderOnly('order_only', '只接订单');

  const SaleStatus(this.code, this.label);
  final String code;
  final String label;

  static SaleStatus? fromCode(String? code) {
    for (final method in values) {
      if (method.code == code) return method;
    }
    return null;
  }
}

enum OrderType {
  regular('regular', '普通订货'),
  replenishment('replenishment', '补单'),
  sample('sample', '样品单');

  const OrderType(this.code, this.label);
  final String code;
  final String label;

  static OrderType? fromCode(String? code) {
    for (final method in values) {
      if (method.code == code) return method;
    }
    return null;
  }
}

enum OrderLineType {
  order('order', '普通'),
  confirmedOrder('confirmed_order', '订单'),
  firstOrder('first_order', '首单'),
  replenishment('replenishment', '补单'),
  sample('sample', '样衣'),
  colorChange('color_change', '换色'),
  photoSample('photo_sample', '拍照样');

  const OrderLineType(this.code, this.label);
  final String code;
  final String label;

  static OrderLineType? fromCode(String? code) {
    for (final method in values) {
      if (method.code == code) return method;
    }
    return null;
  }
}

enum ReturnType {
  sample('sample', '退样'),
  defect('defect', '退次'),
  repair('repair', '返修'),
  colorExchange('color_exchange', '换色'),
  regular('regular', '返货');

  const ReturnType(this.code, this.label);
  final String code;
  final String label;

  static ReturnType? fromCode(String? code) {
    for (final method in values) {
      if (method.code == code) return method;
    }
    return null;
  }
}

enum ShareTemplate {
  customer('customer', '分享给客户'),
  production('production', '分享给生产');

  const ShareTemplate(this.code, this.label);
  final String code;
  final String label;

  static ShareTemplate? fromCode(String? code) {
    for (final method in values) {
      if (method.code == code) return method;
    }
    return null;
  }
}

abstract interface class LifecycleDocument {
  int get id;
  String get code;
  String? get notes;
  String? get shareConfirmedAt;
  int? get revision;
  bool? get isVoid;
  bool? get isModified;
  bool? get canEdit;
  bool? get canVoid;
  bool? get canCopy;
  bool? get canEditNotes;
}

class PortalGrantRead {
  const PortalGrantRead({
    required this.id,
    required this.status,
    required this.name,
    required this.checkCode,
    required this.expiresAt,
    required this.stock,
    required this.orders,
    required this.updatedAt,
  });

  final int id;
  final String status;
  final String name;
  final String checkCode;
  final String expiresAt;
  final String stock;
  final bool orders;
  final String updatedAt;

  factory PortalGrantRead.fromJson(Map<String, dynamic> json) =>
      PortalGrantRead(
        id: json['id'] as int,
        status: json['status'] as String,
        name: json['name'] as String,
        checkCode: json['check_code'] as String,
        expiresAt: json['expires_at'] as String,
        stock: json['stock'] as String,
        orders: json['orders'] as bool,
        updatedAt: json['updated_at'] as String,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'status': status,
    'name': name,
    'check_code': checkCode,
    'expires_at': expiresAt,
    'stock': stock,
    'orders': orders,
    'updated_at': updatedAt,
  };
}

class PortalRead {
  const PortalRead({
    required this.ready,
    required this.stockReady,
    required this.inviteUrl,
    required this.grants,
  });

  final bool ready;
  final bool stockReady;
  final String inviteUrl;
  final List<PortalGrantRead> grants;

  factory PortalRead.fromJson(Map<String, dynamic> json) => PortalRead(
    ready: json['ready'] as bool,
    stockReady: json['stock_ready'] as bool,
    inviteUrl: json['invite_url'] as String,
    grants: (json['grants'] as List<dynamic>)
        .map((item) => PortalGrantRead.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    'ready': ready,
    'stock_ready': stockReady,
    'invite_url': inviteUrl,
    'grants': grants.map((item) => item.toJson()).toList(),
  };
}

class PortalWrite {
  const PortalWrite({
    required this.action,
    this.requestKey,
    this.grantId,
    this.stock,
    this.orders,
  });

  final String action;
  final String? requestKey;
  final int? grantId;
  final String? stock;
  final bool? orders;

  factory PortalWrite.fromJson(Map<String, dynamic> json) => PortalWrite(
    action: json['action'] as String,
    requestKey: json['request_key'] == null
        ? null
        : json['request_key'] as String,
    grantId: json['grant_id'] == null ? null : json['grant_id'] as int,
    stock: json['stock'] == null ? null : json['stock'] as String,
    orders: json['orders'] == null ? null : json['orders'] as bool,
  );

  Map<String, dynamic> toJson() => {
    'action': action,
    'request_key': requestKey,
    'grant_id': grantId,
    'stock': stock,
    'orders': orders,
  };
}

class ParcelRead {
  const ParcelRead({
    required this.shipmentId,
    required this.code,
    required this.postedAt,
    required this.carrier,
    required this.tracking,
    required this.version,
  });

  final int shipmentId;
  final String code;
  final String postedAt;
  final String carrier;
  final String tracking;
  final int version;

  factory ParcelRead.fromJson(Map<String, dynamic> json) => ParcelRead(
    shipmentId: json['shipment_id'] as int,
    code: json['code'] as String,
    postedAt: json['posted_at'] as String,
    carrier: json['carrier'] as String,
    tracking: json['tracking'] as String,
    version: json['version'] as int,
  );

  Map<String, dynamic> toJson() => {
    'shipment_id': shipmentId,
    'code': code,
    'posted_at': postedAt,
    'carrier': carrier,
    'tracking': tracking,
    'version': version,
  };
}

class ParcelPage {
  const ParcelPage({
    required this.count,
    this.next,
    this.previous,
    required this.results,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<ParcelRead> results;

  factory ParcelPage.fromJson(Map<String, dynamic> json) => ParcelPage(
    count: json['count'] as int,
    next: json['next'] == null ? null : json['next'] as String,
    previous: json['previous'] == null ? null : json['previous'] as String,
    results: (json['results'] as List<dynamic>)
        .map((item) => ParcelRead.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    'count': count,
    'next': next,
    'previous': previous,
    'results': results.map((item) => item.toJson()).toList(),
  };
}

class ParcelWrite {
  const ParcelWrite({
    required this.shipmentId,
    required this.version,
    required this.carrier,
    required this.tracking,
  });

  final int shipmentId;
  final int version;
  final String carrier;
  final String tracking;

  factory ParcelWrite.fromJson(Map<String, dynamic> json) => ParcelWrite(
    shipmentId: json['shipment_id'] as int,
    version: json['version'] as int,
    carrier: json['carrier'] as String,
    tracking: json['tracking'] as String,
  );

  Map<String, dynamic> toJson() => {
    'shipment_id': shipmentId,
    'version': version,
    'carrier': carrier,
    'tracking': tracking,
  };
}

class WorkNode {
  const WorkNode({required this.id, required this.name});

  final int id;
  final String name;

  factory WorkNode.fromJson(Map<String, dynamic> json) =>
      WorkNode(id: json['id'] as int, name: json['name'] as String);

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

class SampleTask {
  const SampleTask({
    required this.id,
    required this.queue,
    required this.design,
    required this.title,
    required this.designId,
    this.imageRevision,
    required this.instructions,
    required this.quantity,
    required this.stepId,
    required this.name,
    required this.requiresReview,
    required this.feedback,
    required this.worker,
    required this.notes,
    this.attemptId,
    required this.hasPhoto,
    required this.nodes,
  });

  final int id;
  final String queue;
  final String design;
  final String title;
  final int designId;
  final int? imageRevision;
  final String instructions;
  final String quantity;
  final int stepId;
  final String name;
  final bool requiresReview;
  final String feedback;
  final String worker;
  final String notes;
  final int? attemptId;
  final bool hasPhoto;
  final List<WorkNode> nodes;

  factory SampleTask.fromJson(Map<String, dynamic> json) => SampleTask(
    id: json['id'] as int,
    queue: json['queue'] as String,
    design: json['design'] as String,
    title: json['title'] as String,
    designId: json['design_id'] as int,
    imageRevision: json['image_revision'] == null
        ? null
        : json['image_revision'] as int,
    instructions: json['instructions'] as String,
    quantity: json['quantity'] as String,
    stepId: json['step_id'] as int,
    name: json['name'] as String,
    requiresReview: json['requires_review'] as bool,
    feedback: json['feedback'] as String,
    worker: json['worker'] as String,
    notes: json['notes'] as String,
    attemptId: json['attempt_id'] == null ? null : json['attempt_id'] as int,
    hasPhoto: json['has_photo'] as bool,
    nodes: (json['nodes'] as List<dynamic>)
        .map((item) => WorkNode.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'queue': queue,
    'design': design,
    'title': title,
    'design_id': designId,
    'image_revision': imageRevision,
    'instructions': instructions,
    'quantity': quantity,
    'step_id': stepId,
    'name': name,
    'requires_review': requiresReview,
    'feedback': feedback,
    'worker': worker,
    'notes': notes,
    'attempt_id': attemptId,
    'has_photo': hasPhoto,
    'nodes': nodes.map((item) => item.toJson()).toList(),
  };
}

class WorkPage {
  const WorkPage({
    required this.mine,
    required this.claim,
    required this.review,
    required this.rework,
    required this.results,
    required this.more,
  });

  final int mine;
  final int claim;
  final int review;
  final int rework;
  final List<SampleTask> results;
  final bool more;

  factory WorkPage.fromJson(Map<String, dynamic> json) => WorkPage(
    mine: json['mine'] as int,
    claim: json['claim'] as int,
    review: json['review'] as int,
    rework: json['rework'] as int,
    results: (json['results'] as List<dynamic>)
        .map((item) => SampleTask.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
    more: json['more'] as bool,
  );

  Map<String, dynamic> toJson() => {
    'mine': mine,
    'claim': claim,
    'review': review,
    'rework': rework,
    'results': results.map((item) => item.toJson()).toList(),
    'more': more,
  };
}

class ClaimStepWrite {
  const ClaimStepWrite({required this.requestKey, required this.stepId});

  final String requestKey;
  final int stepId;

  factory ClaimStepWrite.fromJson(Map<String, dynamic> json) => ClaimStepWrite(
    requestKey: json['request_key'] as String,
    stepId: json['step_id'] as int,
  );

  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    'step_id': stepId,
  };
}

class StepCompletionWrite {
  const StepCompletionWrite({
    required this.requestKey,
    required this.stepId,
    this.photo,
    this.notes,
  });

  final String requestKey;
  final int stepId;
  final String? photo;
  final String? notes;

  factory StepCompletionWrite.fromJson(Map<String, dynamic> json) =>
      StepCompletionWrite(
        requestKey: json['request_key'] as String,
        stepId: json['step_id'] as int,
        photo: json['photo'] == null ? null : json['photo'] as String,
        notes: json['notes'] == null ? null : json['notes'] as String,
      );

  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    'step_id': stepId,
    'photo': photo,
    'notes': notes,
  };
}

class StepDecision {
  const StepDecision({
    required this.requestKey,
    required this.attemptId,
    required this.approved,
    this.feedback,
    this.restartStepId,
  });

  final String requestKey;
  final int attemptId;
  final bool approved;
  final String? feedback;
  final int? restartStepId;

  factory StepDecision.fromJson(Map<String, dynamic> json) => StepDecision(
    requestKey: json['request_key'] as String,
    attemptId: json['attempt_id'] as int,
    approved: json['approved'] as bool,
    feedback: json['feedback'] == null ? null : json['feedback'] as String,
    restartStepId: json['restart_step_id'] == null
        ? null
        : json['restart_step_id'] as int,
  );

  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    'attempt_id': attemptId,
    'approved': approved,
    'feedback': feedback,
    'restart_step_id': restartStepId,
  };
}

class BomCostSnapshot {
  const BomCostSnapshot({
    this.specification,
    this.ratio,
    this.colorWeight,
    this.unitPrice,
    this.taxIncluded,
    this.priceUnit,
    this.sizeQuantities,
    this.pieceCost,
  });

  final String? specification;
  final String? ratio;
  final String? colorWeight;
  final String? unitPrice;
  final bool? taxIncluded;
  final String? priceUnit;
  final Map<String, String>? sizeQuantities;
  final String? pieceCost;

  factory BomCostSnapshot.fromJson(
    Map<String, dynamic> json,
  ) => BomCostSnapshot(
    specification: json['specification'] == null
        ? null
        : json['specification'] as String,
    ratio: json['ratio'] == null ? null : json['ratio'] as String,
    colorWeight: json['color_weight'] == null
        ? null
        : json['color_weight'] as String,
    unitPrice: json['unit_price'] == null ? null : json['unit_price'] as String,
    taxIncluded: json['tax_included'] == null
        ? null
        : json['tax_included'] as bool,
    priceUnit: json['price_unit'] == null ? null : json['price_unit'] as String,
    sizeQuantities: json['size_quantities'] == null
        ? null
        : Map<String, String>.from(json['size_quantities'] as Map),
    pieceCost: json['piece_cost'] == null ? null : json['piece_cost'] as String,
  );

  Map<String, dynamic> toJson() => {
    'specification': specification,
    'ratio': ratio,
    'color_weight': colorWeight,
    'unit_price': unitPrice,
    'tax_included': taxIncluded,
    'price_unit': priceUnit,
    'size_quantities': sizeQuantities,
    'piece_cost': pieceCost,
  };
}

class ReceiptReference {
  const ReceiptReference({
    required this.id,
    required this.code,
    required this.warehouseName,
    required this.recordedAt,
  });

  final int id;
  final String code;
  final String warehouseName;
  final String recordedAt;

  factory ReceiptReference.fromJson(Map<String, dynamic> json) =>
      ReceiptReference(
        id: json['id'] as int,
        code: json['code'] as String,
        warehouseName: json['warehouse_name'] as String,
        recordedAt: json['recorded_at'] as String,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'warehouse_name': warehouseName,
    'recorded_at': recordedAt,
  };
}

class PurchasedColor {
  const PurchasedColor({
    required this.name,
    required this.hex,
    required this.cardName,
  });

  final String name;
  final String hex;
  final String cardName;

  factory PurchasedColor.fromJson(Map<String, dynamic> json) => PurchasedColor(
    name: json['name'] as String,
    hex: json['hex'] as String,
    cardName: json['card_name'] as String,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'hex': hex,
    'card_name': cardName,
  };
}

class YarnReportRead {
  const YarnReportRead({
    required this.id,
    required this.name,
    required this.uploadedAt,
  });

  final int id;
  final String name;
  final String uploadedAt;

  factory YarnReportRead.fromJson(Map<String, dynamic> json) => YarnReportRead(
    id: json['id'] as int,
    name: json['name'] as String,
    uploadedAt: json['uploaded_at'] as String,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'uploaded_at': uploadedAt,
  };
}

class CustomerStylePrice {
  const CustomerStylePrice({required this.styleId, required this.unitPrice});

  final int styleId;
  final String unitPrice;

  factory CustomerStylePrice.fromJson(Map<String, dynamic> json) =>
      CustomerStylePrice(
        styleId: json['style_id'] as int,
        unitPrice: json['unit_price'] as String,
      );

  Map<String, dynamic> toJson() => {
    'style_id': styleId,
    'unit_price': unitPrice,
  };
}

class CustomerStylePriceRead {
  const CustomerStylePriceRead({
    required this.id,
    required this.customerId,
    required this.customerCode,
    required this.customerName,
    required this.styleId,
    required this.styleCode,
    required this.styleName,
    this.salePrice,
    required this.unitPrice,
    required this.notes,
    required this.active,
    required this.version,
  });

  final int id;
  final int customerId;
  final String customerCode;
  final String customerName;
  final int styleId;
  final String styleCode;
  final String styleName;
  final String? salePrice;
  final String unitPrice;
  final String notes;
  final bool active;
  final int version;

  factory CustomerStylePriceRead.fromJson(Map<String, dynamic> json) =>
      CustomerStylePriceRead(
        id: json['id'] as int,
        customerId: json['customer_id'] as int,
        customerCode: json['customer_code'] as String,
        customerName: json['customer_name'] as String,
        styleId: json['style_id'] as int,
        styleCode: json['style_code'] as String,
        styleName: json['style_name'] as String,
        salePrice: json['sale_price'] == null
            ? null
            : json['sale_price'] as String,
        unitPrice: json['unit_price'] as String,
        notes: json['notes'] as String,
        active: json['active'] as bool,
        version: json['version'] as int,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'customer_id': customerId,
    'customer_code': customerCode,
    'customer_name': customerName,
    'style_id': styleId,
    'style_code': styleCode,
    'style_name': styleName,
    'sale_price': salePrice,
    'unit_price': unitPrice,
    'notes': notes,
    'active': active,
    'version': version,
  };
}

class CustomerStylePriceWrite {
  const CustomerStylePriceWrite({
    required this.customerId,
    required this.styleId,
    required this.unitPrice,
    required this.notes,
    required this.active,
    required this.expectedVersion,
  });

  final int customerId;
  final int styleId;
  final String unitPrice;
  final String notes;
  final bool active;
  final int expectedVersion;

  factory CustomerStylePriceWrite.fromJson(Map<String, dynamic> json) =>
      CustomerStylePriceWrite(
        customerId: json['customer_id'] as int,
        styleId: json['style_id'] as int,
        unitPrice: json['unit_price'] as String,
        notes: json['notes'] as String,
        active: json['active'] as bool,
        expectedVersion: json['expected_version'] as int,
      );

  Map<String, dynamic> toJson() => {
    'customer_id': customerId,
    'style_id': styleId,
    'unit_price': unitPrice,
    'notes': notes,
    'active': active,
    'expected_version': expectedVersion,
  };
}

class CustomerStylePricePage {
  const CustomerStylePricePage({
    required this.count,
    this.next,
    this.previous,
    required this.canManage,
    required this.results,
  });

  final int count;
  final String? next;
  final String? previous;
  final bool canManage;
  final List<CustomerStylePriceRead> results;

  factory CustomerStylePricePage.fromJson(Map<String, dynamic> json) =>
      CustomerStylePricePage(
        count: json['count'] as int,
        next: json['next'] == null ? null : json['next'] as String,
        previous: json['previous'] == null ? null : json['previous'] as String,
        canManage: json['can_manage'] as bool,
        results: (json['results'] as List<dynamic>)
            .map(
              (item) =>
                  CustomerStylePriceRead.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'count': count,
    'next': next,
    'previous': previous,
    'can_manage': canManage,
    'results': results.map((item) => item.toJson()).toList(),
  };
}

class ReportRead {
  const ReportRead({
    required this.id,
    required this.name,
    required this.code,
    required this.mime,
  });

  final int id;
  final String name;
  final String code;
  final String mime;

  factory ReportRead.fromJson(Map<String, dynamic> json) => ReportRead(
    id: json['id'] as int,
    name: json['name'] as String,
    code: json['code'] as String,
    mime: json['mime'] as String,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'code': code,
    'mime': mime,
  };
}

class ReportList {
  const ReportList({required this.reports});

  final List<ReportRead> reports;

  factory ReportList.fromJson(Map<String, dynamic> json) => ReportList(
    reports: (json['reports'] as List<dynamic>)
        .map((item) => ReportRead.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    'reports': reports.map((item) => item.toJson()).toList(),
  };
}

class SheetSections {
  const SheetSections({
    this.showProcesses,
    this.showFabrics,
    this.showAccessories,
  });

  final bool? showProcesses;
  final bool? showFabrics;
  final bool? showAccessories;

  factory SheetSections.fromJson(Map<String, dynamic> json) => SheetSections(
    showProcesses: json['show_processes'] == null
        ? null
        : json['show_processes'] as bool,
    showFabrics: json['show_fabrics'] == null
        ? null
        : json['show_fabrics'] as bool,
    showAccessories: json['show_accessories'] == null
        ? null
        : json['show_accessories'] as bool,
  );

  Map<String, dynamic> toJson() => {
    'show_processes': showProcesses,
    'show_fabrics': showFabrics,
    'show_accessories': showAccessories,
  };
}

class SheetPrice {
  const SheetPrice({required this.key, required this.price});

  final String key;
  final String price;

  factory SheetPrice.fromJson(Map<String, dynamic> json) =>
      SheetPrice(key: json['key'] as String, price: json['price'] as String);

  Map<String, dynamic> toJson() => {'key': key, 'price': price};
}

class CustomerSheet {
  const CustomerSheet({
    this.showProcesses,
    this.showFabrics,
    this.showAccessories,
    this.reportIds,
    this.prices,
  });

  final bool? showProcesses;
  final bool? showFabrics;
  final bool? showAccessories;
  final List<int>? reportIds;
  final List<SheetPrice>? prices;

  factory CustomerSheet.fromJson(Map<String, dynamic> json) => CustomerSheet(
    showProcesses: json['show_processes'] == null
        ? null
        : json['show_processes'] as bool,
    showFabrics: json['show_fabrics'] == null
        ? null
        : json['show_fabrics'] as bool,
    showAccessories: json['show_accessories'] == null
        ? null
        : json['show_accessories'] as bool,
    reportIds: json['report_ids'] == null
        ? null
        : (json['report_ids'] as List<dynamic>)
              .map((item) => item as int)
              .toList(growable: false),
    prices: json['prices'] == null
        ? null
        : (json['prices'] as List<dynamic>)
              .map((item) => SheetPrice.fromJson(item as Map<String, dynamic>))
              .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    if (showProcesses != null) 'show_processes': showProcesses,
    if (showFabrics != null) 'show_fabrics': showFabrics,
    if (showAccessories != null) 'show_accessories': showAccessories,
    if (reportIds != null) 'report_ids': reportIds,
    if (prices != null) 'prices': prices?.map((item) => item.toJson()).toList(),
  };
}

class QuoteRow {
  const QuoteRow({
    required this.key,
    required this.code,
    required this.label,
    required this.unit,
    required this.price,
  });

  final String key;
  final String code;
  final String label;
  final String unit;
  final String price;

  factory QuoteRow.fromJson(Map<String, dynamic> json) => QuoteRow(
    key: json['key'] as String,
    code: json['code'] as String,
    label: json['label'] as String,
    unit: json['unit'] as String,
    price: json['price'] as String,
  );

  Map<String, dynamic> toJson() => {
    'key': key,
    'code': code,
    'label': label,
    'unit': unit,
    'price': price,
  };
}

class AssortmentQuoteWrite {
  const AssortmentQuoteWrite({
    required this.styleIds,
    this.customerSheet,
    this.showPrice,
    this.usePromotionPrice,
  });

  final List<int> styleIds;
  final CustomerSheet? customerSheet;
  final bool? showPrice;
  final bool? usePromotionPrice;

  factory AssortmentQuoteWrite.fromJson(Map<String, dynamic> json) =>
      AssortmentQuoteWrite(
        styleIds: (json['style_ids'] as List<dynamic>)
            .map((item) => item as int)
            .toList(growable: false),
        customerSheet: json['customer_sheet'] == null
            ? null
            : CustomerSheet.fromJson(
                json['customer_sheet'] as Map<String, dynamic>,
              ),
        showPrice: json['show_price'] == null
            ? null
            : json['show_price'] as bool,
        usePromotionPrice: json['use_promotion_price'] == null
            ? null
            : json['use_promotion_price'] as bool,
      );

  Map<String, dynamic> toJson() => {
    'style_ids': styleIds,
    if (customerSheet != null) 'customer_sheet': customerSheet?.toJson(),
    if (showPrice != null) 'show_price': showPrice,
    if (usePromotionPrice != null) 'use_promotion_price': usePromotionPrice,
  };
}

class AssortmentQuoteRead {
  const AssortmentQuoteRead({required this.rows, required this.reports});

  final List<QuoteRow> rows;
  final List<ReportRead> reports;

  factory AssortmentQuoteRead.fromJson(Map<String, dynamic> json) =>
      AssortmentQuoteRead(
        rows: (json['rows'] as List<dynamic>)
            .map((item) => QuoteRow.fromJson(item as Map<String, dynamic>))
            .toList(growable: false),
        reports: (json['reports'] as List<dynamic>)
            .map((item) => ReportRead.fromJson(item as Map<String, dynamic>))
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'rows': rows.map((item) => item.toJson()).toList(),
    'reports': reports.map((item) => item.toJson()).toList(),
  };
}

class AssortmentShareRead {
  const AssortmentShareRead({
    this.sheetConfirmed,
    this.shareTemplate,
    required this.url,
    required this.title,
    required this.description,
    required this.expiresAt,
  });

  final bool? sheetConfirmed;
  final ShareTemplate? shareTemplate;
  final String url;
  final String title;
  final String description;
  final String expiresAt;

  factory AssortmentShareRead.fromJson(Map<String, dynamic> json) =>
      AssortmentShareRead(
        sheetConfirmed: json['sheet_confirmed'] == null
            ? null
            : json['sheet_confirmed'] as bool,
        shareTemplate: json['share_template'] == null
            ? null
            : ShareTemplate.fromCode(json['share_template'] as String?),
        url: json['url'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        expiresAt: json['expires_at'] as String,
      );

  Map<String, dynamic> toJson() => {
    'sheet_confirmed': sheetConfirmed,
    if (shareTemplate?.code != null) 'share_template': shareTemplate?.code,
    'url': url,
    'title': title,
    'description': description,
    'expires_at': expiresAt,
  };
}

class AssortmentShareWrite {
  const AssortmentShareWrite({
    required this.styleIds,
    this.customerSheet,
    this.showPrice,
    this.usePromotionPrice,
    required this.requestKey,
    this.shareTemplate,
  });

  final List<int> styleIds;
  final CustomerSheet? customerSheet;
  final bool? showPrice;
  final bool? usePromotionPrice;
  final String requestKey;
  final ShareTemplate? shareTemplate;

  factory AssortmentShareWrite.fromJson(Map<String, dynamic> json) =>
      AssortmentShareWrite(
        styleIds: (json['style_ids'] as List<dynamic>)
            .map((item) => item as int)
            .toList(growable: false),
        customerSheet: json['customer_sheet'] == null
            ? null
            : CustomerSheet.fromJson(
                json['customer_sheet'] as Map<String, dynamic>,
              ),
        showPrice: json['show_price'] == null
            ? null
            : json['show_price'] as bool,
        usePromotionPrice: json['use_promotion_price'] == null
            ? null
            : json['use_promotion_price'] as bool,
        requestKey: json['request_key'] as String,
        shareTemplate: json['share_template'] == null
            ? null
            : ShareTemplate.fromCode(json['share_template'] as String?),
      );

  Map<String, dynamic> toJson() => {
    'style_ids': styleIds,
    if (customerSheet != null) 'customer_sheet': customerSheet?.toJson(),
    if (showPrice != null) 'show_price': showPrice,
    if (usePromotionPrice != null) 'use_promotion_price': usePromotionPrice,
    'request_key': requestKey,
    if (shareTemplate != null) 'share_template': shareTemplate?.code,
  };
}

class WorkRequirementWrite {
  const WorkRequirementWrite({
    required this.requestKey,
    this.notes,
    this.photoData,
    required this.category,
    required this.title,
    this.copyFrom,
  });

  final String requestKey;
  final String? notes;
  final List<String>? photoData;
  final String category;
  final String title;
  final int? copyFrom;

  factory WorkRequirementWrite.fromJson(Map<String, dynamic> json) =>
      WorkRequirementWrite(
        requestKey: json['request_key'] as String,
        notes: json['notes'] == null ? null : json['notes'] as String,
        photoData: json['photo_data'] == null
            ? null
            : (json['photo_data'] as List<dynamic>)
                  .map((item) => item as String)
                  .toList(growable: false),
        category: json['category'] as String,
        title: json['title'] as String,
        copyFrom: json['copy_from'] == null ? null : json['copy_from'] as int,
      );

  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    if (notes != null) 'notes': notes,
    if (photoData != null) 'photo_data': photoData,
    'category': category,
    'title': title,
    if (copyFrom != null) 'copy_from': copyFrom,
  };
}

class PatchedWorkRequirementEdit {
  const PatchedWorkRequirementEdit({
    this.notes,
    this.photoData,
    this.revision,
    this.category,
    this.title,
    this.keepPhotoIds,
  });

  final String? notes;
  final List<String>? photoData;
  final int? revision;
  final String? category;
  final String? title;
  final List<String>? keepPhotoIds;

  factory PatchedWorkRequirementEdit.fromJson(Map<String, dynamic> json) =>
      PatchedWorkRequirementEdit(
        notes: json['notes'] == null ? null : json['notes'] as String,
        photoData: json['photo_data'] == null
            ? null
            : (json['photo_data'] as List<dynamic>)
                  .map((item) => item as String)
                  .toList(growable: false),
        revision: json['revision'] == null ? null : json['revision'] as int,
        category: json['category'] == null ? null : json['category'] as String,
        title: json['title'] == null ? null : json['title'] as String,
        keepPhotoIds: json['keep_photo_ids'] == null
            ? null
            : (json['keep_photo_ids'] as List<dynamic>)
                  .map((item) => item as String)
                  .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    if (notes != null) 'notes': notes,
    if (photoData != null) 'photo_data': photoData,
    if (revision != null) 'revision': revision,
    if (category != null) 'category': category,
    if (title != null) 'title': title,
    if (keepPhotoIds != null) 'keep_photo_ids': keepPhotoIds,
  };
}

class PatchedStyleSalesWrite {
  const PatchedStyleSalesWrite({
    required this.requestKey,
    this.saleStatus,
    this.isNew,
    this.promotionPrice,
    this.salePrice,
    required this.expectedRevision,
    required this.expectedSalesVersion,
  });

  final String requestKey;
  final SaleStatus? saleStatus;
  final bool? isNew;
  final String? promotionPrice;
  final String? salePrice;
  final int expectedRevision;
  final String expectedSalesVersion;

  factory PatchedStyleSalesWrite.fromJson(Map<String, dynamic> json) =>
      PatchedStyleSalesWrite(
        requestKey: json['request_key'] as String,
        saleStatus: json['sale_status'] == null
            ? null
            : SaleStatus.fromCode(json['sale_status'] as String?),
        isNew: json['is_new'] == null ? null : json['is_new'] as bool,
        promotionPrice: json['promotion_price'] == null
            ? null
            : json['promotion_price'] as String,
        salePrice: json['sale_price'] == null
            ? null
            : json['sale_price'] as String,
        expectedRevision: json['expected_revision'] as int,
        expectedSalesVersion: json['expected_sales_version'] as String,
      );

  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    if (saleStatus?.code != null) 'sale_status': saleStatus?.code,
    if (isNew != null) 'is_new': isNew,
    if (promotionPrice != null) 'promotion_price': promotionPrice,
    if (salePrice != null) 'sale_price': salePrice,
    'expected_revision': expectedRevision,
    'expected_sales_version': expectedSalesVersion,
  };
}

class PhotoRead {
  const PhotoRead({required this.id});

  final String id;

  factory PhotoRead.fromJson(Map<String, dynamic> json) =>
      PhotoRead(id: json['id'] as String);

  Map<String, dynamic> toJson() => {'id': id};
}

class WorkRequirementRead {
  const WorkRequirementRead({
    required this.id,
    required this.category,
    required this.title,
    this.notes,
    required this.photos,
    required this.revision,
    required this.mayEdit,
    required this.mayTrack,
  });

  final int id;
  final String category;
  final String title;
  final String? notes;
  final List<PhotoRead> photos;
  final int revision;
  final bool mayEdit;
  final bool mayTrack;

  factory WorkRequirementRead.fromJson(Map<String, dynamic> json) =>
      WorkRequirementRead(
        id: json['id'] as int,
        category: json['category'] as String,
        title: json['title'] as String,
        notes: json['notes'] == null ? null : json['notes'] as String,
        photos: (json['photos'] as List<dynamic>)
            .map((item) => PhotoRead.fromJson(item as Map<String, dynamic>))
            .toList(growable: false),
        revision: json['revision'] as int,
        mayEdit: json['may_edit'] as bool,
        mayTrack: json['may_track'] as bool,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category,
    'title': title,
    'notes': notes,
    'photos': photos.map((item) => item.toJson()).toList(),
    'revision': revision,
    'may_edit': mayEdit,
    'may_track': mayTrack,
  };
}

class WorkRequirementCollection {
  const WorkRequirementCollection({this.mayCreate, required this.results});

  final bool? mayCreate;
  final List<WorkRequirementRead> results;

  factory WorkRequirementCollection.fromJson(Map<String, dynamic> json) =>
      WorkRequirementCollection(
        mayCreate: json['may_create'] == null
            ? null
            : json['may_create'] as bool,
        results: (json['results'] as List<dynamic>)
            .map(
              (item) =>
                  WorkRequirementRead.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'may_create': mayCreate,
    'results': results.map((item) => item.toJson()).toList(),
  };
}

class WorkFollowUpRead {
  const WorkFollowUpRead({
    required this.id,
    this.notes,
    required this.photos,
    required this.recordedBy,
    required this.createdAt,
    this.productionOrderId,
    this.productionCode,
  });

  final int id;
  final String? notes;
  final List<PhotoRead> photos;
  final String recordedBy;
  final String createdAt;
  final int? productionOrderId;
  final String? productionCode;

  factory WorkFollowUpRead.fromJson(Map<String, dynamic> json) =>
      WorkFollowUpRead(
        id: json['id'] as int,
        notes: json['notes'] == null ? null : json['notes'] as String,
        photos: (json['photos'] as List<dynamic>)
            .map((item) => PhotoRead.fromJson(item as Map<String, dynamic>))
            .toList(growable: false),
        recordedBy: json['recorded_by'] as String,
        createdAt: json['created_at'] as String,
        productionOrderId: json['production_order_id'] == null
            ? null
            : json['production_order_id'] as int,
        productionCode: json['production_code'] == null
            ? null
            : json['production_code'] as String,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'notes': notes,
    'photos': photos.map((item) => item.toJson()).toList(),
    'recorded_by': recordedBy,
    'created_at': createdAt,
    'production_order_id': productionOrderId,
    'production_code': productionCode,
  };
}

class OrderDepositCapabilities {
  const OrderDepositCapabilities({required this.canRecordDeposit});

  final bool canRecordDeposit;

  factory OrderDepositCapabilities.fromJson(Map<String, dynamic> json) =>
      OrderDepositCapabilities(
        canRecordDeposit: json['can_record_deposit'] as bool,
      );

  Map<String, dynamic> toJson() => {'can_record_deposit': canRecordDeposit};
}

class OrderDepositRefundWrite {
  const OrderDepositRefundWrite({
    required this.requestKey,
    required this.expectedAmount,
    required this.paymentMethod,
    required this.reason,
  });

  final String requestKey;
  final String expectedAmount;
  final String paymentMethod;
  final String reason;

  factory OrderDepositRefundWrite.fromJson(Map<String, dynamic> json) =>
      OrderDepositRefundWrite(
        requestKey: json['request_key'] as String,
        expectedAmount: json['expected_amount'] as String,
        paymentMethod: json['payment_method'] as String,
        reason: json['reason'] as String,
      );

  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    'expected_amount': expectedAmount,
    'payment_method': paymentMethod,
    'reason': reason,
  };
}

class OrderDepositRefundRead {
  const OrderDepositRefundRead({
    required this.id,
    required this.amount,
    required this.paymentMethod,
    required this.reason,
    required this.recordedByName,
    required this.recordedAt,
  });

  final int id;
  final String amount;
  final String paymentMethod;
  final String reason;
  final String recordedByName;
  final String recordedAt;

  factory OrderDepositRefundRead.fromJson(Map<String, dynamic> json) =>
      OrderDepositRefundRead(
        id: json['id'] as int,
        amount: json['amount'] as String,
        paymentMethod: json['payment_method'] as String,
        reason: json['reason'] as String,
        recordedByName: json['recorded_by_name'] as String,
        recordedAt: json['recorded_at'] as String,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'amount': amount,
    'payment_method': paymentMethod,
    'reason': reason,
    'recorded_by_name': recordedByName,
    'recorded_at': recordedAt,
  };
}

class ShipmentDepositRead {
  const ShipmentDepositRead({
    required this.orderId,
    required this.orderCode,
    required this.amount,
  });

  final int orderId;
  final String orderCode;
  final String amount;

  factory ShipmentDepositRead.fromJson(Map<String, dynamic> json) =>
      ShipmentDepositRead(
        orderId: json['order_id'] as int,
        orderCode: json['order_code'] as String,
        amount: json['amount'] as String,
      );

  Map<String, dynamic> toJson() => {
    'order_id': orderId,
    'order_code': orderCode,
    'amount': amount,
  };
}

class ShipmentReservationSource {
  const ShipmentReservationSource({
    required this.reservationId,
    required this.quantity,
    this.stockMovementId,
    this.productionAllocationId,
    this.receiptCode,
    this.inventoryReceiptId,
    this.inventoryReceiptCode,
  });

  final int reservationId;
  final int quantity;
  final int? stockMovementId;
  final int? productionAllocationId;
  final String? receiptCode;
  final int? inventoryReceiptId;
  final String? inventoryReceiptCode;

  factory ShipmentReservationSource.fromJson(Map<String, dynamic> json) =>
      ShipmentReservationSource(
        reservationId: json['reservation_id'] as int,
        quantity: json['quantity'] as int,
        stockMovementId: json['stock_movement_id'] == null
            ? null
            : json['stock_movement_id'] as int,
        productionAllocationId: json['production_allocation_id'] == null
            ? null
            : json['production_allocation_id'] as int,
        receiptCode: json['receipt_code'] == null
            ? null
            : json['receipt_code'] as String,
        inventoryReceiptId: json['inventory_receipt_id'] == null
            ? null
            : json['inventory_receipt_id'] as int,
        inventoryReceiptCode: json['inventory_receipt_code'] == null
            ? null
            : json['inventory_receipt_code'] as String,
      );

  Map<String, dynamic> toJson() => {
    'reservation_id': reservationId,
    'quantity': quantity,
    'stock_movement_id': stockMovementId,
    'production_allocation_id': productionAllocationId,
    'receipt_code': receiptCode,
    'inventory_receipt_id': inventoryReceiptId,
    'inventory_receipt_code': inventoryReceiptCode,
  };
}

class ShipmentEvent {
  const ShipmentEvent({
    required this.occurredAt,
    required this.actor,
    required this.action,
    required this.details,
  });

  final String occurredAt;
  final String actor;
  final String action;
  final List<String> details;

  factory ShipmentEvent.fromJson(Map<String, dynamic> json) => ShipmentEvent(
    occurredAt: json['occurred_at'] as String,
    actor: json['actor'] as String,
    action: json['action'] as String,
    details: (json['details'] as List<dynamic>)
        .map((item) => item as String)
        .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    'occurred_at': occurredAt,
    'actor': actor,
    'action': action,
    'details': details,
  };
}

class ShipmentHistory {
  const ShipmentHistory({required this.events});

  final List<ShipmentEvent> events;

  factory ShipmentHistory.fromJson(Map<String, dynamic> json) =>
      ShipmentHistory(
        events: (json['events'] as List<dynamic>)
            .map((item) => ShipmentEvent.fromJson(item as Map<String, dynamic>))
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'events': events.map((item) => item.toJson()).toList(),
  };
}

class DispatchGroup {
  const DispatchGroup({
    required this.key,
    required this.title,
    required this.subtitle,
    this.styleId,
    required this.ordered,
    required this.sent,
    required this.pending,
    required this.lineCount,
    this.nearestDueDate,
  });

  final String key;
  final String title;
  final String subtitle;
  final int? styleId;
  final int ordered;
  final int sent;
  final int pending;
  final int lineCount;
  final String? nearestDueDate;

  factory DispatchGroup.fromJson(Map<String, dynamic> json) => DispatchGroup(
    key: json['key'] as String,
    title: json['title'] as String,
    subtitle: json['subtitle'] as String,
    styleId: json['style_id'] == null ? null : json['style_id'] as int,
    ordered: json['ordered'] as int,
    sent: json['sent'] as int,
    pending: json['pending'] as int,
    lineCount: json['line_count'] as int,
    nearestDueDate: json['nearest_due_date'] == null
        ? null
        : json['nearest_due_date'] as String,
  );

  Map<String, dynamic> toJson() => {
    'key': key,
    'title': title,
    'subtitle': subtitle,
    'style_id': styleId,
    'ordered': ordered,
    'sent': sent,
    'pending': pending,
    'line_count': lineCount,
    'nearest_due_date': nearestDueDate,
  };
}

class DispatchLine {
  const DispatchLine({
    this.clerkName,
    this.errorQuantity,
    this.errorReason,
    this.pickId,
    this.pickerId,
    this.pickerName,
    this.pickedAt,
    this.pickedQuantity,
    this.canManagePicks,
    required this.orderLineId,
    required this.orderId,
    required this.orderCode,
    required this.customerId,
    required this.customerName,
    required this.orderDate,
    this.dueDate,
    this.orderType,
    this.skuId,
    this.styleId,
    required this.styleCode,
    required this.styleName,
    required this.color,
    required this.size,
    required this.quantity,
    required this.sent,
    required this.pending,
    this.available,
    this.inProductionQuantity,
    required this.unitPrice,
    this.depositPaidAmount,
    this.depositRemainingAmount,
    required this.notes,
  });

  final String? clerkName;
  final int? errorQuantity;
  final String? errorReason;
  final int? pickId;
  final int? pickerId;
  final String? pickerName;
  final String? pickedAt;
  final int? pickedQuantity;
  final bool? canManagePicks;
  final int orderLineId;
  final int orderId;
  final String orderCode;
  final int customerId;
  final String customerName;
  final String orderDate;
  final String? dueDate;
  final OrderType? orderType;
  final int? skuId;
  final int? styleId;
  final String styleCode;
  final String styleName;
  final String color;
  final String size;
  final int quantity;
  final int sent;
  final int pending;
  final int? available;
  final int? inProductionQuantity;
  final String unitPrice;
  final String? depositPaidAmount;
  final String? depositRemainingAmount;
  final String notes;

  factory DispatchLine.fromJson(Map<String, dynamic> json) => DispatchLine(
    clerkName: json['clerk_name'] == null ? null : json['clerk_name'] as String,
    errorQuantity: json['error_quantity'] == null
        ? null
        : json['error_quantity'] as int,
    errorReason: json['error_reason'] == null
        ? null
        : json['error_reason'] as String,
    pickId: json['pick_id'] == null ? null : json['pick_id'] as int,
    pickerId: json['picker_id'] == null ? null : json['picker_id'] as int,
    pickerName: json['picker_name'] == null
        ? null
        : json['picker_name'] as String,
    pickedAt: json['picked_at'] == null ? null : json['picked_at'] as String,
    pickedQuantity: json['picked_quantity'] == null
        ? null
        : json['picked_quantity'] as int,
    canManagePicks: json['can_manage_picks'] == null
        ? null
        : json['can_manage_picks'] as bool,
    orderLineId: json['order_line_id'] as int,
    orderId: json['order_id'] as int,
    orderCode: json['order_code'] as String,
    customerId: json['customer_id'] as int,
    customerName: json['customer_name'] as String,
    orderDate: json['order_date'] as String,
    dueDate: json['due_date'] == null ? null : json['due_date'] as String,
    orderType: json['order_type'] == null
        ? null
        : OrderType.fromCode(json['order_type'] as String?),
    skuId: json['sku_id'] == null ? null : json['sku_id'] as int,
    styleId: json['style_id'] == null ? null : json['style_id'] as int,
    styleCode: json['style_code'] as String,
    styleName: json['style_name'] as String,
    color: json['color'] as String,
    size: json['size'] as String,
    quantity: json['quantity'] as int,
    sent: json['sent'] as int,
    pending: json['pending'] as int,
    available: json['available'] == null ? null : json['available'] as int,
    inProductionQuantity: json['in_production_quantity'] == null
        ? null
        : json['in_production_quantity'] as int,
    unitPrice: json['unit_price'] as String,
    depositPaidAmount: json['deposit_paid_amount'] == null
        ? null
        : json['deposit_paid_amount'] as String,
    depositRemainingAmount: json['deposit_remaining_amount'] == null
        ? null
        : json['deposit_remaining_amount'] as String,
    notes: json['notes'] as String,
  );

  Map<String, dynamic> toJson() => {
    'clerk_name': clerkName,
    'error_quantity': errorQuantity,
    'error_reason': errorReason,
    if (pickId != null) 'pick_id': pickId,
    'picker_id': pickerId,
    'picker_name': pickerName,
    'picked_at': pickedAt,
    'picked_quantity': pickedQuantity,
    'can_manage_picks': canManagePicks,
    'order_line_id': orderLineId,
    'order_id': orderId,
    'order_code': orderCode,
    'customer_id': customerId,
    'customer_name': customerName,
    'order_date': orderDate,
    'due_date': dueDate,
    'order_type': orderType?.code,
    'sku_id': skuId,
    'style_id': styleId,
    'style_code': styleCode,
    'style_name': styleName,
    'color': color,
    'size': size,
    'quantity': quantity,
    'sent': sent,
    'pending': pending,
    'available': available,
    'in_production_quantity': inProductionQuantity,
    'unit_price': unitPrice,
    'deposit_paid_amount': depositPaidAmount,
    'deposit_remaining_amount': depositRemainingAmount,
    'notes': notes,
  };
}

class PaginatedDispatchLineList {
  const PaginatedDispatchLineList({
    required this.count,
    this.next,
    this.previous,
    required this.results,
    required this.colors,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<DispatchLine> results;
  final List<String> colors;

  factory PaginatedDispatchLineList.fromJson(Map<String, dynamic> json) =>
      PaginatedDispatchLineList(
        count: json['count'] as int,
        next: json['next'] == null ? null : json['next'] as String,
        previous: json['previous'] == null ? null : json['previous'] as String,
        results: (json['results'] as List<dynamic>)
            .map((item) => DispatchLine.fromJson(item as Map<String, dynamic>))
            .toList(growable: false),
        colors: (json['colors'] as List<dynamic>)
            .map((item) => item as String)
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'count': count,
    'next': next,
    'previous': previous,
    'results': results.map((item) => item.toJson()).toList(),
    'colors': colors,
  };
}

class DispatchPickWrite {
  const DispatchPickWrite({required this.requestKey, required this.lines});

  final String requestKey;
  final List<DispatchPickItem> lines;

  factory DispatchPickWrite.fromJson(Map<String, dynamic> json) =>
      DispatchPickWrite(
        requestKey: json['request_key'] as String,
        lines: (json['lines'] as List<dynamic>)
            .map(
              (item) => DispatchPickItem.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    'lines': lines.map((item) => item.toJson()).toList(),
  };
}

class DispatchPickItem {
  const DispatchPickItem({
    this.errorQuantity,
    this.errorReason,
    required this.orderLineId,
    required this.quantity,
    this.expectedPickId,
  });

  final int? errorQuantity;
  final String? errorReason;
  final int orderLineId;
  final int quantity;
  final int? expectedPickId;

  factory DispatchPickItem.fromJson(Map<String, dynamic> json) =>
      DispatchPickItem(
        errorQuantity: json['error_quantity'] == null
            ? null
            : json['error_quantity'] as int,
        errorReason: json['error_reason'] == null
            ? null
            : json['error_reason'] as String,
        orderLineId: json['order_line_id'] as int,
        quantity: json['quantity'] as int,
        expectedPickId: json['expected_pick_id'] == null
            ? null
            : json['expected_pick_id'] as int,
      );

  Map<String, dynamic> toJson() => {
    if (errorQuantity != null) 'error_quantity': errorQuantity,
    if (errorReason != null) 'error_reason': errorReason,
    'order_line_id': orderLineId,
    'quantity': quantity,
    if (expectedPickId != null) 'expected_pick_id': expectedPickId,
  };
}

class DispatchPickPosted {
  const DispatchPickPosted({required this.id});

  final int id;

  factory DispatchPickPosted.fromJson(Map<String, dynamic> json) =>
      DispatchPickPosted(id: json['id'] as int);

  Map<String, dynamic> toJson() => {'id': id};
}

class PaginatedDispatchPickReadList {
  const PaginatedDispatchPickReadList({
    required this.count,
    this.next,
    this.previous,
    required this.results,
    required this.canManagePicks,
    required this.canShip,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<DispatchLine> results;
  final bool canManagePicks;
  final bool canShip;

  factory PaginatedDispatchPickReadList.fromJson(Map<String, dynamic> json) =>
      PaginatedDispatchPickReadList(
        count: json['count'] as int,
        next: json['next'] == null ? null : json['next'] as String,
        previous: json['previous'] == null ? null : json['previous'] as String,
        results: (json['results'] as List<dynamic>)
            .map((item) => DispatchLine.fromJson(item as Map<String, dynamic>))
            .toList(growable: false),
        canManagePicks: json['can_manage_picks'] as bool,
        canShip: json['can_ship'] as bool,
      );

  Map<String, dynamic> toJson() => {
    'count': count,
    'next': next,
    'previous': previous,
    'results': results.map((item) => item.toJson()).toList(),
    'can_manage_picks': canManagePicks,
    'can_ship': canShip,
  };
}

class LabelCategory {
  const LabelCategory({
    required this.id,
    required this.name,
    this.sortOrder,
    this.active,
  });

  final int id;
  final String name;
  final int? sortOrder;
  final bool? active;

  factory LabelCategory.fromJson(Map<String, dynamic> json) => LabelCategory(
    id: json['id'] as int,
    name: json['name'] as String,
    sortOrder: json['sort_order'] == null ? null : json['sort_order'] as int,
    active: json['active'] == null ? null : json['active'] as bool,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'sort_order': sortOrder,
    'active': active,
  };
}

class LabelCategorySettings {
  const LabelCategorySettings({
    required this.items,
    required this.canAdd,
    required this.canChange,
  });

  final List<LabelCategory> items;
  final bool canAdd;
  final bool canChange;

  factory LabelCategorySettings.fromJson(Map<String, dynamic> json) =>
      LabelCategorySettings(
        items: (json['items'] as List<dynamic>)
            .map((item) => LabelCategory.fromJson(item as Map<String, dynamic>))
            .toList(growable: false),
        canAdd: json['can_add'] as bool,
        canChange: json['can_change'] as bool,
      );

  Map<String, dynamic> toJson() => {
    'items': items.map((item) => item.toJson()).toList(),
    'can_add': canAdd,
    'can_change': canChange,
  };
}

class RevisedLine {
  const RevisedLine({
    this.orderLineId,
    this.styleDueDate,
    this.sewWashLabel,
    this.independentPackaging,
    this.notes,
    this.skuId,
    this.usePromotionPrice,
    this.orderType,
    this.specialCode,
    this.specialName,
    this.unitPrice,
    this.discountPercent,
    this.unitDiscountAmount,
    this.enteredUnitPrice,
    this.unitPriceAdjustment,
    this.expectedUnitPrice,
    this.labelOverride,
    this.sizeRequirements,
    this.measurementTables,
    this.otherRequirements,
    required this.quantity,
    this.salePrice,
  });

  final int? orderLineId;
  final String? styleDueDate;
  final bool? sewWashLabel;
  final bool? independentPackaging;
  final String? notes;
  final int? skuId;
  final bool? usePromotionPrice;
  final OrderLineType? orderType;
  final String? specialCode;
  final String? specialName;
  final String? unitPrice;
  final String? discountPercent;
  final String? unitDiscountAmount;
  final String? enteredUnitPrice;
  final String? unitPriceAdjustment;
  final String? expectedUnitPrice;
  final String? labelOverride;
  final String? sizeRequirements;
  final List<OrderMeasurementTable>? measurementTables;
  final String? otherRequirements;
  final int quantity;
  final String? salePrice;

  factory RevisedLine.fromJson(Map<String, dynamic> json) => RevisedLine(
    orderLineId: json['order_line_id'] == null
        ? null
        : json['order_line_id'] as int,
    styleDueDate: json['style_due_date'] == null
        ? null
        : json['style_due_date'] as String,
    sewWashLabel: json['sew_wash_label'] == null
        ? null
        : json['sew_wash_label'] as bool,
    independentPackaging: json['independent_packaging'] == null
        ? null
        : json['independent_packaging'] as bool,
    notes: json['notes'] == null ? null : json['notes'] as String,
    skuId: json['sku_id'] == null ? null : json['sku_id'] as int,
    usePromotionPrice: json['use_promotion_price'] == null
        ? null
        : json['use_promotion_price'] as bool,
    orderType: json['order_type'] == null
        ? null
        : OrderLineType.fromCode(json['order_type'] as String?),
    specialCode: json['special_code'] == null
        ? null
        : json['special_code'] as String,
    specialName: json['special_name'] == null
        ? null
        : json['special_name'] as String,
    unitPrice: json['unit_price'] == null ? null : json['unit_price'] as String,
    discountPercent: json['discount_percent'] == null
        ? null
        : json['discount_percent'] as String,
    unitDiscountAmount: json['unit_discount_amount'] == null
        ? null
        : json['unit_discount_amount'] as String,
    enteredUnitPrice: json['entered_unit_price'] == null
        ? null
        : json['entered_unit_price'] as String,
    unitPriceAdjustment: json['unit_price_adjustment'] == null
        ? null
        : json['unit_price_adjustment'] as String,
    expectedUnitPrice: json['expected_unit_price'] == null
        ? null
        : json['expected_unit_price'] as String,
    labelOverride: json['label_override'] == null
        ? null
        : json['label_override'] as String,
    sizeRequirements: json['size_requirements'] == null
        ? null
        : json['size_requirements'] as String,
    measurementTables: json['measurement_tables'] == null
        ? null
        : (json['measurement_tables'] as List<dynamic>)
              .map(
                (item) => OrderMeasurementTable.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .toList(growable: false),
    otherRequirements: json['other_requirements'] == null
        ? null
        : json['other_requirements'] as String,
    quantity: json['quantity'] as int,
    salePrice: json['sale_price'] == null ? null : json['sale_price'] as String,
  );

  Map<String, dynamic> toJson() => {
    if (orderLineId != null) 'order_line_id': orderLineId,
    if (styleDueDate != null) 'style_due_date': styleDueDate,
    if (sewWashLabel != null) 'sew_wash_label': sewWashLabel,
    if (independentPackaging != null)
      'independent_packaging': independentPackaging,
    'notes': notes,
    if (skuId != null) 'sku_id': skuId,
    if (usePromotionPrice != null) 'use_promotion_price': usePromotionPrice,
    if (orderType?.code != null) 'order_type': orderType?.code,
    if (specialCode != null) 'special_code': specialCode,
    if (specialName != null) 'special_name': specialName,
    if (unitPrice != null) 'unit_price': unitPrice,
    if (discountPercent != null) 'discount_percent': discountPercent,
    if (unitDiscountAmount != null) 'unit_discount_amount': unitDiscountAmount,
    if (enteredUnitPrice != null) 'entered_unit_price': enteredUnitPrice,
    if (unitPriceAdjustment != null)
      'unit_price_adjustment': unitPriceAdjustment,
    if (expectedUnitPrice != null) 'expected_unit_price': expectedUnitPrice,
    if (labelOverride != null) 'label_override': labelOverride,
    if (sizeRequirements != null) 'size_requirements': sizeRequirements,
    if (measurementTables?.map((item) => item.toJson()).toList() != null)
      'measurement_tables': measurementTables
          ?.map((item) => item.toJson())
          .toList(),
    if (otherRequirements != null) 'other_requirements': otherRequirements,
    'quantity': quantity,
    if (salePrice != null) 'sale_price': salePrice,
  };
}

class SaleRevision {
  const SaleRevision({
    required this.requestKey,
    this.customerId,
    this.labelRequirement,
    required this.previousNotes,
    this.notes,
    required this.businessDate,
    required this.clerkId,
    required this.lines,
    required this.paymentBreakdown,
  });

  final String requestKey;
  final int? customerId;
  final String? labelRequirement;
  final String previousNotes;
  final String? notes;
  final String businessDate;
  final int clerkId;
  final List<RevisedLine> lines;
  final PaymentBreakdown paymentBreakdown;

  factory SaleRevision.fromJson(Map<String, dynamic> json) => SaleRevision(
    requestKey: json['request_key'] as String,
    customerId: json['customer_id'] == null ? null : json['customer_id'] as int,
    labelRequirement: json['label_requirement'] == null
        ? null
        : json['label_requirement'] as String,
    previousNotes: json['previous_notes'] as String,
    notes: json['notes'] == null ? null : json['notes'] as String,
    businessDate: json['business_date'] as String,
    clerkId: json['clerk_id'] as int,
    lines: (json['lines'] as List<dynamic>)
        .map((item) => RevisedLine.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
    paymentBreakdown: PaymentBreakdown.fromJson(
      json['payment_breakdown'] as Map<String, dynamic>,
    ),
  );

  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    'customer_id': customerId,
    if (labelRequirement != null) 'label_requirement': labelRequirement,
    'previous_notes': previousNotes,
    'notes': notes,
    'business_date': businessDate,
    'clerk_id': clerkId,
    'lines': lines.map((item) => item.toJson()).toList(),
    'payment_breakdown': paymentBreakdown.toJson(),
  };
}

class SpecialGoodData {
  const SpecialGoodData({
    required this.id,
    required this.code,
    required this.name,
    this.deduct,
  });

  final int id;
  final String code;
  final String name;
  final bool? deduct;

  factory SpecialGoodData.fromJson(Map<String, dynamic> json) =>
      SpecialGoodData(
        id: json['id'] as int,
        code: json['code'] as String,
        name: json['name'] as String,
        deduct: json['deduct'] == null ? null : json['deduct'] as bool,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'deduct': deduct,
  };
}

class FieldError {
  const FieldError({
    required this.path,
    required this.label,
    required this.message,
  });

  final String path;
  final String label;
  final String message;

  factory FieldError.fromJson(Map<String, dynamic> json) => FieldError(
    path: json['path'] as String,
    label: json['label'] as String,
    message: json['message'] as String,
  );

  Map<String, dynamic> toJson() => {
    'path': path,
    'label': label,
    'message': message,
  };
}

class ApiError {
  const ApiError({
    this.fieldErrors,
    required this.code,
    required this.detail,
    required this.requestId,
  });

  final List<FieldError>? fieldErrors;
  final String code;
  final String detail;
  final String requestId;

  factory ApiError.fromJson(Map<String, dynamic> json) => ApiError(
    fieldErrors: json['field_errors'] == null
        ? null
        : (json['field_errors'] as List<dynamic>)
              .map((item) => FieldError.fromJson(item as Map<String, dynamic>))
              .toList(growable: false),
    code: json['code'] as String,
    detail: json['detail'] as String,
    requestId: json['request_id'] as String,
  );

  Map<String, dynamic> toJson() => {
    'field_errors': fieldErrors?.map((item) => item.toJson()).toList(),
    'code': code,
    'detail': detail,
    'request_id': requestId,
  };
}

class LabelRequirements {
  const LabelRequirements({required this.defaultOption, required this.options});

  final String defaultOption;
  final List<String> options;

  factory LabelRequirements.fromJson(Map<String, dynamic> json) =>
      LabelRequirements(
        defaultOption: json['default_option'] as String,
        options: (json['options'] as List<dynamic>)
            .map((item) => item as String)
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'default_option': defaultOption,
    'options': options,
  };
}

class LoginRequest {
  const LoginRequest({
    required this.username,
    required this.password,
    this.newPassword,
  });

  final String username;
  final String password;
  final String? newPassword;

  factory LoginRequest.fromJson(Map<String, dynamic> json) => LoginRequest(
    username: json['username'] as String,
    password: json['password'] as String,
    newPassword: json['new_password'] == null
        ? null
        : json['new_password'] as String,
  );

  Map<String, dynamic> toJson() => {
    'username': username,
    'password': password,
    'new_password': newPassword,
  };
}

class PasswordChange {
  const PasswordChange({
    required this.newPassword,
    required this.currentPassword,
  });

  final String newPassword;
  final String currentPassword;

  factory PasswordChange.fromJson(Map<String, dynamic> json) => PasswordChange(
    newPassword: json['new_password'] as String,
    currentPassword: json['current_password'] as String,
  );

  Map<String, dynamic> toJson() => {
    'new_password': newPassword,
    'current_password': currentPassword,
  };
}

class LoginResult {
  const LoginResult({
    required this.token,
    required this.employeeId,
    required this.username,
    required this.expiresAt,
    this.defaultWarehouse,
  });

  final String token;
  final int employeeId;
  final String username;
  final String expiresAt;
  final WarehouseRead? defaultWarehouse;

  factory LoginResult.fromJson(Map<String, dynamic> json) => LoginResult(
    token: json['token'] as String,
    employeeId: json['employee_id'] as int,
    username: json['username'] as String,
    expiresAt: json['expires_at'] as String,
    defaultWarehouse: json['default_warehouse'] == null
        ? null
        : WarehouseRead.fromJson(
            json['default_warehouse'] as Map<String, dynamic>,
          ),
  );

  Map<String, dynamic> toJson() => {
    'token': token,
    'employee_id': employeeId,
    'username': username,
    'expires_at': expiresAt,
    'default_warehouse': defaultWarehouse?.toJson(),
  };
}

class EmployeeCapabilities {
  const EmployeeCapabilities({
    this.androidMenus,
    this.androidPermissions,
    this.webMenus,
    required this.permissions,
  });

  final List<String>? androidMenus;
  final List<String>? androidPermissions;
  final Map<String, List<String>>? webMenus;
  final List<String> permissions;

  factory EmployeeCapabilities.fromJson(Map<String, dynamic> json) =>
      EmployeeCapabilities(
        androidMenus: json['android_menus'] == null
            ? null
            : (json['android_menus'] as List<dynamic>)
                  .map((item) => item as String)
                  .toList(growable: false),
        androidPermissions: json['android_permissions'] == null
            ? null
            : (json['android_permissions'] as List<dynamic>)
                  .map((item) => item as String)
                  .toList(growable: false),
        webMenus: json['web_menus'] == null
            ? null
            : (json['web_menus'] as Map<String, dynamic>).map(
                (key, value) => MapEntry(key, List<String>.from(value as List)),
              ),
        permissions: (json['permissions'] as List<dynamic>)
            .map((item) => item as String)
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'android_menus': androidMenus,
    'android_permissions': androidPermissions,
    'web_menus': webMenus,
    'permissions': permissions,
  };
}

class DispatchWarehouse {
  const DispatchWarehouse({
    this.defaultWarehouse,
    required this.canChangeDefaultWarehouse,
  });

  final WarehouseRead? defaultWarehouse;
  final bool canChangeDefaultWarehouse;

  factory DispatchWarehouse.fromJson(Map<String, dynamic> json) =>
      DispatchWarehouse(
        defaultWarehouse: json['default_warehouse'] == null
            ? null
            : WarehouseRead.fromJson(
                json['default_warehouse'] as Map<String, dynamic>,
              ),
        canChangeDefaultWarehouse: json['can_change_default_warehouse'] as bool,
      );

  Map<String, dynamic> toJson() => {
    'default_warehouse': defaultWarehouse?.toJson(),
    'can_change_default_warehouse': canChangeDefaultWarehouse,
  };
}

class Customer {
  const Customer({
    required this.id,
    required this.code,
    required this.name,
    this.contact,
    this.phone,
    this.wechat,
    this.address,
    this.sampleAddress,
    this.bulkAddress,
    this.active,
    this.pricingTagId,
    this.pricingTagName,
    this.pricingAdjustment,
    this.stylePrices,
  });

  final int id;
  final String code;
  final String name;
  final String? contact;
  final String? phone;
  final String? wechat;
  final String? address;
  final String? sampleAddress;
  final String? bulkAddress;
  final bool? active;
  final int? pricingTagId;
  final String? pricingTagName;
  final String? pricingAdjustment;
  final List<CustomerStylePrice>? stylePrices;

  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
    id: json['id'] as int,
    code: json['code'] as String,
    name: json['name'] as String,
    contact: json['contact'] == null ? null : json['contact'] as String,
    phone: json['phone'] == null ? null : json['phone'] as String,
    wechat: json['wechat'] == null ? null : json['wechat'] as String,
    address: json['address'] == null ? null : json['address'] as String,
    sampleAddress: json['sample_address'] == null
        ? null
        : json['sample_address'] as String,
    bulkAddress: json['bulk_address'] == null
        ? null
        : json['bulk_address'] as String,
    active: json['active'] == null ? null : json['active'] as bool,
    pricingTagId: json['pricing_tag_id'] == null
        ? null
        : json['pricing_tag_id'] as int,
    pricingTagName: json['pricing_tag_name'] == null
        ? null
        : json['pricing_tag_name'] as String,
    pricingAdjustment: json['pricing_adjustment'] == null
        ? null
        : json['pricing_adjustment'] as String,
    stylePrices: json['style_prices'] == null
        ? null
        : (json['style_prices'] as List<dynamic>)
              .map(
                (item) =>
                    CustomerStylePrice.fromJson(item as Map<String, dynamic>),
              )
              .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'contact': contact,
    'phone': phone,
    'wechat': wechat,
    'address': address,
    'sample_address': sampleAddress,
    'bulk_address': bulkAddress,
    'active': active,
    'pricing_tag_id': pricingTagId,
    'pricing_tag_name': pricingTagName,
    'pricing_adjustment': pricingAdjustment,
    'style_prices': stylePrices?.map((item) => item.toJson()).toList(),
  };
}

class CustomerPricingTagRead {
  const CustomerPricingTagRead({
    required this.id,
    required this.name,
    required this.adjustmentAmount,
    this.active,
  });

  final int id;
  final String name;
  final String adjustmentAmount;
  final bool? active;

  factory CustomerPricingTagRead.fromJson(Map<String, dynamic> json) =>
      CustomerPricingTagRead(
        id: json['id'] as int,
        name: json['name'] as String,
        adjustmentAmount: json['adjustment_amount'] as String,
        active: json['active'] == null ? null : json['active'] as bool,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'adjustment_amount': adjustmentAmount,
    'active': active,
  };
}

class PaginatedCustomerPricingTagReadList {
  const PaginatedCustomerPricingTagReadList({
    required this.count,
    this.next,
    this.previous,
    required this.results,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<CustomerPricingTagRead> results;

  factory PaginatedCustomerPricingTagReadList.fromJson(
    Map<String, dynamic> json,
  ) => PaginatedCustomerPricingTagReadList(
    count: json['count'] as int,
    next: json['next'] == null ? null : json['next'] as String,
    previous: json['previous'] == null ? null : json['previous'] as String,
    results: (json['results'] as List<dynamic>)
        .map(
          (item) =>
              CustomerPricingTagRead.fromJson(item as Map<String, dynamic>),
        )
        .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    'count': count,
    'next': next,
    'previous': previous,
    'results': results.map((item) => item.toJson()).toList(),
  };
}

class CustomerReceivable {
  const CustomerReceivable({
    required this.id,
    required this.code,
    required this.name,
    required this.receivableAmount,
  });

  final int id;
  final String code;
  final String name;
  final String receivableAmount;

  factory CustomerReceivable.fromJson(Map<String, dynamic> json) =>
      CustomerReceivable(
        id: json['id'] as int,
        code: json['code'] as String,
        name: json['name'] as String,
        receivableAmount: json['receivable_amount'] as String,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'receivable_amount': receivableAmount,
  };
}

class Sku {
  const Sku({
    required this.id,
    required this.color,
    required this.size,
    this.colorId,
    this.sizeId,
    this.wholesalePrice,
  });

  final int id;
  final String color;
  final String size;
  final int? colorId;
  final int? sizeId;
  final String? wholesalePrice;

  factory Sku.fromJson(Map<String, dynamic> json) => Sku(
    id: json['id'] as int,
    color: json['color'] as String,
    size: json['size'] as String,
    colorId: json['color_id'] == null ? null : json['color_id'] as int,
    sizeId: json['size_id'] == null ? null : json['size_id'] as int,
    wholesalePrice: json['wholesale_price'] == null
        ? null
        : json['wholesale_price'] as String,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'color': color,
    'size': size,
    'color_id': colorId,
    'size_id': sizeId,
    'wholesale_price': wholesalePrice,
  };
}

class CustomerReceivableDetail {
  const CustomerReceivableDetail({
    required this.id,
    required this.code,
    required this.name,
    required this.receivableAmount,
    this.returnAmount,
    required this.shipments,
  });

  final int id;
  final String code;
  final String name;
  final String receivableAmount;
  final String? returnAmount;
  final List<ShipmentReceivable> shipments;

  factory CustomerReceivableDetail.fromJson(Map<String, dynamic> json) =>
      CustomerReceivableDetail(
        id: json['id'] as int,
        code: json['code'] as String,
        name: json['name'] as String,
        receivableAmount: json['receivable_amount'] as String,
        returnAmount: json['return_amount'] == null
            ? null
            : json['return_amount'] as String,
        shipments: (json['shipments'] as List<dynamic>)
            .map(
              (item) =>
                  ShipmentReceivable.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'receivable_amount': receivableAmount,
    'return_amount': returnAmount,
    'shipments': shipments.map((item) => item.toJson()).toList(),
  };
}

class ShipmentReceivable {
  const ShipmentReceivable({
    required this.id,
    required this.code,
    required this.orderCode,
    required this.postedAt,
    this.depositAppliedAmount,
    required this.receivableAmount,
    required this.settledAmount,
    required this.outstandingAmount,
  });

  final int id;
  final String code;
  final String orderCode;
  final String postedAt;
  final String? depositAppliedAmount;
  final String receivableAmount;
  final String settledAmount;
  final String outstandingAmount;

  factory ShipmentReceivable.fromJson(Map<String, dynamic> json) =>
      ShipmentReceivable(
        id: json['id'] as int,
        code: json['code'] as String,
        orderCode: json['order_code'] as String,
        postedAt: json['posted_at'] as String,
        depositAppliedAmount: json['deposit_applied_amount'] == null
            ? null
            : json['deposit_applied_amount'] as String,
        receivableAmount: json['receivable_amount'] as String,
        settledAmount: json['settled_amount'] as String,
        outstandingAmount: json['outstanding_amount'] as String,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'order_code': orderCode,
    'posted_at': postedAt,
    'deposit_applied_amount': depositAppliedAmount,
    'receivable_amount': receivableAmount,
    'settled_amount': settledAmount,
    'outstanding_amount': outstandingAmount,
  };
}

class CustomerReceiptRead {
  const CustomerReceiptRead({
    this.isModified,
    this.canEditNotes,
    required this.id,
    required this.code,
    required this.customerId,
    required this.amount,
    required this.paymentMethod,
    this.notes,
    required this.receivedAt,
    required this.recordedByName,
    required this.allocations,
  });

  final bool? isModified;
  final bool? canEditNotes;
  final int id;
  final String code;
  final int customerId;
  final String amount;
  final String paymentMethod;
  final String? notes;
  final String receivedAt;
  final String recordedByName;
  final List<ReceiptAllocation> allocations;

  factory CustomerReceiptRead.fromJson(Map<String, dynamic> json) =>
      CustomerReceiptRead(
        isModified: json['is_modified'] == null
            ? null
            : json['is_modified'] as bool,
        canEditNotes: json['can_edit_notes'] == null
            ? null
            : json['can_edit_notes'] as bool,
        id: json['id'] as int,
        code: json['code'] as String,
        customerId: json['customer_id'] as int,
        amount: json['amount'] as String,
        paymentMethod: json['payment_method'] as String,
        notes: json['notes'] == null ? null : json['notes'] as String,
        receivedAt: json['received_at'] as String,
        recordedByName: json['recorded_by_name'] as String,
        allocations: (json['allocations'] as List<dynamic>)
            .map(
              (item) =>
                  ReceiptAllocation.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'is_modified': isModified,
    'can_edit_notes': canEditNotes,
    'id': id,
    'code': code,
    'customer_id': customerId,
    'amount': amount,
    'payment_method': paymentMethod,
    'notes': notes,
    'received_at': receivedAt,
    'recorded_by_name': recordedByName,
    'allocations': allocations.map((item) => item.toJson()).toList(),
  };
}

class CustomerReceiptWrite {
  const CustomerReceiptWrite({
    required this.requestKey,
    required this.amount,
    required this.paymentMethod,
    this.notes,
    required this.allocations,
  });

  final String requestKey;
  final String amount;
  final String paymentMethod;
  final String? notes;
  final List<ReceiptAllocation> allocations;

  factory CustomerReceiptWrite.fromJson(Map<String, dynamic> json) =>
      CustomerReceiptWrite(
        requestKey: json['request_key'] as String,
        amount: json['amount'] as String,
        paymentMethod: json['payment_method'] as String,
        notes: json['notes'] == null ? null : json['notes'] as String,
        allocations: (json['allocations'] as List<dynamic>)
            .map(
              (item) =>
                  ReceiptAllocation.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    'amount': amount,
    'payment_method': paymentMethod,
    'notes': notes,
    'allocations': allocations.map((item) => item.toJson()).toList(),
  };
}

class ReceiptAllocation {
  const ReceiptAllocation({required this.shipmentId, required this.amount});

  final int shipmentId;
  final String amount;

  factory ReceiptAllocation.fromJson(Map<String, dynamic> json) =>
      ReceiptAllocation(
        shipmentId: json['shipment_id'] as int,
        amount: json['amount'] as String,
      );

  Map<String, dynamic> toJson() => {
    'shipment_id': shipmentId,
    'amount': amount,
  };
}

class Style {
  const Style({
    required this.id,
    required this.code,
    required this.name,
    this.category,
    this.styleKind,
    this.composition,
    this.salePrice,
    this.promotionPrice,
    this.hasStyleImage,
    this.saleStatus,
    this.isNew,
  });

  final int id;
  final String code;
  final String name;
  final String? category;
  final String? styleKind;
  final String? composition;
  final String? salePrice;
  final String? promotionPrice;
  final bool? hasStyleImage;
  final SaleStatus? saleStatus;
  final bool? isNew;

  factory Style.fromJson(Map<String, dynamic> json) => Style(
    id: json['id'] as int,
    code: json['code'] as String,
    name: json['name'] as String,
    category: json['category'] == null ? null : json['category'] as String,
    styleKind: json['style_kind'] == null ? null : json['style_kind'] as String,
    composition: json['composition'] == null
        ? null
        : json['composition'] as String,
    salePrice: json['sale_price'] == null ? null : json['sale_price'] as String,
    promotionPrice: json['promotion_price'] == null
        ? null
        : json['promotion_price'] as String,
    hasStyleImage: json['has_style_image'] == null
        ? null
        : json['has_style_image'] as bool,
    saleStatus: json['sale_status'] == null
        ? null
        : SaleStatus.fromCode(json['sale_status'] as String?),
    isNew: json['is_new'] == null ? null : json['is_new'] as bool,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'category': category,
    'style_kind': styleKind,
    'composition': composition,
    'sale_price': salePrice,
    'promotion_price': promotionPrice,
    'has_style_image': hasStyleImage,
    'sale_status': saleStatus?.code,
    'is_new': isNew,
  };
}

class StyleDetail {
  const StyleDetail({
    required this.id,
    required this.code,
    required this.name,
    this.category,
    this.styleKind,
    this.composition,
    this.salePrice,
    this.promotionPrice,
    this.hasStyleImage,
    this.saleStatus,
    this.isNew,
    this.active,
    required this.skus,
    this.specification,
    this.createdAt,
    this.canMarkNew,
    this.mayEditSales,
    this.salesVersion,
  });

  final int id;
  final String code;
  final String name;
  final String? category;
  final String? styleKind;
  final String? composition;
  final String? salePrice;
  final String? promotionPrice;
  final bool? hasStyleImage;
  final SaleStatus? saleStatus;
  final bool? isNew;
  final bool? active;
  final List<Sku> skus;
  final StyleSpecificationRead? specification;
  final String? createdAt;
  final bool? canMarkNew;
  final bool? mayEditSales;
  final String? salesVersion;

  factory StyleDetail.fromJson(Map<String, dynamic> json) => StyleDetail(
    id: json['id'] as int,
    code: json['code'] as String,
    name: json['name'] as String,
    category: json['category'] == null ? null : json['category'] as String,
    styleKind: json['style_kind'] == null ? null : json['style_kind'] as String,
    composition: json['composition'] == null
        ? null
        : json['composition'] as String,
    salePrice: json['sale_price'] == null ? null : json['sale_price'] as String,
    promotionPrice: json['promotion_price'] == null
        ? null
        : json['promotion_price'] as String,
    hasStyleImage: json['has_style_image'] == null
        ? null
        : json['has_style_image'] as bool,
    saleStatus: json['sale_status'] == null
        ? null
        : SaleStatus.fromCode(json['sale_status'] as String?),
    isNew: json['is_new'] == null ? null : json['is_new'] as bool,
    active: json['active'] == null ? null : json['active'] as bool,
    skus: (json['skus'] as List<dynamic>)
        .map((item) => Sku.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
    specification: json['specification'] == null
        ? null
        : StyleSpecificationRead.fromJson(
            json['specification'] as Map<String, dynamic>,
          ),
    createdAt: json['created_at'] == null ? null : json['created_at'] as String,
    canMarkNew: json['can_mark_new'] == null
        ? null
        : json['can_mark_new'] as bool,
    mayEditSales: json['may_edit_sales'] == null
        ? null
        : json['may_edit_sales'] as bool,
    salesVersion: json['sales_version'] == null
        ? null
        : json['sales_version'] as String,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'category': category,
    'style_kind': styleKind,
    'composition': composition,
    'sale_price': salePrice,
    'promotion_price': promotionPrice,
    'has_style_image': hasStyleImage,
    'sale_status': saleStatus?.code,
    'is_new': isNew,
    'active': active,
    'skus': skus.map((item) => item.toJson()).toList(),
    'specification': specification?.toJson(),
    'created_at': createdAt,
    'can_mark_new': canMarkNew,
    'may_edit_sales': mayEditSales,
    'sales_version': salesVersion,
  };
}

class StyleSpecificationRead {
  const StyleSpecificationRead({
    this.revision,
    required this.bom,
    required this.measurements,
    required this.careLabel,
    this.profile,
    this.sizeTable,
    this.sizeOptions,
    this.hasStyleImage,
    this.hasCareImage,
    this.styleImageIds,
  });

  final int? revision;
  final List<BomLineRead> bom;
  final List<Measurement> measurements;
  final CareLabel careLabel;
  final ProfileRead? profile;
  final List<SizeRowRead>? sizeTable;
  final SizeTableOptions? sizeOptions;
  final bool? hasStyleImage;
  final bool? hasCareImage;
  final List<String>? styleImageIds;

  factory StyleSpecificationRead.fromJson(
    Map<String, dynamic> json,
  ) => StyleSpecificationRead(
    revision: json['revision'] == null ? null : json['revision'] as int,
    bom: (json['bom'] as List<dynamic>)
        .map((item) => BomLineRead.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
    measurements: (json['measurements'] as List<dynamic>)
        .map((item) => Measurement.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
    careLabel: CareLabel.fromJson(json['care_label'] as Map<String, dynamic>),
    profile: json['profile'] == null
        ? null
        : ProfileRead.fromJson(json['profile'] as Map<String, dynamic>),
    sizeTable: json['size_table'] == null
        ? null
        : (json['size_table'] as List<dynamic>)
              .map((item) => SizeRowRead.fromJson(item as Map<String, dynamic>))
              .toList(growable: false),
    sizeOptions: json['size_options'] == null
        ? null
        : SizeTableOptions.fromJson(
            json['size_options'] as Map<String, dynamic>,
          ),
    hasStyleImage: json['has_style_image'] == null
        ? null
        : json['has_style_image'] as bool,
    hasCareImage: json['has_care_image'] == null
        ? null
        : json['has_care_image'] as bool,
    styleImageIds: json['style_image_ids'] == null
        ? null
        : (json['style_image_ids'] as List<dynamic>)
              .map((item) => item as String)
              .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    'revision': revision,
    'bom': bom.map((item) => item.toJson()).toList(),
    'measurements': measurements.map((item) => item.toJson()).toList(),
    'care_label': careLabel.toJson(),
    'profile': profile?.toJson(),
    'size_table': sizeTable?.map((item) => item.toJson()).toList(),
    'size_options': sizeOptions?.toJson(),
    'has_style_image': hasStyleImage,
    'has_care_image': hasCareImage,
    'style_image_ids': styleImageIds,
  };
}

class BomLineRead {
  const BomLineRead({
    this.id,
    required this.materialId,
    required this.materialCode,
    required this.materialName,
    this.materialType,
    this.materialBaseUnit,
    this.supplierName,
    this.materialHasImage,
    this.costing,
    required this.unit,
    required this.quantity,
    this.lossRate,
    this.grossQuantity,
    this.remark,
    this.usagePart,
    this.usageCategory,
    this.garmentColor,
    this.materialColorCode,
  });

  final int? id;
  final int materialId;
  final String materialCode;
  final String materialName;
  final String? materialType;
  final String? materialBaseUnit;
  final String? supplierName;
  final bool? materialHasImage;
  final BomCostSnapshot? costing;
  final String unit;
  final String quantity;
  final String? lossRate;
  final String? grossQuantity;
  final String? remark;
  final String? usagePart;
  final String? usageCategory;
  final String? garmentColor;
  final String? materialColorCode;

  factory BomLineRead.fromJson(Map<String, dynamic> json) => BomLineRead(
    id: json['id'] == null ? null : json['id'] as int,
    materialId: json['material_id'] as int,
    materialCode: json['material_code'] as String,
    materialName: json['material_name'] as String,
    materialType: json['material_type'] == null
        ? null
        : json['material_type'] as String,
    materialBaseUnit: json['material_base_unit'] == null
        ? null
        : json['material_base_unit'] as String,
    supplierName: json['supplier_name'] == null
        ? null
        : json['supplier_name'] as String,
    materialHasImage: json['material_has_image'] == null
        ? null
        : json['material_has_image'] as bool,
    costing: json['costing'] == null
        ? null
        : BomCostSnapshot.fromJson(json['costing'] as Map<String, dynamic>),
    unit: json['unit'] as String,
    quantity: json['quantity'] as String,
    lossRate: json['loss_rate'] == null ? null : json['loss_rate'] as String,
    grossQuantity: json['gross_quantity'] == null
        ? null
        : json['gross_quantity'] as String,
    remark: json['remark'] == null ? null : json['remark'] as String,
    usagePart: json['usage_part'] == null ? null : json['usage_part'] as String,
    usageCategory: json['usage_category'] == null
        ? null
        : json['usage_category'] as String,
    garmentColor: json['garment_color'] == null
        ? null
        : json['garment_color'] as String,
    materialColorCode: json['material_color_code'] == null
        ? null
        : json['material_color_code'] as String,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'material_id': materialId,
    'material_code': materialCode,
    'material_name': materialName,
    'material_type': materialType,
    'material_base_unit': materialBaseUnit,
    'supplier_name': supplierName,
    'material_has_image': materialHasImage,
    'costing': costing?.toJson(),
    'unit': unit,
    'quantity': quantity,
    'loss_rate': lossRate,
    'gross_quantity': grossQuantity,
    'remark': remark,
    'usage_part': usagePart,
    'usage_category': usageCategory,
    'garment_color': garmentColor,
    'material_color_code': materialColorCode,
  };
}

class Measurement {
  const Measurement({
    required this.size,
    required this.point,
    required this.value,
    this.tolerance,
  });

  final String size;
  final String point;
  final String value;
  final String? tolerance;

  factory Measurement.fromJson(Map<String, dynamic> json) => Measurement(
    size: json['size'] as String,
    point: json['point'] as String,
    value: json['value'] as String,
    tolerance: json['tolerance'] == null ? null : json['tolerance'] as String,
  );

  Map<String, dynamic> toJson() => {
    'size': size,
    'point': point,
    'value': value,
    'tolerance': tolerance,
  };
}

class CareLabel {
  const CareLabel({
    this.composition,
    this.care,
    this.remark,
    this.executionStandard,
    this.safetyCategory,
    this.safetyTechnicalCategory,
    this.fabricComposition,
    this.liningComposition,
    this.filling,
    this.washMarks,
    this.templateId,
    this.templateName,
  });

  final String? composition;
  final String? care;
  final String? remark;
  final String? executionStandard;
  final String? safetyCategory;
  final String? safetyTechnicalCategory;
  final String? fabricComposition;
  final String? liningComposition;
  final String? filling;
  final List<String>? washMarks;
  final int? templateId;
  final String? templateName;

  factory CareLabel.fromJson(Map<String, dynamic> json) => CareLabel(
    composition: json['composition'] == null
        ? null
        : json['composition'] as String,
    care: json['care'] == null ? null : json['care'] as String,
    remark: json['remark'] == null ? null : json['remark'] as String,
    executionStandard: json['execution_standard'] == null
        ? null
        : json['execution_standard'] as String,
    safetyCategory: json['safety_category'] == null
        ? null
        : json['safety_category'] as String,
    safetyTechnicalCategory: json['safety_technical_category'] == null
        ? null
        : json['safety_technical_category'] as String,
    fabricComposition: json['fabric_composition'] == null
        ? null
        : json['fabric_composition'] as String,
    liningComposition: json['lining_composition'] == null
        ? null
        : json['lining_composition'] as String,
    filling: json['filling'] == null ? null : json['filling'] as String,
    washMarks: json['wash_marks'] == null
        ? null
        : (json['wash_marks'] as List<dynamic>)
              .map((item) => item as String)
              .toList(growable: false),
    templateId: json['template_id'] == null ? null : json['template_id'] as int,
    templateName: json['template_name'] == null
        ? null
        : json['template_name'] as String,
  );

  Map<String, dynamic> toJson() => {
    'composition': composition,
    'care': care,
    'remark': remark,
    'execution_standard': executionStandard,
    'safety_category': safetyCategory,
    'safety_technical_category': safetyTechnicalCategory,
    'fabric_composition': fabricComposition,
    'lining_composition': liningComposition,
    'filling': filling,
    'wash_marks': washMarks,
    'template_id': templateId,
    'template_name': templateName,
  };
}

class ProfileRead {
  const ProfileRead({
    this.seamType,
    this.linkingGauge,
    this.pieceWeightGrams,
    this.weightGradeGrams,
    this.weightBaseSize,
    this.weightSizeOrder,
    this.sizeWeights,
    this.weightAutoSizes,
    this.year,
    this.launchDate,
    this.remark,
    this.processInstructions,
    this.washProcess,
    this.precautions,
    this.processRoute,
    this.attributes,
    this.personnel,
  });

  final String? seamType;
  final String? linkingGauge;
  final String? pieceWeightGrams;
  final String? weightGradeGrams;
  final String? weightBaseSize;
  final List<String>? weightSizeOrder;
  final List<SizeWeight>? sizeWeights;
  final List<String>? weightAutoSizes;
  final int? year;
  final String? launchDate;
  final String? remark;
  final String? processInstructions;
  final String? washProcess;
  final String? precautions;
  final StyleRouteRead? processRoute;
  final List<AttributeRead>? attributes;
  final List<PersonnelRead>? personnel;

  factory ProfileRead.fromJson(Map<String, dynamic> json) => ProfileRead(
    seamType: json['seam_type'] == null ? null : json['seam_type'] as String,
    linkingGauge: json['linking_gauge'] == null
        ? null
        : json['linking_gauge'] as String,
    pieceWeightGrams: json['piece_weight_grams'] == null
        ? null
        : json['piece_weight_grams'] as String,
    weightGradeGrams: json['weight_grade_grams'] == null
        ? null
        : json['weight_grade_grams'] as String,
    weightBaseSize: json['weight_base_size'] == null
        ? null
        : json['weight_base_size'] as String,
    weightSizeOrder: json['weight_size_order'] == null
        ? null
        : (json['weight_size_order'] as List<dynamic>)
              .map((item) => item as String)
              .toList(growable: false),
    sizeWeights: json['size_weights'] == null
        ? null
        : (json['size_weights'] as List<dynamic>)
              .map((item) => SizeWeight.fromJson(item as Map<String, dynamic>))
              .toList(growable: false),
    weightAutoSizes: json['weight_auto_sizes'] == null
        ? null
        : (json['weight_auto_sizes'] as List<dynamic>)
              .map((item) => item as String)
              .toList(growable: false),
    year: json['year'] == null ? null : json['year'] as int,
    launchDate: json['launch_date'] == null
        ? null
        : json['launch_date'] as String,
    remark: json['remark'] == null ? null : json['remark'] as String,
    processInstructions: json['process_instructions'] == null
        ? null
        : json['process_instructions'] as String,
    washProcess: json['wash_process'] == null
        ? null
        : json['wash_process'] as String,
    precautions: json['precautions'] == null
        ? null
        : json['precautions'] as String,
    processRoute: json['process_route'] == null
        ? null
        : StyleRouteRead.fromJson(
            json['process_route'] as Map<String, dynamic>,
          ),
    attributes: json['attributes'] == null
        ? null
        : (json['attributes'] as List<dynamic>)
              .map(
                (item) => AttributeRead.fromJson(item as Map<String, dynamic>),
              )
              .toList(growable: false),
    personnel: json['personnel'] == null
        ? null
        : (json['personnel'] as List<dynamic>)
              .map(
                (item) => PersonnelRead.fromJson(item as Map<String, dynamic>),
              )
              .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    'seam_type': seamType,
    'linking_gauge': linkingGauge,
    'piece_weight_grams': pieceWeightGrams,
    'weight_grade_grams': weightGradeGrams,
    'weight_base_size': weightBaseSize,
    'weight_size_order': weightSizeOrder,
    'size_weights': sizeWeights?.map((item) => item.toJson()).toList(),
    'weight_auto_sizes': weightAutoSizes,
    'year': year,
    'launch_date': launchDate,
    'remark': remark,
    'process_instructions': processInstructions,
    'wash_process': washProcess,
    'precautions': precautions,
    'process_route': processRoute?.toJson(),
    'attributes': attributes?.map((item) => item.toJson()).toList(),
    'personnel': personnel?.map((item) => item.toJson()).toList(),
  };
}

class StyleRouteRead {
  const StyleRouteRead({
    this.flowId,
    required this.flowName,
    required this.steps,
  });

  final int? flowId;
  final String flowName;
  final List<ProcessSnapshot> steps;

  factory StyleRouteRead.fromJson(Map<String, dynamic> json) => StyleRouteRead(
    flowId: json['flow_id'] == null ? null : json['flow_id'] as int,
    flowName: json['flow_name'] as String,
    steps: (json['steps'] as List<dynamic>)
        .map((item) => ProcessSnapshot.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    'flow_id': flowId,
    'flow_name': flowName,
    'steps': steps.map((item) => item.toJson()).toList(),
  };
}

class ProcessSnapshot {
  const ProcessSnapshot({
    required this.id,
    required this.code,
    required this.name,
    this.unitPrice,
    this.requirements,
    this.instruction,
    this.imageId,
  });

  final int id;
  final String code;
  final String name;
  final String? unitPrice;
  final List<String>? requirements;
  final String? instruction;
  final String? imageId;

  factory ProcessSnapshot.fromJson(Map<String, dynamic> json) =>
      ProcessSnapshot(
        id: json['id'] as int,
        code: json['code'] as String,
        name: json['name'] as String,
        unitPrice: json['unit_price'] == null
            ? null
            : json['unit_price'] as String,
        requirements: json['requirements'] == null
            ? null
            : (json['requirements'] as List<dynamic>)
                  .map((item) => item as String)
                  .toList(growable: false),
        instruction: json['instruction'] == null
            ? null
            : json['instruction'] as String,
        imageId: json['image_id'] == null ? null : json['image_id'] as String,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'unit_price': unitPrice,
    'requirements': requirements,
    'instruction': instruction,
    'image_id': imageId,
  };
}

class AttributeRead {
  const AttributeRead({
    required this.attribute,
    required this.entryId,
    required this.label,
  });

  final String attribute;
  final int entryId;
  final String label;

  factory AttributeRead.fromJson(Map<String, dynamic> json) => AttributeRead(
    attribute: json['attribute'] as String,
    entryId: json['entry_id'] as int,
    label: json['label'] as String,
  );

  Map<String, dynamic> toJson() => {
    'attribute': attribute,
    'entry_id': entryId,
    'label': label,
  };
}

class PersonnelRead {
  const PersonnelRead({
    required this.role,
    required this.employeeId,
    required this.name,
  });

  final String role;
  final int employeeId;
  final String name;

  factory PersonnelRead.fromJson(Map<String, dynamic> json) => PersonnelRead(
    role: json['role'] as String,
    employeeId: json['employee_id'] as int,
    name: json['name'] as String,
  );

  Map<String, dynamic> toJson() => {
    'role': role,
    'employee_id': employeeId,
    'name': name,
  };
}

class SizeRowRead {
  const SizeRowRead({
    required this.pointId,
    this.method,
    this.tolerance,
    this.gradeDelta,
    this.patternSize,
    this.sampleSize,
    required this.point,
    required this.values,
  });

  final int pointId;
  final String? method;
  final String? tolerance;
  final String? gradeDelta;
  final String? patternSize;
  final String? sampleSize;
  final String point;
  final List<SizeCellRead> values;

  factory SizeRowRead.fromJson(Map<String, dynamic> json) => SizeRowRead(
    pointId: json['point_id'] as int,
    method: json['method'] == null ? null : json['method'] as String,
    tolerance: json['tolerance'] == null ? null : json['tolerance'] as String,
    gradeDelta: json['grade_delta'] == null
        ? null
        : json['grade_delta'] as String,
    patternSize: json['pattern_size'] == null
        ? null
        : json['pattern_size'] as String,
    sampleSize: json['sample_size'] == null
        ? null
        : json['sample_size'] as String,
    point: json['point'] as String,
    values: (json['values'] as List<dynamic>)
        .map((item) => SizeCellRead.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    'point_id': pointId,
    'method': method,
    'tolerance': tolerance,
    'grade_delta': gradeDelta,
    'pattern_size': patternSize,
    'sample_size': sampleSize,
    'point': point,
    'values': values.map((item) => item.toJson()).toList(),
  };
}

class SizeCellRead {
  const SizeCellRead({
    this.beforeWash,
    this.afterWash,
    required this.sizeId,
    required this.size,
  });

  final String? beforeWash;
  final String? afterWash;
  final int sizeId;
  final String size;

  factory SizeCellRead.fromJson(Map<String, dynamic> json) => SizeCellRead(
    beforeWash: json['before_wash'] == null
        ? null
        : json['before_wash'] as String,
    afterWash: json['after_wash'] == null ? null : json['after_wash'] as String,
    sizeId: json['size_id'] as int,
    size: json['size'] as String,
  );

  Map<String, dynamic> toJson() => {
    'before_wash': beforeWash,
    'after_wash': afterWash,
    'size_id': sizeId,
    'size': size,
  };
}

class SizeWeight {
  const SizeWeight({required this.size, required this.grams});

  final String size;
  final String grams;

  factory SizeWeight.fromJson(Map<String, dynamic> json) =>
      SizeWeight(size: json['size'] as String, grams: json['grams'] as String);

  Map<String, dynamic> toJson() => {'size': size, 'grams': grams};
}

class SizeTableOptions {
  const SizeTableOptions({
    this.unit,
    this.columns,
    this.templateId,
    required this.templateName,
  });

  final String? unit;
  final List<String>? columns;
  final int? templateId;
  final String templateName;

  factory SizeTableOptions.fromJson(Map<String, dynamic> json) =>
      SizeTableOptions(
        unit: json['unit'] == null ? null : json['unit'] as String,
        columns: json['columns'] == null
            ? null
            : (json['columns'] as List<dynamic>)
                  .map((item) => item as String)
                  .toList(growable: false),
        templateId: json['template_id'] == null
            ? null
            : json['template_id'] as int,
        templateName: json['template_name'] as String,
      );

  Map<String, dynamic> toJson() => {
    'unit': unit,
    'columns': columns,
    'template_id': templateId,
    'template_name': templateName,
  };
}

class PaginatedCustomerList {
  const PaginatedCustomerList({
    required this.count,
    this.next,
    this.previous,
    required this.results,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<Customer> results;

  factory PaginatedCustomerList.fromJson(Map<String, dynamic> json) =>
      PaginatedCustomerList(
        count: json['count'] as int,
        next: json['next'] == null ? null : json['next'] as String,
        previous: json['previous'] == null ? null : json['previous'] as String,
        results: (json['results'] as List<dynamic>)
            .map((item) => Customer.fromJson(item as Map<String, dynamic>))
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'count': count,
    'next': next,
    'previous': previous,
    'results': results.map((item) => item.toJson()).toList(),
  };
}

class PaginatedStyleList {
  const PaginatedStyleList({
    required this.count,
    this.next,
    this.previous,
    required this.results,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<Style> results;

  factory PaginatedStyleList.fromJson(Map<String, dynamic> json) =>
      PaginatedStyleList(
        count: json['count'] as int,
        next: json['next'] == null ? null : json['next'] as String,
        previous: json['previous'] == null ? null : json['previous'] as String,
        results: (json['results'] as List<dynamic>)
            .map((item) => Style.fromJson(item as Map<String, dynamic>))
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'count': count,
    'next': next,
    'previous': previous,
    'results': results.map((item) => item.toJson()).toList(),
  };
}

class StyleCatalogRead {
  const StyleCatalogRead({
    required this.id,
    required this.code,
    required this.name,
    this.category,
    this.styleKind,
    this.composition,
    this.salePrice,
    this.promotionPrice,
    required this.hasStyleImage,
    this.saleStatus,
    this.isNew,
    required this.active,
    this.launchDate,
    this.totalStock,
  });

  final int id;
  final String code;
  final String name;
  final String? category;
  final String? styleKind;
  final String? composition;
  final String? salePrice;
  final String? promotionPrice;
  final bool hasStyleImage;
  final SaleStatus? saleStatus;
  final bool? isNew;
  final bool active;
  final String? launchDate;
  final int? totalStock;

  factory StyleCatalogRead.fromJson(
    Map<String, dynamic> json,
  ) => StyleCatalogRead(
    id: json['id'] as int,
    code: json['code'] as String,
    name: json['name'] as String,
    category: json['category'] == null ? null : json['category'] as String,
    styleKind: json['style_kind'] == null ? null : json['style_kind'] as String,
    composition: json['composition'] == null
        ? null
        : json['composition'] as String,
    salePrice: json['sale_price'] == null ? null : json['sale_price'] as String,
    promotionPrice: json['promotion_price'] == null
        ? null
        : json['promotion_price'] as String,
    hasStyleImage: json['has_style_image'] as bool,
    saleStatus: json['sale_status'] == null
        ? null
        : SaleStatus.fromCode(json['sale_status'] as String?),
    isNew: json['is_new'] == null ? null : json['is_new'] as bool,
    active: json['active'] as bool,
    launchDate: json['launch_date'] == null
        ? null
        : json['launch_date'] as String,
    totalStock: json['total_stock'] == null ? null : json['total_stock'] as int,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'category': category,
    'style_kind': styleKind,
    'composition': composition,
    'sale_price': salePrice,
    'promotion_price': promotionPrice,
    'has_style_image': hasStyleImage,
    'sale_status': saleStatus?.code,
    'is_new': isNew,
    'active': active,
    'launch_date': launchDate,
    'total_stock': totalStock,
  };
}

class OrderRead implements LifecycleDocument {
  const OrderRead({
    required this.id,
    required this.code,
    this.customerId,
    required this.customerName,
    this.customerCode,
    this.dueDate,
    this.summaryDueDate,
    this.multipleDueDates,
    this.orderType,
    this.paymentMethod,
    this.clerkId,
    this.clerkName,
    this.status,
    required this.confirmedAt,
    required this.lines,
    this.notes,
    this.labelRequirement,
    this.depositPaidAmount,
    this.depositPaymentMethod,
    this.depositRemainingAmount,
    this.depositRefundedAmount,
    this.depositRefunds,
    this.canRefundDeposit,
    this.depositPercent,
    this.depositAmount,
    this.paymentTermDays,
    this.paymentDueOn,
    this.shareConfirmedAt,
    this.orderedQuantity,
    this.sentQuantity,
    this.totalAmount,
    this.lineCount,
    this.firstStyleCode,
    this.firstStyleName,
    this.paidAmount,
    this.canViewOrderCosts,
    this.costAmount,
    this.profitAmount,
    this.canEditNotes,
    this.revision,
    this.isVoid,
    this.isModified,
    this.isExecuted,
    this.canEdit,
    this.canVoid,
    this.canCopy,
  });

  @override
  final int id;
  @override
  final String code;
  final int? customerId;
  final String customerName;
  final String? customerCode;
  final String? dueDate;
  final String? summaryDueDate;
  final bool? multipleDueDates;
  final OrderType? orderType;
  final PaymentMethod? paymentMethod;
  final int? clerkId;
  final String? clerkName;
  final String? status;
  final String confirmedAt;
  final List<OrderLineRead> lines;
  @override
  final String? notes;
  final String? labelRequirement;
  final String? depositPaidAmount;
  final String? depositPaymentMethod;
  final String? depositRemainingAmount;
  final String? depositRefundedAmount;
  final List<OrderDepositRefundRead>? depositRefunds;
  final bool? canRefundDeposit;
  final String? depositPercent;
  final String? depositAmount;
  final int? paymentTermDays;
  final String? paymentDueOn;
  @override
  final String? shareConfirmedAt;
  final int? orderedQuantity;
  final int? sentQuantity;
  final String? totalAmount;
  final int? lineCount;
  final String? firstStyleCode;
  final String? firstStyleName;
  final String? paidAmount;
  final bool? canViewOrderCosts;
  final String? costAmount;
  final String? profitAmount;
  @override
  final bool? canEditNotes;
  @override
  final int? revision;
  @override
  final bool? isVoid;
  @override
  final bool? isModified;
  final bool? isExecuted;
  @override
  final bool? canEdit;
  @override
  final bool? canVoid;
  @override
  final bool? canCopy;

  factory OrderRead.fromJson(Map<String, dynamic> json) => OrderRead(
    id: json['id'] as int,
    code: json['code'] as String,
    customerId: json['customer_id'] == null ? null : json['customer_id'] as int,
    customerName: json['customer_name'] as String,
    customerCode: json['customer_code'] == null
        ? null
        : json['customer_code'] as String,
    dueDate: json['due_date'] == null ? null : json['due_date'] as String,
    summaryDueDate: json['summary_due_date'] == null
        ? null
        : json['summary_due_date'] as String,
    multipleDueDates: json['multiple_due_dates'] == null
        ? null
        : json['multiple_due_dates'] as bool,
    orderType: json['order_type'] == null
        ? null
        : OrderType.fromCode(json['order_type'] as String?),
    paymentMethod: json['payment_method'] == null
        ? null
        : PaymentMethod.fromCode(json['payment_method'] as String?),
    clerkId: json['clerk_id'] == null ? null : json['clerk_id'] as int,
    clerkName: json['clerk_name'] == null ? null : json['clerk_name'] as String,
    status: json['status'] == null ? null : json['status'] as String,
    confirmedAt: json['confirmed_at'] as String,
    lines: (json['lines'] as List<dynamic>)
        .map((item) => OrderLineRead.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
    notes: json['notes'] == null ? null : json['notes'] as String,
    labelRequirement: json['label_requirement'] == null
        ? null
        : json['label_requirement'] as String,
    depositPaidAmount: json['deposit_paid_amount'] == null
        ? null
        : json['deposit_paid_amount'] as String,
    depositPaymentMethod: json['deposit_payment_method'] == null
        ? null
        : json['deposit_payment_method'] as String,
    depositRemainingAmount: json['deposit_remaining_amount'] == null
        ? null
        : json['deposit_remaining_amount'] as String,
    depositRefundedAmount: json['deposit_refunded_amount'] == null
        ? null
        : json['deposit_refunded_amount'] as String,
    depositRefunds: json['deposit_refunds'] == null
        ? null
        : (json['deposit_refunds'] as List<dynamic>)
              .map(
                (item) => OrderDepositRefundRead.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .toList(growable: false),
    canRefundDeposit: json['can_refund_deposit'] == null
        ? null
        : json['can_refund_deposit'] as bool,
    depositPercent: json['deposit_percent'] == null
        ? null
        : json['deposit_percent'] as String,
    depositAmount: json['deposit_amount'] == null
        ? null
        : json['deposit_amount'] as String,
    paymentTermDays: json['payment_term_days'] == null
        ? null
        : json['payment_term_days'] as int,
    paymentDueOn: json['payment_due_on'] == null
        ? null
        : json['payment_due_on'] as String,
    shareConfirmedAt: json['share_confirmed_at'] == null
        ? null
        : json['share_confirmed_at'] as String,
    orderedQuantity: json['ordered_quantity'] == null
        ? null
        : json['ordered_quantity'] as int,
    sentQuantity: json['sent_quantity'] == null
        ? null
        : json['sent_quantity'] as int,
    totalAmount: json['total_amount'] == null
        ? null
        : json['total_amount'] as String,
    lineCount: json['line_count'] == null ? null : json['line_count'] as int,
    firstStyleCode: json['first_style_code'] == null
        ? null
        : json['first_style_code'] as String,
    firstStyleName: json['first_style_name'] == null
        ? null
        : json['first_style_name'] as String,
    paidAmount: json['paid_amount'] == null
        ? null
        : json['paid_amount'] as String,
    canViewOrderCosts: json['can_view_order_costs'] == null
        ? null
        : json['can_view_order_costs'] as bool,
    costAmount: json['cost_amount'] == null
        ? null
        : json['cost_amount'] as String,
    profitAmount: json['profit_amount'] == null
        ? null
        : json['profit_amount'] as String,
    canEditNotes: json['can_edit_notes'] == null
        ? null
        : json['can_edit_notes'] as bool,
    revision: json['revision'] == null ? null : json['revision'] as int,
    isVoid: json['is_void'] == null ? null : json['is_void'] as bool,
    isModified: json['is_modified'] == null
        ? null
        : json['is_modified'] as bool,
    isExecuted: json['is_executed'] == null
        ? null
        : json['is_executed'] as bool,
    canEdit: json['can_edit'] == null ? null : json['can_edit'] as bool,
    canVoid: json['can_void'] == null ? null : json['can_void'] as bool,
    canCopy: json['can_copy'] == null ? null : json['can_copy'] as bool,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'customer_id': customerId,
    'customer_name': customerName,
    'customer_code': customerCode,
    'due_date': dueDate,
    'summary_due_date': summaryDueDate,
    'multiple_due_dates': multipleDueDates,
    'order_type': orderType?.code,
    'payment_method': paymentMethod?.code,
    'clerk_id': clerkId,
    'clerk_name': clerkName,
    'status': status,
    'confirmed_at': confirmedAt,
    'lines': lines.map((item) => item.toJson()).toList(),
    'notes': notes,
    if (labelRequirement != null) 'label_requirement': labelRequirement,
    'deposit_paid_amount': depositPaidAmount,
    'deposit_payment_method': depositPaymentMethod,
    'deposit_remaining_amount': depositRemainingAmount,
    'deposit_refunded_amount': depositRefundedAmount,
    'deposit_refunds': depositRefunds?.map((item) => item.toJson()).toList(),
    'can_refund_deposit': canRefundDeposit,
    'deposit_percent': depositPercent,
    'deposit_amount': depositAmount,
    'payment_term_days': paymentTermDays,
    'payment_due_on': paymentDueOn,
    'share_confirmed_at': shareConfirmedAt,
    'ordered_quantity': orderedQuantity,
    'sent_quantity': sentQuantity,
    'total_amount': totalAmount,
    'line_count': lineCount,
    'first_style_code': firstStyleCode,
    'first_style_name': firstStyleName,
    'paid_amount': paidAmount,
    'can_view_order_costs': canViewOrderCosts,
    'cost_amount': costAmount,
    'profit_amount': profitAmount,
    'can_edit_notes': canEditNotes,
    'revision': revision,
    'is_void': isVoid,
    'is_modified': isModified,
    'is_executed': isExecuted,
    'can_edit': canEdit,
    'can_void': canVoid,
    'can_copy': canCopy,
  };
}

class OrderLineRead {
  const OrderLineRead({
    required this.id,
    this.skuId,
    this.styleId,
    required this.styleCode,
    required this.styleName,
    this.specialName,
    required this.color,
    required this.size,
    this.orderType,
    required this.quantity,
    required this.unitPrice,
    this.listUnitPrice,
    this.discountPercent,
    this.unitDiscountAmount,
    this.usePromotionPrice,
    this.baseUnitPrice,
    this.customerPricingTag,
    this.customerPriceAdjustment,
    this.agreedUnitPrice,
    this.enteredUnitPrice,
    this.unitPriceAdjustment,
    this.styleDueDate,
    this.labelOverride,
    this.sewWashLabel,
    this.independentPackaging,
    this.sizeRequirements,
    this.measurementTables,
    this.otherRequirements,
    required this.sent,
    this.notes,
    this.saleStatus,
  });

  final int id;
  final int? skuId;
  final int? styleId;
  final String styleCode;
  final String styleName;
  final String? specialName;
  final String color;
  final String size;
  final OrderLineType? orderType;
  final int quantity;
  final String unitPrice;
  final String? listUnitPrice;
  final String? discountPercent;
  final String? unitDiscountAmount;
  final bool? usePromotionPrice;
  final String? baseUnitPrice;
  final String? customerPricingTag;
  final String? customerPriceAdjustment;
  final String? agreedUnitPrice;
  final String? enteredUnitPrice;
  final String? unitPriceAdjustment;
  final String? styleDueDate;
  final String? labelOverride;
  final bool? sewWashLabel;
  final bool? independentPackaging;
  final String? sizeRequirements;
  final List<OrderMeasurementTable>? measurementTables;
  final String? otherRequirements;
  final int sent;
  final String? notes;
  final SaleStatus? saleStatus;

  factory OrderLineRead.fromJson(Map<String, dynamic> json) => OrderLineRead(
    id: json['id'] as int,
    skuId: json['sku_id'] == null ? null : json['sku_id'] as int,
    styleId: json['style_id'] == null ? null : json['style_id'] as int,
    styleCode: json['style_code'] as String,
    styleName: json['style_name'] as String,
    specialName: json['special_name'] == null
        ? null
        : json['special_name'] as String,
    color: json['color'] as String,
    size: json['size'] as String,
    orderType: json['order_type'] == null
        ? null
        : OrderLineType.fromCode(json['order_type'] as String?),
    quantity: json['quantity'] as int,
    unitPrice: json['unit_price'] as String,
    listUnitPrice: json['list_unit_price'] == null
        ? null
        : json['list_unit_price'] as String,
    discountPercent: json['discount_percent'] == null
        ? null
        : json['discount_percent'] as String,
    unitDiscountAmount: json['unit_discount_amount'] == null
        ? null
        : json['unit_discount_amount'] as String,
    usePromotionPrice: json['use_promotion_price'] == null
        ? null
        : json['use_promotion_price'] as bool,
    baseUnitPrice: json['base_unit_price'] == null
        ? null
        : json['base_unit_price'] as String,
    customerPricingTag: json['customer_pricing_tag'] == null
        ? null
        : json['customer_pricing_tag'] as String,
    customerPriceAdjustment: json['customer_price_adjustment'] == null
        ? null
        : json['customer_price_adjustment'] as String,
    agreedUnitPrice: json['agreed_unit_price'] == null
        ? null
        : json['agreed_unit_price'] as String,
    enteredUnitPrice: json['entered_unit_price'] == null
        ? null
        : json['entered_unit_price'] as String,
    unitPriceAdjustment: json['unit_price_adjustment'] == null
        ? null
        : json['unit_price_adjustment'] as String,
    styleDueDate: json['style_due_date'] == null
        ? null
        : json['style_due_date'] as String,
    labelOverride: json['label_override'] == null
        ? null
        : json['label_override'] as String,
    sewWashLabel: json['sew_wash_label'] == null
        ? null
        : json['sew_wash_label'] as bool,
    independentPackaging: json['independent_packaging'] == null
        ? null
        : json['independent_packaging'] as bool,
    sizeRequirements: json['size_requirements'] == null
        ? null
        : json['size_requirements'] as String,
    measurementTables: json['measurement_tables'] == null
        ? null
        : (json['measurement_tables'] as List<dynamic>)
              .map(
                (item) => OrderMeasurementTable.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .toList(growable: false),
    otherRequirements: json['other_requirements'] == null
        ? null
        : json['other_requirements'] as String,
    sent: json['sent'] as int,
    notes: json['notes'] == null ? null : json['notes'] as String,
    saleStatus: json['sale_status'] == null
        ? null
        : SaleStatus.fromCode(json['sale_status'] as String?),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'sku_id': skuId,
    'style_id': styleId,
    'style_code': styleCode,
    'style_name': styleName,
    'special_name': specialName,
    'color': color,
    'size': size,
    'order_type': orderType?.code,
    'quantity': quantity,
    'unit_price': unitPrice,
    'list_unit_price': listUnitPrice,
    'discount_percent': discountPercent,
    'unit_discount_amount': unitDiscountAmount,
    if (usePromotionPrice != null) 'use_promotion_price': usePromotionPrice,
    'base_unit_price': baseUnitPrice,
    'customer_pricing_tag': customerPricingTag,
    'customer_price_adjustment': customerPriceAdjustment,
    'agreed_unit_price': agreedUnitPrice,
    'entered_unit_price': enteredUnitPrice,
    'unit_price_adjustment': unitPriceAdjustment,
    'style_due_date': styleDueDate,
    'label_override': labelOverride,
    'sew_wash_label': sewWashLabel,
    'independent_packaging': independentPackaging,
    'size_requirements': sizeRequirements,
    'measurement_tables': measurementTables
        ?.map((item) => item.toJson())
        .toList(),
    'other_requirements': otherRequirements,
    'sent': sent,
    'notes': notes,
    'sale_status': saleStatus?.code,
  };
}

class OrderMeasurementTable {
  const OrderMeasurementTable({
    required this.title,
    required this.headings,
    required this.editableColumns,
    required this.rows,
  });

  final String title;
  final List<String> headings;
  final List<int> editableColumns;
  final List<OrderMeasurementRow> rows;

  factory OrderMeasurementTable.fromJson(Map<String, dynamic> json) =>
      OrderMeasurementTable(
        title: json['title'] as String,
        headings: (json['headings'] as List<dynamic>)
            .map((item) => item as String)
            .toList(growable: false),
        editableColumns: (json['editable_columns'] as List<dynamic>)
            .map((item) => item as int)
            .toList(growable: false),
        rows: (json['rows'] as List<dynamic>)
            .map(
              (item) =>
                  OrderMeasurementRow.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'title': title,
    'headings': headings,
    'editable_columns': editableColumns,
    'rows': rows.map((item) => item.toJson()).toList(),
  };
}

class OrderMeasurementRow {
  const OrderMeasurementRow({required this.values, required this.edits});

  final List<String> values;
  final List<OrderMeasurementEdit> edits;

  factory OrderMeasurementRow.fromJson(Map<String, dynamic> json) =>
      OrderMeasurementRow(
        values: (json['values'] as List<dynamic>)
            .map((item) => item as String)
            .toList(growable: false),
        edits: (json['edits'] as List<dynamic>)
            .map(
              (item) =>
                  OrderMeasurementEdit.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'values': values,
    'edits': edits.map((item) => item.toJson()).toList(),
  };
}

class OrderMeasurementEdit {
  const OrderMeasurementEdit({required this.column, required this.value});

  final int column;
  final String value;

  factory OrderMeasurementEdit.fromJson(Map<String, dynamic> json) =>
      OrderMeasurementEdit(
        column: json['column'] as int,
        value: json['value'] as String,
      );

  Map<String, dynamic> toJson() => {'column': column, 'value': value};
}

class PaginatedOrderReadList {
  const PaginatedOrderReadList({
    required this.count,
    this.next,
    this.previous,
    required this.results,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<OrderRead> results;

  factory PaginatedOrderReadList.fromJson(Map<String, dynamic> json) =>
      PaginatedOrderReadList(
        count: json['count'] as int,
        next: json['next'] == null ? null : json['next'] as String,
        previous: json['previous'] == null ? null : json['previous'] as String,
        results: (json['results'] as List<dynamic>)
            .map((item) => OrderRead.fromJson(item as Map<String, dynamic>))
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'count': count,
    'next': next,
    'previous': previous,
    'results': results.map((item) => item.toJson()).toList(),
  };
}

class PaymentBreakdown {
  const PaymentBreakdown({
    this.cash,
    this.wechat,
    this.alipay,
    this.card,
    this.bankTransfer,
  });

  final String? cash;
  final String? wechat;
  final String? alipay;
  final String? card;
  final String? bankTransfer;

  factory PaymentBreakdown.fromJson(Map<String, dynamic> json) =>
      PaymentBreakdown(
        cash: json['cash'] == null ? null : json['cash'] as String,
        wechat: json['wechat'] == null ? null : json['wechat'] as String,
        alipay: json['alipay'] == null ? null : json['alipay'] as String,
        card: json['card'] == null ? null : json['card'] as String,
        bankTransfer: json['bank_transfer'] == null
            ? null
            : json['bank_transfer'] as String,
      );

  Map<String, dynamic> toJson() => {
    'cash': cash,
    'wechat': wechat,
    'alipay': alipay,
    'card': card,
    'bank_transfer': bankTransfer,
  };
}

class OrderItemWrite {
  const OrderItemWrite({
    this.orderLineId,
    this.styleDueDate,
    this.sewWashLabel,
    this.independentPackaging,
    this.notes,
    this.skuId,
    this.usePromotionPrice,
    this.orderType,
    this.specialCode,
    this.specialName,
    this.unitPrice,
    this.discountPercent,
    this.unitDiscountAmount,
    this.enteredUnitPrice,
    this.unitPriceAdjustment,
    this.expectedUnitPrice,
    this.labelOverride,
    this.sizeRequirements,
    this.measurementTables,
    this.otherRequirements,
    required this.quantity,
  });

  final int? orderLineId;
  final String? styleDueDate;
  final bool? sewWashLabel;
  final bool? independentPackaging;
  final String? notes;
  final int? skuId;
  final bool? usePromotionPrice;
  final OrderLineType? orderType;
  final String? specialCode;
  final String? specialName;
  final String? unitPrice;
  final String? discountPercent;
  final String? unitDiscountAmount;
  final String? enteredUnitPrice;
  final String? unitPriceAdjustment;
  final String? expectedUnitPrice;
  final String? labelOverride;
  final String? sizeRequirements;
  final List<OrderMeasurementTable>? measurementTables;
  final String? otherRequirements;
  final int quantity;

  factory OrderItemWrite.fromJson(Map<String, dynamic> json) => OrderItemWrite(
    orderLineId: json['order_line_id'] == null
        ? null
        : json['order_line_id'] as int,
    styleDueDate: json['style_due_date'] == null
        ? null
        : json['style_due_date'] as String,
    sewWashLabel: json['sew_wash_label'] == null
        ? null
        : json['sew_wash_label'] as bool,
    independentPackaging: json['independent_packaging'] == null
        ? null
        : json['independent_packaging'] as bool,
    notes: json['notes'] == null ? null : json['notes'] as String,
    skuId: json['sku_id'] == null ? null : json['sku_id'] as int,
    usePromotionPrice: json['use_promotion_price'] == null
        ? null
        : json['use_promotion_price'] as bool,
    orderType: json['order_type'] == null
        ? null
        : OrderLineType.fromCode(json['order_type'] as String?),
    specialCode: json['special_code'] == null
        ? null
        : json['special_code'] as String,
    specialName: json['special_name'] == null
        ? null
        : json['special_name'] as String,
    unitPrice: json['unit_price'] == null ? null : json['unit_price'] as String,
    discountPercent: json['discount_percent'] == null
        ? null
        : json['discount_percent'] as String,
    unitDiscountAmount: json['unit_discount_amount'] == null
        ? null
        : json['unit_discount_amount'] as String,
    enteredUnitPrice: json['entered_unit_price'] == null
        ? null
        : json['entered_unit_price'] as String,
    unitPriceAdjustment: json['unit_price_adjustment'] == null
        ? null
        : json['unit_price_adjustment'] as String,
    expectedUnitPrice: json['expected_unit_price'] == null
        ? null
        : json['expected_unit_price'] as String,
    labelOverride: json['label_override'] == null
        ? null
        : json['label_override'] as String,
    sizeRequirements: json['size_requirements'] == null
        ? null
        : json['size_requirements'] as String,
    measurementTables: json['measurement_tables'] == null
        ? null
        : (json['measurement_tables'] as List<dynamic>)
              .map(
                (item) => OrderMeasurementTable.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .toList(growable: false),
    otherRequirements: json['other_requirements'] == null
        ? null
        : json['other_requirements'] as String,
    quantity: json['quantity'] as int,
  );

  Map<String, dynamic> toJson() => {
    if (orderLineId != null) 'order_line_id': orderLineId,
    if (styleDueDate != null) 'style_due_date': styleDueDate,
    if (sewWashLabel != null) 'sew_wash_label': sewWashLabel,
    if (independentPackaging != null)
      'independent_packaging': independentPackaging,
    'notes': notes,
    if (skuId != null) 'sku_id': skuId,
    if (usePromotionPrice != null) 'use_promotion_price': usePromotionPrice,
    if (orderType?.code != null) 'order_type': orderType?.code,
    if (specialCode != null) 'special_code': specialCode,
    if (specialName != null) 'special_name': specialName,
    if (unitPrice != null) 'unit_price': unitPrice,
    if (discountPercent != null) 'discount_percent': discountPercent,
    if (unitDiscountAmount != null) 'unit_discount_amount': unitDiscountAmount,
    if (enteredUnitPrice != null) 'entered_unit_price': enteredUnitPrice,
    if (unitPriceAdjustment != null)
      'unit_price_adjustment': unitPriceAdjustment,
    if (expectedUnitPrice != null) 'expected_unit_price': expectedUnitPrice,
    if (labelOverride != null) 'label_override': labelOverride,
    if (sizeRequirements != null) 'size_requirements': sizeRequirements,
    if (measurementTables?.map((item) => item.toJson()).toList() != null)
      'measurement_tables': measurementTables
          ?.map((item) => item.toJson())
          .toList(),
    if (otherRequirements != null) 'other_requirements': otherRequirements,
    'quantity': quantity,
  };
}

class OrderWrite {
  const OrderWrite({
    this.depositPaidAmount,
    this.depositPaymentMethod,
    this.orderType,
    this.depositPercent,
    this.paymentTermDays,
    this.labelRequirement,
    this.notes,
    required this.customerId,
    this.dueDate,
    this.paymentMethod,
    this.clerkId,
    this.unitPrice,
    required this.requestKey,
    required this.lines,
  });

  final String? depositPaidAmount;
  final String? depositPaymentMethod;
  final OrderType? orderType;
  final String? depositPercent;
  final int? paymentTermDays;
  final String? labelRequirement;
  final String? notes;
  final int customerId;
  final String? dueDate;
  final PaymentMethod? paymentMethod;
  final int? clerkId;
  final String? unitPrice;
  final String requestKey;
  final List<OrderItemWrite> lines;

  factory OrderWrite.fromJson(Map<String, dynamic> json) => OrderWrite(
    depositPaidAmount: json['deposit_paid_amount'] == null
        ? null
        : json['deposit_paid_amount'] as String,
    depositPaymentMethod: json['deposit_payment_method'] == null
        ? null
        : json['deposit_payment_method'] as String,
    orderType: json['order_type'] == null
        ? null
        : OrderType.fromCode(json['order_type'] as String?),
    depositPercent: json['deposit_percent'] == null
        ? null
        : json['deposit_percent'] as String,
    paymentTermDays: json['payment_term_days'] == null
        ? null
        : json['payment_term_days'] as int,
    labelRequirement: json['label_requirement'] == null
        ? null
        : json['label_requirement'] as String,
    notes: json['notes'] == null ? null : json['notes'] as String,
    customerId: json['customer_id'] as int,
    dueDate: json['due_date'] == null ? null : json['due_date'] as String,
    paymentMethod: json['payment_method'] == null
        ? null
        : PaymentMethod.fromCode(json['payment_method'] as String?),
    clerkId: json['clerk_id'] == null ? null : json['clerk_id'] as int,
    unitPrice: json['unit_price'] == null ? null : json['unit_price'] as String,
    requestKey: json['request_key'] as String,
    lines: (json['lines'] as List<dynamic>)
        .map((item) => OrderItemWrite.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    if (depositPaidAmount != null) 'deposit_paid_amount': depositPaidAmount,
    if (depositPaymentMethod != null)
      'deposit_payment_method': depositPaymentMethod,
    if (orderType?.code != null) 'order_type': orderType?.code,
    if (depositPercent != null) 'deposit_percent': depositPercent,
    if (paymentTermDays != null) 'payment_term_days': paymentTermDays,
    if (labelRequirement != null) 'label_requirement': labelRequirement,
    'notes': notes,
    'customer_id': customerId,
    'due_date': dueDate,
    'payment_method': paymentMethod?.code,
    'clerk_id': clerkId,
    'unit_price': unitPrice,
    'request_key': requestKey,
    'lines': lines.map((item) => item.toJson()).toList(),
  };
}

class DictionaryEntry {
  const DictionaryEntry({
    required this.id,
    required this.kind,
    required this.label,
    required this.active,
  });

  final int id;
  final String kind;
  final String label;
  final bool active;

  factory DictionaryEntry.fromJson(Map<String, dynamic> json) =>
      DictionaryEntry(
        id: json['id'] as int,
        kind: json['kind'] as String,
        label: json['label'] as String,
        active: json['active'] as bool,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind,
    'label': label,
    'active': active,
  };
}

class WarehouseRead {
  const WarehouseRead({
    required this.id,
    required this.code,
    required this.name,
    this.warehouseKind,
    this.active,
  });

  final int id;
  final String code;
  final String name;
  final String? warehouseKind;
  final bool? active;

  factory WarehouseRead.fromJson(Map<String, dynamic> json) => WarehouseRead(
    id: json['id'] as int,
    code: json['code'] as String,
    name: json['name'] as String,
    warehouseKind: json['warehouse_kind'] == null
        ? null
        : json['warehouse_kind'] as String,
    active: json['active'] == null ? null : json['active'] as bool,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'warehouse_kind': warehouseKind,
    'active': active,
  };
}

class PaginatedWarehouseReadList {
  const PaginatedWarehouseReadList({
    required this.count,
    this.next,
    this.previous,
    required this.results,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<WarehouseRead> results;

  factory PaginatedWarehouseReadList.fromJson(Map<String, dynamic> json) =>
      PaginatedWarehouseReadList(
        count: json['count'] as int,
        next: json['next'] == null ? null : json['next'] as String,
        previous: json['previous'] == null ? null : json['previous'] as String,
        results: (json['results'] as List<dynamic>)
            .map((item) => WarehouseRead.fromJson(item as Map<String, dynamic>))
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'count': count,
    'next': next,
    'previous': previous,
    'results': results.map((item) => item.toJson()).toList(),
  };
}

class AvailabilityLine {
  const AvailabilityLine({required this.orderLineId, required this.available});

  final int orderLineId;
  final int available;

  factory AvailabilityLine.fromJson(Map<String, dynamic> json) =>
      AvailabilityLine(
        orderLineId: json['order_line_id'] as int,
        available: json['available'] as int,
      );

  Map<String, dynamic> toJson() => {
    'order_line_id': orderLineId,
    'available': available,
  };
}

class ShipmentAvailability {
  const ShipmentAvailability({required this.lines});

  final List<AvailabilityLine> lines;

  factory ShipmentAvailability.fromJson(Map<String, dynamic> json) =>
      ShipmentAvailability(
        lines: (json['lines'] as List<dynamic>)
            .map(
              (item) => AvailabilityLine.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'lines': lines.map((item) => item.toJson()).toList(),
  };
}

class OrderShipmentRevision {
  const OrderShipmentRevision({
    required this.requestKey,
    this.expectedDepositAppliedAmount,
    required this.previousNotes,
    required this.notes,
    required this.lines,
  });

  final String requestKey;
  final String? expectedDepositAppliedAmount;
  final String previousNotes;
  final String notes;
  final List<PricedShipmentItemWrite> lines;

  factory OrderShipmentRevision.fromJson(Map<String, dynamic> json) =>
      OrderShipmentRevision(
        requestKey: json['request_key'] as String,
        expectedDepositAppliedAmount:
            json['expected_deposit_applied_amount'] == null
            ? null
            : json['expected_deposit_applied_amount'] as String,
        previousNotes: json['previous_notes'] as String,
        notes: json['notes'] as String,
        lines: (json['lines'] as List<dynamic>)
            .map(
              (item) => PricedShipmentItemWrite.fromJson(
                item as Map<String, dynamic>,
              ),
            )
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    if (expectedDepositAppliedAmount != null)
      'expected_deposit_applied_amount': expectedDepositAppliedAmount,
    'previous_notes': previousNotes,
    'notes': notes,
    'lines': lines.map((item) => item.toJson()).toList(),
  };
}

class PricedShipmentItemWrite {
  const PricedShipmentItemWrite({
    this.notes,
    required this.orderLineId,
    required this.quantity,
    this.unitPrice,
  });

  final String? notes;
  final int orderLineId;
  final int quantity;
  final String? unitPrice;

  factory PricedShipmentItemWrite.fromJson(Map<String, dynamic> json) =>
      PricedShipmentItemWrite(
        notes: json['notes'] == null ? null : json['notes'] as String,
        orderLineId: json['order_line_id'] as int,
        quantity: json['quantity'] as int,
        unitPrice: json['unit_price'] == null
            ? null
            : json['unit_price'] as String,
      );

  Map<String, dynamic> toJson() => {
    'notes': notes,
    'order_line_id': orderLineId,
    'quantity': quantity,
    'unit_price': unitPrice,
  };
}

class ShipmentWrite {
  const ShipmentWrite({
    this.useDefaultWarehouse,
    this.paymentMethod,
    this.paidAmount,
    this.expectedDepositAppliedAmount,
    this.labelRequirement,
    this.notes,
    required this.warehouseId,
    this.clerkId,
    required this.requestKey,
    required this.lines,
  });

  final bool? useDefaultWarehouse;
  final PaymentMethod? paymentMethod;
  final String? paidAmount;
  final String? expectedDepositAppliedAmount;
  final String? labelRequirement;
  final String? notes;
  final int warehouseId;
  final int? clerkId;
  final String requestKey;
  final List<ShipmentItemWrite> lines;

  factory ShipmentWrite.fromJson(Map<String, dynamic> json) => ShipmentWrite(
    useDefaultWarehouse: json['use_default_warehouse'] == null
        ? null
        : json['use_default_warehouse'] as bool,
    paymentMethod: json['payment_method'] == null
        ? null
        : PaymentMethod.fromCode(json['payment_method'] as String?),
    paidAmount: json['paid_amount'] == null
        ? null
        : json['paid_amount'] as String,
    expectedDepositAppliedAmount:
        json['expected_deposit_applied_amount'] == null
        ? null
        : json['expected_deposit_applied_amount'] as String,
    labelRequirement: json['label_requirement'] == null
        ? null
        : json['label_requirement'] as String,
    notes: json['notes'] == null ? null : json['notes'] as String,
    warehouseId: json['warehouse_id'] as int,
    clerkId: json['clerk_id'] == null ? null : json['clerk_id'] as int,
    requestKey: json['request_key'] as String,
    lines: (json['lines'] as List<dynamic>)
        .map((item) => ShipmentItemWrite.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    'use_default_warehouse': useDefaultWarehouse,
    'payment_method': paymentMethod?.code,
    'paid_amount': paidAmount,
    if (expectedDepositAppliedAmount != null)
      'expected_deposit_applied_amount': expectedDepositAppliedAmount,
    if (labelRequirement != null) 'label_requirement': labelRequirement,
    'notes': notes,
    'warehouse_id': warehouseId,
    'clerk_id': clerkId,
    'request_key': requestKey,
    'lines': lines.map((item) => item.toJson()).toList(),
  };
}

class CombinedShipmentWrite {
  const CombinedShipmentWrite({
    this.useDefaultWarehouse,
    this.paymentMethod,
    this.paidAmount,
    this.expectedDepositAppliedAmount,
    this.labelRequirement,
    this.notes,
    required this.warehouseId,
    this.clerkId,
    required this.requestKey,
    required this.lines,
    required this.customerId,
  });

  final bool? useDefaultWarehouse;
  final PaymentMethod? paymentMethod;
  final String? paidAmount;
  final String? expectedDepositAppliedAmount;
  final String? labelRequirement;
  final String? notes;
  final int warehouseId;
  final int? clerkId;
  final String requestKey;
  final List<ShipmentItemWrite> lines;
  final int customerId;

  factory CombinedShipmentWrite.fromJson(Map<String, dynamic> json) =>
      CombinedShipmentWrite(
        useDefaultWarehouse: json['use_default_warehouse'] == null
            ? null
            : json['use_default_warehouse'] as bool,
        paymentMethod: json['payment_method'] == null
            ? null
            : PaymentMethod.fromCode(json['payment_method'] as String?),
        paidAmount: json['paid_amount'] == null
            ? null
            : json['paid_amount'] as String,
        expectedDepositAppliedAmount:
            json['expected_deposit_applied_amount'] == null
            ? null
            : json['expected_deposit_applied_amount'] as String,
        labelRequirement: json['label_requirement'] == null
            ? null
            : json['label_requirement'] as String,
        notes: json['notes'] == null ? null : json['notes'] as String,
        warehouseId: json['warehouse_id'] as int,
        clerkId: json['clerk_id'] == null ? null : json['clerk_id'] as int,
        requestKey: json['request_key'] as String,
        lines: (json['lines'] as List<dynamic>)
            .map(
              (item) =>
                  ShipmentItemWrite.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
        customerId: json['customer_id'] as int,
      );

  Map<String, dynamic> toJson() => {
    'use_default_warehouse': useDefaultWarehouse,
    'payment_method': paymentMethod?.code,
    'paid_amount': paidAmount,
    if (expectedDepositAppliedAmount != null)
      'expected_deposit_applied_amount': expectedDepositAppliedAmount,
    if (labelRequirement != null) 'label_requirement': labelRequirement,
    'notes': notes,
    'warehouse_id': warehouseId,
    'clerk_id': clerkId,
    'request_key': requestKey,
    'lines': lines.map((item) => item.toJson()).toList(),
    'customer_id': customerId,
  };
}

class ShipmentItemWrite {
  const ShipmentItemWrite({
    this.pickId,
    this.notes,
    required this.orderLineId,
    required this.quantity,
  });

  final int? pickId;
  final String? notes;
  final int orderLineId;
  final int quantity;

  factory ShipmentItemWrite.fromJson(Map<String, dynamic> json) =>
      ShipmentItemWrite(
        pickId: json['pick_id'] == null ? null : json['pick_id'] as int,
        notes: json['notes'] == null ? null : json['notes'] as String,
        orderLineId: json['order_line_id'] as int,
        quantity: json['quantity'] as int,
      );

  Map<String, dynamic> toJson() => {
    if (pickId != null) 'pick_id': pickId,
    'notes': notes,
    'order_line_id': orderLineId,
    'quantity': quantity,
  };
}

class ShipmentPosted {
  const ShipmentPosted({required this.id, required this.code});

  final int id;
  final String code;

  factory ShipmentPosted.fromJson(Map<String, dynamic> json) =>
      ShipmentPosted(id: json['id'] as int, code: json['code'] as String);

  Map<String, dynamic> toJson() => {'id': id, 'code': code};
}

class ShipmentRead {
  const ShipmentRead({
    this.canEditNotes,
    this.canEdit,
    this.canEditOrderLines,
    this.canEditOrderLinePrices,
    this.canCopy,
    this.isModified,
    this.shareConfirmedAt,
    this.hasSharedVersion,
    this.isVoid,
    this.replacesCode,
    required this.id,
    required this.code,
    this.orderId,
    required this.orderCode,
    this.customerId,
    required this.customer,
    this.customerCode,
    this.warehouseId,
    required this.warehouseName,
    required this.quantity,
    required this.postedAt,
    this.businessDate,
    required this.lines,
    this.notes,
    this.labelRequirement,
    this.isDirect,
    this.isCombined,
    this.clerkId,
    this.clerkName,
    this.paymentMethod,
    this.paymentBreakdown,
    this.paidAmount,
    this.grossAmount,
    this.depositAppliedAmount,
    this.depositAllocations,
    this.receivableAmount,
    this.settledAmount,
    this.outstandingAmount,
  });

  final bool? canEditNotes;
  final bool? canEdit;
  final bool? canEditOrderLines;
  final bool? canEditOrderLinePrices;
  final bool? canCopy;
  final bool? isModified;
  final String? shareConfirmedAt;
  final bool? hasSharedVersion;
  final bool? isVoid;
  final String? replacesCode;
  final int id;
  final String code;
  final int? orderId;
  final String orderCode;
  final int? customerId;
  final String customer;
  final String? customerCode;
  final int? warehouseId;
  final String warehouseName;
  final int quantity;
  final String postedAt;
  final String? businessDate;
  final List<ShipmentLineRead> lines;
  final String? notes;
  final String? labelRequirement;
  final bool? isDirect;
  final bool? isCombined;
  final int? clerkId;
  final String? clerkName;
  final PaymentMethod? paymentMethod;
  final PaymentBreakdown? paymentBreakdown;
  final String? paidAmount;
  final String? grossAmount;
  final String? depositAppliedAmount;
  final List<ShipmentDepositRead>? depositAllocations;
  final String? receivableAmount;
  final String? settledAmount;
  final String? outstandingAmount;

  factory ShipmentRead.fromJson(Map<String, dynamic> json) => ShipmentRead(
    canEditNotes: json['can_edit_notes'] == null
        ? null
        : json['can_edit_notes'] as bool,
    canEdit: json['can_edit'] == null ? null : json['can_edit'] as bool,
    canEditOrderLines: json['can_edit_order_lines'] == null
        ? null
        : json['can_edit_order_lines'] as bool,
    canEditOrderLinePrices: json['can_edit_order_line_prices'] == null
        ? null
        : json['can_edit_order_line_prices'] as bool,
    canCopy: json['can_copy'] == null ? null : json['can_copy'] as bool,
    isModified: json['is_modified'] == null
        ? null
        : json['is_modified'] as bool,
    shareConfirmedAt: json['share_confirmed_at'] == null
        ? null
        : json['share_confirmed_at'] as String,
    hasSharedVersion: json['has_shared_version'] == null
        ? null
        : json['has_shared_version'] as bool,
    isVoid: json['is_void'] == null ? null : json['is_void'] as bool,
    replacesCode: json['replaces_code'] == null
        ? null
        : json['replaces_code'] as String,
    id: json['id'] as int,
    code: json['code'] as String,
    orderId: json['order_id'] == null ? null : json['order_id'] as int,
    orderCode: json['order_code'] as String,
    customerId: json['customer_id'] == null ? null : json['customer_id'] as int,
    customer: json['customer'] as String,
    customerCode: json['customer_code'] == null
        ? null
        : json['customer_code'] as String,
    warehouseId: json['warehouse_id'] == null
        ? null
        : json['warehouse_id'] as int,
    warehouseName: json['warehouse_name'] as String,
    quantity: json['quantity'] as int,
    postedAt: json['posted_at'] as String,
    businessDate: json['business_date'] == null
        ? null
        : json['business_date'] as String,
    lines: (json['lines'] as List<dynamic>)
        .map((item) => ShipmentLineRead.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
    notes: json['notes'] == null ? null : json['notes'] as String,
    labelRequirement: json['label_requirement'] == null
        ? null
        : json['label_requirement'] as String,
    isDirect: json['is_direct'] == null ? null : json['is_direct'] as bool,
    isCombined: json['is_combined'] == null
        ? null
        : json['is_combined'] as bool,
    clerkId: json['clerk_id'] == null ? null : json['clerk_id'] as int,
    clerkName: json['clerk_name'] == null ? null : json['clerk_name'] as String,
    paymentMethod: json['payment_method'] == null
        ? null
        : PaymentMethod.fromCode(json['payment_method'] as String?),
    paymentBreakdown: json['payment_breakdown'] == null
        ? null
        : PaymentBreakdown.fromJson(
            json['payment_breakdown'] as Map<String, dynamic>,
          ),
    paidAmount: json['paid_amount'] == null
        ? null
        : json['paid_amount'] as String,
    grossAmount: json['gross_amount'] == null
        ? null
        : json['gross_amount'] as String,
    depositAppliedAmount: json['deposit_applied_amount'] == null
        ? null
        : json['deposit_applied_amount'] as String,
    depositAllocations: json['deposit_allocations'] == null
        ? null
        : (json['deposit_allocations'] as List<dynamic>)
              .map(
                (item) =>
                    ShipmentDepositRead.fromJson(item as Map<String, dynamic>),
              )
              .toList(growable: false),
    receivableAmount: json['receivable_amount'] == null
        ? null
        : json['receivable_amount'] as String,
    settledAmount: json['settled_amount'] == null
        ? null
        : json['settled_amount'] as String,
    outstandingAmount: json['outstanding_amount'] == null
        ? null
        : json['outstanding_amount'] as String,
  );

  Map<String, dynamic> toJson() => {
    'can_edit_notes': canEditNotes,
    'can_edit': canEdit,
    'can_edit_order_lines': canEditOrderLines,
    'can_edit_order_line_prices': canEditOrderLinePrices,
    'can_copy': canCopy,
    'is_modified': isModified,
    'share_confirmed_at': shareConfirmedAt,
    'has_shared_version': hasSharedVersion,
    'is_void': isVoid,
    'replaces_code': replacesCode,
    'id': id,
    'code': code,
    'order_id': orderId,
    'order_code': orderCode,
    'customer_id': customerId,
    'customer': customer,
    'customer_code': customerCode,
    'warehouse_id': warehouseId,
    'warehouse_name': warehouseName,
    'quantity': quantity,
    'posted_at': postedAt,
    'business_date': businessDate,
    'lines': lines.map((item) => item.toJson()).toList(),
    'notes': notes,
    if (labelRequirement != null) 'label_requirement': labelRequirement,
    'is_direct': isDirect,
    'is_combined': isCombined,
    'clerk_id': clerkId,
    'clerk_name': clerkName,
    'payment_method': paymentMethod?.code,
    'payment_breakdown': paymentBreakdown?.toJson(),
    'paid_amount': paidAmount,
    'gross_amount': grossAmount,
    'deposit_applied_amount': depositAppliedAmount,
    'deposit_allocations': depositAllocations
        ?.map((item) => item.toJson())
        .toList(),
    'receivable_amount': receivableAmount,
    'settled_amount': settledAmount,
    'outstanding_amount': outstandingAmount,
  };
}

class DirectShipmentWrite {
  const DirectShipmentWrite({
    required this.requestKey,
    this.useDefaultWarehouse,
    this.paymentMethod,
    this.paidAmount,
    this.debtTransfers,
    this.businessDate,
    this.paymentBreakdown,
    this.labelRequirement,
    required this.customerId,
    required this.warehouseId,
    this.clerkId,
    this.notes,
    required this.lines,
  });

  final String requestKey;
  final bool? useDefaultWarehouse;
  final PaymentMethod? paymentMethod;
  final String? paidAmount;
  final List<ReceiptAllocation>? debtTransfers;
  final String? businessDate;
  final PaymentBreakdown? paymentBreakdown;
  final String? labelRequirement;
  final int customerId;
  final int warehouseId;
  final int? clerkId;
  final String? notes;
  final List<OrderItemWrite> lines;

  factory DirectShipmentWrite.fromJson(
    Map<String, dynamic> json,
  ) => DirectShipmentWrite(
    requestKey: json['request_key'] as String,
    useDefaultWarehouse: json['use_default_warehouse'] == null
        ? null
        : json['use_default_warehouse'] as bool,
    paymentMethod: json['payment_method'] == null
        ? null
        : PaymentMethod.fromCode(json['payment_method'] as String?),
    paidAmount: json['paid_amount'] == null
        ? null
        : json['paid_amount'] as String,
    debtTransfers: json['debt_transfers'] == null
        ? null
        : (json['debt_transfers'] as List<dynamic>)
              .map(
                (item) =>
                    ReceiptAllocation.fromJson(item as Map<String, dynamic>),
              )
              .toList(growable: false),
    businessDate: json['business_date'] == null
        ? null
        : json['business_date'] as String,
    paymentBreakdown: json['payment_breakdown'] == null
        ? null
        : PaymentBreakdown.fromJson(
            json['payment_breakdown'] as Map<String, dynamic>,
          ),
    labelRequirement: json['label_requirement'] == null
        ? null
        : json['label_requirement'] as String,
    customerId: json['customer_id'] as int,
    warehouseId: json['warehouse_id'] as int,
    clerkId: json['clerk_id'] == null ? null : json['clerk_id'] as int,
    notes: json['notes'] == null ? null : json['notes'] as String,
    lines: (json['lines'] as List<dynamic>)
        .map((item) => OrderItemWrite.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    'use_default_warehouse': useDefaultWarehouse,
    'payment_method': paymentMethod?.code,
    'paid_amount': paidAmount,
    if (debtTransfers?.map((item) => item.toJson()).toList() != null)
      'debt_transfers': debtTransfers?.map((item) => item.toJson()).toList(),
    'business_date': businessDate,
    if (paymentBreakdown?.toJson() != null)
      'payment_breakdown': paymentBreakdown?.toJson(),
    if (labelRequirement != null) 'label_requirement': labelRequirement,
    'customer_id': customerId,
    'warehouse_id': warehouseId,
    'clerk_id': clerkId,
    'notes': notes,
    'lines': lines.map((item) => item.toJson()).toList(),
  };
}

class PaginatedShipmentReadList {
  const PaginatedShipmentReadList({
    required this.count,
    this.next,
    this.previous,
    required this.results,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<ShipmentRead> results;

  factory PaginatedShipmentReadList.fromJson(Map<String, dynamic> json) =>
      PaginatedShipmentReadList(
        count: json['count'] as int,
        next: json['next'] == null ? null : json['next'] as String,
        previous: json['previous'] == null ? null : json['previous'] as String,
        results: (json['results'] as List<dynamic>)
            .map((item) => ShipmentRead.fromJson(item as Map<String, dynamic>))
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'count': count,
    'next': next,
    'previous': previous,
    'results': results.map((item) => item.toJson()).toList(),
  };
}

class PurchaseOrderRead implements LifecycleDocument {
  const PurchaseOrderRead({
    required this.id,
    required this.code,
    this.storeId,
    this.storeName,
    required this.supplierName,
    required this.orderedOn,
    required this.dueOn,
    this.notes,
    required this.lines,
    this.totalAmount,
    this.unitTotals,
    this.receiptDocuments,
    this.shareConfirmedAt,
    this.canEditNotes,
    this.revision,
    this.isVoid,
    this.isModified,
    this.isExecuted,
    this.canEdit,
    this.canVoid,
    this.canCopy,
  });

  @override
  final int id;
  @override
  final String code;
  final int? storeId;
  final String? storeName;
  final String supplierName;
  final String orderedOn;
  final String dueOn;
  @override
  final String? notes;
  final List<PurchaseLineRead> lines;
  final String? totalAmount;
  final List<PurchaseUnitTotal>? unitTotals;
  final List<ReceiptReference>? receiptDocuments;
  @override
  final String? shareConfirmedAt;
  @override
  final bool? canEditNotes;
  @override
  final int? revision;
  @override
  final bool? isVoid;
  @override
  final bool? isModified;
  final bool? isExecuted;
  @override
  final bool? canEdit;
  @override
  final bool? canVoid;
  @override
  final bool? canCopy;

  factory PurchaseOrderRead.fromJson(
    Map<String, dynamic> json,
  ) => PurchaseOrderRead(
    id: json['id'] as int,
    code: json['code'] as String,
    storeId: json['store_id'] == null ? null : json['store_id'] as int,
    storeName: json['store_name'] == null ? null : json['store_name'] as String,
    supplierName: json['supplier_name'] as String,
    orderedOn: json['ordered_on'] as String,
    dueOn: json['due_on'] as String,
    notes: json['notes'] == null ? null : json['notes'] as String,
    lines: (json['lines'] as List<dynamic>)
        .map((item) => PurchaseLineRead.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
    totalAmount: json['total_amount'] == null
        ? null
        : json['total_amount'] as String,
    unitTotals: json['unit_totals'] == null
        ? null
        : (json['unit_totals'] as List<dynamic>)
              .map(
                (item) =>
                    PurchaseUnitTotal.fromJson(item as Map<String, dynamic>),
              )
              .toList(growable: false),
    receiptDocuments: json['receipt_documents'] == null
        ? null
        : (json['receipt_documents'] as List<dynamic>)
              .map(
                (item) =>
                    ReceiptReference.fromJson(item as Map<String, dynamic>),
              )
              .toList(growable: false),
    shareConfirmedAt: json['share_confirmed_at'] == null
        ? null
        : json['share_confirmed_at'] as String,
    canEditNotes: json['can_edit_notes'] == null
        ? null
        : json['can_edit_notes'] as bool,
    revision: json['revision'] == null ? null : json['revision'] as int,
    isVoid: json['is_void'] == null ? null : json['is_void'] as bool,
    isModified: json['is_modified'] == null
        ? null
        : json['is_modified'] as bool,
    isExecuted: json['is_executed'] == null
        ? null
        : json['is_executed'] as bool,
    canEdit: json['can_edit'] == null ? null : json['can_edit'] as bool,
    canVoid: json['can_void'] == null ? null : json['can_void'] as bool,
    canCopy: json['can_copy'] == null ? null : json['can_copy'] as bool,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'store_id': storeId,
    'store_name': storeName,
    'supplier_name': supplierName,
    'ordered_on': orderedOn,
    'due_on': dueOn,
    'notes': notes,
    'lines': lines.map((item) => item.toJson()).toList(),
    'total_amount': totalAmount,
    'unit_totals': unitTotals?.map((item) => item.toJson()).toList(),
    'receipt_documents': receiptDocuments
        ?.map((item) => item.toJson())
        .toList(),
    'share_confirmed_at': shareConfirmedAt,
    'can_edit_notes': canEditNotes,
    'revision': revision,
    'is_void': isVoid,
    'is_modified': isModified,
    'is_executed': isExecuted,
    'can_edit': canEdit,
    'can_void': canVoid,
    'can_copy': canCopy,
  };
}

class PurchaseLineRead {
  const PurchaseLineRead({
    required this.id,
    required this.item,
    required this.unit,
    required this.quantity,
    required this.unitPrice,
    this.notes,
    this.garmentStyleId,
    this.garmentStyleCode,
    this.garmentColor,
    this.materialId,
    this.materialCode,
    this.materialKind,
    this.colorCode,
    this.colorSnapshot,
    required this.receivedQuantity,
    this.grossReceivedQuantity,
    this.returnedQuantity,
    this.netReceivedQuantity,
    this.pendingQuantity,
    this.subtotal,
    this.productionOrderId,
    this.receiptWarehouseId,
    this.productionOrderCode,
    this.receiptWarehouseName,
  });

  final int id;
  final String item;
  final String unit;
  final String quantity;
  final String unitPrice;
  final String? notes;
  final int? garmentStyleId;
  final String? garmentStyleCode;
  final String? garmentColor;
  final int? materialId;
  final String? materialCode;
  final String? materialKind;
  final String? colorCode;
  final PurchasedColor? colorSnapshot;
  final String receivedQuantity;
  final String? grossReceivedQuantity;
  final String? returnedQuantity;
  final String? netReceivedQuantity;
  final String? pendingQuantity;
  final String? subtotal;
  final int? productionOrderId;
  final int? receiptWarehouseId;
  final String? productionOrderCode;
  final String? receiptWarehouseName;

  factory PurchaseLineRead.fromJson(
    Map<String, dynamic> json,
  ) => PurchaseLineRead(
    id: json['id'] as int,
    item: json['item'] as String,
    unit: json['unit'] as String,
    quantity: json['quantity'] as String,
    unitPrice: json['unit_price'] as String,
    notes: json['notes'] == null ? null : json['notes'] as String,
    garmentStyleId: json['garment_style_id'] == null
        ? null
        : json['garment_style_id'] as int,
    garmentStyleCode: json['garment_style_code'] == null
        ? null
        : json['garment_style_code'] as String,
    garmentColor: json['garment_color'] == null
        ? null
        : json['garment_color'] as String,
    materialId: json['material_id'] == null ? null : json['material_id'] as int,
    materialCode: json['material_code'] == null
        ? null
        : json['material_code'] as String,
    materialKind: json['material_kind'] == null
        ? null
        : json['material_kind'] as String,
    colorCode: json['color_code'] == null ? null : json['color_code'] as String,
    colorSnapshot: json['color_snapshot'] == null
        ? null
        : PurchasedColor.fromJson(
            json['color_snapshot'] as Map<String, dynamic>,
          ),
    receivedQuantity: json['received_quantity'] as String,
    grossReceivedQuantity: json['gross_received_quantity'] == null
        ? null
        : json['gross_received_quantity'] as String,
    returnedQuantity: json['returned_quantity'] == null
        ? null
        : json['returned_quantity'] as String,
    netReceivedQuantity: json['net_received_quantity'] == null
        ? null
        : json['net_received_quantity'] as String,
    pendingQuantity: json['pending_quantity'] == null
        ? null
        : json['pending_quantity'] as String,
    subtotal: json['subtotal'] == null ? null : json['subtotal'] as String,
    productionOrderId: json['production_order_id'] == null
        ? null
        : json['production_order_id'] as int,
    receiptWarehouseId: json['receipt_warehouse_id'] == null
        ? null
        : json['receipt_warehouse_id'] as int,
    productionOrderCode: json['production_order_code'] == null
        ? null
        : json['production_order_code'] as String,
    receiptWarehouseName: json['receipt_warehouse_name'] == null
        ? null
        : json['receipt_warehouse_name'] as String,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'item': item,
    'unit': unit,
    'quantity': quantity,
    'unit_price': unitPrice,
    'notes': notes,
    'garment_style_id': garmentStyleId,
    'garment_style_code': garmentStyleCode,
    'garment_color': garmentColor,
    'material_id': materialId,
    'material_code': materialCode,
    'material_kind': materialKind,
    'color_code': colorCode,
    'color_snapshot': colorSnapshot?.toJson(),
    'received_quantity': receivedQuantity,
    'gross_received_quantity': grossReceivedQuantity,
    'returned_quantity': returnedQuantity,
    'net_received_quantity': netReceivedQuantity,
    'pending_quantity': pendingQuantity,
    'subtotal': subtotal,
    'production_order_id': productionOrderId,
    'receipt_warehouse_id': receiptWarehouseId,
    'production_order_code': productionOrderCode,
    'receipt_warehouse_name': receiptWarehouseName,
  };
}

class PurchaseUnitTotal {
  const PurchaseUnitTotal({
    required this.unit,
    required this.quantity,
    required this.receivedQuantity,
    this.grossReceivedQuantity,
    this.returnedQuantity,
    this.netReceivedQuantity,
    required this.pendingQuantity,
  });

  final String unit;
  final String quantity;
  final String receivedQuantity;
  final String? grossReceivedQuantity;
  final String? returnedQuantity;
  final String? netReceivedQuantity;
  final String pendingQuantity;

  factory PurchaseUnitTotal.fromJson(Map<String, dynamic> json) =>
      PurchaseUnitTotal(
        unit: json['unit'] as String,
        quantity: json['quantity'] as String,
        receivedQuantity: json['received_quantity'] as String,
        grossReceivedQuantity: json['gross_received_quantity'] == null
            ? null
            : json['gross_received_quantity'] as String,
        returnedQuantity: json['returned_quantity'] == null
            ? null
            : json['returned_quantity'] as String,
        netReceivedQuantity: json['net_received_quantity'] == null
            ? null
            : json['net_received_quantity'] as String,
        pendingQuantity: json['pending_quantity'] as String,
      );

  Map<String, dynamic> toJson() => {
    'unit': unit,
    'quantity': quantity,
    'received_quantity': receivedQuantity,
    'gross_received_quantity': grossReceivedQuantity,
    'returned_quantity': returnedQuantity,
    'net_received_quantity': netReceivedQuantity,
    'pending_quantity': pendingQuantity,
  };
}

class PaginatedPurchaseOrderReadList {
  const PaginatedPurchaseOrderReadList({
    required this.count,
    this.next,
    this.previous,
    required this.results,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<PurchaseOrderRead> results;

  factory PaginatedPurchaseOrderReadList.fromJson(Map<String, dynamic> json) =>
      PaginatedPurchaseOrderReadList(
        count: json['count'] as int,
        next: json['next'] == null ? null : json['next'] as String,
        previous: json['previous'] == null ? null : json['previous'] as String,
        results: (json['results'] as List<dynamic>)
            .map(
              (item) =>
                  PurchaseOrderRead.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'count': count,
    'next': next,
    'previous': previous,
    'results': results.map((item) => item.toJson()).toList(),
  };
}

class ReturnRequestRead implements LifecycleDocument {
  const ReturnRequestRead({
    required this.id,
    required this.code,
    required this.shipmentCode,
    required this.customer,
    this.customerCode,
    this.styleId,
    required this.styleCode,
    this.specialName,
    required this.quantity,
    required this.reason,
    required this.createdAt,
    this.notes,
    this.lineNotes,
    this.shareConfirmedAt,
    this.canEditNotes,
    this.revision,
    this.isVoid,
    this.isModified,
    this.isExecuted,
    this.canEdit,
    this.canVoid,
    this.canCopy,
  });

  @override
  final int id;
  @override
  final String code;
  final String shipmentCode;
  final String customer;
  final String? customerCode;
  final int? styleId;
  final String styleCode;
  final String? specialName;
  final int quantity;
  final String reason;
  final String createdAt;
  @override
  final String? notes;
  final String? lineNotes;
  @override
  final String? shareConfirmedAt;
  @override
  final bool? canEditNotes;
  @override
  final int? revision;
  @override
  final bool? isVoid;
  @override
  final bool? isModified;
  final bool? isExecuted;
  @override
  final bool? canEdit;
  @override
  final bool? canVoid;
  @override
  final bool? canCopy;

  factory ReturnRequestRead.fromJson(Map<String, dynamic> json) =>
      ReturnRequestRead(
        id: json['id'] as int,
        code: json['code'] as String,
        shipmentCode: json['shipment_code'] as String,
        customer: json['customer'] as String,
        customerCode: json['customer_code'] == null
            ? null
            : json['customer_code'] as String,
        styleId: json['style_id'] == null ? null : json['style_id'] as int,
        styleCode: json['style_code'] as String,
        specialName: json['special_name'] == null
            ? null
            : json['special_name'] as String,
        quantity: json['quantity'] as int,
        reason: json['reason'] as String,
        createdAt: json['created_at'] as String,
        notes: json['notes'] == null ? null : json['notes'] as String,
        lineNotes: json['line_notes'] == null
            ? null
            : json['line_notes'] as String,
        shareConfirmedAt: json['share_confirmed_at'] == null
            ? null
            : json['share_confirmed_at'] as String,
        canEditNotes: json['can_edit_notes'] == null
            ? null
            : json['can_edit_notes'] as bool,
        revision: json['revision'] == null ? null : json['revision'] as int,
        isVoid: json['is_void'] == null ? null : json['is_void'] as bool,
        isModified: json['is_modified'] == null
            ? null
            : json['is_modified'] as bool,
        isExecuted: json['is_executed'] == null
            ? null
            : json['is_executed'] as bool,
        canEdit: json['can_edit'] == null ? null : json['can_edit'] as bool,
        canVoid: json['can_void'] == null ? null : json['can_void'] as bool,
        canCopy: json['can_copy'] == null ? null : json['can_copy'] as bool,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'shipment_code': shipmentCode,
    'customer': customer,
    'customer_code': customerCode,
    'style_id': styleId,
    'style_code': styleCode,
    'special_name': specialName,
    'quantity': quantity,
    'reason': reason,
    'created_at': createdAt,
    'notes': notes,
    'line_notes': lineNotes,
    'share_confirmed_at': shareConfirmedAt,
    'can_edit_notes': canEditNotes,
    'revision': revision,
    'is_void': isVoid,
    'is_modified': isModified,
    'is_executed': isExecuted,
    'can_edit': canEdit,
    'can_void': canVoid,
    'can_copy': canCopy,
  };
}

class PaginatedReturnRequestReadList {
  const PaginatedReturnRequestReadList({
    required this.count,
    this.next,
    this.previous,
    required this.results,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<ReturnRequestRead> results;

  factory PaginatedReturnRequestReadList.fromJson(Map<String, dynamic> json) =>
      PaginatedReturnRequestReadList(
        count: json['count'] as int,
        next: json['next'] == null ? null : json['next'] as String,
        previous: json['previous'] == null ? null : json['previous'] as String,
        results: (json['results'] as List<dynamic>)
            .map(
              (item) =>
                  ReturnRequestRead.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'count': count,
    'next': next,
    'previous': previous,
    'results': results.map((item) => item.toJson()).toList(),
  };
}

class StockRead {
  const StockRead({
    required this.warehouse,
    this.warehouseId,
    this.skuId,
    required this.styleCode,
    required this.styleName,
    required this.color,
    required this.size,
    required this.quantity,
  });

  final String warehouse;
  final int? warehouseId;
  final int? skuId;
  final String styleCode;
  final String styleName;
  final String color;
  final String size;
  final int quantity;

  factory StockRead.fromJson(Map<String, dynamic> json) => StockRead(
    warehouse: json['warehouse'] as String,
    warehouseId: json['warehouse_id'] == null
        ? null
        : json['warehouse_id'] as int,
    skuId: json['sku_id'] == null ? null : json['sku_id'] as int,
    styleCode: json['style_code'] as String,
    styleName: json['style_name'] as String,
    color: json['color'] as String,
    size: json['size'] as String,
    quantity: json['quantity'] as int,
  );

  Map<String, dynamic> toJson() => {
    'warehouse': warehouse,
    'warehouse_id': warehouseId,
    'sku_id': skuId,
    'style_code': styleCode,
    'style_name': styleName,
    'color': color,
    'size': size,
    'quantity': quantity,
  };
}

class PaginatedStockReadList {
  const PaginatedStockReadList({
    required this.count,
    this.next,
    this.previous,
    required this.results,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<StockRead> results;

  factory PaginatedStockReadList.fromJson(Map<String, dynamic> json) =>
      PaginatedStockReadList(
        count: json['count'] as int,
        next: json['next'] == null ? null : json['next'] as String,
        previous: json['previous'] == null ? null : json['previous'] as String,
        results: (json['results'] as List<dynamic>)
            .map((item) => StockRead.fromJson(item as Map<String, dynamic>))
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'count': count,
    'next': next,
    'previous': previous,
    'results': results.map((item) => item.toJson()).toList(),
  };
}

class StockStyleRead {
  const StockStyleRead({
    required this.styleId,
    required this.styleCode,
    required this.styleName,
    required this.quantity,
  });

  final int styleId;
  final String styleCode;
  final String styleName;
  final int quantity;

  factory StockStyleRead.fromJson(Map<String, dynamic> json) => StockStyleRead(
    styleId: json['style_id'] as int,
    styleCode: json['style_code'] as String,
    styleName: json['style_name'] as String,
    quantity: json['quantity'] as int,
  );

  Map<String, dynamic> toJson() => {
    'style_id': styleId,
    'style_code': styleCode,
    'style_name': styleName,
    'quantity': quantity,
  };
}

class FollowUpRead {
  const FollowUpRead({
    required this.id,
    required this.orderCode,
    required this.customerName,
    this.notes,
    required this.createdByName,
    required this.createdAt,
    this.completedByName,
    this.completedAt,
    required this.results,
  });

  final int id;
  final String orderCode;
  final String customerName;
  final String? notes;
  final String createdByName;
  final String createdAt;
  final String? completedByName;
  final String? completedAt;
  final List<FollowUpResultData> results;

  factory FollowUpRead.fromJson(Map<String, dynamic> json) => FollowUpRead(
    id: json['id'] as int,
    orderCode: json['order_code'] as String,
    customerName: json['customer_name'] as String,
    notes: json['notes'] == null ? null : json['notes'] as String,
    createdByName: json['created_by_name'] as String,
    createdAt: json['created_at'] as String,
    completedByName: json['completed_by_name'] == null
        ? null
        : json['completed_by_name'] as String,
    completedAt: json['completed_at'] == null
        ? null
        : json['completed_at'] as String,
    results: (json['results'] as List<dynamic>)
        .map(
          (item) => FollowUpResultData.fromJson(item as Map<String, dynamic>),
        )
        .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'order_code': orderCode,
    'customer_name': customerName,
    'notes': notes,
    'created_by_name': createdByName,
    'created_at': createdAt,
    'completed_by_name': completedByName,
    'completed_at': completedAt,
    'results': results.map((item) => item.toJson()).toList(),
  };
}

class FollowUpDetail {
  const FollowUpDetail({
    required this.id,
    required this.orderCode,
    required this.customerName,
    this.notes,
    required this.createdByName,
    required this.createdAt,
    this.completedByName,
    this.completedAt,
    required this.results,
    required this.variants,
  });

  final int id;
  final String orderCode;
  final String customerName;
  final String? notes;
  final String createdByName;
  final String createdAt;
  final String? completedByName;
  final String? completedAt;
  final List<FollowUpResultData> results;
  final List<FollowUpVariant> variants;

  factory FollowUpDetail.fromJson(Map<String, dynamic> json) => FollowUpDetail(
    id: json['id'] as int,
    orderCode: json['order_code'] as String,
    customerName: json['customer_name'] as String,
    notes: json['notes'] == null ? null : json['notes'] as String,
    createdByName: json['created_by_name'] as String,
    createdAt: json['created_at'] as String,
    completedByName: json['completed_by_name'] == null
        ? null
        : json['completed_by_name'] as String,
    completedAt: json['completed_at'] == null
        ? null
        : json['completed_at'] as String,
    results: (json['results'] as List<dynamic>)
        .map(
          (item) => FollowUpResultData.fromJson(item as Map<String, dynamic>),
        )
        .toList(growable: false),
    variants: (json['variants'] as List<dynamic>)
        .map((item) => FollowUpVariant.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'order_code': orderCode,
    'customer_name': customerName,
    'notes': notes,
    'created_by_name': createdByName,
    'created_at': createdAt,
    'completed_by_name': completedByName,
    'completed_at': completedAt,
    'results': results.map((item) => item.toJson()).toList(),
    'variants': variants.map((item) => item.toJson()).toList(),
  };
}

class FollowUpOptions {
  const FollowUpOptions({required this.canCreate, required this.canComplete});

  final bool canCreate;
  final bool canComplete;

  factory FollowUpOptions.fromJson(Map<String, dynamic> json) =>
      FollowUpOptions(
        canCreate: json['can_create'] as bool,
        canComplete: json['can_complete'] as bool,
      );

  Map<String, dynamic> toJson() => {
    'can_create': canCreate,
    'can_complete': canComplete,
  };
}

class FollowUpVariant {
  const FollowUpVariant({required this.styleCode, required this.color});

  final String styleCode;
  final String color;

  factory FollowUpVariant.fromJson(Map<String, dynamic> json) =>
      FollowUpVariant(
        styleCode: json['style_code'] as String,
        color: json['color'] as String,
      );

  Map<String, dynamic> toJson() => {'style_code': styleCode, 'color': color};
}

class FollowUpWrite {
  const FollowUpWrite({
    required this.requestKey,
    required this.orderId,
    this.notes,
  });

  final String requestKey;
  final int orderId;
  final String? notes;

  factory FollowUpWrite.fromJson(Map<String, dynamic> json) => FollowUpWrite(
    requestKey: json['request_key'] as String,
    orderId: json['order_id'] as int,
    notes: json['notes'] == null ? null : json['notes'] as String,
  );

  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    'order_id': orderId,
    'notes': notes,
  };
}

class FollowUpComplete {
  const FollowUpComplete({required this.results});

  final List<FollowUpResultData> results;

  factory FollowUpComplete.fromJson(Map<String, dynamic> json) =>
      FollowUpComplete(
        results: (json['results'] as List<dynamic>)
            .map(
              (item) =>
                  FollowUpResultData.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'results': results.map((item) => item.toJson()).toList(),
  };
}

class FollowUpResultData {
  const FollowUpResultData({
    required this.styleCode,
    required this.color,
    required this.expectedOn,
    required this.quantity,
  });

  final String styleCode;
  final String color;
  final String expectedOn;
  final int quantity;

  factory FollowUpResultData.fromJson(Map<String, dynamic> json) =>
      FollowUpResultData(
        styleCode: json['style_code'] as String,
        color: json['color'] as String,
        expectedOn: json['expected_on'] as String,
        quantity: json['quantity'] as int,
      );

  Map<String, dynamic> toJson() => {
    'style_code': styleCode,
    'color': color,
    'expected_on': expectedOn,
    'quantity': quantity,
  };
}

class ProgressNoteRead {
  const ProgressNoteRead({
    required this.id,
    required this.orderCode,
    required this.styleCode,
    required this.color,
    required this.size,
    required this.note,
    required this.author,
    required this.recordedAt,
    this.notes,
    this.lineNotes,
    this.saleStatus,
  });

  final int id;
  final String orderCode;
  final String styleCode;
  final String color;
  final String size;
  final String note;
  final String author;
  final String recordedAt;
  final String? notes;
  final String? lineNotes;
  final SaleStatus? saleStatus;

  factory ProgressNoteRead.fromJson(Map<String, dynamic> json) =>
      ProgressNoteRead(
        id: json['id'] as int,
        orderCode: json['order_code'] as String,
        styleCode: json['style_code'] as String,
        color: json['color'] as String,
        size: json['size'] as String,
        note: json['note'] as String,
        author: json['author'] as String,
        recordedAt: json['recorded_at'] as String,
        notes: json['notes'] == null ? null : json['notes'] as String,
        lineNotes: json['line_notes'] == null
            ? null
            : json['line_notes'] as String,
        saleStatus: json['sale_status'] == null
            ? null
            : SaleStatus.fromCode(json['sale_status'] as String?),
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'order_code': orderCode,
    'style_code': styleCode,
    'color': color,
    'size': size,
    'note': note,
    'author': author,
    'recorded_at': recordedAt,
    'notes': notes,
    'line_notes': lineNotes,
    'sale_status': saleStatus?.code,
  };
}

class PaginatedProgressNoteReadList {
  const PaginatedProgressNoteReadList({
    required this.count,
    this.next,
    this.previous,
    required this.results,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<ProgressNoteRead> results;

  factory PaginatedProgressNoteReadList.fromJson(Map<String, dynamic> json) =>
      PaginatedProgressNoteReadList(
        count: json['count'] as int,
        next: json['next'] == null ? null : json['next'] as String,
        previous: json['previous'] == null ? null : json['previous'] as String,
        results: (json['results'] as List<dynamic>)
            .map(
              (item) => ProgressNoteRead.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'count': count,
    'next': next,
    'previous': previous,
    'results': results.map((item) => item.toJson()).toList(),
  };
}

class StaffRead {
  const StaffRead({
    required this.id,
    required this.username,
    required this.name,
    this.isActive,
  });

  final int id;
  final String username;
  final String name;
  final bool? isActive;

  factory StaffRead.fromJson(Map<String, dynamic> json) => StaffRead(
    id: json['id'] as int,
    username: json['username'] as String,
    name: json['name'] as String,
    isActive: json['is_active'] == null ? null : json['is_active'] as bool,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'name': name,
    'is_active': isActive,
  };
}

class PaginatedStaffReadList {
  const PaginatedStaffReadList({
    required this.count,
    this.next,
    this.previous,
    required this.results,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<StaffRead> results;

  factory PaginatedStaffReadList.fromJson(Map<String, dynamic> json) =>
      PaginatedStaffReadList(
        count: json['count'] as int,
        next: json['next'] == null ? null : json['next'] as String,
        previous: json['previous'] == null ? null : json['previous'] as String,
        results: (json['results'] as List<dynamic>)
            .map((item) => StaffRead.fromJson(item as Map<String, dynamic>))
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'count': count,
    'next': next,
    'previous': previous,
    'results': results.map((item) => item.toJson()).toList(),
  };
}

class StaffManagementRead {
  const StaffManagementRead({
    required this.id,
    required this.username,
    required this.name,
    required this.isActive,
    this.defaultWarehouse,
    this.canChangeDefaultWarehouse,
    this.positions,
    this.canChangePositions,
    this.canEditPositions,
    this.canChangeName,
    this.canChangeStatus,
    this.canResetPassword,
  });

  final int id;
  final String username;
  final String name;
  final bool isActive;
  final WarehouseRead? defaultWarehouse;
  final bool? canChangeDefaultWarehouse;
  final List<StaffPositionOption>? positions;
  final bool? canChangePositions;
  final bool? canEditPositions;
  final bool? canChangeName;
  final bool? canChangeStatus;
  final bool? canResetPassword;

  factory StaffManagementRead.fromJson(Map<String, dynamic> json) =>
      StaffManagementRead(
        id: json['id'] as int,
        username: json['username'] as String,
        name: json['name'] as String,
        isActive: json['is_active'] as bool,
        defaultWarehouse: json['default_warehouse'] == null
            ? null
            : WarehouseRead.fromJson(
                json['default_warehouse'] as Map<String, dynamic>,
              ),
        canChangeDefaultWarehouse: json['can_change_default_warehouse'] == null
            ? null
            : json['can_change_default_warehouse'] as bool,
        positions: json['positions'] == null
            ? null
            : (json['positions'] as List<dynamic>)
                  .map(
                    (item) => StaffPositionOption.fromJson(
                      item as Map<String, dynamic>,
                    ),
                  )
                  .toList(growable: false),
        canChangePositions: json['can_change_positions'] == null
            ? null
            : json['can_change_positions'] as bool,
        canEditPositions: json['can_edit_positions'] == null
            ? null
            : json['can_edit_positions'] as bool,
        canChangeName: json['can_change_name'] == null
            ? null
            : json['can_change_name'] as bool,
        canChangeStatus: json['can_change_status'] == null
            ? null
            : json['can_change_status'] as bool,
        canResetPassword: json['can_reset_password'] == null
            ? null
            : json['can_reset_password'] as bool,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'name': name,
    'is_active': isActive,
    'default_warehouse': defaultWarehouse?.toJson(),
    'can_change_default_warehouse': canChangeDefaultWarehouse,
    'positions': positions?.map((item) => item.toJson()).toList(),
    'can_change_positions': canChangePositions,
    'can_edit_positions': canEditPositions,
    'can_change_name': canChangeName,
    'can_change_status': canChangeStatus,
    'can_reset_password': canResetPassword,
  };
}

class StaffDefaultWarehouseWrite {
  const StaffDefaultWarehouseWrite({required this.warehouseId});

  final int warehouseId;

  factory StaffDefaultWarehouseWrite.fromJson(Map<String, dynamic> json) =>
      StaffDefaultWarehouseWrite(warehouseId: json['warehouse_id'] as int);

  Map<String, dynamic> toJson() => {'warehouse_id': warehouseId};
}

class StaffManagementOptions {
  const StaffManagementOptions({
    required this.canCreate,
    required this.assignablePositions,
  });

  final bool canCreate;
  final List<StaffPositionOption> assignablePositions;

  factory StaffManagementOptions.fromJson(Map<String, dynamic> json) =>
      StaffManagementOptions(
        canCreate: json['can_create'] as bool,
        assignablePositions: (json['assignable_positions'] as List<dynamic>)
            .map(
              (item) =>
                  StaffPositionOption.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'can_create': canCreate,
    'assignable_positions': assignablePositions
        .map((item) => item.toJson())
        .toList(),
  };
}

class StaffPasswordReset {
  const StaffPasswordReset({required this.newPassword});

  final String newPassword;

  factory StaffPasswordReset.fromJson(Map<String, dynamic> json) =>
      StaffPasswordReset(newPassword: json['new_password'] as String);

  Map<String, dynamic> toJson() => {'new_password': newPassword};
}

class StaffCreateWrite {
  const StaffCreateWrite({
    required this.requestKey,
    required this.username,
    this.name,
    required this.password,
    required this.warehouseId,
    required this.positionIds,
  });

  final String requestKey;
  final String username;
  final String? name;
  final String password;
  final int warehouseId;
  final List<int> positionIds;

  factory StaffCreateWrite.fromJson(Map<String, dynamic> json) =>
      StaffCreateWrite(
        requestKey: json['request_key'] as String,
        username: json['username'] as String,
        name: json['name'] == null ? null : json['name'] as String,
        password: json['password'] as String,
        warehouseId: json['warehouse_id'] as int,
        positionIds: (json['position_ids'] as List<dynamic>)
            .map((item) => item as int)
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    'username': username,
    'name': name,
    'password': password,
    'warehouse_id': warehouseId,
    'position_ids': positionIds,
  };
}

class StaffPositionOption {
  const StaffPositionOption({required this.id, required this.name});

  final int id;
  final String name;

  factory StaffPositionOption.fromJson(Map<String, dynamic> json) =>
      StaffPositionOption(id: json['id'] as int, name: json['name'] as String);

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

class StaffPositionSelectionWrite {
  const StaffPositionSelectionWrite({required this.positionIds});

  final List<int> positionIds;

  factory StaffPositionSelectionWrite.fromJson(Map<String, dynamic> json) =>
      StaffPositionSelectionWrite(
        positionIds: (json['position_ids'] as List<dynamic>)
            .map((item) => item as int)
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {'position_ids': positionIds};
}

class PatchedStaffEditWrite {
  const PatchedStaffEditWrite({
    this.name,
    this.warehouseId,
    this.positionIds,
    this.isActive,
  });

  final String? name;
  final int? warehouseId;
  final List<int>? positionIds;
  final bool? isActive;

  factory PatchedStaffEditWrite.fromJson(Map<String, dynamic> json) =>
      PatchedStaffEditWrite(
        name: json['name'] == null ? null : json['name'] as String,
        warehouseId: json['warehouse_id'] == null
            ? null
            : json['warehouse_id'] as int,
        positionIds: json['position_ids'] == null
            ? null
            : (json['position_ids'] as List<dynamic>)
                  .map((item) => item as int)
                  .toList(growable: false),
        isActive: json['is_active'] == null ? null : json['is_active'] as bool,
      );

  Map<String, dynamic> toJson() => {
    'name': name,
    'warehouse_id': warehouseId,
    'position_ids': positionIds,
    'is_active': isActive,
  };
}

class HomeDay {
  const HomeDay({
    required this.date,
    required this.ordered,
    required this.sent,
    required this.orders,
    required this.shipments,
  });

  final String date;
  final int ordered;
  final int sent;
  final int orders;
  final int shipments;

  factory HomeDay.fromJson(Map<String, dynamic> json) => HomeDay(
    date: json['date'] as String,
    ordered: json['ordered'] as int,
    sent: json['sent'] as int,
    orders: json['orders'] as int,
    shipments: json['shipments'] as int,
  );

  Map<String, dynamic> toJson() => {
    'date': date,
    'ordered': ordered,
    'sent': sent,
    'orders': orders,
    'shipments': shipments,
  };
}

class HomeStyle {
  const HomeStyle({
    required this.styleId,
    required this.code,
    required this.name,
    required this.hasImage,
    required this.quantity,
  });

  final int styleId;
  final String code;
  final String name;
  final bool hasImage;
  final int quantity;

  factory HomeStyle.fromJson(Map<String, dynamic> json) => HomeStyle(
    styleId: json['style_id'] as int,
    code: json['code'] as String,
    name: json['name'] as String,
    hasImage: json['has_image'] as bool,
    quantity: json['quantity'] as int,
  );

  Map<String, dynamic> toJson() => {
    'style_id': styleId,
    'code': code,
    'name': name,
    'has_image': hasImage,
    'quantity': quantity,
  };
}

class HomeRecord {
  const HomeRecord({
    required this.documentId,
    required this.code,
    required this.customer,
    required this.date,
    required this.quantity,
  });

  final int documentId;
  final String code;
  final String customer;
  final String date;
  final int quantity;

  factory HomeRecord.fromJson(Map<String, dynamic> json) => HomeRecord(
    documentId: json['document_id'] as int,
    code: json['code'] as String,
    customer: json['customer'] as String,
    date: json['date'] as String,
    quantity: json['quantity'] as int,
  );

  Map<String, dynamic> toJson() => {
    'document_id': documentId,
    'code': code,
    'customer': customer,
    'date': date,
    'quantity': quantity,
  };
}

class HomeQueue {
  const HomeQueue({
    required this.orders,
    required this.quantity,
    required this.rows,
  });

  final int orders;
  final int quantity;
  final List<HomeRecord> rows;

  factory HomeQueue.fromJson(Map<String, dynamic> json) => HomeQueue(
    orders: json['orders'] as int,
    quantity: json['quantity'] as int,
    rows: (json['rows'] as List<dynamic>)
        .map((item) => HomeRecord.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    'orders': orders,
    'quantity': quantity,
    'rows': rows.map((item) => item.toJson()).toList(),
  };
}

class SalesDashboard {
  const SalesDashboard({
    required this.days,
    required this.styles,
    required this.canViewStyles,
    required this.canShip,
    required this.overdue,
    required this.today,
    required this.tomorrow,
  });

  final List<HomeDay> days;
  final List<HomeStyle> styles;
  final bool canViewStyles;
  final bool canShip;
  final HomeQueue overdue;
  final HomeQueue today;
  final HomeQueue tomorrow;

  factory SalesDashboard.fromJson(Map<String, dynamic> json) => SalesDashboard(
    days: (json['days'] as List<dynamic>)
        .map((item) => HomeDay.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
    styles: (json['styles'] as List<dynamic>)
        .map((item) => HomeStyle.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
    canViewStyles: json['can_view_styles'] as bool,
    canShip: json['can_ship'] as bool,
    overdue: HomeQueue.fromJson(json['overdue'] as Map<String, dynamic>),
    today: HomeQueue.fromJson(json['today'] as Map<String, dynamic>),
    tomorrow: HomeQueue.fromJson(json['tomorrow'] as Map<String, dynamic>),
  );

  Map<String, dynamic> toJson() => {
    'days': days.map((item) => item.toJson()).toList(),
    'styles': styles.map((item) => item.toJson()).toList(),
    'can_view_styles': canViewStyles,
    'can_ship': canShip,
    'overdue': overdue.toJson(),
    'today': today.toJson(),
    'tomorrow': tomorrow.toJson(),
  };
}

class SalesSummary {
  const SalesSummary({
    this.dashboard,
    required this.orderCount,
    required this.shipmentCount,
    required this.ordered,
    required this.sent,
  });

  final SalesDashboard? dashboard;
  final int orderCount;
  final int shipmentCount;
  final int ordered;
  final int sent;

  factory SalesSummary.fromJson(Map<String, dynamic> json) => SalesSummary(
    dashboard: json['dashboard'] == null
        ? null
        : SalesDashboard.fromJson(json['dashboard'] as Map<String, dynamic>),
    orderCount: json['order_count'] as int,
    shipmentCount: json['shipment_count'] as int,
    ordered: json['ordered'] as int,
    sent: json['sent'] as int,
  );

  Map<String, dynamic> toJson() => {
    'dashboard': dashboard?.toJson(),
    'order_count': orderCount,
    'shipment_count': shipmentCount,
    'ordered': ordered,
    'sent': sent,
  };
}

class ShipmentLineRead {
  const ShipmentLineRead({
    required this.id,
    this.orderLineId,
    this.sourceOrderId,
    this.sourceOrderCode,
    this.skuId,
    this.styleId,
    required this.styleCode,
    required this.styleName,
    this.specialName,
    required this.color,
    required this.size,
    required this.unitPrice,
    this.listUnitPrice,
    this.discountPercent,
    required this.quantity,
    required this.returnable,
    this.notes,
    this.saleStatus,
    this.labelOverride,
    this.sewWashLabel,
    this.independentPackaging,
    this.sizeRequirements,
    this.measurementTables,
    this.otherRequirements,
    this.usePromotionPrice,
    this.baseUnitPrice,
    this.customerPricingTag,
    this.customerPriceAdjustment,
    this.agreedUnitPrice,
    this.enteredUnitPrice,
    this.unitPriceAdjustment,
    this.reservationSources,
  });

  final int id;
  final int? orderLineId;
  final int? sourceOrderId;
  final String? sourceOrderCode;
  final int? skuId;
  final int? styleId;
  final String styleCode;
  final String styleName;
  final String? specialName;
  final String color;
  final String size;
  final String unitPrice;
  final String? listUnitPrice;
  final String? discountPercent;
  final int quantity;
  final int returnable;
  final String? notes;
  final SaleStatus? saleStatus;
  final String? labelOverride;
  final bool? sewWashLabel;
  final bool? independentPackaging;
  final String? sizeRequirements;
  final List<OrderMeasurementTable>? measurementTables;
  final String? otherRequirements;
  final bool? usePromotionPrice;
  final String? baseUnitPrice;
  final String? customerPricingTag;
  final String? customerPriceAdjustment;
  final String? agreedUnitPrice;
  final String? enteredUnitPrice;
  final String? unitPriceAdjustment;
  final List<ShipmentReservationSource>? reservationSources;

  factory ShipmentLineRead.fromJson(Map<String, dynamic> json) =>
      ShipmentLineRead(
        id: json['id'] as int,
        orderLineId: json['order_line_id'] == null
            ? null
            : json['order_line_id'] as int,
        sourceOrderId: json['source_order_id'] == null
            ? null
            : json['source_order_id'] as int,
        sourceOrderCode: json['source_order_code'] == null
            ? null
            : json['source_order_code'] as String,
        skuId: json['sku_id'] == null ? null : json['sku_id'] as int,
        styleId: json['style_id'] == null ? null : json['style_id'] as int,
        styleCode: json['style_code'] as String,
        styleName: json['style_name'] as String,
        specialName: json['special_name'] == null
            ? null
            : json['special_name'] as String,
        color: json['color'] as String,
        size: json['size'] as String,
        unitPrice: json['unit_price'] as String,
        listUnitPrice: json['list_unit_price'] == null
            ? null
            : json['list_unit_price'] as String,
        discountPercent: json['discount_percent'] == null
            ? null
            : json['discount_percent'] as String,
        quantity: json['quantity'] as int,
        returnable: json['returnable'] as int,
        notes: json['notes'] == null ? null : json['notes'] as String,
        saleStatus: json['sale_status'] == null
            ? null
            : SaleStatus.fromCode(json['sale_status'] as String?),
        labelOverride: json['label_override'] == null
            ? null
            : json['label_override'] as String,
        sewWashLabel: json['sew_wash_label'] == null
            ? null
            : json['sew_wash_label'] as bool,
        independentPackaging: json['independent_packaging'] == null
            ? null
            : json['independent_packaging'] as bool,
        sizeRequirements: json['size_requirements'] == null
            ? null
            : json['size_requirements'] as String,
        measurementTables: json['measurement_tables'] == null
            ? null
            : (json['measurement_tables'] as List<dynamic>)
                  .map(
                    (item) => OrderMeasurementTable.fromJson(
                      item as Map<String, dynamic>,
                    ),
                  )
                  .toList(growable: false),
        otherRequirements: json['other_requirements'] == null
            ? null
            : json['other_requirements'] as String,
        usePromotionPrice: json['use_promotion_price'] == null
            ? null
            : json['use_promotion_price'] as bool,
        baseUnitPrice: json['base_unit_price'] == null
            ? null
            : json['base_unit_price'] as String,
        customerPricingTag: json['customer_pricing_tag'] == null
            ? null
            : json['customer_pricing_tag'] as String,
        customerPriceAdjustment: json['customer_price_adjustment'] == null
            ? null
            : json['customer_price_adjustment'] as String,
        agreedUnitPrice: json['agreed_unit_price'] == null
            ? null
            : json['agreed_unit_price'] as String,
        enteredUnitPrice: json['entered_unit_price'] == null
            ? null
            : json['entered_unit_price'] as String,
        unitPriceAdjustment: json['unit_price_adjustment'] == null
            ? null
            : json['unit_price_adjustment'] as String,
        reservationSources: json['reservation_sources'] == null
            ? null
            : (json['reservation_sources'] as List<dynamic>)
                  .map(
                    (item) => ShipmentReservationSource.fromJson(
                      item as Map<String, dynamic>,
                    ),
                  )
                  .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'order_line_id': orderLineId,
    'source_order_id': sourceOrderId,
    'source_order_code': sourceOrderCode,
    'sku_id': skuId,
    'style_id': styleId,
    'style_code': styleCode,
    'style_name': styleName,
    'special_name': specialName,
    'color': color,
    'size': size,
    'unit_price': unitPrice,
    'list_unit_price': listUnitPrice,
    'discount_percent': discountPercent,
    'quantity': quantity,
    'returnable': returnable,
    'notes': notes,
    'sale_status': saleStatus?.code,
    'label_override': labelOverride,
    'sew_wash_label': sewWashLabel,
    'independent_packaging': independentPackaging,
    'size_requirements': sizeRequirements,
    'measurement_tables': measurementTables
        ?.map((item) => item.toJson())
        .toList(),
    'other_requirements': otherRequirements,
    if (usePromotionPrice != null) 'use_promotion_price': usePromotionPrice,
    'base_unit_price': baseUnitPrice,
    'customer_pricing_tag': customerPricingTag,
    'customer_price_adjustment': customerPriceAdjustment,
    'agreed_unit_price': agreedUnitPrice,
    'entered_unit_price': enteredUnitPrice,
    'unit_price_adjustment': unitPriceAdjustment,
    'reservation_sources': reservationSources
        ?.map((item) => item.toJson())
        .toList(),
  };
}

class StockMovementRead {
  const StockMovementRead({
    required this.id,
    required this.warehouseName,
    required this.styleCode,
    required this.color,
    required this.size,
    required this.quantity,
    required this.movementType,
    required this.sourceRef,
    this.sourceDocumentCode,
    required this.recordedAt,
  });

  final int id;
  final String warehouseName;
  final String styleCode;
  final String color;
  final String size;
  final int quantity;
  final String movementType;
  final String sourceRef;
  final String? sourceDocumentCode;
  final String recordedAt;

  factory StockMovementRead.fromJson(Map<String, dynamic> json) =>
      StockMovementRead(
        id: json['id'] as int,
        warehouseName: json['warehouse_name'] as String,
        styleCode: json['style_code'] as String,
        color: json['color'] as String,
        size: json['size'] as String,
        quantity: json['quantity'] as int,
        movementType: json['movement_type'] as String,
        sourceRef: json['source_ref'] as String,
        sourceDocumentCode: json['source_document_code'] == null
            ? null
            : json['source_document_code'] as String,
        recordedAt: json['recorded_at'] as String,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'warehouse_name': warehouseName,
    'style_code': styleCode,
    'color': color,
    'size': size,
    'quantity': quantity,
    'movement_type': movementType,
    'source_ref': sourceRef,
    'source_document_code': sourceDocumentCode,
    'recorded_at': recordedAt,
  };
}

class CustomerWrite {
  const CustomerWrite({
    required this.requestKey,
    this.identityNumber,
    this.unifiedCreditCode,
    this.contact,
    this.phone,
    this.wechat,
    this.identityImage,
    this.identityBackImage,
    this.licenseImage,
    this.code,
    required this.name,
    this.address,
    this.sampleAddress,
    this.bulkAddress,
    this.pricingTagId,
  });

  final String requestKey;
  final String? identityNumber;
  final String? unifiedCreditCode;
  final String? contact;
  final String? phone;
  final String? wechat;
  final String? identityImage;
  final String? identityBackImage;
  final String? licenseImage;
  final String? code;
  final String name;
  final String? address;
  final String? sampleAddress;
  final String? bulkAddress;
  final int? pricingTagId;

  factory CustomerWrite.fromJson(Map<String, dynamic> json) => CustomerWrite(
    requestKey: json['request_key'] as String,
    identityNumber: json['identity_number'] == null
        ? null
        : json['identity_number'] as String,
    unifiedCreditCode: json['unified_credit_code'] == null
        ? null
        : json['unified_credit_code'] as String,
    contact: json['contact'] == null ? null : json['contact'] as String,
    phone: json['phone'] == null ? null : json['phone'] as String,
    wechat: json['wechat'] == null ? null : json['wechat'] as String,
    identityImage: json['identity_image'] == null
        ? null
        : json['identity_image'] as String,
    identityBackImage: json['identity_back_image'] == null
        ? null
        : json['identity_back_image'] as String,
    licenseImage: json['license_image'] == null
        ? null
        : json['license_image'] as String,
    code: json['code'] == null ? null : json['code'] as String,
    name: json['name'] as String,
    address: json['address'] == null ? null : json['address'] as String,
    sampleAddress: json['sample_address'] == null
        ? null
        : json['sample_address'] as String,
    bulkAddress: json['bulk_address'] == null
        ? null
        : json['bulk_address'] as String,
    pricingTagId: json['pricing_tag_id'] == null
        ? null
        : json['pricing_tag_id'] as int,
  );

  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    if (identityNumber != null) 'identity_number': identityNumber,
    if (unifiedCreditCode != null) 'unified_credit_code': unifiedCreditCode,
    if (contact != null) 'contact': contact,
    'phone': phone,
    if (wechat != null) 'wechat': wechat,
    if (identityImage != null) 'identity_image': identityImage,
    if (identityBackImage != null) 'identity_back_image': identityBackImage,
    if (licenseImage != null) 'license_image': licenseImage,
    'code': code,
    'name': name,
    'address': address,
    'sample_address': sampleAddress,
    'bulk_address': bulkAddress,
    if (pricingTagId != null) 'pricing_tag_id': pricingTagId,
  };
}

class CustomerIdentifiersRead {
  const CustomerIdentifiersRead({
    this.identityNumber,
    this.unifiedCreditCode,
    this.identityImage,
    this.identityBackImage,
    this.licenseImage,
  });

  final String? identityNumber;
  final String? unifiedCreditCode;
  final String? identityImage;
  final String? identityBackImage;
  final String? licenseImage;

  factory CustomerIdentifiersRead.fromJson(Map<String, dynamic> json) =>
      CustomerIdentifiersRead(
        identityNumber: json['identity_number'] == null
            ? null
            : json['identity_number'] as String,
        unifiedCreditCode: json['unified_credit_code'] == null
            ? null
            : json['unified_credit_code'] as String,
        identityImage: json['identity_image'] == null
            ? null
            : json['identity_image'] as String,
        identityBackImage: json['identity_back_image'] == null
            ? null
            : json['identity_back_image'] as String,
        licenseImage: json['license_image'] == null
            ? null
            : json['license_image'] as String,
      );

  Map<String, dynamic> toJson() => {
    'identity_number': identityNumber,
    'unified_credit_code': unifiedCreditCode,
    'identity_image': identityImage,
    'identity_back_image': identityBackImage,
    'license_image': licenseImage,
  };
}

class CustomerCodeAvailability {
  const CustomerCodeAvailability({
    required this.available,
    this.supportsIdentityBackImage,
  });

  final bool available;
  final bool? supportsIdentityBackImage;

  factory CustomerCodeAvailability.fromJson(Map<String, dynamic> json) =>
      CustomerCodeAvailability(
        available: json['available'] as bool,
        supportsIdentityBackImage: json['supports_identity_back_image'] == null
            ? null
            : json['supports_identity_back_image'] as bool,
      );

  Map<String, dynamic> toJson() => {
    'available': available,
    'supports_identity_back_image': supportsIdentityBackImage,
  };
}

class PurchaseWrite {
  const PurchaseWrite({
    required this.requestKey,
    this.storeId,
    required this.supplierId,
    required this.orderedOn,
    this.dueOn,
    this.notes,
    required this.lines,
  });

  final String requestKey;
  final int? storeId;
  final int supplierId;
  final String orderedOn;
  final String? dueOn;
  final String? notes;
  final List<PurchaseItemWrite> lines;

  factory PurchaseWrite.fromJson(Map<String, dynamic> json) => PurchaseWrite(
    requestKey: json['request_key'] as String,
    storeId: json['store_id'] == null ? null : json['store_id'] as int,
    supplierId: json['supplier_id'] as int,
    orderedOn: json['ordered_on'] as String,
    dueOn: json['due_on'] == null ? null : json['due_on'] as String,
    notes: json['notes'] == null ? null : json['notes'] as String,
    lines: (json['lines'] as List<dynamic>)
        .map((item) => PurchaseItemWrite.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    'store_id': storeId,
    'supplier_id': supplierId,
    'ordered_on': orderedOn,
    'due_on': dueOn,
    'notes': notes,
    'lines': lines.map((item) => item.toJson()).toList(),
  };
}

class PurchaseItemWrite {
  const PurchaseItemWrite({
    this.notes,
    this.item,
    this.unit,
    this.materialId,
    this.productionOrderId,
    this.receiptWarehouseId,
    this.garmentStyleId,
    this.garmentColor,
    this.colorCode,
    required this.quantity,
    required this.unitPrice,
  });

  final String? notes;
  final String? item;
  final String? unit;
  final int? materialId;
  final int? productionOrderId;
  final int? receiptWarehouseId;
  final int? garmentStyleId;
  final String? garmentColor;
  final String? colorCode;
  final String quantity;
  final String unitPrice;

  factory PurchaseItemWrite.fromJson(
    Map<String, dynamic> json,
  ) => PurchaseItemWrite(
    notes: json['notes'] == null ? null : json['notes'] as String,
    item: json['item'] == null ? null : json['item'] as String,
    unit: json['unit'] == null ? null : json['unit'] as String,
    materialId: json['material_id'] == null ? null : json['material_id'] as int,
    productionOrderId: json['production_order_id'] == null
        ? null
        : json['production_order_id'] as int,
    receiptWarehouseId: json['receipt_warehouse_id'] == null
        ? null
        : json['receipt_warehouse_id'] as int,
    garmentStyleId: json['garment_style_id'] == null
        ? null
        : json['garment_style_id'] as int,
    garmentColor: json['garment_color'] == null
        ? null
        : json['garment_color'] as String,
    colorCode: json['color_code'] == null ? null : json['color_code'] as String,
    quantity: json['quantity'] as String,
    unitPrice: json['unit_price'] as String,
  );

  Map<String, dynamic> toJson() => {
    'notes': notes,
    if (item != null) 'item': item,
    if (unit != null) 'unit': unit,
    if (materialId != null) 'material_id': materialId,
    'production_order_id': productionOrderId,
    'receipt_warehouse_id': receiptWarehouseId,
    'garment_style_id': garmentStyleId,
    if (garmentColor != null) 'garment_color': garmentColor,
    if (colorCode != null) 'color_code': colorCode,
    'quantity': quantity,
    'unit_price': unitPrice,
  };
}

class SupplierRead {
  const SupplierRead({
    required this.id,
    required this.code,
    required this.name,
    this.contact,
    this.phone,
    this.wechat,
    this.remark,
    this.supplyTypes,
    this.active,
  });

  final int id;
  final String code;
  final String name;
  final String? contact;
  final String? phone;
  final String? wechat;
  final String? remark;
  final List<String>? supplyTypes;
  final bool? active;

  factory SupplierRead.fromJson(Map<String, dynamic> json) => SupplierRead(
    id: json['id'] as int,
    code: json['code'] as String,
    name: json['name'] as String,
    contact: json['contact'] == null ? null : json['contact'] as String,
    phone: json['phone'] == null ? null : json['phone'] as String,
    wechat: json['wechat'] == null ? null : json['wechat'] as String,
    remark: json['remark'] == null ? null : json['remark'] as String,
    supplyTypes: json['supply_types'] == null
        ? null
        : (json['supply_types'] as List<dynamic>)
              .map((item) => item as String)
              .toList(growable: false),
    active: json['active'] == null ? null : json['active'] as bool,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'contact': contact,
    'phone': phone,
    'wechat': wechat,
    'remark': remark,
    'supply_types': supplyTypes,
    'active': active,
  };
}

class SupplierWrite {
  const SupplierWrite({
    required this.requestKey,
    this.contact,
    this.phone,
    this.wechat,
    this.remark,
    this.supplyTypes,
    this.code,
    required this.name,
  });

  final String requestKey;
  final String? contact;
  final String? phone;
  final String? wechat;
  final String? remark;
  final List<String>? supplyTypes;
  final String? code;
  final String name;

  factory SupplierWrite.fromJson(Map<String, dynamic> json) => SupplierWrite(
    requestKey: json['request_key'] as String,
    contact: json['contact'] == null ? null : json['contact'] as String,
    phone: json['phone'] == null ? null : json['phone'] as String,
    wechat: json['wechat'] == null ? null : json['wechat'] as String,
    remark: json['remark'] == null ? null : json['remark'] as String,
    supplyTypes: json['supply_types'] == null
        ? null
        : (json['supply_types'] as List<dynamic>)
              .map((item) => item as String)
              .toList(growable: false),
    code: json['code'] == null ? null : json['code'] as String,
    name: json['name'] as String,
  );

  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    if (contact != null) 'contact': contact,
    if (phone != null) 'phone': phone,
    if (wechat != null) 'wechat': wechat,
    if (remark != null) 'remark': remark,
    if (supplyTypes != null) 'supply_types': supplyTypes,
    if (code != null) 'code': code,
    'name': name,
  };
}

class StoreRead {
  const StoreRead({
    required this.id,
    required this.code,
    required this.name,
    this.active,
  });

  final int id;
  final String code;
  final String name;
  final bool? active;

  factory StoreRead.fromJson(Map<String, dynamic> json) => StoreRead(
    id: json['id'] as int,
    code: json['code'] as String,
    name: json['name'] as String,
    active: json['active'] == null ? null : json['active'] as bool,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'active': active,
  };
}

class CatalogMaterial {
  const CatalogMaterial({
    required this.id,
    required this.code,
    required this.name,
    required this.materialType,
    this.specification,
    required this.baseUnit,
    required this.yarnCount,
    required this.hasImage,
    required this.supplierName,
    this.active,
  });

  final int id;
  final String code;
  final String name;
  final String materialType;
  final String? specification;
  final String baseUnit;
  final String yarnCount;
  final bool hasImage;
  final String supplierName;
  final bool? active;

  factory CatalogMaterial.fromJson(Map<String, dynamic> json) =>
      CatalogMaterial(
        id: json['id'] as int,
        code: json['code'] as String,
        name: json['name'] as String,
        materialType: json['material_type'] as String,
        specification: json['specification'] == null
            ? null
            : json['specification'] as String,
        baseUnit: json['base_unit'] as String,
        yarnCount: json['yarn_count'] as String,
        hasImage: json['has_image'] as bool,
        supplierName: json['supplier_name'] as String,
        active: json['active'] == null ? null : json['active'] as bool,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'material_type': materialType,
    'specification': specification,
    'base_unit': baseUnit,
    'yarn_count': yarnCount,
    'has_image': hasImage,
    'supplier_name': supplierName,
    'active': active,
  };
}

class MaterialDetail {
  const MaterialDetail({
    required this.id,
    required this.code,
    required this.name,
    required this.materialType,
    this.specification,
    required this.baseUnit,
    required this.yarnCount,
    required this.hasImage,
    required this.supplierName,
    this.active,
    required this.profile,
    this.supplierId,
    required this.supplierCode,
    required this.editVersion,
    required this.colorVersion,
    required this.canEditColors,
    this.yarnReports,
  });

  final int id;
  final String code;
  final String name;
  final String materialType;
  final String? specification;
  final String baseUnit;
  final String yarnCount;
  final bool hasImage;
  final String supplierName;
  final bool? active;
  final MaterialProfileRead profile;
  final int? supplierId;
  final String supplierCode;
  final String editVersion;
  final String colorVersion;
  final bool canEditColors;
  final List<YarnReportRead>? yarnReports;

  factory MaterialDetail.fromJson(Map<String, dynamic> json) => MaterialDetail(
    id: json['id'] as int,
    code: json['code'] as String,
    name: json['name'] as String,
    materialType: json['material_type'] as String,
    specification: json['specification'] == null
        ? null
        : json['specification'] as String,
    baseUnit: json['base_unit'] as String,
    yarnCount: json['yarn_count'] as String,
    hasImage: json['has_image'] as bool,
    supplierName: json['supplier_name'] as String,
    active: json['active'] == null ? null : json['active'] as bool,
    profile: MaterialProfileRead.fromJson(
      json['profile'] as Map<String, dynamic>,
    ),
    supplierId: json['supplier_id'] == null ? null : json['supplier_id'] as int,
    supplierCode: json['supplier_code'] as String,
    editVersion: json['edit_version'] as String,
    colorVersion: json['color_version'] as String,
    canEditColors: json['can_edit_colors'] as bool,
    yarnReports: json['yarn_reports'] == null
        ? null
        : (json['yarn_reports'] as List<dynamic>)
              .map(
                (item) => YarnReportRead.fromJson(item as Map<String, dynamic>),
              )
              .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'material_type': materialType,
    'specification': specification,
    'base_unit': baseUnit,
    'yarn_count': yarnCount,
    'has_image': hasImage,
    'supplier_name': supplierName,
    'active': active,
    'profile': profile.toJson(),
    'supplier_id': supplierId,
    'supplier_code': supplierCode,
    'edit_version': editVersion,
    'color_version': colorVersion,
    'can_edit_colors': canEditColors,
    'yarn_reports': yarnReports?.map((item) => item.toJson()).toList(),
  };
}

class MaterialProfileRead {
  const MaterialProfileRead({
    this.taxIncluded,
    this.supplierItemCode,
    this.categoryId,
    this.composition,
    this.yarnCountId,
    this.yarnCount,
    this.weight,
    this.horizontalShrinkage,
    this.verticalShrinkage,
    this.shrinkageRate,
    this.remark,
    this.pricingMode,
    this.sharedPrice,
    this.category,
    this.colors,
    this.specifications,
  });

  final bool? taxIncluded;
  final String? supplierItemCode;
  final int? categoryId;
  final String? composition;
  final int? yarnCountId;
  final String? yarnCount;
  final String? weight;
  final String? horizontalShrinkage;
  final String? verticalShrinkage;
  final String? shrinkageRate;
  final String? remark;
  final String? pricingMode;
  final String? sharedPrice;
  final String? category;
  final List<MaterialColorRead>? colors;
  final List<MaterialSpec>? specifications;

  factory MaterialProfileRead.fromJson(
    Map<String, dynamic> json,
  ) => MaterialProfileRead(
    taxIncluded: json['tax_included'] == null
        ? null
        : json['tax_included'] as bool,
    supplierItemCode: json['supplier_item_code'] == null
        ? null
        : json['supplier_item_code'] as String,
    categoryId: json['category_id'] == null ? null : json['category_id'] as int,
    composition: json['composition'] == null
        ? null
        : json['composition'] as String,
    yarnCountId: json['yarn_count_id'] == null
        ? null
        : json['yarn_count_id'] as int,
    yarnCount: json['yarn_count'] == null ? null : json['yarn_count'] as String,
    weight: json['weight'] == null ? null : json['weight'] as String,
    horizontalShrinkage: json['horizontal_shrinkage'] == null
        ? null
        : json['horizontal_shrinkage'] as String,
    verticalShrinkage: json['vertical_shrinkage'] == null
        ? null
        : json['vertical_shrinkage'] as String,
    shrinkageRate: json['shrinkage_rate'] == null
        ? null
        : json['shrinkage_rate'] as String,
    remark: json['remark'] == null ? null : json['remark'] as String,
    pricingMode: json['pricing_mode'] == null
        ? null
        : json['pricing_mode'] as String,
    sharedPrice: json['shared_price'] == null
        ? null
        : json['shared_price'] as String,
    category: json['category'] == null ? null : json['category'] as String,
    colors: json['colors'] == null
        ? null
        : (json['colors'] as List<dynamic>)
              .map(
                (item) =>
                    MaterialColorRead.fromJson(item as Map<String, dynamic>),
              )
              .toList(growable: false),
    specifications: json['specifications'] == null
        ? null
        : (json['specifications'] as List<dynamic>)
              .map(
                (item) => MaterialSpec.fromJson(item as Map<String, dynamic>),
              )
              .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    'tax_included': taxIncluded,
    'supplier_item_code': supplierItemCode,
    'category_id': categoryId,
    'composition': composition,
    'yarn_count_id': yarnCountId,
    'yarn_count': yarnCount,
    'weight': weight,
    'horizontal_shrinkage': horizontalShrinkage,
    'vertical_shrinkage': verticalShrinkage,
    'shrinkage_rate': shrinkageRate,
    'remark': remark,
    'pricing_mode': pricingMode,
    'shared_price': sharedPrice,
    'category': category,
    'colors': colors?.map((item) => item.toJson()).toList(),
    'specifications': specifications?.map((item) => item.toJson()).toList(),
  };
}

class MaterialColorRead {
  const MaterialColorRead({
    this.colorId,
    this.code,
    this.hex,
    this.cardId,
    required this.name,
    this.price,
    this.smallOrderPrice,
    this.cardActive,
    this.cardSupplierId,
    this.cardName,
    this.imageId,
  });

  final int? colorId;
  final String? code;
  final String? hex;
  final int? cardId;
  final String name;
  final String? price;
  final String? smallOrderPrice;
  final bool? cardActive;
  final int? cardSupplierId;
  final String? cardName;
  final String? imageId;

  factory MaterialColorRead.fromJson(Map<String, dynamic> json) =>
      MaterialColorRead(
        colorId: json['color_id'] == null ? null : json['color_id'] as int,
        code: json['code'] == null ? null : json['code'] as String,
        hex: json['hex'] == null ? null : json['hex'] as String,
        cardId: json['card_id'] == null ? null : json['card_id'] as int,
        name: json['name'] as String,
        price: json['price'] == null ? null : json['price'] as String,
        smallOrderPrice: json['small_order_price'] == null
            ? null
            : json['small_order_price'] as String,
        cardActive: json['card_active'] == null
            ? null
            : json['card_active'] as bool,
        cardSupplierId: json['card_supplier_id'] == null
            ? null
            : json['card_supplier_id'] as int,
        cardName: json['card_name'] == null
            ? null
            : json['card_name'] as String,
        imageId: json['image_id'] == null ? null : json['image_id'] as String,
      );

  Map<String, dynamic> toJson() => {
    'color_id': colorId,
    'code': code,
    'hex': hex,
    'card_id': cardId,
    'name': name,
    'price': price,
    'small_order_price': smallOrderPrice,
    'card_active': cardActive,
    'card_supplier_id': cardSupplierId,
    'card_name': cardName,
    'image_id': imageId,
  };
}

class MaterialSpec {
  const MaterialSpec({required this.name, this.price});

  final String name;
  final String? price;

  factory MaterialSpec.fromJson(Map<String, dynamic> json) => MaterialSpec(
    name: json['name'] as String,
    price: json['price'] == null ? null : json['price'] as String,
  );

  Map<String, dynamic> toJson() => {'name': name, 'price': price};
}

class SalesReturnRead {
  const SalesReturnRead({
    this.canEditNotes,
    this.isModified,
    this.shareConfirmedAt,
    required this.id,
    required this.code,
    required this.customerId,
    required this.customerName,
    this.customerCode,
    required this.warehouseName,
    required this.postedByName,
    required this.postedAt,
    this.returnType,
    required this.amount,
    this.notes,
    required this.lines,
    this.quantity,
  });

  final bool? canEditNotes;
  final bool? isModified;
  final String? shareConfirmedAt;
  final int id;
  final String code;
  final int customerId;
  final String customerName;
  final String? customerCode;
  final String warehouseName;
  final String postedByName;
  final String postedAt;
  final ReturnType? returnType;
  final String amount;
  final String? notes;
  final List<SalesReturnLineRead> lines;
  final int? quantity;

  factory SalesReturnRead.fromJson(Map<String, dynamic> json) =>
      SalesReturnRead(
        canEditNotes: json['can_edit_notes'] == null
            ? null
            : json['can_edit_notes'] as bool,
        isModified: json['is_modified'] == null
            ? null
            : json['is_modified'] as bool,
        shareConfirmedAt: json['share_confirmed_at'] == null
            ? null
            : json['share_confirmed_at'] as String,
        id: json['id'] as int,
        code: json['code'] as String,
        customerId: json['customer_id'] as int,
        customerName: json['customer_name'] as String,
        customerCode: json['customer_code'] == null
            ? null
            : json['customer_code'] as String,
        warehouseName: json['warehouse_name'] as String,
        postedByName: json['posted_by_name'] as String,
        postedAt: json['posted_at'] as String,
        returnType: json['return_type'] == null
            ? null
            : ReturnType.fromCode(json['return_type'] as String?),
        amount: json['amount'] as String,
        notes: json['notes'] == null ? null : json['notes'] as String,
        lines: (json['lines'] as List<dynamic>)
            .map(
              (item) =>
                  SalesReturnLineRead.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
        quantity: json['quantity'] == null ? null : json['quantity'] as int,
      );

  Map<String, dynamic> toJson() => {
    'can_edit_notes': canEditNotes,
    'is_modified': isModified,
    'share_confirmed_at': shareConfirmedAt,
    'id': id,
    'code': code,
    'customer_id': customerId,
    'customer_name': customerName,
    'customer_code': customerCode,
    'warehouse_name': warehouseName,
    'posted_by_name': postedByName,
    'posted_at': postedAt,
    'return_type': returnType?.code,
    'amount': amount,
    'notes': notes,
    'lines': lines.map((item) => item.toJson()).toList(),
    'quantity': quantity,
  };
}

class SalesReturnWrite {
  const SalesReturnWrite({
    required this.requestKey,
    this.returnType,
    required this.customerId,
    required this.warehouseId,
    this.notes,
    required this.lines,
  });

  final String requestKey;
  final ReturnType? returnType;
  final int customerId;
  final int warehouseId;
  final String? notes;
  final List<OrderItemWrite> lines;

  factory SalesReturnWrite.fromJson(Map<String, dynamic> json) =>
      SalesReturnWrite(
        requestKey: json['request_key'] as String,
        returnType: json['return_type'] == null
            ? null
            : ReturnType.fromCode(json['return_type'] as String?),
        customerId: json['customer_id'] as int,
        warehouseId: json['warehouse_id'] as int,
        notes: json['notes'] == null ? null : json['notes'] as String,
        lines: (json['lines'] as List<dynamic>)
            .map(
              (item) => OrderItemWrite.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    if (returnType?.code != null) 'return_type': returnType?.code,
    'customer_id': customerId,
    'warehouse_id': warehouseId,
    'notes': notes,
    'lines': lines.map((item) => item.toJson()).toList(),
  };
}

class SalesReturnLineRead {
  const SalesReturnLineRead({
    this.skuId,
    this.styleId,
    this.styleCode,
    required this.styleName,
    this.color,
    this.size,
    required this.unitPrice,
    required this.quantity,
    this.notes,
  });

  final int? skuId;
  final int? styleId;
  final String? styleCode;
  final String styleName;
  final String? color;
  final String? size;
  final String unitPrice;
  final int quantity;
  final String? notes;

  factory SalesReturnLineRead.fromJson(Map<String, dynamic> json) =>
      SalesReturnLineRead(
        skuId: json['sku_id'] == null ? null : json['sku_id'] as int,
        styleId: json['style_id'] == null ? null : json['style_id'] as int,
        styleCode: json['style_code'] == null
            ? null
            : json['style_code'] as String,
        styleName: json['style_name'] as String,
        color: json['color'] == null ? null : json['color'] as String,
        size: json['size'] == null ? null : json['size'] as String,
        unitPrice: json['unit_price'] as String,
        quantity: json['quantity'] as int,
        notes: json['notes'] == null ? null : json['notes'] as String,
      );

  Map<String, dynamic> toJson() => {
    'sku_id': skuId,
    'style_id': styleId,
    'style_code': styleCode,
    'style_name': styleName,
    'color': color,
    'size': size,
    'unit_price': unitPrice,
    'quantity': quantity,
    'notes': notes,
  };
}

class ReturnWrite {
  const ReturnWrite({
    required this.requestKey,
    this.notes,
    this.lineNotes,
    required this.shipmentLineId,
    required this.quantity,
    required this.reason,
  });

  final String requestKey;
  final String? notes;
  final String? lineNotes;
  final int shipmentLineId;
  final int quantity;
  final String reason;

  factory ReturnWrite.fromJson(Map<String, dynamic> json) => ReturnWrite(
    requestKey: json['request_key'] as String,
    notes: json['notes'] == null ? null : json['notes'] as String,
    lineNotes: json['line_notes'] == null ? null : json['line_notes'] as String,
    shipmentLineId: json['shipment_line_id'] as int,
    quantity: json['quantity'] as int,
    reason: json['reason'] as String,
  );

  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    'notes': notes,
    'line_notes': lineNotes,
    'shipment_line_id': shipmentLineId,
    'quantity': quantity,
    'reason': reason,
  };
}

class ProgressWrite {
  const ProgressWrite({
    required this.requestKey,
    this.notes,
    this.lineNotes,
    required this.orderLineId,
    required this.note,
  });

  final String requestKey;
  final String? notes;
  final String? lineNotes;
  final int orderLineId;
  final String note;

  factory ProgressWrite.fromJson(Map<String, dynamic> json) => ProgressWrite(
    requestKey: json['request_key'] as String,
    notes: json['notes'] == null ? null : json['notes'] as String,
    lineNotes: json['line_notes'] == null ? null : json['line_notes'] as String,
    orderLineId: json['order_line_id'] as int,
    note: json['note'] as String,
  );

  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    'notes': notes,
    'line_notes': lineNotes,
    'order_line_id': orderLineId,
    'note': note,
  };
}

class ReceiptRead implements LifecycleDocument {
  const ReceiptRead({
    this.canEditNotes,
    this.revision,
    this.isVoid,
    this.isModified,
    this.isExecuted,
    this.canEdit,
    this.canVoid,
    this.canCopy,
    this.shareConfirmedAt,
    this.businessDate,
    required this.id,
    required this.code,
    this.warehouseId,
    required this.warehouseName,
    required this.sourceRef,
    this.supplierId,
    this.supplierCode,
    this.supplierName,
    this.paidAmount,
    this.outstandingAmount,
    required this.receivedAt,
    required this.lines,
    this.quantity,
    this.totalAmount,
    this.notes,
    this.operatorName,
    this.isProductionReceipt,
  });

  @override
  final bool? canEditNotes;
  @override
  final int? revision;
  @override
  final bool? isVoid;
  @override
  final bool? isModified;
  final bool? isExecuted;
  @override
  final bool? canEdit;
  @override
  final bool? canVoid;
  @override
  final bool? canCopy;
  @override
  final String? shareConfirmedAt;
  final String? businessDate;
  @override
  final int id;
  @override
  final String code;
  final int? warehouseId;
  final String warehouseName;
  final String sourceRef;
  final int? supplierId;
  final String? supplierCode;
  final String? supplierName;
  final String? paidAmount;
  final String? outstandingAmount;
  final String receivedAt;
  final List<ReceiptLineRead> lines;
  final int? quantity;
  final String? totalAmount;
  @override
  final String? notes;
  final String? operatorName;
  final bool? isProductionReceipt;

  factory ReceiptRead.fromJson(Map<String, dynamic> json) => ReceiptRead(
    canEditNotes: json['can_edit_notes'] == null
        ? null
        : json['can_edit_notes'] as bool,
    revision: json['revision'] == null ? null : json['revision'] as int,
    isVoid: json['is_void'] == null ? null : json['is_void'] as bool,
    isModified: json['is_modified'] == null
        ? null
        : json['is_modified'] as bool,
    isExecuted: json['is_executed'] == null
        ? null
        : json['is_executed'] as bool,
    canEdit: json['can_edit'] == null ? null : json['can_edit'] as bool,
    canVoid: json['can_void'] == null ? null : json['can_void'] as bool,
    canCopy: json['can_copy'] == null ? null : json['can_copy'] as bool,
    shareConfirmedAt: json['share_confirmed_at'] == null
        ? null
        : json['share_confirmed_at'] as String,
    businessDate: json['business_date'] == null
        ? null
        : json['business_date'] as String,
    id: json['id'] as int,
    code: json['code'] as String,
    warehouseId: json['warehouse_id'] == null
        ? null
        : json['warehouse_id'] as int,
    warehouseName: json['warehouse_name'] as String,
    sourceRef: json['source_ref'] as String,
    supplierId: json['supplier_id'] == null ? null : json['supplier_id'] as int,
    supplierCode: json['supplier_code'] == null
        ? null
        : json['supplier_code'] as String,
    supplierName: json['supplier_name'] == null
        ? null
        : json['supplier_name'] as String,
    paidAmount: json['paid_amount'] == null
        ? null
        : json['paid_amount'] as String,
    outstandingAmount: json['outstanding_amount'] == null
        ? null
        : json['outstanding_amount'] as String,
    receivedAt: json['received_at'] as String,
    lines: (json['lines'] as List<dynamic>)
        .map((item) => ReceiptLineRead.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
    quantity: json['quantity'] == null ? null : json['quantity'] as int,
    totalAmount: json['total_amount'] == null
        ? null
        : json['total_amount'] as String,
    notes: json['notes'] == null ? null : json['notes'] as String,
    operatorName: json['operator_name'] == null
        ? null
        : json['operator_name'] as String,
    isProductionReceipt: json['is_production_receipt'] == null
        ? null
        : json['is_production_receipt'] as bool,
  );

  Map<String, dynamic> toJson() => {
    'can_edit_notes': canEditNotes,
    'revision': revision,
    'is_void': isVoid,
    'is_modified': isModified,
    'is_executed': isExecuted,
    'can_edit': canEdit,
    'can_void': canVoid,
    'can_copy': canCopy,
    'share_confirmed_at': shareConfirmedAt,
    'business_date': businessDate,
    'id': id,
    'code': code,
    'warehouse_id': warehouseId,
    'warehouse_name': warehouseName,
    'source_ref': sourceRef,
    'supplier_id': supplierId,
    'supplier_code': supplierCode,
    'supplier_name': supplierName,
    'paid_amount': paidAmount,
    'outstanding_amount': outstandingAmount,
    'received_at': receivedAt,
    'lines': lines.map((item) => item.toJson()).toList(),
    'quantity': quantity,
    'total_amount': totalAmount,
    'notes': notes,
    'operator_name': operatorName,
    'is_production_receipt': isProductionReceipt,
  };
}

class ReceiptLineRead {
  const ReceiptLineRead({
    required this.id,
    this.skuId,
    this.styleId,
    required this.styleCode,
    required this.styleName,
    required this.color,
    required this.size,
    required this.quantity,
    this.unitPrice,
    this.lineAmount,
    this.notes,
    this.processReceiptId,
    this.processReceiptCode,
    this.productionOrderId,
    this.productionOrderCode,
    this.productionLineId,
    this.dispatchCode,
  });

  final int id;
  final int? skuId;
  final int? styleId;
  final String styleCode;
  final String styleName;
  final String color;
  final String size;
  final int quantity;
  final String? unitPrice;
  final String? lineAmount;
  final String? notes;
  final int? processReceiptId;
  final String? processReceiptCode;
  final int? productionOrderId;
  final String? productionOrderCode;
  final int? productionLineId;
  final String? dispatchCode;

  factory ReceiptLineRead.fromJson(Map<String, dynamic> json) =>
      ReceiptLineRead(
        id: json['id'] as int,
        skuId: json['sku_id'] == null ? null : json['sku_id'] as int,
        styleId: json['style_id'] == null ? null : json['style_id'] as int,
        styleCode: json['style_code'] as String,
        styleName: json['style_name'] as String,
        color: json['color'] as String,
        size: json['size'] as String,
        quantity: json['quantity'] as int,
        unitPrice: json['unit_price'] == null
            ? null
            : json['unit_price'] as String,
        lineAmount: json['line_amount'] == null
            ? null
            : json['line_amount'] as String,
        notes: json['notes'] == null ? null : json['notes'] as String,
        processReceiptId: json['process_receipt_id'] == null
            ? null
            : json['process_receipt_id'] as int,
        processReceiptCode: json['process_receipt_code'] == null
            ? null
            : json['process_receipt_code'] as String,
        productionOrderId: json['production_order_id'] == null
            ? null
            : json['production_order_id'] as int,
        productionOrderCode: json['production_order_code'] == null
            ? null
            : json['production_order_code'] as String,
        productionLineId: json['production_line_id'] == null
            ? null
            : json['production_line_id'] as int,
        dispatchCode: json['dispatch_code'] == null
            ? null
            : json['dispatch_code'] as String,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'sku_id': skuId,
    'style_id': styleId,
    'style_code': styleCode,
    'style_name': styleName,
    'color': color,
    'size': size,
    'quantity': quantity,
    'unit_price': unitPrice,
    'line_amount': lineAmount,
    'notes': notes,
    'process_receipt_id': processReceiptId,
    'process_receipt_code': processReceiptCode,
    'production_order_id': productionOrderId,
    'production_order_code': productionOrderCode,
    'production_line_id': productionLineId,
    'dispatch_code': dispatchCode,
  };
}

class ReceiptWrite {
  const ReceiptWrite({
    this.businessDate,
    this.notes,
    required this.warehouseId,
    this.supplierId,
    required this.sourceRef,
    required this.lines,
    required this.requestKey,
    this.paidAmount,
    this.paymentMethod,
  });

  final String? businessDate;
  final String? notes;
  final int warehouseId;
  final int? supplierId;
  final String sourceRef;
  final List<ReceiptLineWrite> lines;
  final String requestKey;
  final String? paidAmount;
  final String? paymentMethod;

  factory ReceiptWrite.fromJson(Map<String, dynamic> json) => ReceiptWrite(
    businessDate: json['business_date'] == null
        ? null
        : json['business_date'] as String,
    notes: json['notes'] == null ? null : json['notes'] as String,
    warehouseId: json['warehouse_id'] as int,
    supplierId: json['supplier_id'] == null ? null : json['supplier_id'] as int,
    sourceRef: json['source_ref'] as String,
    lines: (json['lines'] as List<dynamic>)
        .map((item) => ReceiptLineWrite.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
    requestKey: json['request_key'] as String,
    paidAmount: json['paid_amount'] == null
        ? null
        : json['paid_amount'] as String,
    paymentMethod: json['payment_method'] == null
        ? null
        : json['payment_method'] as String,
  );

  Map<String, dynamic> toJson() => {
    'business_date': businessDate,
    'notes': notes,
    'warehouse_id': warehouseId,
    if (supplierId != null) 'supplier_id': supplierId,
    'source_ref': sourceRef,
    'lines': lines.map((item) => item.toJson()).toList(),
    'request_key': requestKey,
    if (paidAmount != null) 'paid_amount': paidAmount,
    if (paymentMethod != null) 'payment_method': paymentMethod,
  };
}

class ReceiptLineWrite {
  const ReceiptLineWrite({
    this.notes,
    required this.skuId,
    required this.quantity,
    this.unitPrice,
  });

  final String? notes;
  final int skuId;
  final int quantity;
  final String? unitPrice;

  factory ReceiptLineWrite.fromJson(Map<String, dynamic> json) =>
      ReceiptLineWrite(
        notes: json['notes'] == null ? null : json['notes'] as String,
        skuId: json['sku_id'] as int,
        quantity: json['quantity'] as int,
        unitPrice: json['unit_price'] == null
            ? null
            : json['unit_price'] as String,
      );

  Map<String, dynamic> toJson() => {
    'notes': notes,
    'sku_id': skuId,
    'quantity': quantity,
    'unit_price': unitPrice,
  };
}

class GarmentPayableCapabilities {
  const GarmentPayableCapabilities({
    required this.canView,
    required this.canPay,
    required this.canReverse,
  });

  final bool canView;
  final bool canPay;
  final bool canReverse;

  factory GarmentPayableCapabilities.fromJson(Map<String, dynamic> json) =>
      GarmentPayableCapabilities(
        canView: json['can_view'] as bool,
        canPay: json['can_pay'] as bool,
        canReverse: json['can_reverse'] as bool,
      );

  Map<String, dynamic> toJson() => {
    'can_view': canView,
    'can_pay': canPay,
    'can_reverse': canReverse,
  };
}

class SupplierBalanceRead {
  const SupplierBalanceRead({
    required this.supplierId,
    required this.supplierCode,
    required this.supplierName,
    required this.totalAmount,
    required this.paidAmount,
    required this.outstandingAmount,
    required this.receiptCount,
  });

  final int supplierId;
  final String supplierCode;
  final String supplierName;
  final String totalAmount;
  final String paidAmount;
  final String outstandingAmount;
  final int receiptCount;

  factory SupplierBalanceRead.fromJson(Map<String, dynamic> json) =>
      SupplierBalanceRead(
        supplierId: json['supplier_id'] as int,
        supplierCode: json['supplier_code'] as String,
        supplierName: json['supplier_name'] as String,
        totalAmount: json['total_amount'] as String,
        paidAmount: json['paid_amount'] as String,
        outstandingAmount: json['outstanding_amount'] as String,
        receiptCount: json['receipt_count'] as int,
      );

  Map<String, dynamic> toJson() => {
    'supplier_id': supplierId,
    'supplier_code': supplierCode,
    'supplier_name': supplierName,
    'total_amount': totalAmount,
    'paid_amount': paidAmount,
    'outstanding_amount': outstandingAmount,
    'receipt_count': receiptCount,
  };
}

class PaginatedSupplierBalanceReadList {
  const PaginatedSupplierBalanceReadList({
    required this.count,
    this.next,
    this.previous,
    required this.results,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<SupplierBalanceRead> results;

  factory PaginatedSupplierBalanceReadList.fromJson(
    Map<String, dynamic> json,
  ) => PaginatedSupplierBalanceReadList(
    count: json['count'] as int,
    next: json['next'] == null ? null : json['next'] as String,
    previous: json['previous'] == null ? null : json['previous'] as String,
    results: (json['results'] as List<dynamic>)
        .map(
          (item) => SupplierBalanceRead.fromJson(item as Map<String, dynamic>),
        )
        .toList(growable: false),
  );

  Map<String, dynamic> toJson() => {
    'count': count,
    'next': next,
    'previous': previous,
    'results': results.map((item) => item.toJson()).toList(),
  };
}

class GarmentPayableRead {
  const GarmentPayableRead({
    required this.id,
    required this.code,
    required this.supplierId,
    required this.supplierCode,
    required this.supplierName,
    required this.businessDate,
    required this.sourceRef,
    required this.totalAmount,
    required this.paidAmount,
    required this.outstandingAmount,
    required this.revision,
    required this.isVoid,
  });

  final int id;
  final String code;
  final int supplierId;
  final String supplierCode;
  final String supplierName;
  final String businessDate;
  final String sourceRef;
  final String totalAmount;
  final String paidAmount;
  final String outstandingAmount;
  final int revision;
  final bool isVoid;

  factory GarmentPayableRead.fromJson(Map<String, dynamic> json) =>
      GarmentPayableRead(
        id: json['id'] as int,
        code: json['code'] as String,
        supplierId: json['supplier_id'] as int,
        supplierCode: json['supplier_code'] as String,
        supplierName: json['supplier_name'] as String,
        businessDate: json['business_date'] as String,
        sourceRef: json['source_ref'] as String,
        totalAmount: json['total_amount'] as String,
        paidAmount: json['paid_amount'] as String,
        outstandingAmount: json['outstanding_amount'] as String,
        revision: json['revision'] as int,
        isVoid: json['is_void'] as bool,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'supplier_id': supplierId,
    'supplier_code': supplierCode,
    'supplier_name': supplierName,
    'business_date': businessDate,
    'source_ref': sourceRef,
    'total_amount': totalAmount,
    'paid_amount': paidAmount,
    'outstanding_amount': outstandingAmount,
    'revision': revision,
    'is_void': isVoid,
  };
}

class PaginatedGarmentPayableReadList {
  const PaginatedGarmentPayableReadList({
    required this.count,
    this.next,
    this.previous,
    required this.results,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<GarmentPayableRead> results;

  factory PaginatedGarmentPayableReadList.fromJson(Map<String, dynamic> json) =>
      PaginatedGarmentPayableReadList(
        count: json['count'] as int,
        next: json['next'] == null ? null : json['next'] as String,
        previous: json['previous'] == null ? null : json['previous'] as String,
        results: (json['results'] as List<dynamic>)
            .map(
              (item) =>
                  GarmentPayableRead.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'count': count,
    'next': next,
    'previous': previous,
    'results': results.map((item) => item.toJson()).toList(),
  };
}

class GarmentPayableDetail {
  const GarmentPayableDetail({
    required this.id,
    required this.code,
    required this.supplierId,
    required this.supplierCode,
    required this.supplierName,
    required this.businessDate,
    required this.sourceRef,
    required this.totalAmount,
    required this.paidAmount,
    required this.outstandingAmount,
    required this.revision,
    required this.isVoid,
    required this.canPay,
    required this.canReverse,
    required this.payments,
  });

  final int id;
  final String code;
  final int supplierId;
  final String supplierCode;
  final String supplierName;
  final String businessDate;
  final String sourceRef;
  final String totalAmount;
  final String paidAmount;
  final String outstandingAmount;
  final int revision;
  final bool isVoid;
  final bool canPay;
  final bool canReverse;
  final List<GarmentPaymentRead> payments;

  factory GarmentPayableDetail.fromJson(Map<String, dynamic> json) =>
      GarmentPayableDetail(
        id: json['id'] as int,
        code: json['code'] as String,
        supplierId: json['supplier_id'] as int,
        supplierCode: json['supplier_code'] as String,
        supplierName: json['supplier_name'] as String,
        businessDate: json['business_date'] as String,
        sourceRef: json['source_ref'] as String,
        totalAmount: json['total_amount'] as String,
        paidAmount: json['paid_amount'] as String,
        outstandingAmount: json['outstanding_amount'] as String,
        revision: json['revision'] as int,
        isVoid: json['is_void'] as bool,
        canPay: json['can_pay'] as bool,
        canReverse: json['can_reverse'] as bool,
        payments: (json['payments'] as List<dynamic>)
            .map(
              (item) =>
                  GarmentPaymentRead.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'supplier_id': supplierId,
    'supplier_code': supplierCode,
    'supplier_name': supplierName,
    'business_date': businessDate,
    'source_ref': sourceRef,
    'total_amount': totalAmount,
    'paid_amount': paidAmount,
    'outstanding_amount': outstandingAmount,
    'revision': revision,
    'is_void': isVoid,
    'can_pay': canPay,
    'can_reverse': canReverse,
    'payments': payments.map((item) => item.toJson()).toList(),
  };
}

class GarmentPaymentRead {
  const GarmentPaymentRead({
    required this.id,
    required this.code,
    required this.supplierId,
    required this.supplierCode,
    required this.supplierName,
    required this.revision,
    required this.amount,
    required this.paymentDate,
    required this.paymentMethod,
    required this.notes,
    required this.recordedByName,
    required this.recordedAt,
    required this.isReversed,
    required this.reversalReason,
    this.reversedAt,
    required this.reversedByName,
  });

  final int id;
  final String code;
  final int supplierId;
  final String supplierCode;
  final String supplierName;
  final int revision;
  final String amount;
  final String paymentDate;
  final String paymentMethod;
  final String notes;
  final String recordedByName;
  final String recordedAt;
  final bool isReversed;
  final String reversalReason;
  final String? reversedAt;
  final String reversedByName;

  factory GarmentPaymentRead.fromJson(Map<String, dynamic> json) =>
      GarmentPaymentRead(
        id: json['id'] as int,
        code: json['code'] as String,
        supplierId: json['supplier_id'] as int,
        supplierCode: json['supplier_code'] as String,
        supplierName: json['supplier_name'] as String,
        revision: json['revision'] as int,
        amount: json['amount'] as String,
        paymentDate: json['payment_date'] as String,
        paymentMethod: json['payment_method'] as String,
        notes: json['notes'] as String,
        recordedByName: json['recorded_by_name'] as String,
        recordedAt: json['recorded_at'] as String,
        isReversed: json['is_reversed'] as bool,
        reversalReason: json['reversal_reason'] as String,
        reversedAt: json['reversed_at'] == null
            ? null
            : json['reversed_at'] as String,
        reversedByName: json['reversed_by_name'] as String,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'supplier_id': supplierId,
    'supplier_code': supplierCode,
    'supplier_name': supplierName,
    'revision': revision,
    'amount': amount,
    'payment_date': paymentDate,
    'payment_method': paymentMethod,
    'notes': notes,
    'recorded_by_name': recordedByName,
    'recorded_at': recordedAt,
    'is_reversed': isReversed,
    'reversal_reason': reversalReason,
    'reversed_at': reversedAt,
    'reversed_by_name': reversedByName,
  };
}

class GarmentPaymentWrite {
  const GarmentPaymentWrite({
    required this.requestKey,
    required this.supplierId,
    required this.revision,
    required this.amount,
    required this.paymentDate,
    required this.paymentMethod,
    this.notes,
  });

  final String requestKey;
  final int supplierId;
  final int revision;
  final String amount;
  final String paymentDate;
  final String paymentMethod;
  final String? notes;

  factory GarmentPaymentWrite.fromJson(Map<String, dynamic> json) =>
      GarmentPaymentWrite(
        requestKey: json['request_key'] as String,
        supplierId: json['supplier_id'] as int,
        revision: json['revision'] as int,
        amount: json['amount'] as String,
        paymentDate: json['payment_date'] as String,
        paymentMethod: json['payment_method'] as String,
        notes: json['notes'] == null ? null : json['notes'] as String,
      );

  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    'supplier_id': supplierId,
    'revision': revision,
    'amount': amount,
    'payment_date': paymentDate,
    'payment_method': paymentMethod,
    'notes': notes,
  };
}

class GarmentPaymentReverse {
  const GarmentPaymentReverse({
    required this.requestKey,
    required this.paymentId,
    required this.reason,
  });

  final String requestKey;
  final int paymentId;
  final String reason;

  factory GarmentPaymentReverse.fromJson(Map<String, dynamic> json) =>
      GarmentPaymentReverse(
        requestKey: json['request_key'] as String,
        paymentId: json['payment_id'] as int,
        reason: json['reason'] as String,
      );

  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    'payment_id': paymentId,
    'reason': reason,
  };
}
