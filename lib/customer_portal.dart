import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'api.dart';
import 'design_system/layouts/tablet_dialog.dart';
import 'generated/api_schema.dart';
import 'tablet_access.dart';
import 'tablet_filter_panel.dart';

class CustomerPortalActions extends StatelessWidget {
  const CustomerPortalActions({
    super.key,
    required this.customer,
    required this.api,
    required this.token,
  });
  final Customer customer;
  final ErpApi api;
  final String token;

  @override
  Widget build(BuildContext context) {
    final access = TabletAccess.of(context);
    if (access == null || !access.permits('customers')) {
      return const SizedBox.shrink();
    }
    final actions = <Widget>[];
    for (final logistics in [false, true]) {
      if (!access.permissions.contains(
        logistics ? 'customer.manage_parcels' : 'customer.manage_portal',
      )) {
        continue;
      }
      final title = logistics ? '发货物流' : '微信授权';
      actions.add(
        TabletAction(
          title,
          icon: logistics ? Icons.local_shipping_outlined : Icons.qr_code,
          onPressed: () => showTabletPageDialog<void>(
            context,
            width: 780,
            height: 550,
            builder: (_) => _Panel(
              title: '$title · ${customer.name}',
              customerId: customer.id,
              api: api,
              token: token,
              logistics: logistics,
            ),
          ),
        ),
      );
    }
    return actions.isEmpty
        ? const SizedBox.shrink()
        : Wrap(spacing: 12, runSpacing: 8, children: actions);
  }
}

class _Panel extends StatefulWidget {
  const _Panel({
    required this.customerId,
    required this.api,
    required this.token,
    required this.title,
    required this.logistics,
  });
  final int customerId;
  final ErpApi api;
  final String token, title;
  final bool logistics;
  @override
  State<_Panel> createState() => _PanelState();
}

String _time(String text) => DateTime.parse(
  text,
).toUtc().add(const Duration(hours: 8)).toString().substring(0, 16);

class _PanelState extends State<_Panel> {
  PortalRead? access;
  ParcelPage? parcels;
  int page = 1;
  bool busy = false;
  String? key;
  String message = '';
  int? revoking;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({
    PortalWrite? write,
    int? target,
    ParcelWrite? parcel,
  }) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = '';
    });
    final api = widget.api;
    final id = widget.customerId;
    final token = widget.token;
    try {
      if (widget.logistics) {
        if (parcel != null) {
          await api.saveParcel(token, id, parcel);
          if (!mounted) return;
          message = '已保存';
        }
        final data = await api.customerParcels(token, id, target ?? page);
        if (!mounted) return;
        parcels = data;
        page = target ?? page;
      } else {
        final data = await api.customerPortal(token, id, write);
        if (!mounted) return;
        access = data;
        key = null;
        revoking = null;
        if (write != null && write.action != 'invite') message = '授权已更新';
      }
    } catch (error) {
      if (mounted) message = requestFailure(error, '未能确认结果，请刷新核对');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> copy(String url) async {
    try {
      await Clipboard.setData(ClipboardData(text: url));
      if (mounted) setState(() => message = '已复制，仅发给该客户');
    } catch (_) {
      if (mounted) setState(() => message = '复制失败，请扫描二维码');
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = access;
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: '刷新',
                  onPressed: busy ? null : () => load(),
                  icon: const Icon(Icons.refresh),
                ),
                IconButton(
                  tooltip: '关闭',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            if (busy) const LinearProgressIndicator(),
            if (message.isNotEmpty)
              Text(message, maxLines: 2, overflow: TextOverflow.ellipsis),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  if (data != null) ...[
                    if (!data.ready)
                      const Text('客户已停用或服务号未配置。')
                    else ...[
                      if (!data.stockReady) const Text('尚未指定可售仓库。'),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          TabletAction(
                            '生成邀请',
                            primary: true,
                            onPressed: busy
                                ? null
                                : () => load(
                                    write: PortalWrite(
                                      action: 'invite',
                                      requestKey: key ??= newRequestKey(),
                                    ),
                                  ),
                          ),
                          if (data.inviteUrl.isNotEmpty)
                            TabletAction(
                              '复制邀请链接',
                              onPressed: () => copy(data.inviteUrl),
                            ),
                        ],
                      ),
                      if (data.inviteUrl.isNotEmpty) ...[
                        Center(
                          child: QrImageView(
                            data: data.inviteUrl,
                            size: 180,
                            backgroundColor: Colors.white,
                          ),
                        ),
                        const Text('请在 30 分钟内扫码并完成审核。向已知联系人核对姓名和识别码后再通过。'),
                      ],
                    ],
                    if (data.grants.isEmpty) const Text('暂无邀请或授权记录'),
                    for (final grant in data.grants) ...[
                      const Divider(height: 24),
                      Text(
                        '${grant.name.isEmpty ? "邀请 #${grant.id}" : grant.name} · ${switch (grant.status) {
                          "active" => "已授权",
                          "pending" => "待审核 · 核对识别码 ${grant.checkCode}",
                          _ => "待扫码",
                        }}',
                      ),
                      Text(
                        grant.status == 'active'
                            ? '更新于 ${_time(grant.updatedAt)}'
                            : '有效至 ${_time(grant.expiresAt)}',
                      ),
                      if (revoking == grant.id)
                        Wrap(
                          spacing: 8,
                          children: [
                            TabletAction(
                              '取消',
                              onPressed: busy
                                  ? null
                                  : () => setState(() => revoking = null),
                            ),
                            TabletAction(
                              '确认撤销',
                              destructive: true,
                              onPressed: busy
                                  ? null
                                  : () => load(
                                      write: PortalWrite(
                                        action: 'revoke',
                                        grantId: grant.id,
                                      ),
                                    ),
                            ),
                          ],
                        )
                      else
                        Wrap(
                          spacing: 10,
                          runSpacing: 6,
                          children: [
                            if (data.ready && grant.status != 'invited')
                              _GrantEditor(
                                key: ObjectKey(grant),
                                grant: grant,
                                busy: busy,
                                save: (write) => load(write: write),
                              ),
                            TabletAction(
                              grant.status == 'active' ? '解除' : '撤销',
                              onPressed: busy
                                  ? null
                                  : () => setState(() => revoking = grant.id),
                            ),
                          ],
                        ),
                    ],
                  ],
                  if (parcels case final data?) ...[
                    const Text('每张销售单登记一张运单。保存后客户可见，两项同时清空后保存可移除。'),
                    if (data.results.isEmpty) const Text('暂无有效发货记录'),
                    for (final row in data.results)
                      _ParcelEditor(
                        key: ObjectKey(row),
                        row: row,
                        busy: busy,
                        save: (write) => load(parcel: write),
                      ),
                    Wrap(
                      spacing: 10,
                      children: [
                        TabletAction(
                          '上一页',
                          onPressed: busy || page == 1
                              ? null
                              : () => load(target: page - 1),
                        ),
                        Text('第 $page 页 · 共 ${data.count} 单'),
                        TabletAction(
                          '下一页',
                          onPressed: busy || data.next == null
                              ? null
                              : () => load(target: page + 1),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GrantEditor extends StatefulWidget {
  const _GrantEditor({
    super.key,
    required this.grant,
    required this.busy,
    required this.save,
  });
  final PortalGrantRead grant;
  final bool busy;
  final ValueChanged<PortalWrite> save;
  @override
  State<_GrantEditor> createState() => _GrantEditorState();
}

class _GrantEditorState extends State<_GrantEditor> {
  bool get pending => widget.grant.status == 'pending';
  late String stock = pending ? 'status' : widget.grant.stock;
  late bool orders = pending || widget.grant.orders;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      DropdownButton<String>(
        value: stock,
        items: const [
          DropdownMenuItem(value: 'off', child: Text('不开放库存')),
          DropdownMenuItem(value: 'status', child: Text('仅看库存状态')),
          DropdownMenuItem(value: 'exact', child: Text('精确件数')),
        ],
        onChanged: widget.busy
            ? null
            : (value) => setState(() => stock = value!),
      ),
      FilterChip(
        label: const Text('订单及物流'),
        selected: orders,
        onSelected: widget.busy ? null : (v) => setState(() => orders = v),
      ),
      TabletAction(
        pending ? '核对通过' : '保存权限',
        primary: true,
        onPressed: widget.busy
            ? null
            : () => widget.save(
                PortalWrite(
                  action: pending ? 'approve' : 'update',
                  grantId: widget.grant.id,
                  orders: orders,
                  stock: stock,
                ),
              ),
      ),
    ],
  );
}

class _ParcelEditor extends StatefulWidget {
  const _ParcelEditor({
    super.key,
    required this.row,
    required this.busy,
    required this.save,
  });
  final ParcelRead row;
  final bool busy;
  final ValueChanged<ParcelWrite> save;
  @override
  State<_ParcelEditor> createState() => _ParcelEditorState();
}

class _ParcelEditorState extends State<_ParcelEditor> {
  late String carrier = widget.row.carrier, tracking = widget.row.tracking;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Divider(height: 24),
      Text('${widget.row.code} · ${_time(widget.row.postedAt)}'),
      Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 170,
            child: TextFormField(
              initialValue: carrier,
              enabled: !widget.busy,
              decoration: const InputDecoration(labelText: '物流公司'),
              onChanged: (v) => carrier = v,
            ),
          ),
          SizedBox(
            width: 270,
            child: TextFormField(
              initialValue: tracking,
              enabled: !widget.busy,
              decoration: const InputDecoration(labelText: '运单号'),
              onChanged: (v) => tracking = v,
            ),
          ),
          TabletAction(
            '保存运单',
            primary: true,
            onPressed: widget.busy
                ? null
                : () => widget.save(
                    ParcelWrite(
                      shipmentId: widget.row.shipmentId,
                      version: widget.row.version,
                      carrier: carrier.trim(),
                      tracking: tracking.trim(),
                    ),
                  ),
          ),
        ],
      ),
    ],
  );
}
