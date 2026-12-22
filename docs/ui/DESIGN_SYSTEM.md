# Android 横屏 UI 规范与现状审计

[订货发货色码、在库与在产](../../test/dispatch_line_grid_test.dart) · [核对配货人和连续录数](../../test/dispatch_picker_test.dart)

[2026-12-15 订货批次列、金额权限和改动标记](../../test/order_batch_columns_test.dart) · [展示中心示例](../../lib/design_system/gallery/gallery_business_templates.dart)

[2026-11-28 全页面复审、修正与验证记录](reviews/2026-11-28.md)

**阶段一 · 2026-11-25 · 评审稿。** 适用于简上服饰的原生 Flutter 工作台。实施目标是让员工在 OPPO 横屏上看清款、色、码与金额，点准常用操作，接外部键盘能连续录单。此次交付是基线与实施方案。后续阶段经确认后逐步落地。

## 阅读入口

| 设计或评审时的问题 | 依据 |
| --- | --- |
| 品牌、文字、间距、视觉高度、触控区域用什么值 | [设计变量](DESIGN_TOKENS.md) |
| 哪些控件已经存在，新需求应复用谁 | [基础与 ERP 组件目录](COMPONENTS.md) |
| 工作台、两栏、列表、开单和弹层如何安排 | [布局](LAYOUT_GUIDELINES.md) |
| 输入、焦点、选择、保存、失败恢复和返回如何工作 | [交互](INTERACTION_GUIDELINES.md) |
| 如何比较屏幕截图、验证无障碍和业务回归 | [验收](UI_ACCEPTANCE.md) |
| 现有各模块的操作细节 | [横屏业务界面说明](../tablet-ui.md) |

## 已有项目基线

- [应用入口](../../lib/main.dart)在首帧前选择两个横向方向，给 MaterialApp 加载 [salesTabletTheme](../../lib/sales_theme.dart)。主题从 TDesign 亮色主题构建，并把字体与主要状态映射到 Material 控件。图标在应用层主要使用 Flutter Material Icons。
- 当前品牌色为墨绿 `#245344`，画布 `#F1F4F2`，表头 `#EDF3EF`，停用行 `#FFECAD`。表头、普通文字和数字由不同文字样式控制。表格数字使用 `FontFeature.tabularFigures()`。普通按钮与字段视觉基准 32dp，双行筛选 34dp，明细行 36dp，标签／表格／正文／标题依次 11／12／13／15sp。销售控件和面板现用圆角 5／8dp。
- `pubspec.yaml` 注册 Noto Sans SC，主题设置 Roboto 回退。已读取本机现有 release APK 的 `FontManifest.json` 并比对字节。包内字体文件大小为 4,082,444 字节，SHA-256 与[仓内字体](../../assets/fonts/NotoSansSC-VF.ttf)一致，包内同时有 [OFL 授权](../../assets/fonts/OFL.txt)。特定罕见姓名、不同系统版本的回退字形仍需实际渲染比对。
- 真机参考为 OPPO 2520×1680px、420dpi，在此密度下窗口约 960×640dp。复看既有 v0.1.5+76 的真机销售开单和明细录入截图，销售页从序号到「操作」可见，至少 8 行完整明细。色码弹窗可见款图、色码矩阵、取消和添加操作。截图仅覆盖当时的窗口、字号和业务数据。1280×800 用于宽屏设计，页面分栏、可见列和断点依据扣除系统栏及侧栏后的可用空间。

## 页面与交互覆盖

| 模块 | 检查到的实现 | 验收或迁移时应保留 |
| --- | --- | --- |
| 员工登录、首页、模块导航 | [LoginPage](../../lib/login_page.dart)、[SalesShell](../../lib/sales_shell.dart)、[工作台与经营指标](../../lib/workspace_pages.dart) | 安全输入与字段错误，经营数字与单位相邻，显示安装构建号、选中模块 |
| 商品及库存 | [GoodsCatalog](../../lib/goods_catalog.dart)、[款式与图片](../../lib/style_details.dart)、[库存与流水](../../lib/stock_list.dart) | 查询条件与分页保留，图片区有占位和失败反馈，点 SKU 带入规格查流水 |
| 基本设置、系统设置 | [SettingsDataTable](../../lib/basic_settings_table.dart)、[员工编辑](../../lib/employee_editor.dart)、[更新面板](../../lib/app_update_panel.dart) | 特殊货品与定标要求共用管理表；按权限显示员工操作，更新失败支持重试 |
| 销售开单、订货、退货 | [OrderDraftForm](../../lib/order_draft_form.dart)、[款号录入](../../lib/sale_code_entry.dart)、[色码矩阵](../../lib/size_matrix.dart)、[单据入口](../../lib/document_entry.dart) | 回原录入页编辑，连续录入数量、价格、备注及草稿 |
| 本款要求与尺寸 | [逐款编辑](../../lib/order_terms_editor.dart)、[本单尺寸表](../../lib/order_measurement_editor.dart)、[生产工艺单](../../lib/order_production_sheet.dart) | 订货逐款选类型和交期。订货与现货分别核对踩洗唛、定标和本单测量部位 |
| 成衣采购入库、往来、生产跟单 | [单据录入](../../lib/document_entry.dart)、[工作区模块](../../lib/workspace_pages.dart)、[RecordList](../../lib/record_pages.dart) | 批次／明细、联动筛选、完整列、权限、零与负数、单据与明细各自数量语义 |
| 发货、配货、收款 | [发货工作台](../../lib/dispatch_workbench.dart)、[共享配货列表](../../lib/dispatch_basket_page.dart)、[发货与单据详情](../../lib/order_fulfillment.dart)、[收款面板](../../lib/shipment_settlement.dart) | 按款号查配货，按客户合并发货。核对配货人、默认发货仓库、逐单抵扣和本次实收。提交结果不明时核对原请求 |

## 首轮审计记录的差异

| 优先级 | 证据与用户影响 | 实施与验证 |
| --- | --- | --- |
| 优先试点 · 点击范围 | `tabletButtonStyle` 最小 52×32dp，使用 `shrinkWrap`；图标主题 32×32。列表的清空搜索按钮已采用独立 48×48dp 点击区；[字典筛选](../../lib/list_filter_fields.dart)的下拉图标约束 24×28dp，整块字段也能展开。外观齐平并不能证明独立动作易于点中。 | 为独立操作分别量出可点击边界及可见边界。普通触控入口目标 48×48dp；不足时将同一动作交给整行／整字段，邻接独立动作改分组或收进菜单。测试命中与邻项误触，再与开单首屏截图比较。 |
| 已实现 · 交期颜色 | 配货距交期 7–9 天使用深金色 `#805900`，对白色约 6.27∶1。有日期时支持长按提示和读屏天数，普通订货保留红色标记。[交期控件](../../lib/dispatch_due_date.dart) | 分别核对第 7、9、10 天、逾期、当天和空交期。 |
| 持续迁移 · 文字与外观常量 | 扫描主题及分享图片以外的 53 个 `lib/*.dart`，发现 29 处数字字号（11 文件）、10 处十六进制直接颜色（4 文件）、23 处数字圆角（16 文件）。例如配货页「本页全选」、状态、基础设置标签直接写入字号。 | 先替换公共按钮、标签和弹层共用值。登录图案和分享图片用途不同，各自保留来源与例外。计数是候选点，同一数值出现在不同位置不直接构成缺陷。 |
| 持续迁移 · 弹层与空间 | [TabletDialog](../../lib/tablet_dialog.dart)默认宽 440dp、圆角 12dp，大型页面弹窗首选 1040×620dp，受可用窗口约束；Material 默认对话框主题圆角 8dp。侧栏在窗口 1100dp 处切换宽度，配货另按实际面板宽度切换紧凑排列。 | 按确认、表单、选款、全屏配货命名尺寸与返回规则。保持内容断点独立于系统物理像素。用软键盘占高、大字号、长客户名检查关闭、返回和提交。 |
| 持续迁移 · 表格与反馈 | `SalesGrid` 基于 `Table` 构造传入的行，`RecordList` 的部分视图用 Sliver，款式图集用 SliverGrid。专用于色码连续录入的 `SizeMatrix` 使用 DataTable。展示中心通过内部预览开关开放。 | 常规结果集继续采用分页和共享表格；用多尺码矩阵、长配货清单实测开销，再决定是否补逐行构建。Gallery 引用真实控件，准备空、错、重试、选择和大字号示例。 |
| 文档与验证 | [README](../../README.md)仍有用年、月、日滚轮描述查询日期的段落，而 [WheelDateInput](../../lib/wheel_date.dart) 是可点选年、月、日的日历。密度测试断言了渲染高度，未发现通用命中区或对比度断言。 | 试点同步核对 README、操作说明、控件名称与实际呈现；将命中测试、键盘与读屏走查纳入 [验收](UI_ACCEPTANCE.md)。 |

## 实施顺序与影响范围

横屏工作台使用 18sp 的页面标题、浅绿色统计与只读单据摘要，延续 Noto Sans SC 和系统文字缩放。返回、关闭及首页主操作提供至少 48dp 的触控范围。连续开单和查询保持原有紧凑密度，表格较宽时在工作区内横向滚动。款式详情在基础资料首屏展示可点大的商品图，保留图像比例，缺图时显示明确占位。组件展示中心复用同一套标题、单据详情和款式图控件。

| 阶段 | 交付与验证门槛 | 主要影响 |
| --- | --- | --- |
| 1 审计和方案（本轮） | 记录当前源码、已有发布字体和截图、控件覆盖、差异、试点条件。评审后启动下一阶段。 | `docs/ui/` 与规范入口 |
| 2 基础变量 | 用同一语义角色映射 Flutter / TDesign 主题。先把已有值具名化，再用命中和对比测试验证视觉调整。 | `sales_theme.dart`；所有继承主题的界面 |
| 3 基础组件 | 在原控件上收敛按钮、数字输入、筛选、表格与消息样式，逐项补适用状态。 | `tablet_filter_panel.dart`、`list_filter_fields.dart`、`record_pages.dart`、`tablet_dialog.dart` |
| 4 开发 Gallery | 从系统设置进入，左侧切换分类、右侧操作真实组件。由内部构建开关和当前环境共同控制。 | [组件展示中心](../../lib/design_system/gallery/design_system_gallery.dart)，示例使用本地数据 |
| 5 业务控件和模板 | 按[组件目录](COMPONENTS.md)抽取可复用输入与工作区；保持金额、库存、权限及单据状态来源。 | 工作区、色码、客户选择、收付款等复用方 |
| 6 销售试点 | 验收销售列表→原单详情→编辑／开单→选款矩阵→金额／返回；交叉检查采购和配货受共享控件影响的路径。 | 销售查询、录入、发货和对应 Widget 测试 |
| 7 分批迁移 | 销售试点确认后依次迁移采购、商品／库存、往来／生产、系统设置；每批给出同数据、同窗口的前后截图。 | 对应模块，逐批回归 |
| 8 真机验收 | 复核 OPPO 与模拟器，覆盖系统字体、软键盘、硬键盘、长列表、弹层、权限和弱网。以可复核截图、交互结果和构建号记录结论。 | Android 测试与实际发布验证流程 |

现有 `lib/` 文件继续作为应用入口。后续仅对出现多个调用方的基础变量、基础控件、业务控件及布局，分别考虑归入 `lib/design_system/{foundation,components,business,layouts,templates}/`。首次迁移先保持调用方式和测试稳定，目录不构成跨仓库依赖。

## 核查方法与证据边界

以下命令从 Android 仓库根目录执行。主题与字体核对即使没有连接设备也可重复。

```sh
rg -n 'salesTabletTheme|setPreferredOrientations' lib/main.dart
rg -n 'TabletUi|tapTargetSize|fontFamily|tabularFigures' lib/design_system/foundation/sales_theme.dart
rg -n 'fontSize:\s*\d+|Color\(0x[[:xdigit:]]+\)|BorderRadius\.circular\(\d+' \
  --glob '*.dart' --glob '!sales_theme.dart' --glob '!document_share_image.dart' --max-depth 1 lib
unzip -p build/app/outputs/flutter-apk/app-release.apk assets/flutter_assets/FontManifest.json
unzip -p build/app/outputs/flutter-apk/app-release.apk assets/flutter_assets/assets/fonts/NotoSansSC-VF.ttf | shasum -a 256
shasum -a 256 assets/fonts/NotoSansSC-VF.ttf
```

本轮复核源码、现成 APK 与既往截图，并重跑[密度测试](../../test/tablet_density_test.dart)、[冻结测试](../../test/frozen_grid_test.dart)和[交期测试](../../test/dispatch_due_date_test.dart)。3 个文件共 6 项通过，覆盖基准字号、1.6 倍筛选框、横滑对齐和交期边界。[发货工作台测试](../../test/dispatch_workbench_test.dart)可作为迁移起点。逐页真机操作、鼠标与外设、罕见字回退及长列表性能待试点验收。
