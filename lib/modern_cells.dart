part of 'approved_studio.dart';

List<double> _distances(List<double> edges) =>
    [for (int i = 1; i < edges.length; i++) (edges[i] - edges[i - 1]).abs()];
const _families = {
  'Noto': 'Noto Sans Arabic',
  'Tajawal': 'Tajawal',
  'IBMPlexSansArabic': 'IBM Plex Sans Arabic',
  'Amiri': 'Amiri',
  'Cairo': 'القاهرة · Cairo',
  'serif': 'طباعي',
  'Roboto': 'Roboto'
};
String _hex(Color c) =>
    '#${c.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
const _colors = [
  '#143940',
  '#087766',
  '#376dc0',
  '#743a90',
  '#b33232',
  '#e58036',
  '#111111',
  '#ffffff',
  '#e5f4ee',
  '#dceaff',
  '#ffefd6',
  '#f9dae0'
];

extension _ModernCells on _ApprovedStudioState {
  Widget editorCanvas(
      StudioList l, PaperPage page, bool locked, List<PaperPage> pages,
      {_Adjustment? session}) {
    final layout = PaperLayout(page), full = physicalPaperSize(page.v);
    final origin = Offset(margins.left * mm, margins.top * mm);
    final editable = !locked;
    return LayoutBuilder(builder: (ctx, space) {
      final w = math.min(math.max(1.0, space.maxWidth - 22), full.width);
      final scale = w / full.width, h = full.height * scale;
      Offset from(Offset p) => p / scale - origin;
      Rect to(Rect rect) =>
          (rect.shift(origin).topLeft * scale) & (rect.size * scale);
      final widths = _distances(layout.xs),
          heights = _distances(layout.rowEdges);
      final mark = session == null ? firstCell : null;
      final markedHeader = mark != null && mark.row < 0
          ? page.t.cells
              .where((h) => h.x == mark.col && h.y == -1 - mark.row)
              .firstOrNull
          : null;
      void tap(Offset local) {
        if (session != null) return;
        final p = from(local);
        if (!editable) {
          preview(pages, initialPage: pageIndex.clamp(0, pages.length - 1));
          return;
        }
        for (final c in page.t.cells) {
          if (layout.headerRect(c).contains(p)) {
            headingEditor(l, page, c);
            return;
          }
        }
        final hit = layout.hit(p);
        if (hit != null) {
          tapCell(l, page, (row: hit.$1, col: hit.$2));
          return;
        }
        if (p.dy >= layout.bodyTop &&
            p.dy < layout.rowEdges.last &&
            p.dx >= layout.xs[1] &&
            p.dx <= layout.xs[0]) {
          tapCell(l, page, (
            row: page.start + layout.rowEdges.indexWhere((y) => y > p.dy) - 1,
            col: 0
          ));
          return;
        }
        for (final key in layout.elements.keys) {
          if (elementVisible(page, key) &&
              layout.elementRect(key).contains(p)) {
            editElement(l, key);
            return;
          }
        }
      }

      final children = <Widget>[
        Positioned.fill(
            child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) => tap(d.localPosition),
                child: CustomPaint(
                    key: ValueKey(session == null
                        ? 'approved-native-paper'
                        : 'adjust-paper'),
                    painter: PaperPreviewPainter(page, widget.logo,
                        stamp: widget.stamp, images: widget.images)))),
        if (mark != null &&
            (markedHeader != null ||
                (mark.row >= page.start &&
                    mark.row < page.end &&
                    mark.col < page.t.cols)))
          Positioned.fromRect(
              rect: to(markedHeader == null
                  ? layout.rowRect(mark.row, mark.col)
                  : layout.headerRect(markedHeader)),
              child: IgnorePointer(
                  child: DecoratedBox(
                      decoration: BoxDecoration(
                          color: const Color(0x44ffab72),
                          border: Border.all(color: _orange, width: 2))))),
      ];
      if (editable && session != null && session.element == null) {
        // Only the actual separators capture a drag. The sheet stays scrollable elsewhere.
        for (int i = 1; i < layout.xs.length - 1; i++) {
          final x = (layout.xs[i] + origin.dx) * scale;
          final bar =
              math.min(9.0, math.min(widths[i - 1], widths[i]) * scale * .48);
          children.add(Positioned(
              left: x - bar / 2,
              width: bar,
              top: (layout.ys.first + origin.dy) * scale,
              height: (layout.rowEdges.last - layout.ys.first) * scale,
              child: _DragLine(
                  key: ValueKey('col-edge-$i'),
                  column: true,
                  onTap: (pos) => tap(pos +
                      Offset(
                          x - bar / 2, (layout.ys.first + origin.dy) * scale)),
                  done: (d) => session.mutate(
                      () => setWidths(l, resizePair(widths, i, -d / scale))))));
        }
        for (int i = 1; i < layout.rowEdges.length - 1; i++) {
          final y = (layout.rowEdges[i] + origin.dy) * scale;
          final bar =
              math.min(9.0, math.min(heights[i - 1], heights[i]) * scale * .42);
          final start = (origin.dx + layout.xs.last) * scale;
          children.add(Positioned(
              left: start,
              top: y - bar / 2,
              height: bar,
              width: (layout.xs.first - layout.xs.last) * scale,
              child: _DragLine(
                  key: ValueKey('row-edge-$i'),
                  column: false,
                  onTap: (pos) => tap(pos + Offset(start, y - bar / 2)),
                  done: (d) => session.mutate(() => setHeights(
                      l, page.start, resizePair(heights, i, d / scale))))));
        }
      }
      if (editable && session != null && session.element != null) {
        for (final key in [session.element!]) {
          if (!layout.elements.containsKey(key) || !elementVisible(page, key))
            continue;
          final rect = to(layout.elementRect(key));
          if (rect.isEmpty) continue;
          children.add(Positioned.fromRect(
              rect: rect,
              child: _MoveArea(
                  key: ValueKey('move-$key'),
                  onTap: () {},
                  done: (delta) {
                    final shift = layout.elementRect(key).center -
                        layout.elements[key]!.center +
                        delta / scale;
                    session.mutate(() {
                      l.appearance
                          .remove(positionKey(key, template: page.t.id));
                      l.appearance[positionKey(key)] =
                          '${(shift.dx / layout.size.width).clamp(-1, 1)},${(shift.dy / layout.size.height).clamp(-1, 1)}';
                    });
                  })));
        }
      }
      final sheet = Container(
          width: w,
          height: h,
          decoration: const BoxDecoration(color: Colors.white, boxShadow: [
            BoxShadow(
                color: Color(0x25162d31), blurRadius: 9, offset: Offset(0, 3))
          ]),
          child: Stack(children: children));
      return ColoredBox(
          color: night ? background : const Color(0xffdfe8e6),
          child: _ZoomPaper(
              key: ValueKey((l.id, page.start)),
              viewport: space.biggest,
              zoom: session?.zoom ?? paperZoom,
              onZoom: session?.onZoom ?? setZoom,
              session: session,
              child: SizedBox(
                  width: space.maxWidth,
                  height: math.max(h + 22, space.maxHeight),
                  child: Center(child: sheet))));
    });
  }

  bool elementVisible(PaperPage p, String key) {
    if (key == 'stamp' && widget.stamp == null) return false;
    if (['teacherImage', 'managerImage'].contains(key) &&
        widget.images[key] == null) return false;
    return visibleItem(p, key);
  }

  Future<void> tapCell(StudioList l, PaperPage p, CellPoint point) async {
    if (l.data['locked'] == true) return;
    if (formatBrush != null) {
      await change(() => SheetRange(point, point).apply(l, formatBrush));
      return;
    }
    if (picking && firstCell == null) {
      updateView(() => firstCell = point);
      return;
    }
    if ((firstCell?.row ?? 0) < 0) {
      notify('حدّد آخر عنوان في النطاق');
      return;
    }
    final range = SheetRange(firstCell ?? point, point);
    updateView(resetSelection);
    final r = range.top, x = range.left;
    final editing = range.single && x != 0;
    final initial = l.cellValue(r, x);
    final layout = PaperLayout(p);
    final cur = p.cellStyle(r, x);
    final fmt = <String, dynamic>{
      'font': l.data['layout']?['bodyFamily'] ?? 'Noto',
      'size': setting(p.v, 'cellFont', 11, 7, 18),
      'align': p.v['bodyAlign'] == 'end'
          ? 'left'
          : p.v['bodyAlign'] == 'right'
              ? 'right'
              : 'middle',
      'dir': 0,
      'bold': p.v['bodyBold'] == 'on',
      ...cur
    };
    final before = jsonEncode(fmt);
    final widths = _distances(layout.xs), heights = _distances(layout.rowEdges);
    final startWidth = widths[x].round(),
        startHeight = heights[r - p.start].round();
    var value = initial,
        scope = 'cell',
        width = '$startWidth',
        height = '$startHeight';
    final merged = layout.merges.containsKey((r, x));
    final form = GlobalKey<FormState>();
    final result = await studioDialog<String>(
        builder: (ctx) => StatefulBuilder(builder: (ctx, refresh) {
              void finish(String action) => Navigator.pop(ctx, action);
              final field = l.columns[x]['key'];
              return _StudioDialog(
                  title: Text(range.single
                      ? l.columnHeading(x)
                      : 'تنسيق ${ar(range.count)} خلايا'),
                  content: Form(
                      key: form,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (editing) ...[
                              TextFormField(
                                  key: const ValueKey('direct-value'),
                                  initialValue: value,
                                  decoration: InputDecoration(
                                      labelText: l.columnHeading(x)),
                                  onChanged: (s) => value = s),
                              if ((field == 'name' || field == 'code') &&
                                  l.data['detached'] != true &&
                                  l.requestedPages == null)
                                const Padding(
                                    padding: EdgeInsets.only(top: 8),
                                    child: Text(
                                        'يُحدّث هذا الحقل في قوائم الصف المرتبطة مع بقاء الدرجات في مكانها.',
                                        style: TextStyle(
                                            color: _green, fontSize: 12))),
                              _gap
                            ],
                            Wrap(spacing: 5, runSpacing: 5, children: [
                              if (range.single)
                                _quick('تحديد نطاق', Icons.select_all,
                                    () => finish('range')),
                              if (!range.single && x > 0)
                                _quick('دمج الخلايا', Icons.call_merge,
                                    () => finish('merge')),
                              if (merged)
                                _quick('فك الدمج', Icons.call_split,
                                    () => finish('separate')),
                              if (range.single &&
                                  x > p.t.nameCol &&
                                  l.columns.length < studioMaxColumns)
                                _quick(
                                    'تقسيم العمود',
                                    Icons.view_column_outlined,
                                    () => finish('split')),
                              _quick(
                                  'فرشاة التنسيق',
                                  Icons.format_paint_outlined,
                                  () => finish('brush')),
                              _quick('مسح التنسيق', Icons.format_clear,
                                  () => finish('clear'))
                            ]),
                            _gap,
                            _options(
                                'تطبيق التنسيق على',
                                {
                                  'cell': 'الخلايا المحددة',
                                  'row': 'الصف كاملًا',
                                  'col': 'العمود كاملًا'
                                },
                                scope,
                                (v) => scope = v),
                            _gap,
                            formatControls(fmt, refresh),
                            if (range.single) ...[
                              _gap,
                              pair(
                                  _measure(
                                      'عرض العمود', width, (v) => width = v),
                                  _measure(
                                      'ارتفاع الصف', height, (v) => height = v))
                            ],
                          ])),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('إلغاء')),
                    FilledButton(
                        key: const ValueKey('direct-apply'),
                        onPressed: () {
                          if (form.currentState!.validate()) finish('apply');
                        },
                        child: const Text('تطبيق'))
                  ]);
            }));
    if (result == null || !mounted) return;
    switch (result) {
      case 'range':
        chooseRange(point);
      case 'brush':
        updateView(() => formatBrush = fmt);
      case 'split':
        await columnTools(l).group(context, x, split: true);
      case 'merge':
        if (!await confirm(
                'سيظهر محتوى الخلية الأولى وتبقى بقية القيم محفوظة حتى فك الدمج. هل تريد الدمج؟') ||
            !mounted) return;
        await change(() {
          if (!range.merge(l)) notify('فكّ دمج الخلايا المتداخلة أولًا');
        });
      case 'separate':
        await change(() => range.separate(l));
      case 'clear':
        await change(() => range.apply(l, null, scope: scope));
      case 'apply':
        await change(() {
          if (jsonEncode(fmt) != before || scope != 'cell' || !range.single)
            range.apply(l, fmt, scope: scope);
          if (editing && value != initial) writeCell(l, r, x, value);
          if (range.single) {
            final w = _decimal(width)!, h = _decimal(height)!;
            if (w != startWidth) setWidths(l, resizeOne(widths, x, w));
            if (h != startHeight)
              setHeights(l, p.start, resizeOne(heights, r - p.start, h));
          }
        });
    }
  }

  _ColumnControls columnTools(StudioList l) => _ColumnControls(
      list: l, onChanged: (cols) => change(() => l.replaceColumns(cols)));

  Future<void> headingEditor(StudioList l, PaperPage p, Cell c) async {
    if (l.data['locked'] == true) return;
    final point = (row: -1 - c.y, col: c.x);
    if (picking) {
      final start = firstCell;
      if (start == null) {
        updateView(() => firstCell = point);
        return;
      }
      if (start.row >= 0) {
        notify('حدّد آخر خلية في الجدول');
        return;
      }
      final first = p.t.cells
          .where((h) => h.x == start.col && h.y == -1 - start.row)
          .firstOrNull;
      final parts = first == null ? <Cell>[] : l.titleRange(first, c);
      if (parts.isEmpty || first == null) {
        notify('حدّد عنوانين أو أكثر في مستطيل كامل، وفكّ الدمج السابق أولًا');
        return;
      }
      updateView(resetSelection);
      final name = await askText(
          'العنوان الموحّد', parts.map((e) => e.heading).join(' '),
          required: true);
      if (mounted && name != null)
        await change(() => l.mergeTitles(first, c, name));
      return;
    }
    if (formatBrush != null) {
      final style = Map<String, dynamic>.of(formatBrush!)
        ..remove('fg')
        ..remove('bg');
      await change(() =>
          styleBucket(sheetLayout(l), 'headers')['${c.y}_${c.x}'] = style);
      return;
    }
    final overlay = l.mergedTitle(c);
    final tools = columnTools(l);
    final fmt = <String, dynamic>{
      'size': setting(p.v, 'headingFont', 10, 7, 18),
      'font': l.data['layout']?['headingFamily'] ?? 'Noto',
      'dir': c.dir.isEmpty ? 0 : 1,
      'align': 'middle',
      'bold': true,
      ...headerFormat(p, c)
    };
    var name = c.heading;
    final widths = _distances(PaperLayout(p).xs);
    final w = widths[c.x].round();
    var width = '$w';
    final form = GlobalKey<FormState>();
    final result = await studioDialog<String>(
        builder: (ctx) => StatefulBuilder(
            builder: (ctx, refresh) => _StudioDialog(
                    title: const Text('رأس العمود'),
                    content: Form(
                        key: form,
                        child: Column(children: [
                          TextFormField(
                              initialValue: name,
                              onChanged: (v) => name = v,
                              decoration: const InputDecoration(
                                  labelText: 'عنوان العمود')),
                          _gap,
                          Wrap(spacing: 6, runSpacing: 6, children: [
                            if (overlay == null)
                              _quick('دمج عناوين الأعمدة', Icons.select_all,
                                  () => Navigator.pop(ctx, 'select')),
                            _quick('فرشاة التنسيق', Icons.format_paint_outlined,
                                () => Navigator.pop(ctx, 'brush')),
                            if (overlay == null &&
                                c.x > 0 &&
                                c.span == 1 &&
                                l.columns.length < studioMaxColumns)
                              _quick('تقسيم العمود', Icons.call_split,
                                  () => Navigator.pop(ctx, 'split')),
                            if (overlay == null &&
                                c.x > 0 &&
                                c.span == 1 &&
                                c.x + 1 < p.t.cols)
                              _quick('جمع مع التالي', Icons.call_merge,
                                  () => Navigator.pop(ctx, 'join')),
                            if (overlay != null || c.span > 1)
                              _quick(
                                  overlay == null ? 'فك التجميع' : 'فك الدمج',
                                  Icons.call_split,
                                  () => Navigator.pop(ctx, 'separate')),
                            _quick('إدراج عمود', Icons.add,
                                () => Navigator.pop(ctx, 'insert'))
                          ]),
                          _gap,
                          formatControls(fmt, refresh),
                          _gap,
                          if (c.span == 1)
                            _measure('عرض العمود', width, (s) => width = s),
                        ])),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('إلغاء')),
                      FilledButton(
                          onPressed: () {
                            if (form.currentState!.validate())
                              Navigator.pop(ctx, 'apply');
                          },
                          child: const Text('تطبيق'))
                    ])));
    if (!mounted || result == null) return;
    switch (result) {
      case 'select':
        chooseRange(point);
      case 'brush':
        updateView(() => formatBrush = fmt);
      case 'split':
        await tools.group(context, c.x, split: true);
      case 'join':
        await tools.group(context, c.x, split: false);
      case 'separate':
        if (overlay == null) {
          tools.ungroup(c.x);
        } else {
          await change(() => l.separateTitle(c));
        }
      case 'insert':
        await addColumn(l);
      case 'apply':
        await change(() {
          styleBucket(sheetLayout(l), 'headers')['${c.y}_${c.x}'] = fmt;
          final fields = _editableColumns(l);
          if (name != c.heading) {
            if (overlay != null) {
              overlay['label'] = name;
            } else if (c.span == 1) {
              fields[c.x].addAll({'label': name, 'customHeading': true});
            } else {
              final id = _newColumnKey();
              for (final f in fields.skip(c.x).take(c.span)) {
                f
                  ..remove('standalone')
                  ..addAll({'manualGroup': name, 'manualGroupId': id});
              }
            }
          }
          l.replaceColumns(fields);
          if (c.span == 1 && _decimal(width) != w)
            setWidths(l, resizeOne(widths, c.x, _decimal(width)!));
        });
    }
  }

  Widget formatControls(RecordData fmt, StateSetter refresh) {
    final font = fmt['font'].toString();
    Widget colorButton(String key, String title, String fallback) {
      final c = sheetInk(fmt[key] ?? fallback) ?? Colors.white;
      return OutlinedButton.icon(
          onPressed: () async {
            final out = await pickColor(title, _hex(c));
            if (out != null && mounted)
              refresh(() {
                if (out.isEmpty) {
                  fmt.remove(key);
                } else {
                  fmt[key] = out;
                }
              });
          },
          icon: Container(
              width: 17,
              height: 17,
              decoration: BoxDecoration(
                  color: c,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: Colors.grey))),
          label: Text(title));
    }

    return Column(children: [
      pair(
          _options(
              'الخط',
              _families,
              _families.containsKey(font) ? font : 'Noto',
              (s) => fmt['font'] = s),
          _measure('حجم الخط', '${fmt['size']}',
              (s) => fmt['size'] = _decimal(s) ?? 11,
              min: 5, max: 42)),
      _gap,
      ...[
        pair(colorButton('fg', 'النص', '#143940'),
            colorButton('bg', 'الخلفية', '#ffffff')),
        _gap
      ],
      pair(
          _options('الاتجاه', {'0': 'أفقي', '1': 'عمودي'},
              fmt['dir'] == 1 ? '1' : '0', (v) => fmt['dir'] = int.parse(v)),
          _options(
              'المحاذاة',
              {'middle': 'وسط', 'right': 'يمين', 'left': 'يسار'},
              ['left', 'right'].contains(fmt['align'])
                  ? fmt['align']
                  : 'middle',
              (s) => fmt['align'] = s)),
      CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: const Text('خط عريض'),
          value: fmt['bold'] == true,
          onChanged: (v) => refresh(() => fmt['bold'] = v))
    ]);
  }

  Future<String?> pickColor(String title, String initial) async {
    var hsv = HSVColor.fromColor(sheetInk(initial) ?? _green);
    var generation = 0;
    final form = GlobalKey<FormState>();
    final result = await studioDialog<String>(
        builder: (ctx) => StatefulBuilder(builder: (ctx, refresh) {
              void changeColor(HSVColor next) => refresh(() {
                    hsv = next;
                    generation++;
                  });
              return _StudioDialog(
                  title: Text(title),
                  content: Form(
                      key: form,
                      child: Column(children: [
                        Container(
                            height: 36,
                            decoration: BoxDecoration(
                                color: hsv.toColor(),
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(color: _line))),
                        for (final (label, value, max, f) in [
                          ('درجة اللون', hsv.hue, 360.0, hsv.withHue),
                          ('التشبع', hsv.saturation, 1.0, hsv.withSaturation),
                          ('السطوع', hsv.value, 1.0, hsv.withValue)
                        ])
                          Row(children: [
                            Text(label),
                            Expanded(
                                child: Slider(
                                    value: value,
                                    max: max,
                                    activeColor: hsv.toColor(),
                                    onChanged: (v) => changeColor(f(v))))
                          ]),
                        Wrap(spacing: 6, runSpacing: 6, children: [
                          for (final hex in _colors)
                            InkWell(
                                onTap: () => changeColor(
                                    HSVColor.fromColor(sheetInk(hex)!)),
                                child: Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                        color: sheetInk(hex),
                                        border: Border.all(color: _line),
                                        borderRadius:
                                            BorderRadius.circular(7))))
                        ]),
                        _gap,
                        TextFormField(
                            key: ValueKey(generation),
                            initialValue: _hex(hsv.toColor()),
                            textDirection: TextDirection.ltr,
                            decoration: const InputDecoration(
                                labelText: 'رمز اللون HEX'),
                            onChanged: (v) {
                              final c = sheetInk(v.trim());
                              if (c != null)
                                refresh(() => hsv = HSVColor.fromColor(c));
                            },
                            validator: (s) => sheetInk(s?.trim()) == null
                                ? 'أدخل رمز لون من ست خانات'
                                : null),
                        TextButton(
                            onPressed: () => Navigator.pop(ctx, ''),
                            child: const Text('استعادة اللون الافتراضي'))
                      ])),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('إلغاء')),
                    FilledButton(
                        onPressed: () {
                          if (form.currentState!.validate())
                            Navigator.pop(ctx, _hex(hsv.toColor()));
                        },
                        child: const Text('اعتماد اللون'))
                  ]);
            }));

    return result;
  }
}

Widget _quick(String text, IconData icon, VoidCallback callback) =>
    OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8)),
        onPressed: callback,
        icon: Icon(icon, size: 16),
        label: Text(text, style: const TextStyle(fontSize: 11)));
Widget _options(String label, Map<String, String> values, String value,
        ValueChanged<String> pick) =>
    DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: values.containsKey(value) ? value : values.keys.first,
        decoration: InputDecoration(labelText: label),
        style: const TextStyle(
            color: _ink,
            fontSize: 13,
            fontFamily: 'Cairo',
            fontFamilyFallback: ['Roboto']),
        items: [
          for (final e in values.entries)
            DropdownMenuItem(
                value: e.key,
                child:
                    Text(e.value, maxLines: 1, overflow: TextOverflow.ellipsis))
        ],
        onChanged: (v) {
          if (v != null) pick(v);
        });
double? _decimal(String value) =>
    double.tryParse(en(value.trim()).replaceAll('٫', '.'));
Widget _measure(String name, String initial, ValueChanged<String> onChange,
        {double min = .1, double max = 2000, bool integer = false}) =>
    TextFormField(
        initialValue: initial,
        onChanged: onChange,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: name),
        validator: (s) {
          final n = _decimal(s ?? '');
          return n == null ||
                  !n.isFinite ||
                  (integer && int.tryParse(en(s ?? '')) == null) ||
                  n < min ||
                  n > max
              ? '${ar(min)} – ${ar(max)}'
              : null;
        });

class _DragLine extends StatefulWidget {
  const _DragLine(
      {required super.key,
      required this.column,
      required this.done,
      required this.onTap});
  final bool column;
  final ValueChanged<double> done;
  final ValueChanged<Offset> onTap;
  @override
  State<_DragLine> createState() => _DragLineState();
}

class _DragLineState extends State<_DragLine> {
  double distance = 0;
  void update(DragUpdateDetails d) =>
      setState(() => distance += d.primaryDelta ?? 0);
  void end(DragEndDetails e) {
    final d = distance;
    setState(() => distance = 0);
    if (d.abs() > .5) widget.done(d);
  }

  @override
  Widget build(BuildContext context) {
    final col = widget.column;
    return MouseRegion(
        opaque: false,
        hitTestBehavior: HitTestBehavior.translucent,
        cursor: col
            ? SystemMouseCursors.resizeColumn
            : SystemMouseCursors.resizeRow,
        child: GestureDetector(
            dragStartBehavior: DragStartBehavior.down,
            behavior: HitTestBehavior.translucent,
            onTapUp: (d) => widget.onTap(d.localPosition),
            onHorizontalDragUpdate: col ? update : null,
            onHorizontalDragEnd: col ? end : null,
            onVerticalDragUpdate: col ? null : update,
            onVerticalDragEnd: col ? null : end,
            onVerticalDragCancel:
                col ? null : () => setState(() => distance = 0),
            onHorizontalDragCancel:
                col ? () => setState(() => distance = 0) : null,
            child: Transform.translate(
                offset: Offset(col ? distance : 0, col ? 0 : distance),
                child: Center(
                    child: Container(
                        color:
                            distance == 0 ? const Color(0x99087766) : _orange,
                        width: col ? 1.6 : null,
                        height: col ? null : 1.6)))));
  }
}

class _MoveArea extends StatefulWidget {
  const _MoveArea(
      {required super.key, required this.onTap, required this.done});
  final VoidCallback onTap;
  final ValueChanged<Offset> done;
  @override
  State<_MoveArea> createState() => _MoveState();
}

class _MoveState extends State<_MoveArea> {
  Offset delta = Offset.zero;
  @override
  Widget build(BuildContext context) => MouseRegion(
      cursor: SystemMouseCursors.move,
      child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onTap: widget.onTap,
          onPanUpdate: (d) => setState(() => delta += d.delta),
          onPanCancel: () => setState(() => delta = Offset.zero),
          onPanEnd: (_) {
            final d = delta;
            setState(() => delta = Offset.zero);
            if (d != Offset.zero) widget.done(d);
          },
          child: Transform.translate(
              offset: delta,
              child: Container(
                  decoration: BoxDecoration(
                      color: const Color(0x40ffb078),
                      border: Border.all(color: _orange))))));
}

// Only an explicit adjustment route can construct drag recognizers. Its model
// is detached from autosave, print, history and the shared pupils register.
class _Adjustment {
  String? element;
  double zoom = 1;
  bool multiTouch = false;
  late ValueChanged<VoidCallback> update;
  late ValueChanged<double> onZoom;
  void mutate(VoidCallback action) {
    if (!multiTouch) update(action);
  }
}

class _ZoomPaper extends StatefulWidget {
  const _ZoomPaper(
      {super.key,
      required this.viewport,
      required this.zoom,
      required this.onZoom,
      required this.child,
      this.session});
  final Size viewport;
  final double zoom;
  final ValueChanged<double> onZoom;
  final Widget child;
  final _Adjustment? session;
  @override
  State<_ZoomPaper> createState() => _ZoomPaperState();
}

class _ZoomPaperState extends State<_ZoomPaper> {
  final controller = TransformationController();
  final pointers = <int>{};
  @override
  void initState() {
    super.initState();
    controller.value = Matrix4.diagonal3Values(widget.zoom, widget.zoom, 1);
  }

  @override
  void didUpdateWidget(_ZoomPaper old) {
    super.didUpdateWidget(old);
    final actual = controller.value.entry(0, 0);
    if ((actual - widget.zoom).abs() > .001) {
      final center = widget.viewport.center(Offset.zero);
      final where = controller.toScene(center);
      final delta = center - where * widget.zoom;
      controller.value = widget.zoom == 1
          ? Matrix4.identity()
          : (Matrix4.diagonal3Values(widget.zoom, widget.zoom, 1)
            ..setTranslationRaw(delta.dx, delta.dy, 0));
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
      onPointerDown: (e) {
        pointers.add(e.pointer);
        widget.session?.multiTouch = pointers.length > 1;
      },
      onPointerUp: (e) => pointers.remove(e.pointer),
      onPointerCancel: (e) => pointers.remove(e.pointer),
      child: InteractiveViewer(
          constrained: false,
          minScale: .5,
          maxScale: 4,
          transformationController: controller,
          boundaryMargin: EdgeInsets.symmetric(
              horizontal: widget.viewport.width * .5,
              vertical: widget.viewport.height * .5),
          onInteractionUpdate: (_) {
            final z = controller.value.entry(0, 0);
            if ((widget.zoom - z).abs() > .0001) widget.onZoom(z);
          },
          child: widget.child));
}

extension _Adjustments on _ApprovedStudioState {
  Future<void> adjustPaper(StudioList original,
      {bool move = false, String? selectedKey}) async {
    if (original.data['locked'] == true) return;
    final session = _Adjustment();
    var work = editorCopy(original);
    final history = <String>[], redo = <String>[];
    final page =
        pagesFor(original)[pageIndex.clamp(0, pagesFor(original).length - 1)];
    final keys = {
      for (final k in PaperLayout(page).elements.keys)
        if (elementVisible(page, k)) k: elementNames[k] ?? k
    };
    if (move) {
      if (keys.isEmpty) {
        notify('لا توجد عناصر ظاهرة');
        return;
      }
      session.element =
          keys.containsKey(selectedKey) ? selectedKey : keys.keys.first;
    }
    final ok = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => Theme(
            data: _approvedTheme,
            child: Dialog.fullscreen(
                backgroundColor: background,
                child: SafeArea(child: StatefulBuilder(builder: (ctx, refresh) {
                  session.onZoom = (v) => refresh(() => session.zoom = v);
                  session.update = (f) => refresh(() {
                        final before = jsonEncode(work.data);
                        f();
                        if (before == jsonEncode(work.data)) return;
                        rememberChange(history, before);
                        redo.clear();
                      });
                  void step(List<String> from, List<String> to) => refresh(() {
                        rememberChange(to, jsonEncode(work.data));
                        work = StudioList(jsonDecode(from.removeLast()));
                      });
                  final pages = work.pages(size, orientation, margins: margins);
                  final current = pages[pageIndex.clamp(0, pages.length - 1)];
                  final k = session.element;
                  final layout = PaperLayout(current);
                  final off = k == null
                      ? Offset.zero
                      : layout.elementRect(k).center -
                          layout.elements[k]!.center;
                  Future<void> number(bool x) async {
                    final v = await askText(
                        x ? 'الإزاحة الأفقية (مم)' : 'الإزاحة الرأسية (مم)',
                        ((x ? off.dx : off.dy) / mm).toStringAsFixed(2));
                    if (!ctx.mounted || v == null) return;
                    final n = _decimal(v);
                    if (n == null || !n.isFinite) return;
                    session.update(() {
                      work.appearance
                          .remove(positionKey(k!, template: page.t.id));
                      work.appearance[positionKey(k)] =
                          '${((x ? n * mm : off.dx) / layout.size.width).clamp(-1, 1)},${((x ? off.dy : n * mm) / layout.size.height).clamp(-1, 1)}';
                    });
                  }

                  return Directionality(
                      textDirection: TextDirection.rtl,
                      child: Column(children: [
                        Padding(
                            padding: const EdgeInsets.all(8),
                            child: Row(children: [
                              Expanded(
                                  child: label(
                                      move ? 'تحريك العناصر' : 'تعديل المقاسات',
                                      size: 16,
                                      lines: 1)),
                              mini(
                                  'تراجع',
                                  Icons.undo,
                                  history.isEmpty
                                      ? null
                                      : () => step(history, redo)),
                              mini(
                                  'إعادة',
                                  Icons.redo,
                                  redo.isEmpty
                                      ? null
                                      : () => step(redo, history)),
                              mini(
                                  'تكبير',
                                  Icons.zoom_in,
                                  () => session
                                      .onZoom(math.min(4, session.zoom + .25))),
                              mini(
                                  'تصغير',
                                  Icons.zoom_out,
                                  () => session.onZoom(
                                      math.max(.5, session.zoom - .25))),
                            ])),
                        if (k != null)
                          Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              child: Row(children: [
                                Expanded(
                                    child: _options(
                                        'العنصر',
                                        keys,
                                        k,
                                        (v) => refresh(
                                            () => session.element = v))),
                                _space,
                                mini('الإزاحة الأفقية', Icons.swap_horiz,
                                    () => number(true)),
                                mini('الإزاحة الرأسية', Icons.swap_vert,
                                    () => number(false))
                              ])),
                        Padding(
                            padding: const EdgeInsets.all(6),
                            child: label(
                                move
                                    ? 'اسحب العنصر المحدد أو أدخل الإزاحة بالملّيمتر'
                                    : 'اسحب الخطوط الخضراء لتعديل المقاسات',
                                size: 12,
                                color: focusInk)),
                        Expanded(
                            child: editorCanvas(work, current, false, pages,
                                session: session)),
                        TextButton.icon(
                            icon: const Icon(Icons.restore),
                            onPressed: () => session.update(() {
                                  if (k == null) {
                                    resetMeasures(work);
                                    work.appearance.remove('rowHeightScale');
                                  } else {
                                    work.appearance.remove(
                                        positionKey(k, template: page.t.id));
                                    work.appearance.remove(positionKey(k));
                                  }
                                }),
                            label: Text(move
                                ? 'استعادة الموضع الأصلي'
                                : 'استعادة المقاسات الأصلية')),
                        actionsBar(ctx, 'اعتماد التعديلات',
                            () => Navigator.pop(ctx, true))
                      ]));
                })))));
    if (!mounted || ok != true || history.isEmpty) return;
    await change(() {
      if (move) {
        original.data['paperAppearance'] = work.appearance;
      } else {
        if (work.data['paperAppearance'] != null)
          original.data['paperAppearance'] = work.appearance;
        for (final key in ['customColumns', 'heights', 'originalWidths']) {
          if (work.data.containsKey(key)) {
            original.data[key] = work.data[key];
          } else {
            original.data.remove(key);
          }
        }
      }
      resetSelection();
      table = false;
    });
  }
}
