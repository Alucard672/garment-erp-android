import 'package:flutter/material.dart';

import 'api.dart';
import 'generated/api_schema.dart';
import 'sales_theme.dart';
import 'tablet_filter_panel.dart';

class ShipmentHistoryPage extends StatefulWidget {
  const ShipmentHistoryPage({
    super.key,
    required this.api,
    required this.token,
    required this.sale,
  });
  final ErpApi api;
  final String token;
  final ShipmentRead sale;

  @override
  State<ShipmentHistoryPage> createState() => _ShipmentHistoryPageState();
}

class _ShipmentHistoryPageState extends State<ShipmentHistoryPage> {
  late Future<ShipmentHistory> _history = _load();

  Future<ShipmentHistory> _load() async => ShipmentHistory.fromJson(
    await widget.api.documentRequest(
      widget.token,
      ApiPath.shipmentsHistoryRetrieve(widget.sale.id),
    ),
  );

  String _time(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    // Sales dates and times use the company's Asia/Shanghai business timezone.
    return date
        .toUtc()
        .add(const Duration(hours: 8))
        .toIso8601String()
        .substring(0, 19)
        .replaceFirst('T', ' ');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      automaticallyImplyLeading: false,
      title: Text('操作记录 · ${widget.sale.code}'),
      actions: [TabletCloseButton(onPressed: () => Navigator.pop(context))],
    ),
    body: FutureBuilder<ShipmentHistory>(
      future: _history,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(requestFailure(snapshot.error!, '操作记录加载失败。')),
                TabletAction(
                  '重试',
                  onPressed: () => setState(() {
                    _history = _load();
                  }),
                ),
              ],
            ),
          );
        }
        final events = snapshot.requireData.events;
        if (events.isEmpty) return const Center(child: Text('暂无操作记录'));
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: events.length,
          separatorBuilder: (_, _) => const Divider(),
          itemBuilder: (context, index) {
            final event = events[index];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 14,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      event.action,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(event.actor),
                    Text(
                      _time(event.occurredAt),
                      style: const TextStyle(color: salesMuted),
                    ),
                  ],
                ),
                for (final detail in event.details)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(detail),
                  ),
              ],
            );
          },
        );
      },
    ),
  );
}
