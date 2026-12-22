import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data' show BytesBuilder;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'erp_environment.dart';
import 'generated/api_schema.dart';

class ApiFailure implements Exception {
  const ApiFailure(
    this.status,
    this._detail, {
    this.requestId,
    this.code,
    this.fieldErrors = const [],
  });
  final int status;
  final String _detail;
  final List<FieldError> fieldErrors;
  String get message => locatedMessage();

  String locatedMessage({List<int?>? linePositions}) {
    final messages = fieldErrors.map((issue) {
      final positions = RegExp(r'\[(\d+)\]').allMatches(issue.path).map((
        match,
      ) {
        final index = int.parse(match[1]!);
        final visible =
            linePositions != null &&
                match.start == 5 &&
                issue.path.startsWith('lines[') &&
                index < linePositions.length
            ? (linePositions[index] ?? index)
            : index;
        return '第 ${visible + 1} 行';
      });
      return [
        ...positions,
        if (issue.label.isNotEmpty) issue.label,
        issue.message,
      ].join(' · ');
    });
    return '${messages.isEmpty ? _detail : messages.join('；')}'
        '${requestId == null ? '' : '（请求 ID $requestId）'}';
  }

  final String? requestId;
  final String? code;
}

const tabletRecordPageSize = 25;

typedef RecordPageData<T> = ({List<T> items, int count, bool hasNext});
typedef RecordLoader<T> = Future<RecordPageData<T>> Function(String, int);

String newRequestKey() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

String requestFailure(
  Object error,
  String fallback, {
  List<int?>? linePositions,
}) => error is ApiFailure
    ? error.locatedMessage(linePositions: linePositions)
    : fallback;

class ErpApi {
  ErpApi({
    http.Client? client,
    this.baseUrl = configuredUrl,
    this.onUnauthorized,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  String? androidMenu;
  Map<String, String> get _menuHeaders => {
    if (androidMenu case final menu?) 'X-ERP-Menu': 'android:$menu',
  };
  final ValueChanged<String>? onUnauthorized;

  void _checkSession(http.Response response, String? token) {
    if (response.statusCode == 401 && token != null) {
      onUnauthorized?.call(token);
    }
  }

  final _legacyDocumentLists = <String>{};
  final String baseUrl;
  // The direct endpoint and the old SSH tunnel reach the same test database.
  String get storageServerKey => baseUrl == ErpEnvironments.testServerUrl
      ? ErpEnvironments.testTunnelUrl
      : baseUrl;

  static const configuredUrl = String.fromEnvironment(
    'ERP_API_URL',
    defaultValue: 'http://10.0.2.2:8001',
  );

  Future<LoginResult> login(String username, String password) async {
    return LoginResult.fromJson(
      await _request(
        ApiPath.authLoginCreate,
        body: LoginRequest(username: username, password: password).toJson(),
      ),
    );
  }

  Future<EmployeeCapabilities> employeeCapabilities(String token) async {
    final data = await _request(ApiPath.authCapabilitiesRetrieve, token: token);
    final permissions = data['permissions'];
    if (permissions is! List || permissions.any((item) => item is! String)) {
      throw const FormatException('无法识别账号权限');
    }
    return EmployeeCapabilities.fromJson(data);
  }

  Future<RecordPageData<LabelCategory>> labelRequirements(
    String token,
    int page,
  ) => list(
    token: token,
    path: ApiPath.labelRequirementsPagesList,
    page: page,
    decode: LabelCategory.fromJson,
  );

  Future<WorkPage> workPage(
    String token, {
    String? queue,
    int? round,
    int page = 1,
  }) async => WorkPage.fromJson(
    await _request(
      ApiPath.sampleRoundsWorkbenchRetrieve,
      token: token,
      page: page,
      query: {'queue': ?queue, if (round != null) 'round_id': '$round'},
    ),
  );

  Future<Uint8List?> sampleDesign(String token, SampleTask task) => _fetchImage(
    token,
    _uri(
      ApiPath.designBriefsRevisionsImageRetrieve(
        task.designId,
        task.imageRevision.toString(),
      ),
      {},
    ),
  );

  Future<Uint8List?> attemptPhoto(String token, int id, int attempt) =>
      _fetchImage(
        token,
        _uri(ApiPath.sampleRoundsAttemptsPhotoRetrieve(id, '$attempt'), {}),
      );

  Future<void> submitTask(
    String token,
    SampleTask task,
    String key, {
    String notes = '',
    Uint8List? photo,
    int? restart,
  }) async {
    final (path, body) = switch (task.queue) {
      'claim' => (
        ApiPath.sampleRoundsClaimStepCreate(task.id),
        ClaimStepWrite(requestKey: key, stepId: task.stepId).toJson(),
      ),
      'review' => (
        ApiPath.sampleRoundsDecideStepCreate(task.id),
        StepDecision(
          requestKey: key,
          attemptId: task.attemptId!,
          approved: restart == null,
          restartStepId: restart,
          feedback: notes,
        ).toJson(),
      ),
      _ => (
        ApiPath.sampleRoundsCompleteStepCreate(task.id),
        StepCompletionWrite(
          requestKey: key,
          stepId: task.stepId,
          notes: notes,
          photo: photo == null ? null : base64Encode(photo),
        ).toJson(),
      ),
    };
    await _request(
      path,
      token: token,
      body: body..removeWhere((_, v) => v == null),
    );
  }

  Future<void> changePassword(String token, String current, String next) async {
    await _request(
      ApiPath.authPasswordCreate,
      token: token,
      body: PasswordChange(
        currentPassword: current,
        newPassword: next,
      ).toJson(),
    );
  }

  Future<StaffManagementOptions> staffManagementOptions(String token) async =>
      StaffManagementOptions.fromJson(
        await _request(ApiPath.staffOptionsRetrieve, token: token),
      );

  Future<void> createStaff(String token, StaffCreateWrite employee) async {
    await _request(ApiPath.staffCreate, token: token, body: employee.toJson());
  }

  Future<void> editStaff(
    String token,
    int employeeId,
    PatchedStaffEditWrite employee,
  ) async {
    await _request(
      ApiPath.staffPartialUpdate(employeeId),
      token: token,
      method: 'PATCH',
      body: employee.toJson()..removeWhere((_, value) => value == null),
    );
  }

  Future<void> resetStaffPassword(
    String token,
    int employeeId,
    String password,
  ) async {
    await _request(
      ApiPath.staffResetPasswordCreate(employeeId),
      token: token,
      body: StaffPasswordReset(newPassword: password).toJson(),
    );
  }

  Future<void> logout(String token) async {
    await _request(ApiPath.authLogoutCreate, token: token, body: const {});
  }

  Future<PaginatedCustomerList> customers(
    String token,
    String search,
    int page,
  ) async {
    return PaginatedCustomerList.fromJson(
      await _request(
        ApiPath.customersList,
        token: token,
        search: search,
        page: page,
      ),
    );
  }

  Future<bool> customerCodeAvailable(
    String token,
    String code, {
    int? customerId,
  }) async => (await customerCodeAvailability(
    token,
    code,
    customerId: customerId,
  )).available;

  Future<CustomerCodeAvailability> customerCodeAvailability(
    String token,
    String code, {
    int? customerId,
  }) async => CustomerCodeAvailability.fromJson(
    await _request(
      ApiPath.customersCodeAvailabilityRetrieve,
      token: token,
      query: {
        'code': code,
        if (customerId != null) 'customer_id': '$customerId',
      },
    ),
  );

  Future<CustomerIdentifiersRead> customerIdentifiers(
    String token,
    int id,
  ) async => CustomerIdentifiersRead.fromJson(
    await _request(ApiPath.customersIdentifiersRetrieve(id), token: token),
  );

  Future<({Customer item, bool canChange})> customerRecord(
    String token,
    int id, {
    bool includeInactive = false,
  }) async {
    var canChange = false;
    final payload = await _request(
      ApiPath.customersRetrieve(id),
      token: token,
      query: {if (includeInactive) 'include_inactive': 'true'},
      onHeaders: (headers) => canChange = headers['x-can-change'] == 'true',
    );
    if (payload['id'] != id) {
      throw const ApiFailure(404, '找不到客户档案。');
    }
    return (item: Customer.fromJson(payload), canChange: canChange);
  }

  Future<Customer> updateCustomerRecord(
    String token,
    int customerId,
    Map<String, dynamic> changes,
  ) async => Customer.fromJson(
    await _request(
      ApiPath.customersPartialUpdate(customerId),
      token: token,
      method: 'PATCH',
      body: changes,
    ),
  );

  Future<({SupplierRead item, bool canChange})> supplierRecord(
    String token,
    int id, {
    bool includeInactive = false,
  }) async {
    var canChange = false;
    final payload = await _request(
      ApiPath.suppliersRetrieve(id),
      token: token,
      query: {if (includeInactive) 'include_inactive': 'true'},
      onHeaders: (headers) => canChange = headers['x-can-change'] == 'true',
    );
    if (payload['id'] != id) throw const ApiFailure(404, '找不到供应商档案。');
    return (item: SupplierRead.fromJson(payload), canChange: canChange);
  }

  Future<SupplierRead> updateSupplierRecord(
    String token,
    int id,
    Map<String, dynamic> changes,
  ) async => SupplierRead.fromJson(
    await _request(
      ApiPath.suppliersPartialUpdate(id),
      token: token,
      method: 'PATCH',
      body: changes,
    ),
  );

  Future<
    ({PaginatedCustomerPricingTagReadList page, bool canCreate, bool canChange})
  >
  customerPricingTags(
    String token,
    String search,
    int page, {
    bool includeInactive = false,
  }) async {
    var canCreate = false, canChange = false;
    final result = await _request(
      ApiPath.customerPricingTagsList,
      token: token,
      search: search,
      page: page,
      query: {if (includeInactive) 'include_inactive': 'true'},
      onHeaders: (headers) {
        canCreate = headers['x-can-create'] == 'true';
        canChange = headers['x-can-change'] == 'true';
      },
    );
    return (
      page: PaginatedCustomerPricingTagReadList.fromJson(result),
      canCreate: canCreate,
      canChange: canChange,
    );
  }

  Future<void> setCustomerPricingTagActive(
    String token,
    int id,
    bool active,
  ) async {
    await _request(
      ApiPath.customerPricingTagsAvailabilityPartialUpdate(id),
      token: token,
      method: 'PATCH',
      body: {'active': active},
    );
  }

  Future<PortalRead> customerPortal(
    String token,
    int id, [
    PortalWrite? write,
  ]) async => PortalRead.fromJson(
    await _request(
      write == null
          ? ApiPath.customerPortalRead(id)
          : ApiPath.customerPortalSave(id),
      token: token,
      method: write == null ? 'GET' : 'POST',
      body: write?.toJson()?..removeWhere((_, value) => value == null),
    ),
  );

  Future<ParcelPage> customerParcels(String token, int id, int page) async =>
      ParcelPage.fromJson(
        await _request(
          ApiPath.customerParcelsList(id),
          token: token,
          page: page,
        ),
      );

  Future<ParcelRead> saveParcel(
    String token,
    int id,
    ParcelWrite write,
  ) async => ParcelRead.fromJson(
    await _request(
      ApiPath.customerParcelsSave(id),
      token: token,
      method: 'POST',
      body: write.toJson(),
    ),
  );

  Future<CustomerStylePricePage> customerStylePrices(
    String token, {
    int? customerId,
    int? styleId,
    required String search,
    required int page,
  }) async => CustomerStylePricePage.fromJson(
    await _request(
      ApiPath.customerStylePricesList,
      token: token,
      search: search,
      page: page,
      query: {
        if (customerId != null) 'customer_id': '$customerId',
        if (styleId != null) 'style_id': '$styleId',
      },
    ),
  );

  Future<CustomerStylePriceRead> saveCustomerStylePrice(
    String token,
    CustomerStylePriceWrite price,
  ) async => CustomerStylePriceRead.fromJson(
    await _request(
      ApiPath.customerStylePricesSave,
      token: token,
      method: 'POST',
      body: price.toJson(),
    ),
  );

  Future<CustomerPricingTagRead> saveCustomerPricingRule(
    String token, {
    required String name,
    required String amount,
    required String requestKey,
    int? id,
  }) async => CustomerPricingTagRead.fromJson(
    await _request(
      id == null
          ? ApiPath.customerPricingTagsCreate
          : ApiPath.customerPricingTagsPartialUpdate(id),
      token: token,
      method: id == null ? 'POST' : 'PATCH',
      body: {
        'name': name,
        'adjustment_amount': amount,
        if (id == null) 'request_key': requestKey,
      },
    ),
  );

  Future<PaginatedStyleList> styles(
    String token,
    String search,
    int page,
  ) async {
    return PaginatedStyleList.fromJson(
      await _request(
        ApiPath.stylesList,
        token: token,
        search: search,
        page: page,
      ),
    );
  }

  Future<CustomerReceivableDetail> customerReceivables(
    String token,
    int id,
  ) async => CustomerReceivableDetail.fromJson(
    await _request(ApiPath.customersReceivableDetail(id), token: token),
  );

  Future<CustomerReceiptRead> recordCustomerReceipt(
    String token,
    int id,
    CustomerReceiptWrite receipt,
  ) async => CustomerReceiptRead.fromJson(
    await _request(
      ApiPath.customersRecordReceipt(id),
      token: token,
      body: receipt.toJson(),
    ),
  );

  Future<StyleDetail> style(String token, int id) async {
    return StyleDetail.fromJson(
      await _request(
        ApiPath.stylesRetrieve(id),
        token: token,
        query: const {'sales_only': 'true'},
      ),
    );
  }

  Future<WorkRequirementCollection> styleWorkRequirements(
    String token,
    int id,
  ) async => WorkRequirementCollection.fromJson(
    await _request(ApiPath.styleWorkRequirementsList(id), token: token),
  );

  Future<WorkRequirementRead> createStyleWorkRequirement(
    String token,
    int id,
    WorkRequirementWrite requirement,
  ) async => WorkRequirementRead.fromJson(
    await _request(
      ApiPath.styleWorkRequirementsCreate(id),
      token: token,
      body: requirement.toJson(),
    ),
  );

  Future<RecordPageData<WorkFollowUpRead>> styleWorkFollowUps(
    String token,
    int id,
    int page,
  ) => list(
    token: token,
    path: ApiPath.styleWorkFollowUpsList(id),
    page: page,
    decode: WorkFollowUpRead.fromJson,
  );

  Future<Uint8List?> styleWorkPhoto(String token, String id) => _fetchImage(
    token,
    _uri(ApiPath.styleWorkPhotosRetrieve(id), {'thumbnail': 'true'}),
  );

  final _imageRequests = <(String, Uri), Future<Uint8List?>>{};

  // Use only the selected share's public snapshot, without employee credentials.
  Future<Uint8List?> assortmentThumbnail(String shareUrl, int index) async {
    final link = Uri.tryParse(shareUrl);
    if (link == null ||
        link.scheme != 'https' ||
        link.host.isEmpty ||
        link.userInfo.isNotEmpty ||
        !link.path.endsWith('/') ||
        index < 0 ||
        index >= 250) {
      return null;
    }
    final abort = Completer<void>();
    final request = http.AbortableRequest(
      'GET',
      link.resolve('images/$index/?thumbnail=true'),
      abortTrigger: abort.future,
    )..followRedirects = false;
    const limit = 512 * 1024;
    Future<Uint8List?> read() async {
      final response = await _client.send(request);
      if (response.statusCode != 200 ||
          (response.contentLength ?? 0) > limit ||
          response.headers['content-type']?.startsWith('image/') != true) {
        await response.stream.listen(null).cancel();
        return null;
      }
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in response.stream) {
        if (bytes.length + chunk.length > limit) return null;
        bytes.add(chunk);
      }
      return bytes.isEmpty ? null : bytes.takeBytes();
    }

    try {
      return await read().timeout(const Duration(seconds: 3));
    } on TimeoutException {
      abort.complete();
      return null;
    } on Exception {
      // The title, price selection and link are still usable without a picture.
      return null;
    }
  }

  Future<Uint8List?> styleImage(
    String token,
    int id, {
    required String kind,
    bool thumbnail = false,
    String? imageId,
  }) {
    final uri = _uri(
      imageId == null
          ? ApiPath.stylesImagesRetrieve(id, kind)
          : ApiPath.stylesStyleImagesRetrieve(id, imageId),
      {if (thumbnail) 'thumbnail': 'true'},
    );
    final key = (token, uri);
    return _imageRequests.putIfAbsent(
      key,
      () => _fetchImage(token, uri).whenComplete(() {
        _imageRequests.remove(key);
      }),
    );
  }

  Future<Uint8List> reportContent(String token, int id) async {
    final response = await _client
        .get(
          _uri(ApiPath.reportContent(id), {}),
          headers: {
            ..._menuHeaders,
            'Accept': '*/*',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 45));
    _checkSession(response, token);
    if (response.statusCode != 200) {
      throw ApiFailure(response.statusCode, '附件加载失败。');
    }
    return response.bodyBytes;
  }

  Future<Uint8List?> _fetchImage(String token, Uri uri) async {
    final result = await _client
        .get(
          uri,
          // DRF negotiates its renderer before the view returns a FileResponse.
          headers: {
            ..._menuHeaders,
            'Accept': '*/*',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 15));
    _checkSession(result, token);
    if (result.statusCode == 404) return null;
    if (result.statusCode != 200) {
      throw ApiFailure(result.statusCode, '图片加载失败。');
    }
    return result.bodyBytes;
  }

  Future<RecordPageData<T>> documentSummaries<T>({
    required String token,
    required String path,
    required T Function(Map<String, dynamic>) decode,
    String search = '',
    int page = 1,
    Map<String, String> query = const {},
  }) async {
    Future<RecordPageData<T>> load(String endpoint) => list(
      token: token,
      path: endpoint,
      decode: decode,
      search: search,
      page: page,
      query: query,
    );
    final summaryPath = switch (path) {
      ApiPath.ordersList => ApiPath.ordersSummariesList,
      ApiPath.shipmentsList => ApiPath.shipmentsSummariesList,
      ApiPath.receiptsList => ApiPath.receiptsSummariesList,
      ApiPath.purchasesList => ApiPath.purchasesSummariesList,
      ApiPath.salesReturnsList => ApiPath.salesReturnsSummariesList,
      _ => throw ArgumentError.value(path, 'path'),
    };
    if (!_legacyDocumentLists.contains(path)) {
      try {
        return await load(summaryPath);
      } on ApiFailure catch (error) {
        if (error.status != 404 || page != 1) rethrow;
        _legacyDocumentLists.add(path);
      }
    }
    return load(path);
  }

  Future<RecordPageData<T>> list<T>({
    required String token,
    required String path,
    required T Function(Map<String, dynamic>) decode,
    String search = '',
    int page = 1,
    Map<String, String> query = const {},
    void Function({required bool canCreate, required bool canChange})?
    onCapabilities,
  }) async {
    var canCreate = false, canChange = false;
    final data = await _request(
      path,
      token: token,
      search: search,
      page: page,
      query: query,
      onHeaders: (headers) {
        canCreate = headers['x-can-create'] == 'true';
        canChange = headers['x-can-change'] == 'true';
      },
    );
    onCapabilities?.call(canCreate: canCreate, canChange: canChange);
    return (
      items: (data['results'] as List<dynamic>)
          .map((item) => decode(item as Map<String, dynamic>))
          .toList(growable: false),
      count: data['count'] as int,
      hasNext: data['next'] != null,
    );
  }

  Future<DispatchWarehouse> dispatchWarehouse(String token) async =>
      DispatchWarehouse.fromJson(
        await _request(ApiPath.authDispatchWarehouseRetrieve, token: token),
      );

  Future<WarehouseRead> assignDispatchWarehouse(
    LoginResult employee,
    int warehouseId,
  ) async => WarehouseRead.fromJson(
    await _request(
      ApiPath.staffDefaultWarehouseUpdate(employee.employeeId),
      token: employee.token,
      method: 'PUT',
      body: StaffDefaultWarehouseWrite(warehouseId: warehouseId).toJson(),
    ),
  );

  Future<PaginatedDispatchPickReadList> dispatchPicks(
    String token,
    int page, {
    int? warehouseId,
  }) async => PaginatedDispatchPickReadList.fromJson(
    await _request(
      ApiPath.dispatchPicksList,
      token: token,
      page: page,
      query: {if (warehouseId != null) 'warehouse_id': '$warehouseId'},
    ),
  );

  Future<DispatchPickPosted> updateDispatchPicks(
    String token,
    DispatchPickWrite request,
  ) async => DispatchPickPosted.fromJson(
    await _request(
      ApiPath.dispatchPicksCreate,
      token: token,
      body: request.toJson(),
    ),
  );

  Future<PaginatedDispatchLineList> dispatchLines(
    String token, {
    required int page,
    required Map<String, String> query,
  }) async => PaginatedDispatchLineList.fromJson(
    await _request(
      ApiPath.dispatchLinesList,
      token: token,
      page: page,
      query: query,
    ),
  );

  Future<bool> canRecordOrderDeposit(String token) async =>
      OrderDepositCapabilities.fromJson(
        await _request(ApiPath.ordersDepositCapabilitiesRetrieve, token: token),
      ).canRecordDeposit;

  Future<OrderRead> confirmOrder(String token, OrderWrite order) async =>
      OrderRead.fromJson(
        await _request(
          order.depositPaidAmount == null
              ? ApiPath.ordersCreate
              : ApiPath.ordersWithDepositCreate,
          token: token,
          body: order.toJson(),
        ),
      );

  Future<PaginatedStaffReadList> clerks(
    String token,
    String search,
    int page,
  ) async => PaginatedStaffReadList.fromJson(
    await _request(
      ApiPath.staffClerksList,
      token: token,
      search: search,
      page: page,
    ),
  );

  Future<ShipmentPosted> directShipment(
    String token,
    DirectShipmentWrite shipment,
  ) async => ShipmentPosted.fromJson(
    await _request(
      ApiPath.shipmentsDirectCreate,
      token: token,
      body: shipment.toJson(),
    ),
  );

  Future<OrderRead> order(String token, int id) async => OrderRead.fromJson(
    await _request(ApiPath.ordersRetrieve(id), token: token),
  );

  Future<ShipmentAvailability> availability(
    String token,
    int id,
    int warehouseId,
  ) async => ShipmentAvailability.fromJson(
    await _request(
      ApiPath.ordersAvailabilityRetrieve(id),
      token: token,
      query: {'warehouse_id': warehouseId.toString()},
    ),
  );

  Future<ShipmentPosted> ship(
    String token,
    int orderId,
    ShipmentWrite shipment,
  ) async => ShipmentPosted.fromJson(
    await _request(
      ApiPath.ordersShipCreate(orderId),
      token: token,
      body: shipment.toJson(),
    ),
  );

  Future<ShipmentPosted> shipCombined(
    String token,
    int customerId,
    ShipmentWrite shipment,
  ) async {
    final body = CombinedShipmentWrite.fromJson({
      ...shipment.toJson(),
      'customer_id': customerId,
    });
    return ShipmentPosted.fromJson(
      await _request(
        ApiPath.shipmentsCombinedCreate,
        token: token,
        body: body.toJson(),
      ),
    );
  }

  Future<void> createDocument(
    String token,
    String path,
    Map<String, dynamic> request,
  ) async {
    await _request(path, token: token, body: request);
  }

  Future<Map<String, dynamic>> documentRequest(
    String token,
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
  }) => _request(path, token: token, method: method, body: body);

  Future<SalesSummary> summary(String token) async => SalesSummary.fromJson(
    await _request(
      ApiPath.salesSummaryRetrieve,
      token: token,
      query: const {'dashboard': 'true'},
    ),
  );

  Uri _uri(String path, Map<String, String> query) {
    final base = Uri.tryParse(baseUrl);
    if (base == null ||
        base.host.isEmpty ||
        !(base.scheme == 'https' || (kDebugMode && base.scheme == 'http'))) {
      throw const ApiFailure(0, '请配置有效的 ERP 服务地址。');
    }

    return base.resolve(path).replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> _request(
    String path, {
    String? token,
    String? search,
    String? method,
    int? page,
    Map<String, String> query = const {},
    Map<String, dynamic>? body,
    void Function(Map<String, String>)? onHeaders,
  }) async {
    final uri = _uri(path, {
      ...query,
      if (search != null && search.isNotEmpty) 'search': search,
      if (page != null) 'page': page.toString(),
    });
    final headers = {
      'Accept': 'application/json',
      'X-ERP-Nullable-Dates': '1',
      if (token != null && !path.startsWith('/api/v1/auth/')) ..._menuHeaders,
      if (token != null) 'Authorization': 'Bearer $token',
      if (body != null) 'Content-Type': 'application/json',
    };
    final request = http.Request(method ?? (body == null ? 'GET' : 'POST'), uri)
      ..headers.addAll(headers);
    if (body != null) request.body = jsonEncode(body);
    final result = await _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 15));
    _checkSession(result, token);
    onHeaders?.call(result.headers);
    if (result.statusCode == 204) return {};
    Map<String, dynamic> payload = {};
    try {
      payload =
          jsonDecode(utf8.decode(result.bodyBytes)) as Map<String, dynamic>;
    } on FormatException {
      // Infrastructure can return a non-JSON error page.
    } on TypeError {
      // Only JSON objects are valid API responses.
    }
    if (result.statusCode >= 400 || payload.isEmpty) {
      final detail = payload['detail'] ?? payload['non_field_errors'];
      final fieldError = payload.entries
          .where(
            (entry) =>
                entry.key != 'field_errors' &&
                entry.value is List &&
                (entry.value as List).isNotEmpty,
          )
          .firstOrNull;
      final message = detail is String
          ? detail
          : fieldError != null
          ? (fieldError.value as List).join(' ')
          : '服务器暂时无法处理请求。';
      final issues = payload['field_errors'];
      final requestId =
          result.headers['x-request-id'] ??
          (payload['request_id'] is String
              ? payload['request_id'] as String
              : null);
      throw ApiFailure(
        result.statusCode,
        message,
        fieldErrors: [
          if (issues is List)
            for (final issue in issues)
              if (issue is Map<String, dynamic> &&
                  issue['path'] is String &&
                  issue['label'] is String &&
                  issue['message'] is String)
                FieldError.fromJson(issue),
        ],
        requestId: requestId,
        code: payload['code'] is String ? payload['code'] as String : null,
      );
    }
    return payload;
  }

  void close() => _client.close();
}
