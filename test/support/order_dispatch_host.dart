import 'package:flutter/material.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/order_fulfillment.dart';

class OrderDispatchHost extends StatelessWidget {
  const OrderDispatchHost({
    super.key,
    required this.api,
    required this.employee,
    this.onOpenDirectShipment,
  });

  final ErpApi api;
  final LoginResult employee;
  final VoidCallback? onOpenDirectShipment;

  @override
  Widget build(BuildContext context) {
    var revision = 0;
    return StatefulBuilder(
      builder: (context, update) => Scaffold(
        body: OrderFulfillment(
          api: api,
          employee: employee,
          refreshRevision: revision,
          onOpenDirectShipment: onOpenDirectShipment,
        ),
        floatingActionButton: TextButton(
          onPressed: () => openOrderDispatch(
            context,
            api,
            employee,
            () => update(() => revision++),
          ),
          child: const Text('从订货进入发货'),
        ),
      ),
    );
  }
}
