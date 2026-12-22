import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'sales_theme.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

const _photos = MethodChannel('garment_erp/customer_certificate');

Future<Uint8List?> chooseCustomerPhoto(BuildContext context, String label) {
  FocusScope.of(context).unfocus();
  return showTabletPageDialog<Uint8List>(
    context,
    width: 820,
    height: 530,
    barrierDismissible: false,
    builder: (_) => _CustomerPhotoPicker(label),
  );
}

typedef _Photo = ({int id, String name});

class _CustomerPhotoPicker extends StatefulWidget {
  const _CustomerPhotoPicker(this.label);
  final String label;

  @override
  State<_CustomerPhotoPicker> createState() => _CustomerPhotoPickerState();
}

class _CustomerPhotoPickerState extends State<_CustomerPhotoPicker> {
  List<_Photo> _items = [];
  String? _access, _error;
  int? _selected;
  bool _loading = false;
  bool _reading = false;
  bool _hasMore = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _message(Object error, String fallback) =>
      error is PlatformException ? error.message ?? fallback : fallback;

  Future<void> _load({bool grant = false, bool more = false}) async {
    setState(() {
      _loading = true;
      _error = null;
      if (!more) _selected = null;
    });
    try {
      if (grant) await _photos.invokeMethod<void>('requestPhotos');
      final page = await _photos.invokeMapMethod<String, dynamic>(
        'listPhotos',
        {'offset': more ? _items.length : 0},
      );
      if (!mounted) return;
      final photos = (page?['photos'] as List? ?? const []).map((raw) {
        final data = raw as Map;
        return (id: data['id'] as int, name: data['name'] as String);
      });
      setState(() {
        _access = page?['access'] as String? ?? 'none';
        _hasMore = page?['hasMore'] == true;
        _items = [if (more) ..._items, ...photos];
      });
    } catch (error) {
      if (mounted) setState(() => _error = _message(error, '无法读取相册，请重试。'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _read({int? id}) async {
    setState(() {
      _reading = true;
      _error = null;
    });
    try {
      final image = await _photos.invokeMethod<Uint8List>(
        id == null ? 'browseFiles' : 'readPhoto',
        id == null ? null : {'id': id},
      );
      if (mounted && image != null) Navigator.pop(context, image);
    } catch (error) {
      if (mounted) {
        setState(() => _error = _message(error, '无法读取照片，请重新选择。'));
      }
    } finally {
      if (mounted) setState(() => _reading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canReturn = !_reading;
    final canAct = !_reading && !_loading;
    return PopScope(
      canPop: canReturn,
      child: ColoredBox(
        color: salesPaper,
        child: Column(
          children: [
            Row(
              children: [
                TabletBackButton(
                  onPressed: canReturn ? () => Navigator.pop(context) : null,
                ),
                Expanded(
                  child: Text(
                    '选择${widget.label}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const Divider(height: 1, color: salesLine),
            Expanded(
              child: ColoredBox(
                color: salesCanvas,
                child: _items.isEmpty ? _empty(canAct) : _grid(canAct),
              ),
            ),
            if (_error != null && _items.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                child: Text(
                  _error!,
                  style: const TextStyle(color: salesErrorInk),
                ),
              ),
            const Divider(height: 1, color: salesLine),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        TabletAction(
                          '浏览文件',
                          onPressed: canAct ? () => _read() : null,
                        ),
                        if (_access == 'partial')
                          TabletAction(
                            '添加可访问照片',
                            onPressed: canAct ? () => _load(grant: true) : null,
                          ),
                      ],
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      TabletAction(
                        '取消',
                        onPressed: canReturn
                            ? () => Navigator.pop(context)
                            : null,
                      ),
                      TabletAction(
                        _reading ? '读取中…' : '确认选择',
                        primary: true,
                        onPressed: canAct && _selected != null
                            ? () => _read(id: _selected)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _empty(bool canAct) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final needsAccess = _access == 'none';
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            const Icon(
              Icons.photo_library_outlined,
              size: 32,
              color: salesMuted,
            ),
            Text(
              _error ?? (needsAccess ? '允许访问相册后可选择照片' : '相册中没有可选照片'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (needsAccess)
              TabletAction(
                '允许访问相册',
                primary: true,
                onPressed: canAct ? () => _load(grant: true) : null,
              )
            else
              TabletAction(
                _error == null ? '刷新相册' : '重试',
                onPressed: canAct ? _load : null,
              ),
          ],
        ),
      ),
    );
  }

  Widget _grid(bool canAct) => CustomScrollView(
    slivers: [
      SliverPadding(
        padding: const EdgeInsets.all(12),
        sliver: SliverGrid.builder(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 135,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemCount: _items.length,
          itemBuilder: (_, index) {
            final item = _items[index];
            return _PhotoTile(
              key: ValueKey(item.id),
              photo: item,
              selected: item.id == _selected,
              onTap: canAct ? () => setState(() => _selected = item.id) : null,
            );
          },
        ),
      ),
      if (_hasMore)
        SliverToBoxAdapter(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TabletAction(
                _loading ? '加载中…' : '加载更多',
                onPressed: canAct ? () => _load(more: true) : null,
              ),
            ),
          ),
        ),
    ],
  );
}

class _PhotoTile extends StatefulWidget {
  const _PhotoTile({
    super.key,
    required this.photo,
    required this.selected,
    this.onTap,
  });
  final _Photo photo;
  final bool selected;
  final VoidCallback? onTap;

  @override
  State<_PhotoTile> createState() => _PhotoTileState();
}

class _PhotoTileState extends State<_PhotoTile> {
  MemoryImage? _image;
  late final _thumbnail = _load();

  Future<MemoryImage?> _load() async {
    final bytes = await _photos.invokeMethod<Uint8List>('thumbnail', {
      'id': widget.photo.id,
    });
    if (!mounted || bytes == null) return null;
    return _image = MemoryImage(bytes);
  }

  @override
  void dispose() {
    _image?.evict();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.photo.name.isEmpty ? '照片' : widget.photo.name,
    selected: widget.selected,
    button: true,
    child: Material(
      color: salesPaper,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(5),
        side: BorderSide(
          color: widget.selected ? salesPrimary : salesLine,
          width: 2,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          FutureBuilder(
            future: _thumbnail,
            builder: (_, snapshot) {
              final image = snapshot.data;
              return image == null
                  ? const Icon(Icons.image_outlined, color: salesMuted)
                  : Image(
                      image: image,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    );
            },
          ),
          if (widget.selected)
            const Positioned(
              top: 6,
              right: 6,
              child: CircleAvatar(
                radius: 12,
                backgroundColor: salesPrimary,
                foregroundColor: salesPaper,
                child: Icon(Icons.check, size: 16),
              ),
            ),
          Material(
            color: Colors.transparent,
            child: InkWell(onTap: widget.onTap),
          ),
        ],
      ),
    ),
  );
}
