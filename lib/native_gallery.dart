part of 'approved_studio.dart';

extension _NativeGallery on _ApprovedStudioState {
  PaperPage designPage(StudioList l, String style) {
    final original = pagesFor(l).first;
    return PaperPage(
        original.t,
        {...original.v, 'paperDesign': style},
        original.edits,
        false,
        original.start,
        original.end,
        0,
        original.pages,
        original.names,
        rowsOnSheet: original.rowsOnSheet,
        formatting: original.formatting);
  }

  Widget galleryPage() {
    final l = current;
    if (l == null)
      return scrollPage(
          [cmd('تغيير القائمة', Icons.table_chart_outlined, () => pickList())]);
    const categories = [
      'الأصلية',
      'المبتكرة',
      'المنحنية',
      'الوزارية',
      'الملكية',
      'الأكاديمية',
      'الهندسية',
      'الاقتصادية'
    ];
    final shown = PaperDesignCatalog.all
        .where((d) =>
            (category < 0 || category == d.group) &&
            norm(d.name).contains(norm(designQuery)))
        .toList();
    final width = MediaQuery.sizeOf(context).width;
    final original = pagesFor(l).first;
    final selected = compare.map((id) => designPage(l, id)).toList();
    return CustomScrollView(key: PageStorageKey('gallery-$category'), slivers: [
      SliverPadding(
          padding: const EdgeInsets.all(14),
          sliver: SliverToBoxAdapter(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                label('معرض التصاميم', size: 21),
                label('الصف $grade · ${l.title} · المعاينة بأسماء قائمتك',
                    size: 12, bold: false),
                _gap,
                pair(
                    cmd('تغيير القائمة', Icons.table_chart_outlined,
                        () => pickList()),
                    cmd(
                        'تخصيص الورقة',
                        Icons.tune,
                        l.data['locked'] == true
                            ? null
                            : () => openListEditor(l),
                        color: _brand)),
                _gap,
                box(Column(children: [
                  Row(children: [
                    Expanded(
                        child: search(designQuery, 'ابحث عن تصميم',
                            (v) => updateView(() => designQuery = v))),
                    _space,
                    countBadge('${ar(shown.length)} تصميمًا')
                  ]),
                  _gap,
                  for (int row = 0; row < 3; row++)
                    Row(children: [
                      for (int col = 0; col < 3; col++)
                        Expanded(
                            child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: action(
                                    row + col == 0
                                        ? 'الكل'
                                        : categories[row * 3 + col - 1],
                                    () => updateView(
                                        () => category = row * 3 + col - 1),
                                    active: category == row * 3 + col - 1)))
                    ])
                ])),
                _gap,
                if (selected.isEmpty)
                  Center(
                      child: label('اختر تصميمًا للمعاينة أو تصميمين للمقارنة',
                          size: 12,
                          bold: false,
                          color: night ? Colors.white70 : _muted))
                else
                  pair(
                      cmd(selected.length == 2 ? 'مقارنة' : 'تكبير المعاينة',
                          Icons.zoom_in, () => preview(selected)),
                      cmd('إلغاء التحديد', Icons.close,
                          () => updateView(compare.clear))),
                if (shown.isEmpty) label('لا توجد تصاميم مطابقة'),
              ]))),
      SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: (width / 180).floor().clamp(2, 5),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: .57),
              itemCount: shown.length,
              itemBuilder: (_, i) {
                final design = shown[i];
                final active = compare.contains(design.id);
                final key = (original, design.id);
                return box(
                    Column(children: [
                      Expanded(
                          child: Center(
                              child: AspectRatio(
                                  aspectRatio:
                                      physicalPaperSize(original.v).aspectRatio,
                                  child: _DesignThumbnail(
                                      key: ValueKey(key),
                                      cache: _designCache,
                                      id: key,
                                      painter: () => PaperPreviewPainter(
                                          designPage(l, design.id), widget.logo,
                                          stamp: widget.stamp,
                                          images: widget.images))))),
                      label(design.name,
                          size: 12,
                          lines: 1,
                          color: active ? (night ? _orange : _green) : null),
                      SizedBox(
                          height: 38,
                          child: Row(children: [
                            Expanded(
                                child: action(
                                    design.id == l.style ? 'مطبّق' : 'تطبيق',
                                    l.data['locked'] == true
                                        ? null
                                        : () => applyTheme(design),
                                    active: design.id == l.style)),
                            IconButton(
                                key: ValueKey('compare-${design.id}'),
                                tooltip: 'تحديد للمقارنة',
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(minWidth: 29),
                                onPressed: () => toggleDesign(design.id),
                                icon: Icon(
                                    active
                                        ? Icons.check_circle
                                        : Icons.compare_outlined,
                                    size: 18,
                                    color: active
                                        ? (night ? _orange : _green)
                                        : foreground)),
                          ])),
                    ]),
                    pad: 6,
                    color: active
                        ? (night ? const Color(0xff254b50) : _mint)
                        : null,
                    tap: () => compare.isEmpty
                        ? preview([designPage(l, design.id)])
                        : toggleDesign(design.id));
              }))
    ]);
  }

  void toggleDesign(String id) => updateView(() {
        if (compare.remove(id)) return;
        if (compare.length >= 2) compare.remove(compare.first);
        compare.add(id);
      });

  void setPaperDesign(StudioList item, String id) {
    item.data['paperStyle'] = id;
    item.data['layout'] = Map<String, dynamic>.from(sheetLayout(item))
      ..['headMode'] = 'auto'
      ..remove('head')
      ..remove('top')
      ..remove('bottom');
    for (final key in ['borderColor', 'rowColor', 'headingColor']) {
      item.appearance.remove(key);
    }
  }

  Future<void> applyTheme(PaperDesign design) async {
    final l = current;
    if (l == null) return;
    final choice = await menu(design.name, [
      ('list', 'القائمة الحالية', Icons.description_outlined),
      ('grade', 'قوائم الصف $grade', Icons.folder_open),
      ('all', 'جميع القوائم', Icons.library_books_outlined)
    ]);
    if (!mounted || choice == null) return;
    await change(() {
      for (final item in lists) {
        if (item.data['locked'] == true ||
            (choice == 'list' && item != l) ||
            (choice == 'grade' && item.grade != grade)) continue;
        setPaperDesign(item, design.id);
      }
      compare.clear();
    });
    if (mounted) notify('تم تطبيق ${design.name}');
  }
}

typedef _ThumbnailKey = (PaperPage, String);

/// One small raster per frame, never a grid of live, print-resolution papers.
/// A page identity changes with its edits. Active tiles own separate handles.
class _ThumbnailCache {
  final _images = <_ThumbnailKey, ui.Image>{};
  final _pending = <_DesignThumbnailState>{};
  bool _scheduled = false;
  ui.Image? get(_ThumbnailKey key) {
    final image = _images.remove(key);
    if (image == null) return null;
    _images[key] = image;
    return image.clone();
  }

  void clear() {
    for (final image in _images.values) {
      image.dispose();
    }
    _images.clear();
    _pending.clear();
  }

  void enqueue(_DesignThumbnailState tile) {
    _pending.add(tile);
    _schedule();
  }

  void _schedule() {
    if (_scheduled || _pending.isEmpty) return;
    _scheduled = true;
    WidgetsBinding.instance.scheduleFrameCallback((_) {
      _scheduled = false;
      while (_pending.isNotEmpty) {
        final tile = _pending.first;
        _pending.remove(tile);
        if (!tile.mounted) continue;
        if (Scrollable.recommendDeferredLoadingForContext(tile.context)) {
          _pending.add(tile);
          break;
        }
        final id = tile.widget.id;
        final painter = tile.widget.painter();
        final size = Size(224, 224 / painter.size.aspectRatio);
        final recorder = ui.PictureRecorder();
        painter.paint(Canvas(recorder), size);
        final picture = recorder.endRecording();
        try {
          final result =
              picture.toImageSync(size.width.ceil(), size.height.ceil());
          _images.remove(id)?.dispose();
          _images[id] = result;
          if (_images.length > 45)
            _images.remove(_images.keys.first)?.dispose();
          tile.show(result.clone());
        } finally {
          picture.dispose();
        }
        break;
      }
      _schedule();
    });
  }
}

class _DesignThumbnail extends StatefulWidget {
  const _DesignThumbnail(
      {required super.key,
      required this.id,
      required this.cache,
      required this.painter});
  final _ThumbnailKey id;
  final _ThumbnailCache cache;
  final PaperPreviewPainter Function() painter;
  @override
  State<_DesignThumbnail> createState() => _DesignThumbnailState();
}

class _DesignThumbnailState extends State<_DesignThumbnail> {
  ui.Image? _image;
  @override
  void initState() {
    super.initState();
    _image = widget.cache.get(widget.id);
    if (_image == null) widget.cache.enqueue(this);
  }

  void show(ui.Image value) => setState(() => _image = value);
  @override
  void dispose() {
    widget.cache._pending.remove(this);
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _image == null
      ? const ColoredBox(
          color: _cream,
          child: Center(child: Icon(Icons.description_outlined, color: _line)))
      : RawImage(
          image: _image, fit: BoxFit.fill, filterQuality: FilterQuality.low);
}
