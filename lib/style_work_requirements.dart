import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'api.dart';
import 'generated/api_schema.dart';
import 'tablet_filter_panel.dart';

class StyleWorkRequirements extends StatefulWidget {
  const StyleWorkRequirements({
    super.key,
    required this.api,
    required this.token,
    required this.styleId,
  });

  final ErpApi api;
  final String token;
  final int styleId;

  @override
  State<StyleWorkRequirements> createState() => _StyleWorkRequirementsState();
}

class _StyleWorkRequirementsState extends State<StyleWorkRequirements> {
  static const categories = {
    'knitting': '织机要求',
    'linking': '缝盘要求',
    'washing': '洗水要求',
    'pressing': '整烫要求',
    'inspection': '质检要求',
    'special': '特种工艺要求',
    'custom': '自定义要求',
  };

  final _added = <int, WorkRequirementRead>{};

  @override
  void didUpdateWidget(StyleWorkRequirements oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.styleId != widget.styleId ||
        oldWidget.token != widget.token) {
      _added.clear();
      _request = widget.api.styleWorkRequirements(widget.token, widget.styleId);
    }
  }

  late var _request = widget.api.styleWorkRequirements(
    widget.token,
    widget.styleId,
  );

  List<Widget> _photos(List<PhotoRead> photos) => [
    if (photos.isNotEmpty)
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final photo in photos)
            _WorkPhoto(api: widget.api, token: widget.token, id: photo.id),
        ],
      ),
  ];

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<WorkRequirementCollection>(
        key: ObjectKey(_request),
        future: _request,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(requestFailure(snapshot.error!, '生产要求读取失败。')),
                if (snapshot.error is! ApiFailure ||
                    (snapshot.error as ApiFailure).status != 403)
                  TabletAction(
                    '重试',
                    onPressed: () => setState(
                      () => _request = widget.api.styleWorkRequirements(
                        widget.token,
                        widget.styleId,
                      ),
                    ),
                  ),
              ],
            );
          }
          final data = snapshot.data;
          if (data == null) return const LinearProgressIndicator();
          final rows = [...data.results, ..._added.values];
          final writable = data.mayCreate == true;
          if (rows.isEmpty && !writable) return const Text('暂无生产要求。');
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final group in categories.entries) ...[
                if (writable)
                  _QuickWorkInput(
                    key: ValueKey(group.key),
                    group: group,
                    save: (body) => widget.api.createStyleWorkRequirement(
                      widget.token,
                      widget.styleId,
                      body,
                    ),
                    onSaved: (entry) =>
                        setState(() => _added[entry.id] = entry),
                  ),
                for (final item in rows.where(
                  (row) => row.category == group.key,
                ))
                  ExpansionTile(
                    key: PageStorageKey(('requirement', item.id)),
                    title: Text(
                      !writable && item.title != group.value
                          ? '${group.value} · ${item.title}'
                          : item.title,
                    ),
                    subtitle: item.notes?.isNotEmpty == true
                        ? Text(item.notes!)
                        : null,
                    childrenPadding: const EdgeInsets.all(12),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ..._photos(item.photos),
                      _WorkFollowUps(
                        api: widget.api,
                        token: widget.token,
                        id: item.id,
                        photos: _photos,
                      ),
                    ],
                  ),
              ],
            ],
          );
        },
      );
}

class _QuickWorkInput extends StatefulWidget {
  const _QuickWorkInput({
    super.key,
    required this.group,
    required this.save,
    required this.onSaved,
  });

  final MapEntry<String, String> group;
  final Future<WorkRequirementRead> Function(WorkRequirementWrite) save;
  final ValueChanged<WorkRequirementRead> onSaved;

  @override
  State<_QuickWorkInput> createState() => _QuickWorkInputState();
}

class _QuickWorkInputState extends State<_QuickWorkInput> {
  final _input = TextEditingController();
  WorkRequirementWrite? _attempt;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final text = _input.text.trim();
    if (_busy || text.isEmpty) return;
    if (_attempt?.notes != text) {
      _attempt = WorkRequirementWrite(
        requestKey: newRequestKey(),
        category: widget.group.key,
        title: widget.group.value,
        notes: text,
      );
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final entry = await widget.save(_attempt!);
      if (!mounted) return;
      _attempt = null;
      _input.clear();
      widget.onSaved(entry);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${widget.group.value}已保存'),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (mounted) setState(() => _error = requestFailure(error, '保存失败，请重试。'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            controller: _input,
            enabled: !_busy,
            minLines: 2,
            maxLines: 5,
            maxLength: 2000,
            textInputAction: TextInputAction.newline,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            decoration: InputDecoration(
              labelText: widget.group.value,
              floatingLabelBehavior: FloatingLabelBehavior.always,
              hintText: '直接输入${widget.group.value}',
              errorText: _error,
              errorMaxLines: 3,
              counterText: '',
            ),
          ),
        ),
        const SizedBox(width: 12),
        ValueListenableBuilder(
          valueListenable: _input,
          builder: (context, value, child) {
            final ready = !_busy && value.text.trim().isNotEmpty;
            return TabletAction(
              _busy ? '保存中' : '保存',
              primary: ready,
              onPressed: ready ? _save : null,
            );
          },
        ),
      ],
    ),
  );
}

class _WorkFollowUps extends StatefulWidget {
  const _WorkFollowUps({
    required this.api,
    required this.token,
    required this.id,
    required this.photos,
  });

  final ErpApi api;
  final String token;
  final int id;
  final List<Widget> Function(List<PhotoRead>) photos;

  @override
  State<_WorkFollowUps> createState() => _WorkFollowUpsState();
}

class _WorkFollowUpsState extends State<_WorkFollowUps> {
  final _rows = <WorkFollowUpRead>[];
  bool _busy = false, _more = true;
  int _page = 0;
  String? _error;

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await widget.api.styleWorkFollowUps(
        widget.token,
        widget.id,
        _page + 1,
      );
      if (!mounted) return;
      setState(() {
        _rows.addAll(result.items);
        _page++;
        _more = result.hasNext;
      });
    } catch (error) {
      if (mounted) setState(() => _error = requestFailure(error, '生产追踪读取失败。'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 6,
    children: [
      for (final row in _rows)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                [
                  row.recordedBy,
                  row.createdAt.replaceFirst('T', ' ').split('+').first,
                  ?row.productionCode,
                ].join(' · '),
              ),
              if (row.notes case final notes? when notes.isNotEmpty)
                Text(notes),
              ...widget.photos(row.photos),
            ],
          ),
        ),
      if (_error case final error?) Text(error),
      if (_page > 0 && _rows.isEmpty) const Text('暂无生产追踪。'),
      if (_more)
        TabletAction(
          _page == 0 ? '查看生产追踪' : '查看更多',
          onPressed: _busy ? null : _load,
        ),
      if (_busy) const LinearProgressIndicator(),
    ],
  );
}

class _WorkPhoto extends StatefulWidget {
  const _WorkPhoto({required this.api, required this.token, required this.id});

  final ErpApi api;
  final String token, id;

  @override
  State<_WorkPhoto> createState() => _WorkPhotoState();
}

class _WorkPhotoState extends State<_WorkPhoto> {
  late final _request = widget.api.styleWorkPhoto(widget.token, widget.id);

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _request,
    builder: (context, snapshot) {
      final bytes = snapshot.data;
      return SizedBox(
        width: 96,
        height: 96,
        child: bytes == null
            ? Center(
                child: Text(
                  snapshot.connectionState == ConnectionState.done
                      ? '照片不可用'
                      : '读取照片…',
                ),
              )
            : Image.memory(bytes, fit: BoxFit.contain, semanticLabel: '工艺照片'),
      );
    },
  );
}
