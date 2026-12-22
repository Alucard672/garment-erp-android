# Android 组件目录与 Gallery 建设清单

这里的 `App…` 名称标识设计角色。表中的 Dart 类名是目前可引用的实现。能用主题统一的标准控件直接用主题；同一交互在多个业务页出现时再提取公共组件。组件继承[设计变量](DESIGN_TOKENS.md)、[布局](LAYOUT_GUIDELINES.md)和[交互规则](INTERACTION_GUIDELINES.md)。

**覆盖标识**　「共享」表示已有可复用入口，「局部」表示能力位于现有页面或框架控件中，「待建」表示本次静态检查尚未找到独立实现。下表最后一列均为计划中的 Gallery 验收示例。

## 基础组件

| 设计角色 | 已有入口与适用范围 | Gallery 应可操作的样例 |
| --- | --- | --- |
| AppButton、AppTextButton、AppIconButton | 共享 · [TabletAction](../../lib/tablet_filter_panel.dart) 封装 TDesign 主、次、危险操作；`TextButton`、`IconButton` 使用[主题](../../lib/sales_theme.dart)，行级操作已有 `SalesRecordAction`。 | 同排主、次、文本及图标按钮；长文案、按下、键盘焦点、禁用、处理中、图标无障碍名、命中边界 |
| AppCheckbox、AppRadio、AppSwitch | 局部 · 配货用 Checkbox，核销用 [TCheckbox](../../lib/customer_receipts.dart)；[录入设置](../../lib/sale_code_entry.dart)用 Switch。单选由分段、字典选项承担；独立 Radio 入口待建。 | 单选互斥，复选全选／半选，开关用文字表达开关结果，键盘与触摸均可选择 |
| AppChip、AppBadge | 局部／共享 · 筛选条件用 InputChip，配货颜色用 ChoiceChip，备注用 ActionChip；[SettingBadge](../../lib/basic_settings_table.dart) 表示属性，单据状态另有专用控件。 | 可移除的筛选项、已选颜色、只读属性分开展示；验证点击移除和整项点击各自的边界 |
| AppTextField、AppFormField、AppTextArea | 共享 · [SalesFieldSurface、SalesNoteField、DocumentFieldGrid](../../lib/sales_fields.dart)和 [ListFilterLabel](../../lib/list_filter_fields.dart)；长整单备注用 [ExpandableDocumentNote](../../lib/expandable_document_note.dart)。 | 空值、已填、只读、禁用、焦点和字段错误；双击放大备注、保留文本，再回原单 |
| AppNumberField、AppAmountField、AppQuantityStepper | 局部 · [色码矩阵](../../lib/size_matrix.dart)、[发货数量输入与加减](../../lib/order_fulfillment.dart)、[收款输入](../../lib/shipment_settlement.dart)有数字入口；跨模块统一角色待提取。 | 数量连续录入；空、零、负数展示与字段合法范围；金额两位小数、键盘类型、超范围错误、加减边界 |
| AppSearchField、AppSelect | 共享 · [CatalogQueryBar、TabletFilterPanel](../../lib/tablet_filter_panel.dart)、[ListFilterSelect、ListFilterLookup](../../lib/list_filter_fields.dart)、[SearchPicker](../../lib/search_picker.dart)和 `SalesChoiceField`。 | 输入关键词与选定字典项分别保留；长名、无结果、分页、失败重试和清除 |
| AppDatePicker、AppDateRangePicker | 共享／组合 · [WheelDateInput、showWheelDatePicker](../../lib/wheel_date.dart) 实际为点选式日历；单据查询把两个字段组合为起止日期。 | 点年、月、日和今天；两端独立清空，倒置区间提示，连按返回恢复焦点 |
| AppImagePicker | 待建 · 现有「图片选款」选择商品，`StylePhoto` 展示服务端图片。若业务需要上传照片，再设计本地相册／相机选图。 | 已有的选款示例归于 ProductSelector；新增选图能力后再验授权、取消、失败和重试 |
| AppTopBar、AppSidebar、AppTabs | 共享 · [SalesShell](../../lib/sales_shell.dart)、[SalesTitle、SalesTabs](../../lib/record_pages.dart)，独立页面使用主题 AppBar。导航与浮层分别使用 TabletBackButton 和 TabletCloseButton。单据、货品、配货等视图切换共用 [salesQuerySegmentStyle](../../lib/design_system/foundation/sales_theme.dart)。 | 在[查询方式示例](../../lib/design_system/gallery/gallery_controls.dart)切换批次与明细，确认深绿底和白字随选项移动，位置和宽度稳定。 |
| AppBreadcrumb、AppToolbar、AppBottomActionBar | 局部／待建 · 销售工具栏已有 `SaleToolbarScope` 与 `TabletAction`；配货、开单页脚已有就地操作。当前 Pad 工作区用侧栏、页签和返回表达位置，未见独立面包屑。 | 带筛选的工具栏、软键盘上方的底部动作、全屏配货返回；面包屑仅在出现深层路径的模板时验证 |
| AppCard、AppListItem、AppDivider、AppAvatar | 共享／局部 · `SalesPanel`、`DividerTheme`、[SearchPicker 的选项行](../../lib/search_picker.dart)已存在。商品图片用 `StylePhoto`，人员头像尚无通用入口。 | 选中行、只读卡片、长名称与分隔；头像出现实际用途后补默认图和语义 |
| 订货批次查询 | [订货批次列](../../lib/order_batch_columns.dart)与 [RecordList](../../lib/record_pages.dart) 共用。 | [展示中心](../../lib/design_system/gallery/gallery_business_templates.dart)切换管理员与员工，检查固定到编号+客户、横滑、常用列及全部列的金额权限。 |
| AppDataTable、AppPagination | 共享 · [SalesGrid、RecordList、DocumentDetailTable](../../lib/record_pages.dart)，列描述与[单据列表字段](../../lib/document_list_columns.dart)复用。列表与配货工作台共用 SalesListPagination，图片与数字列按业务声明。 | 默认常用列、全部列、冻结至客户、固定表头、排序、分页、图文、行选、批量选、右对齐与边界值。按场景展示合计。超长表须量测；手调列宽列为待评估能力 |
| AppStatusTag、AppImagePreview、AppStatisticCard | 共享／局部 · [DocumentStatusTag、SalesStatusLabel](../../lib/record_pages.dart)、[修改／分享标记](../../lib/document_indicators.dart)、[StylePhoto](../../lib/style_details.dart)；经营指标来自[工作台](../../lib/workspace_pages.dart)的局部组件。 | 状态各显示一次，已停用行与选中行可区分；点击缩略图、无图和错误重试；统计单位与零值 |
| AppDialog、AppConfirmDialog | 共享 · [TabletDialog、showTabletPageDialog](../../lib/tablet_dialog.dart)；清空单据的确认在 [confirmClearDocument](../../lib/record_pages.dart)。资料编辑使用 TabletFormExitGuard 保护未保存的修改，确认动作写明对象与后果。 | 短确认、带字段错误的表单、选款弹窗、键盘升起、Esc／系统返回、确认过程中防重 |
| AppDrawer、AppPopover、AppDropdownMenu | 局部／待建 · [字典浮层](../../lib/list_filter_fields.dart)使用 MenuAnchor／PopupMenuButton；部分操作用上下文菜单。未找到共用右侧抽屉。 | 浮层靠窗口边缘自动避让、选项焦点、点外关闭；后续抽屉用真实筛选或详情内容演示 |
| AppToast、AppSnackbar、AppProgress、AppLoading | 共享／局部 · [SnackBar 主题](../../lib/sales_theme.dart)及 ScaffoldMessenger 有多处调用，进度已有 Material 指示器与 TLoading。尚无独立 Toast 分发器。 | 查询中保留内容，保存中只提交一次，加载完成或失败、可重试；短提示按同一反馈入口演示 |
| AppSkeleton、AppEmptyState、AppErrorState、AppNetworkError | 局部／待建 · [RecordList 的反馈区](../../lib/record_pages.dart)区分空态、权限和错误，支持重试与请求 ID；[请求提示](../../lib/api.dart)可格式化错误。通用骨架及跨页离线组件尚待建设。 | 首次加载与已有数据刷新、正常空集、无匹配、无权限、网络中断、重试；骨架仅在有可预测布局时启用 |

## ERP 业务组件

| 设计角色 | 实际复用起点 | Gallery 试用场景 |
| --- | --- | --- |
| ProductCard、ProductGrid、ProductSelector | [GoodsCatalog](../../lib/goods_catalog.dart) 的局部商品卡与 SliverGrid、[StylePhoto](../../lib/style_details.dart)、[SaleCodeEntry](../../lib/sale_code_entry.dart) 和 SearchPicker。 | 款号、名称、缩略图、无图状态；从列表或图片选款进入同一色码录入 |
| 客户账款与供应商账款 | [CustomerBalanceList、SupplierBalanceList、AccountMoney](../../lib/partner_accounts.dart) 复用 [RecordList](../../lib/record_pages.dart)。[核销](../../lib/customer_receipts.dart)和[付款](../../lib/garment_payment.dart)复用档案信息分区。 | 展示中心 → 页面模板 → 客户账款、供应商账款。支持本地搜索和本页合计预览，不提交收付款。 |
| 供应商档案 | [SupplierArchiveList、SupplierArchiveFacts](../../lib/customer_archive_views.dart) 与客户共用搜索栏、档案范围和行操作。[SupplierArchiveFields、PartnerContacts](../../lib/customer_archive_page.dart) 统一详情、新增和编辑的字段位置，两类档案共用联系方式。 | 页面模板 → 供应商档案。可切换含停用范围、查看详情、试填新增和编辑，保存仅影响本次示例。 |
| 客户列表与详情 | [CustomerArchiveList、CustomerArchiveFacts](../../lib/customer_archive_views.dart) 复用 [RecordList、DocumentDetailPage](../../lib/record_pages.dart) 和 [CustomerArchivePanels](../../lib/customer_archive_page.dart)。 | 页面模板 → 客户列表与详情。试用本地搜索、切换档案范围，核对类型调价和两处地址。 |
| 客户档案录入 | [CustomerArchivePage、CustomerArchiveInput、CustomerAddresses、CustomerCertificates](../../lib/customer_archive_page.dart) 与 [CustomerArchiveOverview](../../lib/customer_pricing.dart) 共用新增和编辑布局。[EntryErrorBanner](../../lib/design_system/components/entry_feedback.dart) 在工具栏下方提示提交失败。 | 页面模板 → 客户档案录入。试填名称并切换类型，检查加减金额和字段保留。样例禁用证件输入与选图。 |
| CustomerSelector、CustomerCard | [SearchPicker](../../lib/search_picker.dart)、[SalesChoiceField](../../lib/sales_fields.dart)和[客户档案／详情](../../lib/workspace_pages.dart)；独立客户卡待提取。 | 长客户名、搜索／选择／清除，以及客户账户与权限受限状态 |
| OrderCard、OrderStatus、OrderSummary | [OrderSummaryRow](../../lib/workspace_pages.dart)、[RecordIdentity、SalesStatusLabel](../../lib/record_pages.dart)与原单详情。当前由单号、状态和数量等多个组件组合展示。 | 同一单据的待发、部分发货、发齐、停用和已修改；空交期；由详情返回原查询 |
| OrderRequirementSwitch | [本款要求](../../lib/order_terms_editor.dart) 用于订货与直接开单的踩洗唛、定标和件包。 | 整项可点，文字显示是或否，状态有读屏提示。核对展示中心的订货录款与明细弹窗。 |
| SkuMatrix、QuantityEditor | [SizeMatrix](../../lib/size_matrix.dart) 与[按单配货](../../lib/dispatch_workbench.dart)、[发货数量编辑](../../lib/order_fulfillment.dart)。 | 多色多码、连续 Tab／回车、部分配货，已选行与原订货规格可核对 |
| PriceEditor、AmountSummary | [OrderAllowancePicker](../../lib/order_terms_editor.dart)、[订单录入表](../../lib/order_draft_form.dart)、[金额处理](../../lib/sales_amount.dart)及[结算展示](../../lib/shipment_settlement.dart)。 | 只读原价、可改单件优惠、成交单价、小计；显示已有应收／实收／欠款，各数量口径明确 |
| InventoryDisplay | [库存视图／showSkuMovements](../../lib/stock_list.dart)、[规格详情](../../lib/style_details.dart)和[配货库存列](../../lib/dispatch_workbench.dart)。 | 已知零库存、负库存、未知或不可见库存；从 SKU 进入对应仓库流水 |
| ScanInput | [ScanPage](../../lib/scan_page.dart)提供相机和手输入口，键盘型扫码枪使用输入框。物理外设覆盖仍需设备验证。 | 相机成功／权限拒绝、手输、重复识别抑制；另在真机记录 USB／蓝牙扫码枪是否能连续输入及回车 |
| PrinterSelector | 待建 · 已检查 `pubspec.yaml`、应用 Dart 和 Android 原生入口，未发现打印选机控件或蓝牙打印接入。 | 待打印功能立项后，按实装设备验证发现、选机、断线和重连；Gallery 不能代替设备验收 |
| PaymentPanel | [ShipmentSettlement、DirectSaleSettlement](../../lib/shipment_settlement.dart)与 [openCustomerReceipt](../../lib/customer_receipts.dart)。 | 分项收款、零实收、部分收款、核销超额及提交中的重复点击；使用本地样例 |

## Gallery 目录与准入

销售开单试点的实现位于 [gallery](../../lib/design_system/gallery)，试用包通过编译开关在本地或测试环境开放。沿用实际主题和业务控件；下面的清单同时记录后续迁移的覆盖目标。

组件演示按基础样式、按钮与输入、筛选与表格、导航与反馈、业务组件、页面模板分类。画布与业务窗口采用同一主题，左侧切类别，右侧试用。新增组件应有与实际生产组件一致的演示。

1. 每个示例链接到实现文件、已验证状态和回归测试。页面私有构件到达两个实际使用方时，再从原位置提取，供页面与 Gallery 同时引用。
2. 能输入的才展示焦点、错误、只读；能提交的展示加载、防重和失败恢复；能选择的展示选中与取消。静态徽章与只读数字按各自语义展示。
3. 各表至少准备正常、空、无权限、加载、失败和已有结果刷新，日期、库存及金额加入业务边界值。模板覆盖工作台、全宽表、分栏、开单、双列表单、详情、统计、设置和全局外壳。
4. 采用本地可重放的业务样例，内部预览包在本地或测试环境向指定验收工号显示入口。常规构建、正式环境和其他工号均隐藏入口。新增或调整公用组件时，以生产控件演示和 [UI 验收](UI_ACCEPTANCE.md)作为下一阶段的交付条件。

## 2026-12-13 销售工作台试点

| 场景 | 复用实现 | 验证重点 |
| --- | --- | --- |
| 工作台 | [SalesHome、ResumeTask](../../lib/sales_home.dart) | [本机草稿、挂单、原请求核对、配货与库存入口](../../test/sales_home_test.dart)。首页统计读取失败时仍可进入单据。 |
| 按款录入 | [OrderStyleInlineEntry](../../lib/order_style_inline_entry.dart)、[OrderSkuMatrix、OrderQuantityPad](../../lib/order_sku_matrix.dart) | [缺码、超长矩阵、行列合计、切换键盘与大字号](../../test/order_sku_matrix_test.dart)。图片和款号进入同一编辑器。未确认的更改可放弃。 |
| 货品筛选 | [CatalogQueryBar](../../lib/tablet_filter_panel.dart) | 在组件展示中心「筛选与表格」可试用展开、取消、查询和移除已选条件。[展示测试](../../test/gallery_controls_test.dart) |
| 单据工具与汇总 | [SaleEntryToolbar](../../lib/design_system/templates/sale_entry_toolbar.dart) · [DocumentTotalsBar](../../lib/design_system/components/document_totals_bar.dart) · [详情操作](../../lib/document_actions.dart) | 展示中心「销售开单」「单据详情」可试用。参见[入口、标题对齐和大字测试](../../test/document_entry_toolbar_test.dart) |
| 单据条件 | [DocumentListFilters](../../lib/document_list_filters.dart) | 在「筛选与表格」打开「销售订货筛选示例」，可试用查询和取消。[单据条件测试](../../test/sales_list_filters_test.dart) |
| 单据明细表 | [SaleLineGrid 和 SaleAddStyleCell](../../lib/sale_line_grid.dart) | [录入与离开保护](../../test/garment_price_lifecycle_test.dart) |
| 成衣入库付款和厂家账款 | [付款区域](../../lib/garment_receipt_settlement.dart) · [供应商账款](../../lib/supplier_payables.dart) | [随单实付](../../test/workspace_details_test.dart) · [分次登记和冲销](../../test/supplier_payables_test.dart) |
| 成衣单价与连续录数 | [PurchaseNumberPad](../../lib/purchase_number_pad.dart) | [成衣入库件数、单价与合计](../../test/purchase_number_pad_test.dart) |
| 本款要求与尺寸 | [本款要求](../../lib/order_terms_editor.dart) · [本单测量表](../../lib/order_measurement_editor.dart) | [本款要求](../../test/direct_sale_requirements_test.dart) · [尺寸编辑](../../test/order_measurement_editor_test.dart) · [工艺单导出](../../test/order_production_export_test.dart) |
| 配货与发货 | [共享数字键](../../lib/design_system/components/quantity_keys.dart) · [连续录数](../../lib/dispatch_quantity_pad.dart) · [共享配货列表](../../lib/dispatch_basket_page.dart) · [配货记录同步](../../lib/dispatch_basket.dart) | 组件展示中心的「订货发货左右栏」点本次配货数，可试填并切换下一行。参见[选货](../../test/dispatch_picker_test.dart)、[配货列表](../../test/dispatch_basket_page_test.dart)和[发货复核](../../test/dispatch_checkout_test.dart)。 |
| 默认发货仓库 | [员工仓库设置](../../lib/employee_warehouse.dart) · [按订货发货核对](../../lib/order_fulfillment.dart) | [员工仓库](../../test/staff_warehouse_test.dart) · [发货录入](../../test/order_fulfillment_test.dart) |
| 现货和成衣出入库 | [现货与订货录款](../../lib/order_style_inline_entry.dart) · [退货和采购入库](../../lib/receipt_sku_picker.dart) | [现货选价、调价和备注](../../test/direct_style_entry_test.dart) · [成衣多色码批量录数](../../test/receipt_sku_picker_test.dart) |
| 现货收款 | [SaleEntryToolbar](../../lib/design_system/templates/sale_entry_toolbar.dart)、[DirectSaleSettlement、DirectSaleTotals](../../lib/shipment_settlement.dart) | [行高、核对、补齐与待重试](../../test/direct_sale_workbench_test.dart)。按订货单发货沿用单一付款方式。 |

[页面模板](../../lib/design_system/gallery/gallery_business_templates.dart)使用相同控件和本地示例，改量、改价和支付核对可在本机试用。

## 订货价格与定金

[手输价和手动调价](../../lib/sale_price_input.dart) 在录款与[明细改单价](../../lib/line_price_picker.dart)共用。只对手动调价使用每次 1 元的步进器。客户约定价作为默认单价，留空使用系统价格，成交单价单独显示。切到特价后按特价和客户类型调价计算。展示中心「销售开单」点单价可试填，「订货同页录款」可核对同款矩阵和合计。

[订货和现货录款](../../lib/order_style_inline_entry.dart)在成交单价右侧显示已计入的客户类型优惠或加价。长按标签可核对来源。展示中心「订货同页录款」从约定价切换至特价可看到「优惠 ¥3」，切回约定价后标签消失。

[本款要求](../../lib/order_terms_editor.dart) 的踩洗唛、定标、件包使用三个独立的 OrderEntryChoices。每组「否／是」等宽，高度至少 48 dp。件包默认否。横向空间不足时每组独占一行。宽屏要求和尺寸表并排，紧凑屏幕分栏切换，底部操作保持可见。

[OrderDepositEntry](../../lib/order_draft_form.dart) 将金额和收款方式放在同一行，可在组件展示中心「销售订货 · 实收定金」试填。退款使用[登记退还定金](../../lib/order_deposit_refund.dart) 二次核对原单、余额和退还方式。
