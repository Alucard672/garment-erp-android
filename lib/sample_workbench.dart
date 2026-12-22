import 'tablet_access.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api.dart';
import 'generated/api_schema.dart';
import 'record_pages.dart';
import 'sales_theme.dart';
import 'scan_page.dart';
import 'tablet_filter_panel.dart';

const _queues = ['mine', 'claim', 'rework', 'review'];
const _labels = ['待完成', '待领取', '返工', '待审核'];

int? sampleCode(String text) {
  final match = RegExp(
    r'^(?:SYGD-)?([1-9][0-9]{0,17})$',
    caseSensitive: false,
  ).firstMatch(text.trim());
  return match == null ? null : int.tryParse(match[1]!);
}

class SampleWorkbench extends StatefulWidget {
  const SampleWorkbench({
    super.key,
    required this.api,
    required this.token,
    this.initialCode = '',
  });
  final ErpApi api;
  final String token, initialCode;
  @override
  State<SampleWorkbench> createState() => _WorkbenchState();
}

class _WorkbenchState extends State<SampleWorkbench> {
  int index = 0, page = 1, revision = 0;
  WorkPage? data;
  bool busy = false;
  String? error;
  late List<int> tabs;
  bool initialized = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final access = TabletAccess.of(context);
    tabs = [
      for (final (i, key) in _queues.indexed)
        if (access?.permits(key) != false) i,
    ];
    if (initialized || tabs.isEmpty) return;
    initialized = true;
    index = tabs.first;
    if (widget.initialCode.isEmpty) {
      load(first: true);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) scan(widget.initialCode);
      });
    }
  }

  void notify(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
  }

  Future<void> load({int? tab, int number = 1, bool first = false}) async {
    if (tabs.isEmpty) return;
    if (tab != null && !tabs.contains(tab)) tab = tabs.first;
    if (TabletAccess.of(context)?.menus != null) {
      first = false;
      widget.api.androidMenu = _queues[tab ?? index];
    }
    final id = ++revision;
    setState(() {
      busy = true;
      error = null;
      index = tab ?? index;
      page = number;
    });
    try {
      final result = await widget.api.workPage(
        widget.token,
        queue: first ? null : _queues[index],
        page: page,
      );
      if (!mounted || id != revision) return;
      if (first) {
        final counts = [
          result.mine,
          result.claim,
          result.rework,
          result.review,
        ];
        // Keep assigned work ahead of the shared pool, especially after a restart.
        final selected = [
          2,
          0,
          3,
          1,
        ].firstWhere((i) => counts[i] > 0, orElse: () => -1);
        if (selected != -1) index = selected;
        if (result.more) return load(tab: index);
      }
      setState(() {
        data = result;
        busy = false;
      });
    } catch (e) {
      if (mounted && id == revision) {
        setState(() {
          error = requestFailure(e, '无法加载任务，请检查网络后重试。');
          busy = false;
        });
      }
    }
  }

  Future<void> scan([String? initial]) async {
    final code =
        initial ??
        await Navigator.push<String>(
          context,
          MaterialPageRoute(builder: (_) => const ScanPage(label: '打样工单码')),
        );
    if (!mounted || code == null) return;
    final no = sampleCode(code);
    if (no == null) {
      notify('请输入工单码，例如 SYGD-48');
      if (data == null) await load(first: true);
      return;
    }
    setState(() {
      busy = true;
    });
    ++revision;
    try {
      final result = await widget.api.workPage(widget.token, round: no);
      if (!mounted) return;
      if (result.results.isEmpty ||
          !tabs.contains(_queues.indexOf(result.results.first.queue))) {
        notify('没有可操作的工序，请核对工单或当前负责人');
      } else {
        setState(() => busy = false);
        final submitted = await open(result.results.single);
        if (!mounted || submitted) return;
      }
    } catch (e) {
      if (mounted) notify(requestFailure(e, '读取工单失败，请重试。'));
    }
    if (mounted) await load(first: true);
  }

  Future<bool> open(SampleTask task) async {
    final done = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _TaskDialog(api: widget.api, token: widget.token, task: task),
    );
    if (!mounted || done == null) return false;
    notify(done);
    if (task.queue == 'claim') {
      await load(tab: task.feedback.isEmpty ? 0 : 2);
    } else {
      await load(first: true);
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    if (tabs.isEmpty) return const Center(child: Text('当前账号无权访问员工工作台。'));
    final d = data;
    final counts = [d?.mine, d?.claim, d?.rework, d?.review];
    final tasks =
        d?.results.where((t) => t.queue == _queues[index]).toList() ?? [];
    return Column(
      children: [
        SalesTabs(
          labels: [for (final i in tabs) '${_labels[i]} ${counts[i] ?? 0}'],
          selected: tabs.indexOf(index),
          onSelect: (i) {
            if (!busy) load(tab: tabs[i]);
          },
          action: Row(
            children: [
              IconButton(
                tooltip: '刷新',
                onPressed: busy ? null : () => load(),
                icon: const Icon(Icons.refresh),
              ),
              TabletAction(
                '扫码接单',
                primary: true,
                icon: Icons.qr_code_scanner,
                onPressed: busy ? null : () => scan(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: busy
              ? const Center(child: CircularProgressIndicator())
              : error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(error!),
                      TextButton(
                        onPressed: () => load(),
                        child: const Text('重新加载'),
                      ),
                    ],
                  ),
                )
              : tasks.isEmpty
              ? Center(child: Text('暂无${_labels[index]}任务'))
              : ListView.separated(
                  itemCount: tasks.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final t = tasks[i];
                    return SalesPanel(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 8,
                        ),
                        onTap: () => open(t),
                        title: Text(
                          '${t.name}    ·    ${t.design}   ${t.title}',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              [
                                'SYGD-${t.id}',
                                t.quantity,
                                t.worker,
                                if (t.requiresReview && index != 3) '需审核',
                              ].where((s) => s.isNotEmpty).join('    '),
                            ),
                            if (t.feedback.isNotEmpty)
                              Text(
                                '返工要求  ${t.feedback}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: salesEditHeader),
                              ),
                          ],
                        ),
                        trailing: TabletAction(
                          ['办理', '领取工序', '重新办理', '审核'][index],
                          primary: true,
                          onPressed: () => open(t),
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (!busy && (page > 1 || d?.more == true))
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: page > 1 ? () => load(number: page - 1) : null,
                child: const Text('上一页'),
              ),
              Text('第 $page 页'),
              TextButton(
                onPressed: d?.more == true
                    ? () => load(number: page + 1)
                    : null,
                child: const Text('下一页'),
              ),
            ],
          ),
      ],
    );
  }
}

class _TaskDialog extends StatefulWidget {
  const _TaskDialog({
    required this.api,
    required this.token,
    required this.task,
  });
  final ErpApi api;
  final String token;
  final SampleTask task;
  @override
  State<_TaskDialog> createState() => _TaskState();
}

class _TaskState extends State<_TaskDialog> {
  SampleTask get task => widget.task;
  bool get review => task.queue == 'review';
  bool get claim => task.queue == 'claim';
  bool get executing => !review && !claim;
  bool busy = false, returning = false;
  late int restart = task.stepId;
  final notes = TextEditingController();
  Uint8List? photo;
  String? error;
  String key = newRequestKey();
  late final design = widget.api.sampleDesign(widget.token, task);
  late final evidence = widget.api.attemptPhoto(
    widget.token,
    task.id,
    task.attemptId!,
  );
  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  Future<void> capture(String method) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final bytes = await const MethodChannel(
        'garment_erp/customer_certificate',
      ).invokeMethod<Uint8List>(method);
      if (mounted && bytes != null) {
        setState(() {
          photo = bytes;
          key = newRequestKey();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is PlatformException ? e.message : '无法获取照片，请重试。',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> submit() async {
    if (busy) return;
    if (returning && notes.text.trim().isEmpty) {
      setState(() => error = '请填写返工原因');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.api.submitTask(
        widget.token,
        task,
        key,
        notes: notes.text.trim(),
        photo: photo,
        restart: returning ? restart : null,
      );
      if (mounted) {
        Navigator.pop(
          context,
          claim
              ? '已领取，任务已移入个人待办'
              : returning
              ? '已退回返工'
              : review
              ? '审核通过'
              : task.requiresReview
              ? '已提交审核'
              : '工序已完成',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = requestFailure(e, '未确认提交结果，请检查网络后重试。输入已保留。');
        });
      }
    }
  }

  Widget preview(Uint8List bytes) => InkWell(
    onTap: () => showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: Stack(
          children: [
            InteractiveViewer(child: Image.memory(bytes, fit: BoxFit.contain)),
            Positioned(
              right: 4,
              top: 4,
              child: IconButton.filled(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close),
              ),
            ),
          ],
        ),
      ),
    ),
    child: Image.memory(bytes, height: 115, fit: BoxFit.contain),
  );
  Widget remote(String label, Future<Uint8List?> image) =>
      FutureBuilder<Uint8List?>(
        future: image,
        builder: (_, s) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label),
            if (s.hasData)
              preview(s.data!)
            else if (s.connectionState == ConnectionState.waiting)
              const LinearProgressIndicator()
            else
              const Text('照片加载失败，请关闭后重新打开。'),
          ],
        ),
      );
  @override
  Widget build(BuildContext context) {
    final action = claim
        ? '领取工序'
        : returning
        ? '确认退回'
        : review
        ? '审核通过'
        : task.requiresReview
        ? '提交审核'
        : '确认完工';
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: Text('${task.name}   ·   ${task.design}   ${task.title}'),
        content: SizedBox(
          width: 540,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('SYGD-${task.id}    ${task.quantity}'),
                if (task.instructions.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(task.instructions),
                  ),
                if (task.feedback.isNotEmpty)
                  Text(
                    '返工要求  ${task.feedback}',
                    style: const TextStyle(
                      color: salesEditHeader,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                if (review) Text('${task.worker} 提交    ${task.notes}'),
                if (task.imageRevision != null || task.hasPhoto)
                  Row(
                    children: [
                      if (task.imageRevision != null)
                        Expanded(child: remote('设计图', design)),
                      if (task.hasPhoto)
                        Expanded(child: remote('完工照片', evidence)),
                    ],
                  ),
                if (executing)
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    children: [
                      if (photo != null) ...[
                        preview(photo!),
                        IconButton(
                          tooltip: '移除照片',
                          onPressed: busy
                              ? null
                              : () => setState(() {
                                  photo = null;
                                  key = newRequestKey();
                                }),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                      TabletAction(
                        photo == null ? '拍照' : '重拍',
                        icon: Icons.photo_camera_outlined,
                        onPressed: busy ? null : () => capture('capture'),
                      ),
                      TextButton(
                        onPressed: busy ? null : () => capture('browseFiles'),
                        child: const Text('相册'),
                      ),
                    ],
                  ),
                if (returning || executing) const SizedBox(height: 12),
                if (returning)
                  DropdownButtonFormField<int>(
                    initialValue: restart,
                    decoration: const InputDecoration(labelText: '退回工序'),
                    items: [
                      for (final node in task.nodes)
                        DropdownMenuItem(
                          value: node.id,
                          child: Text(node.name),
                        ),
                    ],
                    onChanged: busy
                        ? null
                        : (v) => setState(() {
                            restart = v!;
                            key = newRequestKey();
                          }),
                  ),
                if (returning) const SizedBox(height: 12),
                if (executing || returning)
                  TextField(
                    enabled: !busy,
                    controller: notes,
                    maxLength: 1000,
                    minLines: 1,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: returning ? '返工原因（必填）' : '完成说明（选填）',
                      counterText: '',
                    ),
                    onChanged: (_) {
                      if (error != null) setState(() => error = null);
                      key = newRequestKey();
                    },
                  ),
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy
                ? null
                : () {
                    if (returning) {
                      setState(() {
                        returning = false;
                        error = null;
                        notes.clear();
                        key = newRequestKey();
                      });
                    } else {
                      Navigator.pop(context);
                    }
                  },
            child: Text(returning ? '返回' : '取消'),
          ),
          if (review && !returning)
            TabletAction(
              '退回返工',
              destructive: true,
              onPressed: busy
                  ? null
                  : () => setState(() {
                      returning = true;
                      key = newRequestKey();
                    }),
            ),
          TabletAction(
            busy ? '处理中…' : action,
            primary: true,
            onPressed: busy ? null : submit,
          ),
        ],
      ),
    );
  }
}
