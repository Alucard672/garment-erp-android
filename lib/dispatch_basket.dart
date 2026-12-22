import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'generated/api_schema.dart';

typedef DispatchSelection = ({DispatchLine line, int quantity});

/// The shared basket is authoritative. Legacy device-only selections remain
/// local until explicitly added by a logged-in employee.
class DispatchBasket extends ChangeNotifier {
  DispatchBasket._(this.storageKey, this._api);
  final ErpApi _api;
  late LoginResult _employee;
  bool? canManage;
  bool? canShip;
  bool accessDenied = false;
  final _hiddenLocal = <int, DispatchSelection>{};

  void _hideUnauthorized() {
    accessDenied = true;
    canManage = false;
    canShip = false;
    for (final entry in items.entries) {
      if (entry.value.line.pickId == null) {
        _hiddenLocal[entry.key] = entry.value;
      }
    }
    items.clear();
  }

  String? syncError;
  bool get online => canManage != null && syncError == null;
  String get _pendingKey => '$storageKey.pending';
  bool _uncertain = false;
  bool get awaitingResult => _uncertain;

  final String storageKey;
  final items = <int, DispatchSelection>{};
  final _receipts = <int, String>{};
  static final _sessions = Expando<Map<int, DispatchBasket>>();
  static DispatchBasket forEmployee(ErpApi api, LoginResult employee) {
    final sessions = _sessions[api] ??= {};
    return sessions.putIfAbsent(
      employee.employeeId,
      () => DispatchBasket._(
        'erp.dispatch.${api.storageServerKey}.${employee.employeeId}',
        api,
      ),
    ).._employee = employee;
  }

  Future<void>? _restore;
  Future<void> load() => _restore ??= _read().catchError((Object e) {
    _restore = null;
    throw e;
  });

  Future<void> _read() async {
    final stored = await SharedPreferencesAsync().getString(storageKey);
    if (stored == null) return;
    final data = jsonDecode(stored) as Map<String, dynamic>;
    for (final row in data['picks'] as List) {
      final line = DispatchLine.fromJson(row['line'] as Map<String, dynamic>);
      items[line.orderLineId] = (line: line, quantity: row['quantity'] as int);
    }
    for (final entry in (data['receipts'] as Map<String, dynamic>).entries) {
      _receipts[int.parse(entry.key)] = entry.value as String;
    }
    notifyListeners();
  }

  Future<void> _writes = Future.value();
  Future<void> _serialize(Future<void> Function() operation) {
    final next = _writes.then((_) => operation());
    _writes = next.catchError((Object _) {});
    return next;
  }

  Future<void> _store(
    Map<int, DispatchSelection> picks,
    Map<int, String> receipts,
  ) async {
    final data = {
      'picks': [
        for (final p in picks.values)
          {'line': p.line.toJson(), 'quantity': p.quantity},
      ],
      'receipts': {for (final r in receipts.entries) r.key.toString(): r.value},
    };
    await SharedPreferencesAsync().setString(storageKey, jsonEncode(data));
    items
      ..clear()
      ..addAll(picks);
    _receipts
      ..clear()
      ..addAll(receipts);
    notifyListeners();
  }

  Future<void> refresh() => _serialize(() async {
    await load();
    try {
      final pending = await SharedPreferencesAsync().getString(_pendingKey);
      if (pending != null) {
        await _send(
          DispatchPickWrite.fromJson(
            jsonDecode(pending) as Map<String, dynamic>,
          ),
        );
      }
      await _fetch();
    } catch (error) {
      if (error is ApiFailure &&
          error.status == 404 &&
          !_uncertain &&
          canManage == null &&
          items.values.every((p) => p.line.pickId == null)) {
        return; // A previous API supports only device-local picks.
      }
      if (error is ApiFailure && [401, 403].contains(error.status)) {
        _hideUnauthorized();
      }
      syncError = requestFailure(error, '配货列表同步失败，请重试。');
      notifyListeners();
    }
  });

  Future<void> _fetch() async {
    final fresh = <int, DispatchSelection>{};
    bool allowed;
    int? count;
    for (int page = 1; ; page++) {
      final PaginatedDispatchPickReadList result;
      try {
        result = await _api.dispatchPicks(
          _employee.token,
          page,
          warehouseId: _employee.defaultWarehouse?.id,
        );
      } on ApiFailure catch (error) {
        if ([401, 403].contains(error.status)) {
          _hideUnauthorized();
        }
        rethrow;
      }
      count ??= result.count;
      allowed = result.canManagePicks;
      canShip = result.canShip;
      for (final line in result.results) {
        final q = line.pickedQuantity;
        if (line.pickId == null ||
            q == null ||
            q <= 0 ||
            fresh.containsKey(line.orderLineId)) {
          throw const ApiFailure(409, '配货记录已变化，请重新同步。');
        }
        fresh[line.orderLineId] = (line: line, quantity: q);
      }
      if (count != result.count ||
          (result.next == null && fresh.length != count) ||
          (result.next != null &&
              (result.results.isEmpty || fresh.length >= count))) {
        throw const ApiFailure(409, '配货记录已变化，请重新同步。');
      }
      if (result.next == null) break;
    }
    // Never give an old local selection someone else's identity.
    for (final entry in {..._hiddenLocal, ...items}.entries) {
      if (entry.value.line.pickId == null) {
        fresh.putIfAbsent(entry.key, () => entry.value);
      }
    }
    accessDenied = false;
    canManage = allowed;
    syncError = null;
    await _store(fresh, {..._receipts});
    _hiddenLocal.clear();
  }

  Future<void> _send(DispatchPickWrite request) async {
    final prefs = SharedPreferencesAsync();
    _uncertain = true;
    try {
      await _api.updateDispatchPicks(_employee.token, request);
    } on ApiFailure catch (e) {
      if ([400, 403, 409, 422].contains(e.status)) {
        await prefs.remove(_pendingKey);
        _uncertain = false;
      }
      rethrow;
    }
    await prefs.remove(_pendingKey);
    _uncertain = false;
  }

  Future<void> registerLegacy(int customerId) =>
      update((_) {}, registerCustomer: customerId);

  Future<void> update(
    void Function(Map<int, DispatchSelection>) change, {
    int? registerCustomer,
    bool fromSelection = false,
    ({DispatchSelection pick, int quantity, String reason})? report,
  }) => _serialize(() async {
    await load();
    if (_uncertain ||
        await SharedPreferencesAsync().getString(_pendingKey) != null) {
      throw const ApiFailure(409, '有配货请求待核对，请先同步列表。');
    }
    final next = {...items};
    change(next);
    final changes = <DispatchPickItem>[];
    if (report != null) {
      final pick = report.pick;
      final line = pick.line;
      if (items[line.orderLineId] != pick ||
          line.pickId == null ||
          line.errorQuantity == null) {
        throw const ApiFailure(409, '请同步后再登记报错。');
      }
      if (canManage != true || line.canManagePicks == false) {
        throw const ApiFailure(403, '当前账号没有配货权限。');
      }
      changes.add(
        DispatchPickItem(
          orderLineId: line.orderLineId,
          expectedPickId: line.pickId,
          quantity: pick.quantity,
          errorQuantity: report.quantity,
          errorReason: report.reason,
        ),
      );
    }
    for (final id in {...items.keys, ...next.keys}) {
      final before = items[id];
      final after = next[id];
      final register =
          registerCustomer != null &&
          after != null &&
          after.line.customerId == registerCustomer &&
          after.line.pickId == null;
      if (before == after && !register) continue;
      if (fromSelection &&
          before?.line.pickId != after?.line.pickId &&
          before != null) {
        throw const ApiFailure(409, '配货版本已更新，请刷新明细后重新勾选。');
      }
      final current = after?.line ?? before!.line;
      if (after == null && before!.line.pickId == null) continue;
      if (before?.line.pickId == null &&
          before != null &&
          canManage != null &&
          !register &&
          current.canManagePicks == null) {
        throw const ApiFailure(409, '请先由配货本人登记本机记录。');
      }
      if (canManage == null &&
          current.canManagePicks == null &&
          current.pickId == null) {
        continue;
      }
      if (canManage == false || current.canManagePicks == false) {
        throw const ApiFailure(403, '当前账号没有配货权限。');
      }
      changes.add(
        DispatchPickItem(
          orderLineId: id,
          expectedPickId: fromSelection
              ? after?.line.pickId
              : before?.line.pickId,
          quantity: after?.quantity ?? 0,
        ),
      );
    }
    if (changes.isEmpty) {
      await _store(next, {..._receipts});
      return;
    }
    final request = DispatchPickWrite(
      requestKey: newRequestKey(),
      lines: changes,
    );
    await SharedPreferencesAsync().setString(
      _pendingKey,
      jsonEncode(request.toJson()),
    );
    try {
      await _send(request);
      await _fetch();
    } catch (error) {
      syncError = requestFailure(error, '配货结果待核对，请同步列表。');
      notifyListeners();
      rethrow;
    }
  });

  /// A lost response can replay a saved shipment. Save its key together with
  /// the remaining picks so the same shipment cannot consume them twice.
  Future<void> shipped(int orderId, ShipmentWrite request) =>
      _acknowledge(orderId, request, (line) => line.orderId == orderId);

  /// Negative customer IDs keep combined receipts separate from the existing
  /// positive order IDs without changing the on-device basket format.
  Future<void> shippedCombined(int customerId, ShipmentWrite request) =>
      _acknowledge(
        -customerId,
        request,
        (line) => line.customerId == customerId,
      );

  Future<void> _acknowledge(
    int receiptId,
    ShipmentWrite request,
    bool Function(DispatchLine) belongs,
  ) => _serialize(() async {
    await load();
    if (_receipts[receiptId] == request.requestKey) return;
    final next = {...items};
    for (final line in request.lines) {
      final pick = next[line.orderLineId];
      if (pick == null || !belongs(pick.line)) continue;
      final left = pick.quantity - line.quantity;
      if (left <= 0) {
        next.remove(line.orderLineId);
      } else {
        next[line.orderLineId] = (line: pick.line, quantity: left);
      }
    }
    await _store(next, {..._receipts, receiptId: request.requestKey});
    if (canManage != null || request.lines.any((l) => l.pickId != null)) {
      try {
        await _fetch();
      } catch (e) {
        syncError = requestFailure(e, '发货已完成，请同步最新配货。');
        notifyListeners();
      }
    }
  });
}
