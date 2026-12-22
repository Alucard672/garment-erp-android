import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'dispatch_basket.dart';
import 'generated/api_schema.dart';

String shipmentStorageKey(ErpApi api, LoginResult employee, int orderId) =>
    'erp.ship.${api.storageServerKey}.${employee.employeeId}.$orderId';

String combinedShipmentKey(ErpApi api, LoginResult employee, int customerId) =>
    'erp.ship.${api.storageServerKey}.${employee.employeeId}.customer.$customerId';

/// Re-read each order before checkout. Equal SKUs can have different prices,
/// notes and outstanding quantities, so the key throughout is the order line.
class DispatchSources {
  DispatchSources(this.orders, this.quantities, {required this.combined});
  final bool combined;
  final List<OrderRead> orders;
  final Map<int, int> quantities;

  static Future<DispatchSources?> pendingForOrder(
    ErpApi api,
    LoginResult employee,
    OrderRead order,
  ) async {
    final customerId = order.customerId;
    if (customerId == null) return null;
    final data = await SharedPreferencesAsync().getString(
      combinedShipmentKey(api, employee, customerId),
    );
    if (data == null ||
        !(jsonDecode(data)['source_orders'] as List).contains(order.id)) {
      return null;
    }
    // No editable quantities here. Ask to review the pending request instead.
    return load(api, employee, customerId, const {});
  }

  static Future<DispatchSources> load(
    ErpApi api,
    LoginResult employee,
    int customerId,
    Map<int, Map<int, int>> picks,
  ) async {
    const stale = ApiFailure(400, '原单已停用或明细已变更，请移出失效明细后重新配货。');
    final prefs = SharedPreferencesAsync();
    final stored = await prefs.getString(
      combinedShipmentKey(api, employee, customerId),
    );
    final basket = DispatchBasket.forEmployee(api, employee);
    final quantities = <int, int>{for (final group in picks.values) ...group};
    if (stored == null && quantities.isEmpty) throw stale;
    var ids = picks.keys.toList()..sort();
    if (stored != null) {
      // A lost response can leave fewer picks on the device. Review the
      // original order set and reuse its request, never post the new basket.
      final data = jsonDecode(stored) as Map<String, dynamic>;
      ids = (data['source_orders'] as List).cast<int>();
      if (ids.isEmpty || data['customer_id'] != customerId) throw stale;
    } else if (ids.length > 1) {
      // Never merge over a pending single-order shipment. Let its own page
      // reconcile the original idempotency key first.
      for (final id in ids) {
        if (await prefs.getString(shipmentStorageKey(api, employee, id)) !=
            null) {
          ids = [id];
          quantities
            ..clear()
            ..addAll(picks[id]!);
          break;
        }
      }
    }

    final orders = <OrderRead>[];
    final seen = <int>{};
    // Keep the number of simultaneous fetches small even for large customers.
    for (var i = 0; i < ids.length; i += 4) {
      final part = ids.skip(i).take(4).toList();
      final rows = await Future.wait([
        for (final id in part) api.order(employee.token, id),
      ]);
      for (final (index, order) in rows.indexed) {
        if (order.isVoid == true ||
            order.id != part[index] ||
            ((stored != null || ids.length > 1 || order.customerId != null) &&
                order.customerId != customerId)) {
          throw stale;
        }
        final lines = {for (final line in order.lines) line.id: line};
        for (final lineId in lines.keys) {
          if (!seen.add(lineId)) throw stale;
        }
        if (stored == null) {
          for (final id in picks[order.id]!.keys) {
            final saved = basket.items[id]?.line;
            final current = lines[id];
            if (saved == null ||
                current == null ||
                saved.orderId != order.id ||
                saved.customerId != customerId) {
              throw stale;
            }
            if (saved.skuId != null
                ? current.skuId != saved.skuId
                : current.styleCode != saved.styleCode ||
                      current.color != saved.color ||
                      current.size != saved.size) {
              throw stale;
            }
          }
        }
        orders.add(order);
      }
    }
    if (stored != null) {
      final request = ShipmentWrite.fromJson(
        jsonDecode(stored) as Map<String, dynamic>,
      );
      if (!request.lines.every((l) => seen.contains(l.orderLineId))) {
        throw stale;
      }
    }
    return DispatchSources(
      orders,
      quantities,
      combined: stored != null || orders.length > 1,
    );
  }
}
