import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Runs an existing full-document fixture as a server predating row pagination.
MockClient legacyDocumentClient(MockClientHandler handler) {
  final unsupported = {
    for (final path in [
      ApiPath.ordersList,
      ApiPath.shipmentsList,
      ApiPath.purchasesList,
      ApiPath.receiptsList,
      ApiPath.salesReturnsList,
    ])
      for (final action in ['summaries', 'lines']) '$path$action/',
  };
  return MockClient((request) async {
    if (request.method == 'GET' && unsupported.contains(request.url.path)) {
      return http.Response('{"detail":"Not found"}', 404);
    }
    return handler(request);
  });
}
