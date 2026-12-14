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
                                    background: category == row * 3 + col - 1
                                        ? _dark
                                        : null)))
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
                // Cache only recently visible thumbnail layouts. Flutter's
                // repaint boundary retains the raster while the tile is visible.
                final key = (l, design.id);
                final painter = _designCache.remove(key) ??
                    PaperPreviewPainter(designPage(l, design.id), widget.logo,
                        stamp: widget.stamp);
                _designCache[key] = painter;
                if (_designCache.length > 24)
                  _designCache.remove(_designCache.keys.first);
                return box(
                    Column(children: [
                      Expanded(
                          child: Center(
                              child: AspectRatio(
                                  aspectRatio: painter.size.aspectRatio,
                                  child: RepaintBoundary(
                                      child: CustomPaint(painter: painter))))),
                      label(design.name,
                          size: 12, lines: 1, color: active ? _green : null),
                      SizedBox(
                          height: 35,
                          child: Row(children: [
                            Expanded(
                                child: action(
                                    design.id == l.style ? 'مطبّق' : 'تطبيق',
                                    l.data['locked'] == true
                                        ? null
                                        : () => applyTheme(design),
                                    background:
                                        design.id == l.style ? _accent : null)),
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
                                    color: active ? _green : foreground)),
                          ])),
                    ]),
                    pad: 6,
                    color: active ? _mint : null,
                    tap: () => toggleDesign(design.id));
              }))
    ]);
  }

  void toggleDesign(String id) => updateView(() {
        if (compare.remove(id)) return;
        if (compare.length >= 2) compare.remove(compare.first);
        compare.add(id);
      });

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
        item.data['paperStyle'] = design.id;
        for (final key in ['borderColor', 'rowColor', 'headingColor']) {
          item.appearance.remove(key);
        }
      }
      compare.clear();
    });
    if (mounted) notify('تم تطبيق ${design.name}');
  }
}
