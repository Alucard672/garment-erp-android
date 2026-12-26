import 'tablet_access.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart' as td;
import 'tablet_dialog.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'app_update_notice.dart';
import 'customer_receipts.dart';
import 'draft.dart';
import 'document_entry.dart';
import 'document_share_data.dart' show customerDocumentLabel;
import 'erp_environment.dart';
import 'design_system/gallery/design_system_gallery.dart';
import 'design_system/components/document_totals_bar.dart';
import 'generated/api_schema.dart';
import 'login_page.dart';
import 'login_motion.dart';
import 'list_filter_fields.dart';
import 'sales_fields.dart';
import 'display_decimal.dart';
import 'sales_amount.dart';
import 'order_draft_form.dart';
import 'order_line_terms.dart';
import 'order_style_inline_entry.dart';
import 'order_terms_editor.dart';
import 'label_requirement.dart';
import 'order_fulfillment.dart';
import 'record_pages.dart';
import 'sales_home.dart';
import 'sales_shell.dart';
import 'design_system/templates/sale_entry_toolbar.dart';
import 'sale_clipboard.dart';
import 'sale_revision.dart';
import 'sale_code_entry.dart';
import 'sales_theme.dart';
import 'tablet_filter_panel.dart';
import 'scan_page.dart';
import 'session_drafts.dart';
import 'search_picker.dart';
import 'style_image_picker.dart';
import 'shipment_settlement.dart';
import 'special_goods.dart';
import 'style_details.dart';
import 'line_price_picker.dart';
import 'workspace_pages.dart';
import 'wheel_date.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  PaintingBinding.instance.imageCache.maximumSizeBytes = 32 * 1024 * 1024;
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  runApp(const ErpApp());
}

class ErpApp extends StatefulWidget {
  const ErpApp({super.key});

  @override
  State<ErpApp> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<ErpApp>
    with WidgetsBindingObserver, SessionDraftHost<ErpApp> {
  static const _environmentKey = 'erp.login.environment';
  final _environments = ErpEnvironments.build;
  final _preferences = SharedPreferencesAsync();
  late ErpEnvironment _environment = _environments.initial;
  late ErpApi _api;
  final _username = TextEditingController();
  final _password = TextEditingController();
  LoginResult? _employee;
  Set<String> _permissions = const {};
  Set<String>? _androidMenus;
  bool _legacySummary = false;
  Future<void> _loadAccess(LoginResult employee) async {
    try {
      final result = await _api.employeeCapabilities(employee.token);
      if (!mounted) return;
      _androidMenus = result.androidMenus?.toSet();
      _permissions =
          (_androidMenus == null
                  ? result.permissions
                  : result.androidPermissions ?? const <String>[])
              .toSet();
    } on ApiFailure catch (e) {
      if (e.status != 404) rethrow;
      _legacySummary = true;
    }
  }

  bool _loading = false;
  bool _restoringEnvironment = true;
  bool _changingEnvironment = false;
  String? _error;
  int _logoTaps = 0;
  Timer? _tapTimeout;
  Timer? _expiryTimer;
  DateTime? _expiresAt;

  ErpApi _createApi() {
    late final ErpApi api;
    api = ErpApi(
      baseUrl: _serverUrl ?? '',
      onUnauthorized: (token) {
        if (mounted && identical(_api, api) && _employee?.token == token) {
          _expireSession();
        }
      },
    );
    return api;
  }

  void _endSession({String? message}) {
    _expiryTimer?.cancel();
    _expiresAt = null;
    _password.clear();
    setState(() {
      _employee = null;
      _permissions = const {};
      _androidMenus = null;
      _api.androidMenu = null;
      _legacySummary = false;
      _error = message;
    });
  }

  Future<void> _expireSession() async {
    if (!mounted || _employee == null) return;
    // Block a new login only until employee-scoped local writes finish.
    _loading = true;
    _endSession(message: '登录已过期，请重新登录。');
    try {
      await saveSessionDrafts();
    } catch (_) {
      if (mounted) {
        setState(() => _error = '登录已过期，部分草稿未能保存在本机，请重新登录后核对。');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _expiresAt != null &&
        !_expiresAt!.isAfter(DateTime.now())) {
      _expireSession();
    }
  }

  String? get _serverUrl => _environments.urlFor(_environment);
  bool get _loginBusy =>
      _loading || _restoringEnvironment || _changingEnvironment;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _api = _createApi();
    _restoreEnvironment();
  }

  Future<void> _restoreEnvironment() async {
    try {
      final saved = ErpEnvironment.fromName(
        await _preferences.getString(_environmentKey),
      );
      if (mounted && saved != null && _environments.urlFor(saved) != null) {
        setState(() => _useEnvironment(saved));
      }
    } catch (_) {
      // The build default is usable when preferences cannot be read.
    } finally {
      if (mounted) setState(() => _restoringEnvironment = false);
    }
  }

  void _useEnvironment(ErpEnvironment environment) {
    _environment = environment;
    _api.close();
    _api = _createApi();
  }

  void _onLogoTap(BuildContext context) {
    if (_loginBusy) return;
    _tapTimeout?.cancel();
    if (++_logoTaps == 11) {
      _logoTaps = 0;
      _chooseEnvironment(context);
    } else {
      _tapTimeout = Timer(const Duration(seconds: 4), () => _logoTaps = 0);
    }
  }

  Future<void> _chooseEnvironment(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final choice = await showDialog<ErpEnvironment>(
      context: context,
      builder: (context) => TabletDialog.choices(
        title: const Text('切换环境'),
        children: [
          for (final environment in ErpEnvironment.values)
            ListTile(
              enabled: _environments.urlFor(environment) != null,
              title: Text(environment.label),
              subtitle: Text(_environments.urlFor(environment) ?? '此构建未配置地址'),
              trailing: environment == _environment
                  ? const Icon(Icons.check)
                  : null,
              onTap: _environments.urlFor(environment) == null
                  ? null
                  : () => Navigator.pop(context, environment),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: td.TButton(
              style: tabletButtonStyle,
              variant: td.TButtonVariant.text,
              colorPreset: td.TButtonColorPreset.primary,
              size: td.TButtonSize.small,
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
          ),
        ],
      ),
    );
    if (!mounted || choice == null || choice == _environment || _loginBusy) {
      return;
    }
    setState(() => _changingEnvironment = true);
    try {
      await _preferences.setString(_environmentKey, choice.name);
      if (!mounted) return;
      _username.clear();
      _password.clear();
      setState(() {
        _useEnvironment(choice);
        _error = null;
      });
    } catch (_) {
      if (mounted) setState(() => _error = '无法保存环境选择，请重试。');
    } finally {
      if (mounted) setState(() => _changingEnvironment = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _expiryTimer?.cancel();
    _tapTimeout?.cancel();
    _api.close();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_loginBusy ||
        _serverUrl == null ||
        _username.text.trim().isEmpty ||
        _password.text.isEmpty) {
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final employee = await _api.login(_username.text.trim(), _password.text);
      if (!mounted) return;
      final expires = DateTime.tryParse(employee.expiresAt);
      final remaining = expires?.difference(DateTime.now());
      if (remaining != null && remaining <= Duration.zero) {
        _endSession(message: '登录已过期，请核对平板时间后重新登录。');
        return;
      }
      await _loadAccess(employee);
      if (!mounted) return;
      _expiresAt = expires;
      if (remaining != null) _expiryTimer = Timer(remaining, _expireSession);
      _password.clear();
      setState(() => _employee = employee);
    } catch (error) {
      if (!mounted) return;
      if (error is ApiFailure && error.code == 'invalid_credentials') {
        _password.clear();
        setState(() => _error = '密码错误');
      } else {
        setState(
          () => _error = error is ApiFailure ? error.message : '连接失败，请检查网络后重试。',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    final employee = _employee;
    if (employee == null) return;
    try {
      await _api.logout(employee.token);
    } on ApiFailure catch (error) {
      if (error.status != 401) rethrow;
    }
    if (mounted && identical(_employee, employee)) _endSession();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    // A new session must never inherit route overlays or old snack bars.
    key: ObjectKey(_employee),
    title: brandName,
    locale: const Locale('zh', 'CN'),
    supportedLocales: const [Locale('zh', 'CN')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    debugShowCheckedModeBanner: false,
    scrollBehavior: const MaterialScrollBehavior().copyWith(overscroll: false),
    builder: (_, child) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemStatusBarContrastEnforced: false,
      ),
      child: _employee == null
          ? child!
          : TabletAccess(
              permissions: _permissions,
              menus: _androidMenus,
              legacySummary: _legacySummary,
              child: LoginReveal(child: child!),
            ),
    ),
    theme: salesTabletTheme,
    home: Builder(builder: _home),
  );

  Widget _home(BuildContext context) {
    final employee = _employee;
    if (employee != null) {
      return _OrderWorkspace(
        api: _api,
        employee: employee,
        galleryAvailable: enableDesignGallery(
          _environment,
          username: employee.username,
        ),
        onLogout: _logout,
        onPasswordChanged: () {
          if (mounted && identical(_employee, employee)) {
            _endSession(message: '密码已修改，请使用新密码重新登录。');
          }
        },
      );
    }
    return LoginPage(
      username: _username,
      password: _password,
      environment: _environment.label,
      loading: _loading,
      error: _error,
      onLogoTap: () => _onLogoTap(context),
      onLogin: _loginBusy || _serverUrl == null ? null : _login,
    );
  }
}

Future<T?> openSalesDocumentEdit<T>(
  BuildContext context,
  ErpApi api,
  LoginResult employee,
  SalesDocumentEdit edit,
) => _openSalesEditor<T>(context, api, employee, edit: edit);

Future<bool?> openSalesCopy(
  BuildContext context,
  ErpApi api,
  LoginResult employee, {
  OrderRead? source,
  ShipmentRead? sale,
  OrderDraft? current,
  WorkspaceDetailsState? workspace,
}) => _openSalesEditor<bool>(
  context,
  api,
  employee,
  source: source,
  sale: sale,
  current: current,
  workspace: workspace,
);

Future<T?> _openSalesEditor<T>(
  BuildContext context,
  ErpApi api,
  LoginResult employee, {
  SalesDocumentEdit? edit,
  OrderRead? source,
  ShipmentRead? sale,
  OrderDraft? current,
  WorkspaceDetailsState? workspace,
}) {
  final editor = GlobalKey<_OrderWorkspaceState>();
  Widget page([ValueChanged<Object?>? close]) => _OrderWorkspace(
    key: editor,
    api: api,
    employee: employee,
    edit: edit,
    copySource: source,
    saleCopySource: sale,
    copyDraft: current,
    onClose: close,
    onLogout: () async {},
    onPasswordChanged: () {},
  );

  final workbench = workspace ?? WorkspaceDetails.maybeOf(context);
  if (workbench != null) {
    return workbench.openEditor<T>(
      (close) => TabletEscapeScope(
        onEscape: () => editor.currentState?._leaveEditor(),
        child: page((result) => close(result as T?)),
      ),
      confirmExit: () async =>
          await editor.currentState?._canLeaveEditor() ?? true,
    );
  }

  return Navigator.of(
    context,
  ).push<T>(MaterialPageRoute(builder: (_) => page()));
}

class _OrderWorkspace extends StatefulWidget {
  const _OrderWorkspace({
    super.key,
    this.onClose,
    this.galleryAvailable = false,
    this.edit,
    this.copySource,
    this.saleCopySource,
    this.copyDraft,
    required this.api,
    required this.employee,
    required this.onLogout,
    required this.onPasswordChanged,
  });
  final SalesDocumentEdit? edit;
  final ValueChanged<Object?>? onClose;
  final bool galleryAvailable;
  final OrderRead? copySource;
  final ShipmentRead? saleCopySource;
  final OrderDraft? copyDraft;
  bool get copying =>
      copySource != null || saleCopySource != null || copyDraft != null;
  final VoidCallback onPasswordChanged;
  final ErpApi api;
  final LoginResult employee;
  final Future<void> Function() onLogout;

  @override
  State<_OrderWorkspace> createState() => _OrderWorkspaceState();
}

class _OrderInput {
  _OrderInput(this.storage);

  final DraftStorage storage;
  OrderDraft draft = OrderDraft();
  bool ready = false;
  int parkedCount = 0;
  bool restoring = false;
  bool dirty = false;
  String? saveError;
  bool pricingRefreshRequired = false;
}

class _OrderWorkspaceState extends State<_OrderWorkspace> {
  final _workspaceKey = GlobalKey<WorkspaceDetailsState>();
  VoidCallback? _unregisterDraft;
  late final _OrderInput _orderInput;
  late final _OrderInput _shipmentInput;
  bool _busy = false;
  bool _workEnabled = false;
  bool _followUpEnabled = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final access = TabletAccess.of(context);
    if (access?.menus != null &&
        widget.onClose == null &&
        widget.edit == null &&
        !widget.copying) {
      if (!access!.allows(_section.name)) {
        _section =
            SalesSection.values
                .where((item) => access.allows(item.name))
                .firstOrNull ??
            SalesSection.home;
      }
      widget.api.androidMenu = access.firstMenu(_section.name);
    }
    final enabled = access?.allows('work') == true;
    if (access?.menus == null &&
        enabled &&
        !_workEnabled &&
        _section == SalesSection.home &&
        !access!.permissions.contains('product.view_style') &&
        widget.edit == null &&
        !widget.copying) {
      _section = SalesSection.work;
    }
    _workEnabled = enabled;
    _followUpEnabled = access?.followUp == true;
  }

  SalesSection _section = SalesSection.home;
  bool _showOrderForm = false;
  bool _showDirectForm = false;
  bool _compactSale = false;
  bool _leavingForm = false;
  String _scannedCode = '';
  int _scanRevision = 0;
  bool _openStockFirst = false;
  int _savedDocumentRevision = 0;
  bool _checkForUpdateOnOpen = false;
  int _accountRevision = 0;

  bool get _direct => _section == SalesSection.fulfillment;
  bool get _isOrderFormOpen => switch (_section) {
    SalesSection.fulfillment => _showDirectForm,
    SalesSection.orders => _showOrderForm,
    _ => false,
  };
  _OrderInput get _input => _direct ? _shipmentInput : _orderInput;
  OrderDraft get _draft => _input.draft;

  void _changeDraft(VoidCallback change) => setState(() {
    change();
    _input.dirty = true;
  });

  Future<void> _navigate(
    SalesSection section, {
    bool checkForUpdate = false,
    bool stockFirst = false,
  }) async {
    if (_busy) return;
    final access = TabletAccess.of(context);
    if (access?.allows(section.name) == false ||
        (stockFirst && access?.permits('stock') == false)) {
      return;
    }
    if (section == SalesSection.production && !_followUpEnabled) return;
    if (section == SalesSection.work && !_workEnabled) return;
    if (_section == section) {
      if (section == SalesSection.home) {
        await _workspaceKey.currentState?.closeEditors();
      }
      return;
    }
    if (await _workspaceKey.currentState?.closeEditors() == false || !mounted) {
      return;
    }
    if (_isOrderFormOpen && !await _openOrderForm(false)) return;
    if (mounted) {
      FocusScope.of(context).unfocus();
      setState(() {
        widget.api.androidMenu = access?.firstMenu(section.name);
        _section = section;
        _openStockFirst = stockFirst;
        _scannedCode = '';
        _checkForUpdateOnOpen = checkForUpdate;
      });
    }
  }

  Future<void> _openScanner() async {
    FocusScope.of(context).unfocus();
    final code = await Navigator.of(
      context,
    ).push<String>(MaterialPageRoute(builder: (_) => const ScanPage()));
    if (!mounted || code == null) return;
    final target = SalesSection.forScannedCode(code);
    final access = TabletAccess.of(context);
    if (access?.menus != null &&
        (!access!.allows(target.name) ||
            (target == SalesSection.products && !access.permits('catalog')))) {
      _message('当前账号无权打开该扫码入口。');
      return;
    }
    if (target == SalesSection.work && !_workEnabled) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('当前账号没有打样工单权限')));
      return;
    }
    if (await _workspaceKey.currentState?.closeEditors() == false || !mounted) {
      return;
    }
    setState(() {
      widget.api.androidMenu = access?.firstMenu(target.name);
      _section = target;
      _scannedCode = code;
      _openStockFirst = false;
      _scanRevision++;
    });
  }

  Future<bool> _openOrderForm(bool show) async {
    if (_busy || _leavingForm) return false;
    final direct = _direct;
    final input = _input;
    final hasInput = _hasSaleInput(input.draft);
    if (!show && !input.draft.hasPending && (hasInput || input.dirty)) {
      _leavingForm = true;
      try {
        final clear = hasInput ? await confirmClearDocument(context) : true;
        if (!mounted || clear == null) return false;
        final retained = clear ? OrderDraft() : input.draft;
        await input.storage.write(retained);
        if (!mounted) return false;
        input.draft = retained;
        input.dirty = false;
        if (clear) {
          input.saveError = null;
          input.pricingRefreshRequired = false;
        }
      } catch (_) {
        if (mounted) _message('无法处理单据录入内容，请重试。');
        return false;
      } finally {
        _leavingForm = false;
      }
    }
    FocusScope.of(context).unfocus();
    setState(() {
      if (direct) {
        _showDirectForm = show;
      } else {
        _showOrderForm = show;
      }
    });
    return true;
  }

  Future<void> _editSpecialGoods([int? index]) async {
    final draft = _draft;
    if (index == null && draft.saleLineCount >= maxSaleLines) {
      _message('明细最多可录入 $maxSaleLines 行。');
      return;
    }
    final line = await openSpecialGoods(
      context,
      widget.api,
      widget.employee.token,
      index == null ? null : draft.specialLines[index],
    );
    if (!mounted || line == null || _draft != draft) return;
    _changeDraft(() {
      if (index == null) {
        draft.addSaleSpecial(line);
      } else {
        draft.specialLines[index] = line;
      }
    });
  }

  @override
  void initState() {
    super.initState();

    // Posted document edits must never overwrite a separate new-sale draft.
    if (widget.edit == null) {
      _unregisterDraft = SessionDraftHost.register(context, _storeOrderInput);
    }
    _orderInput = _OrderInput(
      DraftStorage(
        widget.employee.employeeId,
        serverUrl: widget.api.storageServerKey,
        copySource: widget.copying
            ? (widget.copySource?.id.toString() ?? 'draft')
            : null,
      ),
    );
    _shipmentInput = _OrderInput(
      DraftStorage(
        widget.employee.employeeId,
        serverUrl: widget.api.storageServerKey,
        direct: true,
        copySource: widget.saleCopySource?.id.toString(),
      ),
    );
    if (widget.copying) {
      _section = widget.saleCopySource == null
          ? SalesSection.orders
          : SalesSection.fulfillment;
      _loadCopy();
      return;
    }
    if (widget.edit case final edit?) {
      _section = edit.direct ? SalesSection.fulfillment : SalesSection.orders;
      _loadEdit();
      return;
    }
    _restore(_orderInput);
    _restore(_shipmentInput);
  }

  @override
  void dispose() {
    _unregisterDraft?.call();
    super.dispose();
  }

  Future<void> _loadCopy() async {
    final input = _input;
    setState(() {
      input.restoring = true;
      input.saveError = null;
    });
    try {
      final saved = await input.storage.read();
      if (_hasSaleInput(saved) || saved.hasPending) {
        await _restoreDraftPricing(saved);
        if (mounted) {
          setState(() {
            input.draft = saved;
            input.ready = true;
          });
        }
        return;
      }
      final OrderDraft draft;
      if (widget.saleCopySource case final sale?) {
        final fresh = ShipmentRead.fromJson(
          await widget.api.documentRequest(
            widget.employee.token,
            ApiPath.shipmentsRetrieve(sale.id),
          ),
        );
        if (fresh.canCopy != true) {
          throw const ApiFailure(403, '当前账号无权复制为现货销售单。');
        }
        final source = await SalesDocumentEdit.sale(
          fresh,
        ).load(widget.api, widget.employee.token);
        draft = source.copyForNewSale();
      } else {
        final source =
            widget.copyDraft ??
            await SalesDocumentEdit.order(
              await widget.api.order(
                widget.employee.token,
                widget.copySource!.id,
              ),
            ).load(widget.api, widget.employee.token);
        draft = source.copyForNewOrder();
      }
      await _refreshCustomerForDocument(draft);
      final currentStyles = await _currentDraftStyles(draft);
      draft.styles
        ..clear()
        ..addAll(currentStyles);
      for (final line in draft.selectedLines) {
        if (line.style.id > 0) draft.editPrices.remove(line.key);
      }
      if (mounted) {
        setState(() {
          input.draft = draft;
          input.ready = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => input.saveError = requestFailure(e, '复制单据失败，请重试。'));
      }
    } finally {
      if (mounted) setState(() => input.restoring = false);
    }
  }

  Future<void> _copyOrder() async {
    final current = _draft;
    final source = widget.edit?.order;
    if (source != null || _hasSaleInput(current)) {
      await openSalesCopy(
        context,
        widget.api,
        widget.employee,
        source: source,
        current: current,
        workspace: _workspaceKey.currentState,
      );
      return;
    }
    final order = await showDialog<OrderRead>(
      context: context,
      builder: (_) => SearchPicker<OrderRead>(
        title: '选择要复制的订货单',
        hint: '搜索单号、客户或款号',
        label: (order) => order.code,
        code: (order) => [
          order.customerName,
          if ((order.multipleDueDates == true
                  ? '分款交期'
                  : order.summaryDueDate ?? order.dueDate)
              case final due? when due.isNotEmpty)
            '交货 $due',
        ].join(' · '),
        load: (query, page) async {
          final result = await widget.api.documentSummaries(
            token: widget.employee.token,
            path: ApiPath.ordersList,
            decode: OrderRead.fromJson,
            search: query,
            page: page,
          );
          return (
            items: result.items
                .where((order) => order.canCopy == true)
                .toList(),
            hasNext: result.hasNext,
          );
        },
      ),
    );
    if (mounted && order != null) {
      await openSalesCopy(
        context,
        widget.api,
        widget.employee,
        source: order,
        workspace: _workspaceKey.currentState,
      );
    }
  }

  bool _closingCopy = false;
  Future<bool> _canLeaveEditor() async {
    if (_busy || _leavingForm) return false;
    _leavingForm = true;
    try {
      if (widget.edit != null) {
        return !_input.dirty || await confirmDiscardChanges(context);
      }
      if (_input.ready && !_draft.hasPending) {
        final clear = await confirmClearDocument(context);
        if (clear == null || !mounted) return false;
        await _input.storage.write(clear ? OrderDraft() : _draft);
      }
      return true;
    } catch (_) {
      if (mounted) _message('无法保存复制草稿，请重试。');
      return false;
    } finally {
      _leavingForm = false;
    }
  }

  void _closeEditor([Object? result]) {
    final close = widget.onClose;
    if (close != null) {
      close(result);
    } else {
      Navigator.pop(context, result);
    }
  }

  Future<void> _leaveEditor() async {
    if (await _canLeaveEditor() && mounted) {
      if (widget.copying && widget.onClose == null) {
        setState(() => _closingCopy = true);
      }
      _closeEditor();
    }
  }

  Future<void> _loadEdit() async {
    final input = _input;
    setState(() {
      input.restoring = true;
      input.saveError = null;
    });
    try {
      final draft = await widget.edit!.load(widget.api, widget.employee.token);
      await _refreshCustomerForDocument(draft);
      if (mounted) {
        setState(() {
          input.draft = draft;
          input.ready = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => input.saveError = requestFailure(e, '读取单据失败，请重试。'));
      }
    } finally {
      if (mounted) setState(() => input.restoring = false);
    }
  }

  Future<void> _restore(_OrderInput input) async {
    if (input.restoring) return;
    setState(() => input.restoring = true);
    try {
      final restored = await input.storage.readForWorkspace();
      final draft = restored.active;
      await _restoreDraftPricing(draft);
      if (mounted) {
        setState(() {
          input.draft = draft;
          input.parkedCount = restored.parkedCount;
          input.ready = true;
        });
      }
    } catch (_) {
      if (mounted && input == _input) _message('单据录入内容读取失败，请重试。');
    } finally {
      if (mounted) setState(() => input.restoring = false);
    }
  }

  Future<void> _restoreDraftPricing(OrderDraft draft) async {
    if (draft.hasPending) return;
    draft.useCustomerPrices(keepManualAdjustments: true);
    try {
      await _refreshCustomerForDocument(draft);
    } catch (_) {
      // Offline drafts retain the last quote. The API checks it on submission.
    }
  }

  Future<void> _refreshCustomerForDocument(OrderDraft draft) async {
    final customer = draft.customer;
    if (customer == null || draft.hasPending) return;
    try {
      draft.customer = (await widget.api.customerRecord(
        widget.employee.token,
        customer.id,
        includeInactive: true,
      )).item;
    } on ApiFailure catch (e) {
      if (e.status != 403 && e.status != 404) rethrow;
    }
  }

  Future<List<StyleDetail>> _currentDraftStyles(OrderDraft draft) async {
    final refreshed = <StyleDetail>[];
    for (final style in draft.styles) {
      if (style.id <= 0) {
        refreshed.add(style);
        continue;
      }
      final current = await widget.api.style(widget.employee.token, style.id);
      final liveIds = current.skus.map((sku) => sku.id).toSet();
      if (draft.selectedLines.any(
        (line) => line.style.id == style.id && !liveIds.contains(line.sku.id),
      )) {
        throw ApiFailure(400, '款号 ${style.code} 的规格已变更，请核对商品资料。');
      }
      refreshed.add(current);
    }
    return refreshed;
  }

  Future<({List<Customer> items, bool hasNext})> _entryCustomers(
    String query,
    int page,
  ) async {
    final result = await widget.api.customers(
      widget.employee.token,
      query,
      page,
    );
    return (items: result.results, hasNext: result.next != null);
  }

  Future<void> _chooseEntryCustomer() async {
    final draft = _draft;
    final customer = await showDialog<Customer>(
      context: context,
      builder: (_) => SearchPicker<Customer>(
        title: '选择客户',
        hint: '搜索客户名称或编号',
        label: (customer) => customer.name,
        code: (customer) => customer.code,
        load: _entryCustomers,
      ),
    );
    if (mounted && draft == _draft && customer != null) {
      await _selectDraftCustomer(customer);
    }
  }

  Future<void> _selectDraftCustomer(Customer? customer) async {
    final draft = _draft;
    if (!_direct &&
        draft.customer != null &&
        draft.customer?.id != customer?.id &&
        (draft.hasDeposit ||
            (salesCents(widget.edit?.order?.depositPaidAmount) ?? BigInt.zero) >
                BigInt.zero)) {
      _message(widget.edit == null ? '更换客户前请先清空实收定金。' : '已收定金的订单不能更换客户。');
      return;
    }
    if (widget.edit == null ||
        !draft.hasCustomerPricing ||
        customer == null ||
        customer.id == draft.recordedPricingCustomerId) {
      _changeDraft(() => draft.customer = customer);
      return;
    }
    setState(() => _busy = true);
    try {
      final styles = await _currentDraftStyles(draft);
      if (!mounted || draft != _draft) return;
      _changeDraft(() {
        draft.customer = customer;
        draft.styles
          ..clear()
          ..addAll(styles);
      });
    } catch (e) {
      if (mounted) _message(requestFailure(e, '读取当前款号售价失败，请重试。'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refreshOrderPricing() async {
    final input = _input;
    final draft = input.draft;
    final customer = draft.customer;
    if (_busy || draft.hasPending || customer == null) return;
    setState(() => _busy = true);
    try {
      final fresh = await widget.api.customerRecord(
        widget.employee.token,
        customer.id,
        includeInactive: true,
      );
      final styles = await _currentDraftStyles(draft);
      if (!mounted || input != _input || draft != _draft) return;
      _changeDraft(() {
        draft.customer = fresh.item;
        draft.styles
          ..clear()
          ..addAll(styles);
        input.pricingRefreshRequired = false;
        input.saveError = null;
      });
    } catch (e) {
      if (mounted) {
        setState(() => input.saveError = requestFailure(e, '刷新价格失败，请重试。'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Widget _entryLookup<T extends Object>({
    required String label,
    required String hint,
    required T? value,
    required String Function(T) name,
    required String Function(T) code,
    required Future<({List<T> items, bool hasNext})> Function(String, int) load,
    required ValueChanged<T?> select,
    required bool editing,
    bool fixed = false,
    String Function(T)? selectedTooltip,
  }) => SalesFieldSurface(
    label: label,
    compact: true,
    child: Tooltip(
      message: value == null ? '' : selectedTooltip?.call(value) ?? '',
      child: editing
          ? ListFilterLookup<T>(
              label: label,
              allLabel: hint,
              value: value,
              name: name,
              code: code,
              load: load,
              showLabel: false,
              embedded: true,
              selectionOnly: fixed,
              allowEmpty: !fixed,
              onSelected: select,
            )
          : Text(
              value == null ? hint : name(value),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
    ),
  );

  Future<Style?> _pickStyleImage() =>
      pickStyleImage(context, widget.api, widget.employee.token);

  Future<void> _pickOrderProduct({bool images = false, int? row}) async {
    if (_busy || !_input.ready || _draft.hasPending) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    final draft = _draft;
    final direct = _direct;
    if (draft.saleLineCount >= maxSaleLines) {
      _message('明细最多可录入 $maxSaleLines 行。');
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    final initialStyle = images ? await _pickStyleImage() : null;
    if (!mounted || _draft != draft || (images && initialStyle == null)) {
      return;
    }
    var nextRow = row ?? draft.saleRows.length;
    final entryKey = GlobalKey<SaleCodeEntryState>();
    final customerAdjustment = draft.customer == null
        ? '0.00'
        : draft.customer?.pricingAdjustment;
    Widget entry([VoidCallback? close]) => SaleCodeEntry(
      key: entryKey,
      onClose: close,
      initialStyle: initialStyle,
      confirmedTotal: direct ? () => SaleDueLabel(draft.saleDue) : null,
      pickImage: _pickStyleImage,
      customerName: draft.customer?.name,
      direct: direct,
      customerSelected: draft.customer != null,
      customerPriceAdjustment: customerAdjustment,
      agreedPrice: draft.agreedPrice,
      styleEntry: (key, chosen, notes, confirmed, cancelled) {
        Widget photo(StyleDetail style, double size) => StylePhoto(
          api: widget.api,
          token: widget.employee.token,
          id: style.id,
          available:
              style.specification?.hasStyleImage ??
              style.hasStyleImage ??
              chosen.hasStyleImage,
          label: '${style.code} 款式图',
          size: size,
          thumbnail: true,
        );
        Future<StyleDetail> load() => _loadPickedStyle(draft, chosen.id);
        final hasExistingStyle = draft.selectedLines.any(
          (line) => line.style.id == chosen.id,
        );
        final initialTerms = _firstStyleTerms(draft, chosen.id);
        final available = maxSaleLines - draft.saleLineCount;

        void insert(StyleDetail style, StyleEntryResult result) {
          if (!mounted || _draft != draft || draft.hasPending) return;
          nextRow += _insertPickedStyle(draft, style, nextRow, result);
          confirmed();
        }

        if (direct) {
          return OrderStyleInlineEntry.direct(
            key: key,
            photo: photo,
            load: load,
            hasExistingStyle: hasExistingStyle,
            availableRows: available,
            customerPriceAdjustment: customerAdjustment,
            agreedPrice: draft.agreedPrice(chosen.id),
            initialNotes: notes,
            headerLabel: draft.labelRequirement ?? defaultLabelRequirement,
            initialLabelRequirement: _initialStyleLabel(draft, chosen.id),
            initialSewWashLabel: initialTerms?.sewWashLabel,
            initialIndependentPackaging:
                initialTerms?.independentPackaging ?? false,
            loadLabels: (page) =>
                widget.api.labelRequirements(widget.employee.token, page),
            onConfirm: insert,
            onCancel: cancelled,
          );
        }
        return OrderStyleInlineEntry(
          key: key,
          photo: photo,
          load: load,
          hasExistingStyle: hasExistingStyle,
          availableRows: available,
          customerPriceAdjustment: customerAdjustment,
          agreedPrice: draft.agreedPrice(chosen.id),
          headerLabel: draft.labelRequirement ?? defaultLabelRequirement,
          initialOrderDate: draft.businessDate?.split('T').first,
          initialDueDate: initialTerms?.dueDate ?? draft.dueDate,
          initialSewWashLabel: initialTerms?.sewWashLabel,
          initialIndependentPackaging:
              initialTerms?.independentPackaging ?? false,
          initialOrderType: draft.styles.any((style) => style.id == chosen.id)
              ? draft.orderTypeForStyle(chosen.id)
              : OrderLineType.order,
          initialLabelRequirement: _initialStyleLabel(draft, chosen.id),
          loadLabels: (page) =>
              widget.api.labelRequirements(widget.employee.token, page),
          onConfirm: insert,
          onCancel: cancelled,
        );
      },
      thumbnail: (item) => StylePhoto(
        key: ValueKey(item.id),
        api: widget.api,
        token: widget.employee.token,
        id: item.id,
        available: item.hasStyleImage,
        label: '${item.code} 款式图',
        size: 40,
        expandable: false,
      ),
      onHistory: _openSaleHistory,
      load: (query, page) =>
          widget.api.styles(widget.employee.token, query, page),
    );
    final workbench =
        _workspaceKey.currentState ?? WorkspaceDetails.maybeOf(context);
    if (workbench != null) {
      await workbench.openEditor<void>(
        (close) => entry(() => close(null)),
        confirmExit: () async =>
            await entryKey.currentState?.confirmExit() ?? true,
        onBack: () => entryKey.currentState?.back(),
      );
    } else {
      await Navigator.of(
        context,
      ).push<void>(MaterialPageRoute(builder: (_) => entry()));
    }
  }

  Future<StyleDetail> _loadPickedStyle(OrderDraft draft, int id) async {
    final cached = draft.styles.where((style) => style.id == id).firstOrNull;
    return cached != null && widget.edit == null
        ? cached
        : widget.api.style(widget.employee.token, id);
  }

  void _mergeStyle(OrderDraft draft, StyleDetail cached, StyleDetail style) {
    if (cached == style) return;
    draft.styles[draft.styles.indexOf(cached)] = StyleDetail.fromJson({
      ...style.toJson(),
      'skus': [
        for (final sku in {
          for (final s in [...cached.skus, ...style.skus]) s.id: s,
        }.values)
          sku.toJson(),
      ],
    });
  }

  Future<void> _pickDraftPriceMode(
    StyleDetail line,
    Sku row,
    int lineKey,
  ) async {
    final draft = _draft;
    if (_busy || draft.hasPending || line.id <= 0) return;
    setState(() => _busy = true);
    try {
      final style = await _loadPickedStyle(draft, line.id);
      if (!mounted || draft != _draft) return;
      final sku = style.skus.where((item) => item.id == row.id).firstOrNull;
      if (sku == null) {
        _message('款号 ${style.code} 的规格已变更，请核对商品资料。');
        return;
      }
      setState(() => _busy = false);
      final result = await pickLinePrice(
        context,
        draft,
        style,
        sku,
        lineKey: lineKey,
      );
      if (!mounted ||
          result == null ||
          draft != _draft ||
          !draft.styles.contains(line)) {
        return;
      }
      _changeDraft(() {
        _mergeStyle(draft, line, style);
        draft.setSkuPriceMode(
          lineKey,
          promotion: result.promotion,
          manual: result.manual,
          enteredPrice: result.enteredPrice,
        );
      });
    } catch (error) {
      if (mounted) _message(requestFailure(error, '读取款号售价失败，请重试。'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  OrderLineTerms? _firstStyleTerms(OrderDraft draft, int styleId) {
    for (final line in draft.selectedLines) {
      if (line.style.id == styleId && (draft.quantities[line.key] ?? 0) > 0) {
        return draft.orderLineTerms[line.key];
      }
    }
    return null;
  }

  void _updateStyleOptions(
    OrderDraft draft,
    StyleDetail style,
    OrderLineTerms options,
  ) {
    for (final line in draft.selectedLines) {
      if (line.style.id != style.id) continue;
      if ((draft.quantities[line.key] ?? 0) <= 0) continue;
      final old = draft.orderLineTerms[line.key] ?? const OrderLineTerms();
      draft.orderLineTerms[line.key] = old.withStyleOptions(
        sewWashLabel: options.sewWashLabel ?? old.sewWashLabel,
        independentPackaging: options.independentPackaging,
        dueDate: options.dueDate,
      );
    }
  }

  String _initialStyleLabel(OrderDraft draft, int styleId) {
    final labels = {
      for (final line in draft.selectedLines)
        if (line.style.id == styleId && (draft.quantities[line.key] ?? 0) > 0)
          draft.orderLineTerms[line.key]?.labelOverride ??
              draft.labelRequirement ??
              defaultLabelRequirement,
    };
    if (labels.isEmpty && _direct) {
      return draft.labelRequirement ?? defaultLabelRequirement;
    }
    return labels.length == 1 ? labels.single : defaultLabelRequirement;
  }

  void _applyStyleLabel(OrderDraft draft, StyleDetail style, String label) {
    for (final line in draft.selectedLines) {
      if (line.style.id != style.id) continue;
      if ((draft.quantities[line.key] ?? 0) <= 0) continue;
      draft.orderLineTerms[line.key] =
          (draft.orderLineTerms[line.key] ?? const OrderLineTerms()).withLabel(
            label,
          );
    }
  }

  int _insertPickedStyle(
    OrderDraft draft,
    StyleDetail style,
    int row,
    StyleEntryResult result,
  ) {
    final cached = draft.styles
        .where((item) => item.id == style.id)
        .firstOrNull;
    late final Map<int, int> inserted;
    _changeDraft(() {
      inserted = draft.insertSaleSkus(row, result.added);
      final shared = result.newLine.selection.terms;
      if (cached == null) {
        draft.styles.add(style);
      } else {
        if (result.changeShared) _updateStyleOptions(draft, cached, shared);
        if (result.changeLabel && shared.labelOverride != null) {
          _applyStyleLabel(draft, cached, shared.labelOverride!);
        }
        if (widget.edit != null) _mergeStyle(draft, cached, style);
      }
      if (result.orderType case final type?) {
        draft.styleOrderTypes[style.id] = type;
      }
      final line = result.newLine;
      for (final id in inserted.values) {
        draft.orderLineTerms[id] = line.selection.terms;
        final notes = line.selection.notes;
        if (notes.isEmpty) {
          draft.lineNotes.remove(id);
        } else {
          draft.lineNotes[id] = notes;
        }
        draft.setSkuPriceMode(
          id,
          promotion: line.promotion,
          manual: line.price.manual,
          enteredPrice: line.price.enteredPrice,
        );
      }
    });
    return inserted.length;
  }

  Future<void> _removeOrderProduct(
    StyleDetail style, [
    Sku? sku,
    int? lineKey,
  ]) async {
    final ids = lineKey == null
        ? {
            for (final line in _draft.selectedLines)
              if (line.style.id == style.id) line.key,
          }
        : {lineKey};
    if (ids.any(
      (id) =>
          (_draft.quantities[id] ?? 0) > 0 ||
          (_draft.lineNotes[id]?.isNotEmpty ?? false),
    )) {
      final remove = await showDialog<bool>(
        context: context,
        builder: (context) => TabletDialog(
          title: Text(
            sku == null
                ? '移除 ${style.code}'
                : '移除 ${style.code} ${sku.color} / ${sku.size}',
          ),
          content: Text(sku == null ? '此款的数量和规格备注会一并清除。' : '该规格的数量和备注会一并清除。'),
          actions: [
            td.TButton(
              style: tabletButtonStyle,
              variant: td.TButtonVariant.text,
              colorPreset: td.TButtonColorPreset.primary,
              size: td.TButtonSize.small,
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            td.TButton(
              style: tabletButtonStyle,
              colorPreset: td.TButtonColorPreset.danger,
              size: td.TButtonSize.small,
              onPressed: () => Navigator.pop(context, true),
              child: const Text('移除'),
            ),
          ],
        ),
      );
      if (!mounted || remove != true) return;
    }
    _changeDraft(() {
      _draft.removeSaleSkus(ids);
      if (!_draft.selectedLines.any((line) => line.style.id == style.id)) {
        _draft.styles.remove(style);
        _draft.styleOrderTypes.remove(style.id);
      }
    });
  }

  Future<void> _logout() async {
    if (_busy) return;
    if (await _workspaceKey.currentState?.closeEditors() == false || !mounted) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      if (!mounted) return;
      await _storeOrderInput();
      if (!mounted) return;
      await widget.onLogout();
    } catch (error) {
      if (mounted) {
        _message(error is ApiFailure ? error.message : '操作失败，请检查存储或网络后重试。');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveSaleDraft() async {
    if (_busy) return;
    final input = _input;
    final label = _direct ? '销售单' : '销售订货';
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await input.storage.write(input.draft);
      input.dirty = false;
      if (mounted) _message('$label草稿已保存到本机。');
    } catch (_) {
      if (mounted) _message('草稿保存失败，请重试。');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool _hasSaleInput(OrderDraft draft) =>
      draft.hasLines ||
      draft.customer != null ||
      draft.dueDate != null ||
      draft.orderType != OrderType.regular ||
      draft.businessDate != null ||
      draft.paymentMethod != null ||
      draft.depositPercent != null ||
      draft.depositInput.trim().isNotEmpty ||
      draft.depositMethod != null ||
      draft.paymentTermDays != null ||
      draft.requireOrderLabel == true ||
      draft.clerk != null ||
      draft.notes.trim().isNotEmpty ||
      draft.salePaid != BigInt.zero ||
      (draft.labelRequirement != null &&
          draft.labelRequirement != defaultLabelRequirement);

  Future<void> _parkSaleDraft() async {
    if (_busy) return;
    final input = _input;
    if (!_hasSaleInput(input.draft)) {
      _message('请先录入要挂单的内容。');
      return;
    }
    setState(() => _busy = true);
    try {
      await input.storage.parkSale(input.draft);
      if (!mounted) return;
      setState(() {
        input.parkedCount++;
        input.draft = OrderDraft();
        input.dirty = false;
        input.saveError = null;
      });
      _message('已挂单，可在首页「继续办理」中选择挂单。');
    } catch (_) {
      if (mounted) _message('挂单保存失败，请重试。');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _takeUnsubmittedSale() async {
    final input = _input;
    final current = input.draft;
    if (_busy || !input.ready || current.hasPending) return;
    try {
      final saved = await input.storage.read();
      final parked = (await input.storage.parkedSales()).reversed.toList();
      if (!mounted || _draft != current) return;
      final savedAvailable =
          _hasSaleInput(saved) && saved.encode() != current.encode();
      if (!savedAvailable && parked.isEmpty) {
        _message('暂无可取回的草稿或挂单。');
        return;
      }
      final chosen = await showDialog<int>(
        context: context,
        builder: (context) => TabletDialog(
          title: const Text('取回草稿或挂单'),
          content: SizedBox(
            height: 280,
            child: ListView(
              children: [
                if (savedAvailable)
                  ListTile(
                    title: const Text('本机草稿'),
                    subtitle: Text(
                      '${saved.customer?.name ?? '未选客户'} · ${saved.total} 件',
                    ),
                    onTap: () => Navigator.pop(context, -1),
                  ),
                for (final (index, sale) in parked.indexed)
                  ListTile(
                    title: Text(sale.draft.customer?.name ?? '未选客户'),
                    subtitle: Text(
                      '${sale.draft.total} 件 · ${DateTime.parse(sale.savedAt).toLocal().toString().substring(0, 16)}',
                    ),
                    onTap: () => Navigator.pop(context, index),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
          ],
        ),
      );
      if (!mounted || chosen == null || _draft != current) return;
      if (_hasSaleInput(current)) {
        final replace = await showDialog<bool>(
          context: context,
          builder: (context) => TabletDialog(
            title: const Text('替换当前录入'),
            content: const Text('取回后将替换当前录入内容。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('取消'),
              ),
              TabletAction(
                '确认取回',
                primary: true,
                onPressed: () => Navigator.pop(context, true),
              ),
            ],
          ),
        );
        if (!mounted || replace != true || _draft != current) return;
      }
      setState(() => _busy = true);
      try {
        final restored = chosen == -1 ? saved : parked[chosen].draft;
        await _restoreDraftPricing(restored);
        if (!mounted || _draft != current) return;
        if (chosen != -1) await input.storage.takeParkedSale(parked[chosen]);
        if (!mounted) return;
        setState(() {
          input.draft = restored;
          input.parkedCount = parked.length - (chosen == -1 ? 0 : 1);
          input.dirty = false;
          input.saveError = null;
        });
        _message('已取回录入内容。');
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    } catch (_) {
      if (mounted) _message('无法取回录入内容，请重试。');
    }
  }

  Future<void> _pasteSaleLines() async {
    final draft = _draft;
    try {
      final clipboard = await Clipboard.getData(Clipboard.kTextPlain);
      if (!mounted || _draft != draft) return;
      var pasted = clipboard?.text ?? '';
      final text = await showDialog<String>(
        context: context,
        builder: (context) => TabletDialog(
          width: 570,
          title: const Text('粘贴货品明细'),
          content: TextFormField(
            initialValue: pasted,
            onChanged: (value) => pasted = value,
            minLines: 4,
            maxLines: 8,
            decoration: const InputDecoration(hintText: '从表格复制四列：款号、颜色、尺码、数量'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            TabletAction(
              '导入明细',
              primary: true,
              onPressed: () => Navigator.pop(context, pasted),
            ),
          ],
        ),
      );
      if (!mounted || text == null || _draft != draft) return;
      final lines = parseSaleClipboard(text);
      setState(() => _busy = true);
      try {
        final resolved = await resolveSaleClipboard(
          widget.api,
          widget.employee.token,
          draft,
          lines,
        );
        if (!mounted || _draft != draft) return;
        _changeDraft(() {
          draft.styles.addAll(resolved.styles);
          final shared = <int, OrderLineTerms>{};
          for (final styleId in resolved.rows.map((r) => r.styleId).toSet()) {
            if (!_direct) {
              draft.styleOrderTypes[styleId] = draft.orderTypeForStyle(styleId);
            }
            final previous = _firstStyleTerms(draft, styleId);
            if (_direct && previous == null) continue;
            shared[styleId] = OrderLineTerms(
              labelOverride: _initialStyleLabel(draft, styleId),
              sewWashLabel: previous?.sewWashLabel,
              independentPackaging: previous?.independentPackaging ?? false,
              dueDate: _direct ? null : previous?.dueDate,
            );
          }
          final first = draft.saleRows.indexOf(null);
          var index = first < 0 ? draft.saleRows.length : first;
          for (final row in resolved.rows) {
            final inserted = draft.insertSaleSkus(index++, {
              row.skuId: row.quantity,
            });
            if (shared[row.styleId] case final terms?) {
              draft.orderLineTerms[inserted[row.skuId]!] = terms;
            }
          }
        });
        _message('已导入 ${lines.length} 行货品明细。');
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    } catch (error) {
      if (mounted) {
        _message(
          error is FormatException
              ? error.message
              : requestFailure(error, '粘贴明细失败，请重试。'),
        );
      }
    }
  }

  Future<void> _copySaleLines() async {
    final draft = _draft;
    final productByLine = {
      for (final line in draft.selectedLines) line.key: line,
    };
    final lines = <String>[];
    for (final row in draft.saleRows.nonNulls) {
      final item = productByLine[row.lineKey];
      final quantity = draft.quantities[row.lineKey] ?? 0;
      if (item != null && quantity > 0) {
        lines.add(
          [item.style.code, item.sku.color, item.sku.size, quantity].join('\t'),
        );
      }
    }
    if (lines.isEmpty) {
      _message('暂无可复制的款号明细。');
      return;
    }
    try {
      await Clipboard.setData(
        ClipboardData(text: ['款号\t颜色\t尺码\t数量', ...lines].join('\n')),
      );
      if (mounted) _message('已复制 ${lines.length} 行款号明细。');
    } catch (_) {
      if (mounted) _message('复制失败，请重试。');
    }
  }

  Future<void> _showCurrentOrder() async {
    final draft = _draft;
    final amount = draft.estimatedAmount;
    await showDialog<void>(
      context: context,
      builder: (context) => TabletDialog(
        title: const Text('本单查询'),
        content: SizedBox(
          width: 460,
          height: 260,
          child: ListView(
            children: [
              ListTile(
                title: Text(draft.customer?.name ?? '未选客户'),
                subtitle: Text(
                  '${draft.total} 件 · 预计金额 ${amount == null ? '—' : '¥${displayDecimal(amount)}'}',
                ),
              ),
              for (final (:key, :style, :sku) in draft.selectedLines)
                if ((draft.quantities[key] ?? 0) > 0)
                  ListTile(
                    title: Text('${style.code} · ${sku.color} / ${sku.size}'),
                    trailing: Text('${draft.quantities[key]} 件'),
                  ),
              for (final line in draft.specialLines)
                ListTile(
                  title: Text(line.specialName ?? ''),
                  trailing: Text('${line.quantity} 件'),
                ),
            ],
          ),
        ),
        actions: [TabletAction('关闭', onPressed: () => Navigator.pop(context))],
      ),
    );
  }

  Future<void> _openSaleHistory() async {
    final customerId = _draft.customer?.id;
    final selected = await showDialog<ShipmentRead>(
      context: context,
      builder: (_) => SearchPicker<ShipmentRead>(
        title: customerId == null ? '销售历史记录' : '当前客户的销售记录',
        hint: '搜索销售单号、订货单号或款号',
        label: (record) => record.code,
        code: (record) =>
            '${customerDocumentLabel(record.customerCode, record.customer)} · ${record.businessDate ?? displayDate(record.postedAt)} · ${record.quantity} 件',
        load: (search, page) async {
          final result = await widget.api.documentSummaries(
            token: widget.employee.token,
            path: ApiPath.shipmentsList,
            decode: ShipmentRead.fromJson,
            search: search,
            page: page,
            query: {if (customerId != null) 'customer_id': '$customerId'},
          );
          return (items: result.items, hasNext: result.hasNext);
        },
      ),
    );
    if (!mounted || selected == null) return;
    try {
      final shipment = ShipmentRead.fromJson(
        await widget.api.documentRequest(
          widget.employee.token,
          ApiPath.shipmentsRetrieve(selected.id),
        ),
      );
      if (!mounted) return;
      await showShipmentDetails(
        context,
        shipment,
        api: widget.api,
        token: widget.employee.token,
        employee: widget.employee,
        expandInWorkspace: false,
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(requestFailure(error, '销售单加载失败，请重试。'))),
        );
      }
    }
  }

  Future<void> _storeOrderInput() async {
    for (final input in [_orderInput, _shipmentInput]) {
      if (input.dirty) {
        await input.storage.write(input.draft);
        input.dirty = false;
      }
    }
  }

  Future<void> _pickDueDate(BuildContext anchor) async {
    final date = await showWheelDatePicker(
      anchor,
      initial: DateTime.tryParse(_draft.dueDate ?? ''),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (mounted && date != null) {
      _changeDraft(
        () => _draft.dueDate = date.toIso8601String().split('T').first,
      );
    }
  }

  Future<void> _pickPaymentMethod() async {
    final code = await showDialog<String>(
      context: context,
      builder: (context) => TabletDialog.choices(
        title: const Text('付款方式'),
        children: [
          for (final method in PaymentMethod.values)
            ListTile(
              title: Text(method.label),
              selected: method == _draft.paymentMethod,
              trailing: method == _draft.paymentMethod
                  ? const Icon(Icons.check)
                  : null,
              onTap: () => Navigator.pop(context, method.code),
            ),
          ListTile(
            title: const Text('未指定'),
            onTap: () => Navigator.pop(context, ''),
          ),
        ],
      ),
    );
    if (!mounted || code == null) return;
    _changeDraft(() => _draft.paymentMethod = PaymentMethod.fromCode(code));
  }

  Future<void> _submitOrder() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final input = _input;
    final draft = input.draft;
    final direct = _direct;
    final documentType = direct ? '发货单' : '订单';
    final retry = draft.hasPending;
    const button = '保存';
    setState(() {
      _busy = true;
      input.saveError = null;
    });
    String? confirmedCode;
    if (widget.edit case final edit?) {
      try {
        final saved = await edit.save(widget.api, widget.employee.token, draft);
        if (mounted) _closeEditor(saved);
      } catch (e) {
        if (mounted) {
          setState(() {
            input.pricingRefreshRequired =
                e is ApiFailure && e.code == 'sale_price_changed';
            input.saveError = requestFailure(
              e,
              '保存失败，请核对后重试。',
              linePositions: draft.submittedLinePositions,
            );
          });
        }
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }
    try {
      if (!draft.hasPending) {
        if (direct) {
          draft.pendingShipment = DirectShipmentWrite(
            businessDate: draft.businessDate,
            customerId: draft.customer!.id,
            warehouseId: widget.employee.defaultWarehouse!.id,
            useDefaultWarehouse: true,
            paymentBreakdown: draft.paymentBreakdown,
            debtTransfers: draft.debtTransfers.isEmpty
                ? null
                : draft.debtTransfers,
            clerkId: draft.clerk?.id,
            notes: draft.notes.trim(),
            labelRequirement: draft.labelRequirement,
            requestKey: newRequestKey(),
            lines: draft.saleItems.toList(),
          );
        } else {
          if (draft.hasDeposit) {
            if (!await widget.api.canRecordOrderDeposit(
              widget.employee.token,
            )) {
              throw const ApiFailure(403, '当前账号没有登记订货定金的权限，请联系管理员。');
            }
            if (!mounted) return;
          }
          draft.pending = draft.newOrderRequest(newRequestKey());
        }
      }
      await input.storage.write(draft);
      confirmedCode = direct
          ? (await widget.api.directShipment(
              widget.employee.token,
              draft.pendingShipment!,
            )).code
          : (await widget.api.confirmOrder(
              widget.employee.token,
              draft.pending!,
            )).code;
      final clean = OrderDraft();
      await input.storage.write(clean);
      if (!mounted) return;
      setState(() {
        input.draft = clean;
        input.dirty = false;
        _savedDocumentRevision++;
        if (direct) {
          _showDirectForm = false;
        } else {
          _showOrderForm = false;
        }
      });
      _message('$documentType $confirmedCode 已保存。');
      if (widget.copying) _closeEditor(true);
    } catch (error) {
      if (error is ApiFailure &&
          (error.status == 400 ||
              (!retry &&
                  draft.pending?.depositPaidAmount != null &&
                  const {403, 404, 405}.contains(error.status)))) {
        draft.pending = null;
        draft.pendingShipment = null;
        try {
          await input.storage.write(draft);
        } catch (_) {
          input.dirty = true;
          if (mounted) _message('设备无法保留单据录入内容。');
        }
      }
      if (mounted) {
        final message = confirmedCode == null
            ? requestFailure(
                error,
                '保存结果暂未确认，请重试$button。',
                linePositions: draft.submittedLinePositions,
              )
            : '$documentType $confirmedCode 已保存，请重试以完成本机记录清理。';
        setState(() {
          input.pricingRefreshRequired =
              error is ApiFailure && error.code == 'sale_price_changed';
          input.saveError = message;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _editorPage() =>
      Scaffold(body: SafeArea(child: _buildCustomerOrder()));

  String get _documentTitle {
    if (_direct) {
      if (widget.saleCopySource case final sale?) {
        return '复制为现货销售单 · ${sale.code}（按当前货品售价）';
      }
      return widget.edit == null ? '现货销售单' : '编辑销售单 · ${widget.edit!.code}';
    }
    if (widget.copying) {
      return widget.copySource == null
          ? '复制订货单'
          : '复制订货单 · ${widget.copySource!.code}';
    }
    return widget.edit == null ? '新增客户订货' : '编辑订货单 · ${widget.edit!.code}';
  }

  @override
  Widget build(BuildContext context) => widget.onClose != null
      ? _editorPage()
      : widget.edit != null
      ? TabletFormExitGuard(
          dirty: _input.dirty,
          saving: _busy,
          child: _editorPage(),
        )
      : widget.copying
      ? PopScope(
          canPop: !_busy && _closingCopy,
          onPopInvokedWithResult: (popped, _) {
            if (!popped && !_busy) unawaited(_leaveEditor());
          },
          child: _editorPage(),
        )
      : PopScope(
          canPop: !_isOrderFormOpen,
          onPopInvokedWithResult: (popped, _) {
            if (!popped &&
                _isOrderFormOpen &&
                _workspaceKey.currentState?.hasEditor != true) {
              unawaited(_openOrderForm(false));
            }
          },
          child: SalesShell(
            workEnabled: _workEnabled,
            section: _section,
            homeIdentity: [
              '欢迎回来，${widget.employee.username}',
              if (widget.employee.defaultWarehouse case final warehouse?)
                warehouse.name,
            ].join('  ·  '),
            workspaceKey: _workspaceKey,
            onOpenGallery: widget.galleryAvailable
                ? () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => const DesignSystemGallery(),
                    ),
                  )
                : null,
            onNavigate: _navigate,
            onScan: _busy ? null : _openScanner,
            onLogout: _busy ? null : _logout,
            updateNotice: AppUpdateNotice(
              visible:
                  !_busy &&
                  _section != SalesSection.appUpdate &&
                  (TabletAccess.of(context)?.permits('appUpdate') ?? true),
              onOpen: () =>
                  _navigate(SalesSection.appUpdate, checkForUpdate: true),
            ),
            child: TabletAccess.of(context)?.allows(_section.name) == false
                ? const Center(child: Text('当前岗位未开放安卓菜单，请联系管理员。'))
                : _section == SalesSection.fulfillment ||
                      _section == SalesSection.orders
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      Visibility(
                        visible: !_isOrderFormOpen,
                        maintainState: true,
                        child: _buildListOrModule(),
                      ),
                      if (_isOrderFormOpen)
                        TabletEscapeScope(
                          onEscape: () => Navigator.maybePop(context),
                          child: _buildCustomerOrder(),
                        ),
                    ],
                  )
                : _buildListOrModule(),
          ),
        );

  Future<void> _openEntry(SalesSection section, {bool parked = false}) async {
    if (_busy) return;
    await _navigate(section);
    if (!mounted || _section != section || !await _openOrderForm(true)) return;
    if (parked && mounted && _section == section) await _takeUnsubmittedSale();
  }

  Iterable<ResumeTask> _resumeTasks(_OrderInput input) sync* {
    final direct = input.storage.direct;
    final section = direct ? SalesSection.fulfillment : SalesSection.orders;
    if (TabletAccess.of(context)?.allows(section.name) == false) return;
    final kind = direct ? '现货销售' : '客户订货';
    final icon = direct
        ? Icons.receipt_long_outlined
        : Icons.assignment_outlined;
    if (!input.ready) {
      if (!input.restoring) {
        yield ResumeTask(
          name: '本机草稿',
          kind: kind,
          icon: icon,
          state: '读取失败',
          quantity: '—',
          action: '重新读取',
          warning: true,
          onOpen: () => _restore(input),
        );
      }
      return;
    }
    final draft = input.draft;
    if (draft.hasPending || _hasSaleInput(draft)) {
      final style = draft.styles.firstOrNull;
      yield ResumeTask(
        name: draft.customer?.name ?? '未选客户',
        kind: kind,
        icon: icon,
        state: draft.hasPending ? '结果待确认' : '本机草稿',
        warning: draft.hasPending,
        quantity: '${draft.total} 件',
        action: draft.hasPending ? '核对结果' : '继续开单',
        onOpen: () => _openEntry(section),
        thumbnail:
            style != null &&
                (style.specification?.hasStyleImage ?? style.hasStyleImage) ==
                    true
            ? StylePhoto(
                api: widget.api,
                token: widget.employee.token,
                id: style.id,
                label: '${style.code} 款式图',
                size: 40,
                thumbnail: true,
                expandable: false,
              )
            : null,
      );
    }
    if (input.parkedCount > 0 && !draft.hasPending) {
      yield ResumeTask(
        name: '未保存的销售单',
        kind: kind,
        icon: icon,
        state: '已挂单',
        quantity: '${input.parkedCount} 单',
        action: '选择挂单',
        onOpen: () => _openEntry(section, parked: true),
      );
    }
  }

  Widget _buildListOrModule() => switch (_section) {
    SalesSection.fulfillment => OrderFulfillment(
      refreshRevision: _savedDocumentRevision,
      api: widget.api,
      employee: widget.employee,
      onOpenDirectShipment: () => _openOrderForm(true),
    ),
    _ => WorkspacePages(
      key: ValueKey((_section, _scanRevision)),
      section: _section,
      refreshRevision: _savedDocumentRevision,
      api: widget.api,
      employee: widget.employee,
      onNewOrder: () => _openEntry(SalesSection.orders),
      onDirectSale: () => _openEntry(SalesSection.fulfillment),
      onStock: () => _navigate(SalesSection.products, stockFirst: true),
      stockFirst: _openStockFirst,
      restoringDrafts: _orderInput.restoring || _shipmentInput.restoring,
      homeTasks: _section == SalesSection.home
          ? [..._resumeTasks(_orderInput), ..._resumeTasks(_shipmentInput)]
          : const [],
      scannedCode: _scannedCode,
      onChangePassword: (current, next) async {
        await _storeOrderInput();
        await widget.api.changePassword(widget.employee.token, current, next);
        if (mounted) widget.onPasswordChanged();
      },
      beforeAppUpdate: _storeOrderInput,
      checkForUpdateOnOpen: _checkForUpdateOnOpen,
    ),
  };

  Widget _buildCustomerOrder() {
    final input = _input;
    final direct = _direct;
    final editing = !_draft.hasPending;
    final estimatedAmount = _draft.estimatedAmount;
    final recorded = widget.edit?.order;
    final deposit = recorded == null
        ? _draft.depositCents ?? BigInt.zero
        : (salesCents(recorded.depositPaidAmount) ?? BigInt.zero) -
              (salesCents(recorded.depositRefundedAmount) ?? BigInt.zero);
    final orderTotal = _draft.total > 0
        ? signedSalesCents(estimatedAmount)
        : null;
    final remaining = orderTotal == null ? null : orderTotal - deposit;
    final customerId = _draft.customer?.id;
    final canEdit = input.ready && editing && !_busy;
    final invalidPrices = _draft.invalidSkuPrices.toList();
    final missingPrices = <String>{}, missingPromotions = <String>{};
    for (final (:key, :style, :sku) in invalidPrices) {
      if (_draft.customerUnitPrice(style, sku, lineKey: key) == null) {
        (_draft.promotionSkus.contains(key) ? missingPromotions : missingPrices)
            .add(style.code);
      }
    }
    final invalidAdjustments = {
      for (final line in invalidPrices)
        if (_draft.customerUnitPrice(line.style, line.sku, lineKey: line.key) !=
            null)
          line.style.code,
    };
    final saveIssues = <String>[
      if (editing) ...[
        if (customerId == null) '请选择客户。',
        if (!direct && widget.edit == null) ?_draft.depositError,
        if (!direct && !_draft.labelSelectionValid) '请选择定标要求。',
        if (_draft.total <= 0) '请录入订货或开单数量。',
        if (missingPromotions.isNotEmpty)
          '${missingPromotions.join('、')} 特价已失效。请点明细单价改用正常价，或补齐特价后刷新价格。',
        if (missingPrices.isNotEmpty)
          '${missingPrices.join('、')} 未设置单价。请在货品管理补齐售价后刷新价格。',
        if (invalidAdjustments.isNotEmpty)
          '请核对 ${invalidAdjustments.join('、')} 的售价和调价，成交单价须为有效的非负金额。',
        if (direct) ...[
          if (widget.edit != null && _draft.clerk == null) '请选择经手人。',
          if (widget.edit == null && widget.employee.defaultWarehouse == null)
            '请联系管理员设置默认发货仓库。',
          if (_draft.total > 0 &&
              estimatedAmount == null &&
              invalidPrices.isEmpty)
            '请为货品填写有效的成交单价。',
          if (_draft.hasInvalidSaleDiscount) '请核对货品折扣。',
          ?_draft.salePaymentError,
        ],
      ],
    ];
    final showPriceRefresh =
        customerId != null &&
        editing &&
        (missingPrices.isNotEmpty ||
            missingPromotions.isNotEmpty ||
            input.pricingRefreshRequired);
    final canSave =
        input.ready && !input.pricingRefreshRequired && saveIssues.isEmpty;
    final save = TabletAction.documentSave(
      !editing
          ? '重试保存'
          : direct
          ? '保存并记账'
          : '保存',
      onPressed: _busy || !canSave ? null : _submitOrder,
    );
    final back = TabletAction(
      '返回',
      onPressed: _busy
          ? null
          : widget.copying
          ? _leaveEditor
          : widget.edit == null
          ? () => _openOrderForm(false)
          : _leaveEditor,
    );
    final paste = TabletAction(
      '粘贴',
      icon: Icons.content_paste_outlined,
      onPressed: canEdit ? _pasteSaleLines : null,
    );
    final pictures = TabletAction(
      '图片选款',
      icon: Icons.image_outlined,
      onPressed: canEdit ? () => _pickOrderProduct(images: true) : null,
    );
    final canPark = canEdit && widget.edit == null && !widget.copying;
    final park = TabletAction(
      '挂单',
      icon: Icons.pause_circle_outline,
      onPressed: canPark ? _parkSaleDraft : null,
    );
    final canCopy =
        !direct &&
        !widget.copying &&
        (widget.edit == null || widget.edit!.order?.canCopy == true);
    final copy = canCopy
        ? TabletAction(
            '复制',
            icon: Icons.copy_outlined,
            onPressed: canEdit ? _copyOrder : null,
          )
        : null;
    return Column(
      key: ValueKey(direct),
      children: [
        SaleEntryToolbar(
          title: _documentTitle,
          editing: widget.edit != null,
          pending: !editing,
          compactSale: _compactSale,
          onToggleDensity: () => setState(() => _compactSale = !_compactSale),
          save: save,
          back: back,
          priorityTool: copy ?? pictures,
          tools: [pictures, ?copy, paste, park],
          more: [
            TabletAction('特殊货品', onPressed: canEdit ? _editSpecialGoods : null),
            if (direct)
              TabletAction('历史记录', onPressed: _busy ? null : _openSaleHistory)
            else
              TabletAction(
                '本单查询',
                onPressed: canEdit ? _showCurrentOrder : null,
              ),
            if (widget.edit == null)
              TabletAction('保存草稿', onPressed: canEdit ? _saveSaleDraft : null),
            if (!direct || widget.edit == null)
              TabletAction('复制明细', onPressed: canEdit ? _copySaleLines : null),
          ],
        ),
        if (input.ready &&
            editing &&
            (saveIssues.isNotEmpty || showPriceRefresh))
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child:
                        customerId == null ||
                            (_draft.total <= 0 && _draft.depositError == null)
                        ? Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: !canEdit
                                  ? null
                                  : customerId == null
                                  ? _chooseEntryCustomer
                                  : () => _pickOrderProduct(),
                              icon: const Icon(Icons.arrow_forward, size: 18),
                              label: Text(
                                customerId == null ? '请先选择客户' : '请添加货品并录入数量',
                              ),
                            ),
                          )
                        : Tooltip(
                            message: saveIssues.join(' '),
                            child: Text(
                              input.pricingRefreshRequired
                                  ? '客户或商品价格已变更，请刷新价格。'
                                  : saveIssues.join(' '),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                  ),
                ),
                if (showPriceRefresh)
                  TabletAction(
                    '刷新价格',
                    onPressed: _busy ? null : _refreshOrderPricing,
                  ),
              ],
            ),
          ),
        Expanded(
          child: AbsorbPointer(
            absorbing: _busy,
            child: ListView(
              padding: EdgeInsets.symmetric(
                horizontal: 10,
                vertical: _compactSale ? 8 : 10,
              ),
              children: [
                if (!editing)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 6),
                    child: Text(
                      '上次保存结果待确认',
                      style: TextStyle(
                        color: salesMuted,
                        fontSize: TabletUi.tableText,
                      ),
                    ),
                  )
                else
                  const SizedBox.shrink(),
                if (!input.ready)
                  Center(
                    child: input.restoring
                        ? const td.TLoading()
                        : td.TButton(
                            style: tabletButtonStyle,
                            variant: td.TButtonVariant.outline,
                            size: td.TButtonSize.small,
                            onPressed: widget.copying
                                ? _loadCopy
                                : widget.edit == null
                                ? () => _restore(input)
                                : _loadEdit,
                            child: const Text('重试读取单据录入内容'),
                          ),
                  ),
                if (input.ready)
                  OrderDraftForm(
                    draft: _draft,
                    compactSale: _compactSale,
                    direct: direct,
                    orderLineEntry: !direct,
                    depositEntry: !direct && widget.edit == null,
                    onDepositChanged: !direct && widget.edit == null && canEdit
                        ? (amount, method) => _changeDraft(() {
                            _draft.depositInput = amount;
                            _draft.depositMethod = method;
                          })
                        : null,
                    onSetOrderLabel: canEdit
                        ? (value) => _changeDraft(() {
                            _draft.requireOrderLabel = value;
                            _draft.labelRequirement = defaultLabelRequirement;
                          })
                        : null,
                    onOrderPaymentTerms: canEdit
                        ? () async {
                            final draft = _draft;
                            final terms = await editOrderPaymentTerms(
                              context,
                              percent: draft.depositPercent,
                              days: draft.paymentTermDays,
                              amount: draft.estimatedAmount,
                            );
                            if (mounted && terms != null && _draft == draft) {
                              _changeDraft(() {
                                draft.depositPercent = terms.percent;
                                draft.paymentTermDays = terms.days;
                              });
                            }
                          }
                        : null,
                    onEditOrderLine: canEdit
                        ? (style, sku, id) async {
                            final draft = _draft;
                            var orderType = draft.orderTypeForStyle(style.id);
                            final next = await editOrderLineTerms(
                              context,
                              initialOrderDate: draft.businessDate
                                  ?.split('T')
                                  .first,
                              orderTypeField: direct
                                  ? null
                                  : StatefulBuilder(
                                      builder: (_, setFieldState) =>
                                          OrderStyleTypeField(
                                            value: orderType,
                                            onChanged: (type) => setFieldState(
                                              () => orderType = type,
                                            ),
                                          ),
                                    ),
                              initial: (
                                terms:
                                    draft.orderLineTerms[id] ??
                                    const OrderLineTerms(),
                                notes: draft.lineNotes[id] ?? '',
                              ),
                              headerLabel:
                                  draft.labelRequirement ??
                                  defaultLabelRequirement,
                              labels: (page) => widget.api.labelRequirements(
                                widget.employee.token,
                                page,
                              ),
                              loadSizes: () async =>
                                  style.specification ??
                                  (style.id > 0
                                      ? (await widget.api.style(
                                          widget.employee.token,
                                          style.id,
                                        )).specification
                                      : null),
                            );
                            if (mounted && next != null && _draft == draft) {
                              _changeDraft(() {
                                if (!direct) {
                                  draft.styleOrderTypes[style.id] = orderType;
                                }
                                final label = next.terms.labelOverride;
                                if (label != null &&
                                    label !=
                                        draft
                                            .orderLineTerms[id]
                                            ?.labelOverride) {
                                  _applyStyleLabel(draft, style, label);
                                }
                                _updateStyleOptions(draft, style, next.terms);
                                draft.orderLineTerms[id] = next.terms;
                                draft.lineNotes[id] = next.notes;
                              });
                            }
                          }
                        : null,
                    stylePhoto: (style) => StylePhoto(
                      api: widget.api,
                      token: widget.employee.token,
                      id: style.id,
                      label: '${style.code} 款式图',
                      size: direct ? 34 : 40,
                      available:
                          style.specification?.hasStyleImage ??
                          style.hasStyleImage,
                    ),
                    customerLookup: _entryLookup<Customer>(
                      label: '客户',
                      hint: '选择客户',
                      value: _draft.customer,
                      editing: editing,
                      name: (v) => customerDocumentLabel(v.code, v.name),
                      code: (_) => '',
                      selectedTooltip: (v) =>
                          customerDocumentLabel(v.code, v.name),
                      select: _selectDraftCustomer,
                      load: _entryCustomers,
                    ),
                    onPickBusinessDate: editing
                        ? (anchor) async {
                            final draft = _draft;
                            final date = await showWheelDatePicker(
                              anchor,
                              initial: DateTime.tryParse(
                                draft.businessDate ?? '',
                              ),
                              firstDate: DateTime(1900),
                              lastDate: DateTime(2200, 12, 31),
                            );
                            if (mounted &&
                                date != null &&
                                identical(draft, _draft)) {
                              _changeDraft(
                                () => draft.businessDate = date
                                    .toIso8601String()
                                    .split('T')
                                    .first,
                              );
                            }
                          }
                        : null,
                    onAddCustomer: editing
                        ? () async {
                            await openDocumentEntry(
                              context,
                              kind: DocumentKind.customer,
                              api: widget.api,
                              employee: widget.employee,
                              workspace: _workspaceKey.currentState,
                            );
                          }
                        : null,
                    onClearCustomer: editing && _draft.customer != null
                        ? () => _selectDraftCustomer(null)
                        : null,
                    onChooseGoods: canEdit
                        ? (row) => _pickOrderProduct(row: row)
                        : null,
                    customerBalance: direct && customerId != null
                        ? ShipmentCustomerBalance(
                            key: ValueKey((customerId, _accountRevision)),
                            load: () => widget.api.customerReceivables(
                              widget.employee.token,
                              customerId,
                            ),
                          )
                        : null,
                    onWriteOff:
                        widget.edit == null &&
                            editing &&
                            _draft.customer != null
                        ? () async {
                            final draft = _draft;
                            final saved = await openCustomerReceipt(
                              context,
                              widget.api,
                              widget.employee,
                              draft.customer!.id,
                              selected: direct ? draft.debtTransfers : null,
                              onSelected: (rows) => _changeDraft(
                                () => draft.debtTransfers = rows,
                              ),
                            );
                            if (mounted && saved == true) {
                              setState(() => _accountRevision++);
                            }
                          }
                        : null,
                    onPickDueDate: canEdit ? _pickDueDate : null,
                    onClearDueDate: canEdit
                        ? () => _changeDraft(() => _draft.dueDate = null)
                        : null,
                    onPickPaymentMethod: editing ? _pickPaymentMethod : null,
                    defaultWarehouse: widget.edit != null
                        ? _draft.warehouse
                        : widget.employee.defaultWarehouse,
                    clerkLookup: _entryLookup<StaffRead>(
                      label: direct ? '经手人' : '店员',
                      hint: '未选择',
                      value: _draft.clerk,
                      editing: editing,
                      name: (v) => v.name.isEmpty ? v.username : v.name,
                      code: (v) => v.username,
                      select: (v) => _changeDraft(() => _draft.clerk = v),
                      load: (q, p) async {
                        final r = await widget.api.clerks(
                          widget.employee.token,
                          q,
                          p,
                        );
                        return (items: r.results, hasNext: r.next != null);
                      },
                    ),
                    onClearClerk: editing
                        ? () => _changeDraft(() => _draft.clerk = null)
                        : null,
                    onEditSpecial: editing ? _editSpecialGoods : null,
                    onRemoveSpecial: editing
                        ? (index) => _changeDraft(
                            () => _draft.removeSaleSpecial(index),
                          )
                        : null,
                    onPaymentChanged: editing && direct
                        ? (method, value) => _changeDraft(
                            () => _draft.salePayments[method] = value,
                          )
                        : null,
                    onRemoveSku: editing ? _removeOrderProduct : null,
                    onPickPriceMode: canEdit ? _pickDraftPriceMode : null,
                    onRemoveStyle: editing ? _removeOrderProduct : null,
                    onPickLabelRequirement: editing
                        ? () async {
                            final draft = _draft;
                            final value = await chooseLabelRequirement(
                              context,
                              api: widget.api,
                              token: widget.employee.token,
                              selected:
                                  draft.labelRequirement ??
                                  defaultLabelRequirement,
                            );
                            if (mounted && value != null && _draft == draft) {
                              _changeDraft(() {
                                draft.labelRequirement = value;
                                if (!direct) {
                                  draft.requireOrderLabel =
                                      value != defaultLabelRequirement;
                                }
                              });
                            }
                          }
                        : null,
                    onNotesChanged: editing
                        ? (value) => _changeDraft(() => _draft.notes = value)
                        : null,
                    onLineNotesChanged: editing
                        ? (sku, value) =>
                              _changeDraft(() => _draft.lineNotes[sku] = value)
                        : null,
                    onQuantityChanged: (sku, value) =>
                        _changeDraft(() => _draft.quantities[sku] = value),
                  ),
              ],
            ),
          ),
        ),
        if (_busy) const LinearProgressIndicator(minHeight: 2),
        if (input.saveError case final message?)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                message,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ),
        if (direct)
          DirectSaleTotals(draft: _draft, compact: _compactSale)
        else
          DocumentTotalsBar(
            compact: _compactSale,
            counts: [
              (
                _draft.selectedLines
                    .map((line) => line.style.id)
                    .toSet()
                    .length,
                '款',
              ),
              (_draft.saleLineCount, '行'),
              (_draft.total, '件'),
            ],
            figures: [
              (
                '预计金额',
                formatSaleMoney(
                  _draft.total > 0 ? signedSalesCents(estimatedAmount) : null,
                ),
                salesPrimary,
              ),
              if (deposit > BigInt.zero) ...[
                ('已收定金', formatSaleMoney(deposit), salesPrimary),
                (
                  remaining?.isNegative == true ? '超收' : '尾款',
                  formatSaleMoney(remaining?.abs()),
                  remaining?.isNegative == true ? salesErrorInk : salesWarning,
                ),
              ],
            ],
          ),
      ],
    );
  }
}
