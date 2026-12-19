part of 'approved_studio.dart';

extension _ModernStyle on _ApprovedStudioState {
  Future<String?> askText(String title, String value,
      {bool required = false}) async {
    final form = GlobalKey<FormState>();
    return studioDialog<String>(
        builder: (ctx) => _StudioDialog(
                title: Text(title),
                content: Form(
                    key: form,
                    child: TextFormField(
                        initialValue: value,
                        autofocus: true,
                        decoration: InputDecoration(labelText: title),
                        onChanged: (s) => value = s.trim(),
                        validator: (s) => required && value.trim().isEmpty
                            ? 'أدخل $title'
                            : null)),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('إلغاء')),
                  FilledButton(
                      onPressed: () {
                        if (form.currentState!.validate())
                          Navigator.pop(ctx, value);
                      },
                      child: const Text('حفظ'))
                ]));
  }

  Future<T?> editorDialog<T>(
          String title, IconData icon, StatefulWidgetBuilder body,
          {double height = .92}) =>
      showDialog<T>(
          context: context,
          barrierColor: _brand.withValues(alpha: .52),
          builder: (ctx) {
            final phone = MediaQuery.sizeOf(ctx).width <= 780;
            return Dialog(
                alignment: phone ? Alignment.bottomCenter : Alignment.center,
                insetPadding:
                    phone ? EdgeInsets.zero : const EdgeInsets.all(18),
                constraints: BoxConstraints(
                    maxWidth: phone ? double.infinity : 780,
                    maxHeight: MediaQuery.sizeOf(ctx).height * height),
                clipBehavior: Clip.antiAlias,
                backgroundColor: surface,
                surfaceTintColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                    borderRadius: phone
                        ? const BorderRadius.vertical(top: Radius.circular(20))
                        : BorderRadius.circular(20)),
                child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: Theme(
                        data: _approvedTheme,
                        child: Column(children: [
                          Padding(
                              padding: const EdgeInsets.fromLTRB(8, 10, 14, 10),
                              child: Row(children: [
                                Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                        color: const Color(0xffffefe4),
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                    child: Icon(icon,
                                        color: const Color(0xffae4f17),
                                        size: 22)),
                                const SizedBox(width: 10),
                                Expanded(
                                    child: label(title, size: 16, lines: 1)),
                                mini('إغلاق النافذة', Icons.close,
                                    () => Navigator.pop(ctx))
                              ])),
                          Divider(height: 1, color: homeLine),
                          Expanded(child: StatefulBuilder(builder: body))
                        ]))));
          });
  Widget editorSelector(
          String title, String value, IconData icon, VoidCallback tap) =>
      Padding(
          padding: const EdgeInsets.only(bottom: 11),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            label(title, size: 11.7, color: homeMuted),
            const SizedBox(height: 5),
            Material(
                color: surface,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(color: homeLine)),
                child: InkWell(
                    onTap: tap,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                        height: 43,
                        padding: const EdgeInsets.symmetric(horizontal: 9),
                        child: Row(children: [
                          Icon(icon, size: 18, color: focusInk),
                          const SizedBox(width: 6),
                          Expanded(child: label(value, lines: 1)),
                          Icon(Icons.expand_more, size: 17, color: foreground)
                        ]))))
          ]));
  Widget actionsBar(BuildContext ctx, String name, VoidCallback save) =>
      Container(
          decoration: BoxDecoration(
              color: surface, border: Border(top: BorderSide(color: homeLine))),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: pair(
              SizedBox(
                  height: 41,
                  child: tool(name, Icons.check, save, fill: _orange)),
              SizedBox(
                  height: 41,
                  child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          side: BorderSide(color: homeLine)),
                      child: label('إلغاء')))));

  Widget livePreview(StudioList work, {String? selected}) {
    final pages = work.pages(size, orientation, margins: margins),
        p = pages[pageIndex.clamp(0, pages.length - 1)];
    return Column(mainAxisSize: MainAxisSize.min, children: [
      GestureDetector(
          onTap: () => preview(pages, initialPage: p.index),
          child: Container(
              decoration: BoxDecoration(border: Border.all(color: homeLine)),
              child: AspectRatio(
                  aspectRatio: physicalPaperSize(p.v).aspectRatio,
                  child: CustomPaint(
                      painter: PaperPreviewPainter(p, widget.logo,
                          stamp: widget.stamp,
                          images: widget.images,
                          selectedElement: selected))))),
      _gap,
      label('تتغيّر المعاينة مع كل تعديل',
          size: 11, color: homeMuted, bold: false)
    ]);
  }

  Widget colorField(BuildContext ctx, StateSetter refresh, Map values,
      String key, String name, String fallback,
      {VoidCallback? changed}) {
    final value = values[key]?.toString() ?? fallback;
    return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          label(name, size: 11.5, color: homeMuted),
          const SizedBox(height: 4),
          InkWell(
              onTap: () async {
                final hex = await pickColor(name, value);
                if (hex != null && ctx.mounted)
                  refresh(() {
                    if (hex.isEmpty) {
                      values.remove(key);
                    } else {
                      values[key] = hex;
                    }
                    changed?.call();
                  });
              },
              child: Container(
                  height: 40,
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                      border: Border.all(color: homeLine),
                      borderRadius: BorderRadius.circular(9)),
                  child: DecoratedBox(
                      decoration: BoxDecoration(
                          color: sheetInk(value),
                          border: Border.all(color: Colors.black26),
                          borderRadius: BorderRadius.circular(3)))))
        ]));
  }

  Widget selectSetting(
      BuildContext ctx,
      StateSetter refresh,
      Map values,
      String key,
      String name,
      Map<String, String> options,
      String fallback,
      IconData icon,
      {ValueChanged<String>? changed}) {
    final stored = '${values[key] ?? fallback}';
    final current = options.containsKey(stored) ? stored : fallback;
    return editorSelector(name, options[current] ?? options.values.first, icon,
        () async {
      final v = await menu(
          name, [for (final e in options.entries) (e.key, e.value, icon)],
          active: current);
      if (v != null && ctx.mounted)
        refresh(() {
          values[key] = v;
          changed?.call(v);
        });
    });
  }

  Widget entry(String labelText, String initial, ValueChanged<String> write,
          {bool number = false, double min = -1000, double max = 1000}) =>
      Padding(
          padding: const EdgeInsets.only(bottom: 12, top: 4),
          child: TextFormField(
              initialValue: initial,
              style: TextStyle(fontSize: 13, color: foreground),
              keyboardType: number
                  ? const TextInputType.numberWithOptions(
                      decimal: true, signed: true)
                  : TextInputType.text,
              decoration: InputDecoration(
                  labelText: labelText,
                  filled: true,
                  fillColor: surface,
                  labelStyle: TextStyle(color: homeMuted, fontSize: 12),
                  isDense: true,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10))),
              validator: number
                  ? (v) {
                      final n = _decimal(v ?? '');
                      return n == null || !n.isFinite || n < min || n > max
                          ? '$min – $max'
                          : null;
                    }
                  : null,
              onChanged: (v) {
                final n = _decimal(v);
                if (!number || n != null && n.isFinite && n >= min && n <= max)
                  write(v);
              }));
  Widget checkSetting(String name, bool value, ValueChanged<bool> set) =>
      CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: label(name, size: 12),
          value: value,
          onChanged: (v) => set(v == true));
  static const alignments = {'right': 'يمين', 'middle': 'وسط', 'left': 'يسار'};
  static const patterns = {
    'solid': 'متصلة',
    'dotted': 'منقطة',
    'dashed': 'متقطعة',
    'double': 'مزدوجة',
    'none': 'إخفاء'
  };

  Future<void> elementMenu(StudioList l) async {
    final key = await menu('عناصر الورقة', [
      for (final entry in elementNames.entries)
        (entry.key, entry.value, Icons.open_with),
      ('reset', 'استعادة المواضع الأصلية', Icons.restart_alt)
    ]);
    if (!mounted || key == null) return;
    if (key == 'reset') {
      await change(
          () => l.appearance.removeWhere((k, v) => k.startsWith('pos|')));
      return;
    }
    await editElement(l, key);
  }

  Future<void> editElement(StudioList l, String key) async {
    if (l.data['locked'] == true) return;
    final copy = editorCopy(l);
    final a = copy.appearance, style = sheetLayout(copy);
    final items = styleBucket(style, 'items');
    final image = imageKeys.contains(key);
    final form = GlobalKey<FormState>();
    var generation = 0;
    final result = await editorDialog<String>(
        elementNames[key]!, Icons.open_with, (ctx, refresh) {
      final page = copy.pages(size, orientation, margins: margins).first;
      final f = styleBucket(items, key);
      final paper = paperSize(page.v);
      final pos = (positionValue(page.v, page.t.id, key) ?? '0,0').split(',');
      final section = footerKey(key) ? 'footer' : 'title';
      Widget offset(bool horiz) {
        final length = (horiz ? paper.width : paper.height) / mm;
        final current = double.tryParse(horiz ? pos.first : pos.last) ?? 0;
        return entry(
            horiz ? 'أفقي (مم)' : 'رأسي (مم)',
            (current * length).toStringAsFixed(2),
            (v) => refresh(() {
                  pos[horiz ? 0 : 1] = '${_decimal(v)! / length}';
                  a.remove(positionKey(key, template: page.t.id));
                  a[positionKey(key)] = pos.join(',');
                }),
            number: true,
            min: -length.roundToDouble(),
            max: length.roundToDouble());
      }

      final stat = key.startsWith('stat'), automatic = key == 'stat5';
      final body =
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (!image) ...[
          if (stat && !automatic)
            entry('القيمة', a['st${key.substring(4)}'] ?? '',
                (v) => refresh(() => a['st${key.substring(4)}'] = en(v))),
          if (automatic)
            label('${page.statistics.last} · تُحسب تلقائيًا', color: focusInk)
          else if (!stat)
            entry(
                'النص المعروض في القائمة الحالية',
                elementValue(page, key),
                (v) => refresh(() {
                      if (v.trim().isEmpty) {
                        f.remove('text');
                      } else {
                        f['text'] = v;
                      }
                    })),
        ] else if (key == 'stamp' && widget.stamp == null ||
            key != 'logo' && key != 'stamp' && widget.images[key] == null)
          label('أضف الصورة أولًا من هوية المدرسة', color: focusInk),
        _gap,
        label('الإزاحة الأفقية والرأسية', size: 12),
        _gap,
        pair(offset(true), offset(false)),
        entry('نسبة الحجم ٪', '${f['scale'] ?? 100}',
            (v) => refresh(() => f['scale'] = _decimal(v)),
            number: true, min: 20, max: 350),
        checkSetting('إخفاء العنصر', !visibleItem(page, key),
            (v) => refresh(() => f['hidden'] = v)),
        if (image)
          entry('العتامة ٪', '${f['opacity'] ?? 100}',
              (v) => refresh(() => f['opacity'] = _decimal(v)),
              number: true, min: 0, max: 100)
        else ...[
          selectSetting(ctx, refresh, f, 'font', 'الخط', _families,
              style['${section}Family'] ?? 'Noto', Icons.text_fields),
          entry(
              'حجم الخط',
              (itemFont(page, key) / itemScale(page, key)).toStringAsFixed(1),
              (v) => refresh(() => f['size'] = _decimal(v)),
              number: true,
              min: 5,
              max: 60),
          pair(
              colorField(ctx, refresh, f, 'fg', 'لون النص',
                  a['textColor'] ?? '#143940'),
              colorField(ctx, refresh, f, 'bg', 'لون الخلفية', '#ffffff')),
          selectSetting(
              ctx,
              refresh,
              f,
              'align',
              'المحاذاة',
              alignments,
              style['${section}Align'] ??
                  (leftLabels.containsKey(key) ||
                          ['school', 'schoolLabel', 'director'].contains(key)
                      ? 'right'
                      : 'middle'),
              Icons.format_align_center),
          selectSetting(ctx, refresh, f, 'dir', 'اتجاه النص',
              {'0': 'أفقي', '1': 'عمودي'}, '0', Icons.rotate_90_degrees_ccw,
              changed: (v) => f['dir'] = int.parse(v)),
          checkSetting('خط عريض', f['bold'] ?? style['${section}Bold'] ?? true,
              (v) => refresh(() => f['bold'] = v))
        ],
        cmd(
            'استعادة العنصر',
            Icons.restore,
            () => refresh(() {
                  items.remove(key);
                  a.remove(positionKey(key));
                  a.remove(positionKey(key, template: page.t.id));
                  generation++;
                }))
      ]);
      return Column(children: [
        Expanded(
            child: SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: Form(
                    key: form,
                    child: KeyedSubtree(
                        key: ValueKey(generation),
                        child: Column(children: [
                          Center(
                              child: SizedBox(
                                  width: 150,
                                  child: livePreview(copy, selected: key))),
                          _gap,
                          body
                        ]))))),
        actionsBar(ctx, 'تطبيق', () {
          if (form.currentState!.validate()) Navigator.pop(ctx, 'ok');
        })
      ]);
    });
    if (result == 'ok' && mounted)
      await change(() {
        l.data['layout'] = style;
        l.data['paperAppearance'] = a;
      });
  }

  Future<void> sheetStyles(StudioList l, {String? preset}) async {
    if (l.data['locked'] == true) return;
    if (PaperDesignCatalog.all.isEmpty) await _catalog;
    if (!mounted) return;
    final work = editorCopy(l);
    if (preset != null) useStyle(work, draft['savedStyles'][preset]);
    final designs = PaperDesignCatalog.all.toList();
    final form = GlobalKey<FormState>();
    var generation = 0, name = preset ?? '', scope = 'one';
    final targets = <String>{};
    final accepted =
        await editorDialog<bool>('تخصيص الورقة', Icons.tune, (ctx, refresh) {
      final a = work.appearance, s = sheetLayout(work);
      final d = PaperDesignCatalog.find(work.style);
      final base = designs.indexWhere((e) => e.id == work.style);
      final grid = _hex(d?.grid ?? const Color(0xffbccdd4));
      final school = _hex(d?.accent ?? _green);
      void update(VoidCallback f) => refresh(f);
      Widget select(String k, String label, Map<String, String> values,
              String fallback, IconData icon) =>
          selectSetting(ctx, refresh, s, k, label, values, fallback, icon);
      Widget design(String k, String title, IconData icon) => selectSetting(
              ctx,
              refresh,
              s,
              k,
              title,
              {
                '-1': 'حسب التصميم',
                for (final (i, item) in designs.indexed) '$i': item.name
              },
              '$base',
              icon, changed: (v) {
            if (v == '-1') {
              s.remove(k);
            } else {
              s[k] = int.parse(v);
              if (work.style.isEmpty && k != 'head')
                work.data['paperStyle'] = designs.first.id;
              if (k == 'head') {
                s.putIfAbsent('headMode', () => 'auto');
                a.remove('headingColor');
              }
            }
          });
      Widget number(Map bucket, String key, String title, num fallback,
              double min, double max) =>
          entry(
              title,
              '${bucket[key] ?? fallback}',
              (v) => update(() {
                    final parsed = _decimal(v)!;
                    bucket[key] =
                        identical(bucket, a) ? parsed.toString() : parsed;
                  }),
              number: true,
              min: min,
              max: max);
      final first =
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        design('top', 'الترويسة العلوية', Icons.vertical_align_top),
        design('bottom', 'الترويسة السفلية', Icons.vertical_align_bottom),
        design('head', 'ألوان رؤوس الأعمدة', Icons.palette_outlined),
        select(
            'headMode',
            'شكل رؤوس الأعمدة',
            {
              'auto': 'حسب التصميم',
              'bold': 'داكن',
              'soft': 'هادئ',
              'duo': 'بلونين',
              'plain': 'أبيض'
            },
            'bold',
            Icons.table_chart_outlined),
        pair(
            colorField(
                ctx, refresh, a, 'rowColor', 'الصفوف المتناوبة', '#f3f7f8'),
            colorField(ctx, refresh, a, 'borderColor', 'لون الحدود', grid,
                changed: () {
              s.remove('innerColor');
              s.remove('outerColor');
            })),
        selectSetting(
            ctx,
            refresh,
            s,
            'stats',
            'الإحصائيات السفلية',
            {'bar': 'شريط متصل', 'round': 'خانات مستديرة', 'hide': 'إخفاء'},
            work.data['stats'] == false ? 'hide' : 'bar',
            Icons.bar_chart,
            changed: (v) => work.data['stats'] = v != 'hide'),
        selectSetting(
            ctx,
            refresh,
            s,
            'signature',
            'مواضع التوقيع',
            {
              'right': 'المعلم يمينًا',
              'left': 'المعلم يسارًا',
              'hide': 'إخفاء التواقيع'
            },
            work.data['sign'] == false ? 'hide' : 'right',
            Icons.draw_outlined,
            changed: (v) => work.data['sign'] = v != 'hide')
      ]);
      final rest =
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        box(
            ExpansionTile(
                title: label('الحدود والخطوط والشعار', size: 14),
                tilePadding: const EdgeInsets.symmetric(horizontal: 10),
                childrenPadding: const EdgeInsets.symmetric(horizontal: 10),
                initiallyExpanded: true,
                maintainState: true,
                children: [
                  for (final (key, title, icon) in [
                    ('inner', 'الحدود الداخلية', Icons.grid_on),
                    ('outer', 'الحدود الخارجية', Icons.crop_square)
                  ]) ...[
                    pair(
                        select(
                            key,
                            title,
                            patterns,
                            a['show-grid'] == 'off'
                                ? 'none'
                                : key == 'inner' && d?.dotted == true
                                    ? 'dotted'
                                    : 'solid',
                            icon),
                        number(
                            s,
                            '${key}Width',
                            'السماكة',
                            double.tryParse('${a['lineWidth']}') ?? .85,
                            .2,
                            4)),
                    colorField(ctx, refresh, s, '${key}Color', 'لون $title',
                        a['borderColor'] ?? grid),
                  ],
                  for (final (group, key, title, initial) in [
                    ('title', 'headerFont', 'العنوان', 13),
                    ('heading', 'headingFont', 'رؤوس الأعمدة', 10),
                    ('body', 'cellFont', 'الأسماء والجدول', 11),
                    ('footer', 'footerFont', 'التذييل', 12)
                  ]) ...[
                    const Divider(),
                    pair(
                        select('${group}Family', 'خط $title', _families, 'Noto',
                            Icons.text_fields),
                        number(
                            a,
                            key,
                            'الحجم',
                            initial,
                            group == 'title' ? 8 : 7,
                            group == 'title' ? 20 : 18)),
                    pair(
                        selectSetting(
                            ctx,
                            refresh,
                            group == 'body' ? a : s,
                            '${group}Align',
                            'المحاذاة',
                            {'auto': 'تلقائي', ...alignments},
                            'auto',
                            Icons.format_align_center),
                        checkSetting(
                            'خط عريض',
                            group == 'body'
                                ? a['bodyBold'] == 'on'
                                : s['${group}Bold'] != false,
                            (v) => update(() {
                                  if (group == 'body') {
                                    a['bodyBold'] = v ? 'on' : 'off';
                                  } else {
                                    s['${group}Bold'] = v;
                                  }
                                }))),
                  ],
                  pair(
                      number(a, 'logoSize', 'حجم الشعار (مم)', 16, 9, 30),
                      colorField(
                          ctx, refresh, s, 'schoolColor', 'لون المدرسة', school,
                          changed: () =>
                              s['useSchool'] = s.containsKey('schoolColor'))),
                  checkSetting(
                      'استخدم لون المدرسة على التصميم',
                      s['useSchool'] == true,
                      (v) => update(() {
                            s['useSchool'] = v;
                            s.putIfAbsent('schoolColor', () => school);
                          })),
                  pair(
                      colorField(
                          ctx, refresh, a, 'textColor', 'لون النص', '#143940'),
                      colorField(ctx, refresh, a, 'backgroundColor',
                          'خلفية الورقة', '#ffffff')),
                  pair(
                      number(a, 'pad', 'الحاشية (مم)',
                          double.tryParse(work.text('margin')) ?? 4, 2, 12),
                      number(a, 'rowHeightScale', 'ارتفاع الصفوف ٪', 100, 40,
                          100)),
                  for (final (key, title) in [
                    ('header', 'الترويسة'),
                    ('metadata', 'بيانات القائمة')
                  ])
                    checkSetting(title, work.data[key] != false,
                        (v) => update(() => work.data[key] = v)),
                  for (final (key, title) in [
                    ('show-frame', 'إطار الورقة'),
                    ('show-ornaments', 'الزخارف العلوية والسفلية'),
                    ('show-logo', 'الشعار')
                  ])
                    checkSetting(title, a[key] != 'off',
                        (v) => update(() => a[key] = v ? 'on' : 'off')),
                  number(a, 'frameWidth', 'سماكة إطار الورقة', 2, .5, 5),
                  entry('العلامة المائية', a['watermark'] ?? '',
                      (v) => update(() => a['watermark'] = v)),
                  number(
                      a, 'waterOpacity', 'عتامة العلامة المائية ٪', 12, 2, 80),
                  selectSetting(
                      ctx,
                      refresh,
                      a,
                      'waterPosition',
                      'موضع العلامة المائية',
                      {'center': 'الوسط', 'bottom': 'الأسفل'},
                      'center',
                      Icons.vertical_align_center)
                ]),
            pad: 0),
        _gap,
        entry('حفظ نسخة في «تصاميمي» (اختياري)', name, (v) => name = v.trim()),
        if (preset == null) ...[
          editorSelector(
              'تطبيق التصميم على',
              switch (scope) {
                'all' => 'جميع قوائم الصف',
                'some' => 'القائمة الحالية و${ar(targets.length)} من القوائم',
                _ => 'القائمة الحالية'
              },
              Icons.copy, () async {
            final result = await menu('تطبيق التصميم على', [
              ('one', 'القائمة الحالية', Icons.description_outlined),
              ('all', 'جميع قوائم الصف', Icons.school_outlined),
              ('some', 'قوائم أختارها', Icons.checklist)
            ]);
            if (result == null || !ctx.mounted) return;
            if (result == 'some') {
              final selected = await chooseCopies(l, targets);
              if (selected == null || !ctx.mounted) return;
              targets
                ..clear()
                ..addAll(selected);
            }
            refresh(() => scope = result);
          }),
        ],
        cmd(
            'استعادة التصميم الافتراضي',
            Icons.restore,
            () => refresh(() {
                  useStyle(work, {
                    'paperStyle': '',
                    'visible': {
                      for (final k in ['header', 'metadata', 'stats', 'sign'])
                        k: true
                    },
                    'paperAppearance': <String, dynamic>{},
                    'layout': <String, dynamic>{}
                  });
                  generation++;
                })),
        _gap
      ]);
      return Column(children: [
        Expanded(
            child: SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: Form(
                    key: form,
                    child: KeyedSubtree(
                        key: ValueKey(generation),
                        child: Column(children: [
                          Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: first),
                                _space,
                                Expanded(child: livePreview(work))
                              ]),
                          _gap,
                          rest
                        ]))))),
        actionsBar(ctx, 'اعتماد التعديلات', () {
          if (form.currentState!.validate()) Navigator.pop(ctx, true);
        })
      ]);
    });
    if (!mounted || accepted != true) return;
    final saved = draft['savedStyles'] as Map? ?? {};
    if (name.isEmpty && preset != null) name = preset;
    if (name != preset &&
        saved.containsKey(name) &&
        !await confirm('استبدال التصميم المحفوظ «$name»؟')) return;
    if (!mounted) return;
    await change(() {
      final config = visual(work);
      if (preset == null) {
        l.data['layout'] = work.data['layout'];
        for (final k in ['header', 'metadata', 'stats', 'sign']) {
          if (work.data.containsKey(k)) l.data[k] = work.data[k];
        }
        l.data['paperAppearance'] = work.appearance;
        l.data['paperStyle'] = work.style;
        for (final other
            in lists.where((t) => t != l && t.data['locked'] != true)) {
          if (scope == 'all' && other.grade == l.grade ||
              scope == 'some' && targets.contains(other.id))
            useStyle(other, config);
        }
      } else if (name != preset) {
        saved.remove(preset);
      }
      if (name.isNotEmpty)
        (draft['savedStyles'] ??= <String, dynamic>{})[name] = config;
    });
  }

  bool visualKey(String key) =>
      !RegExp(r'^st[0-5]$').hasMatch(key) &&
      !['topText', 'schoolLabelText', 'watermark'].contains(key);
  static const localLayout = {'row', 'col', 'cells', 'headers', 'items'};
  RecordData visual(StudioList l) {
    final layout = l.data['layout'] as Map? ?? {};
    return jsonDecode(jsonEncode({
      'paperStyle': l.style,
      'visible': {
        for (final k in ['header', 'metadata', 'sign', 'stats'])
          k: l.data[k] != false
      },
      'paperAppearance': {
        for (final e in l.appearance.entries)
          if (visualKey(e.key)) e.key: e.value
      },
      'layout': {
        for (final e in layout.entries)
          if (!localLayout.contains(e.key)) e.key: e.value,
        'items': {
          for (final e in (layout['items'] as Map? ?? {}).entries)
            e.key: ({...e.value as Map}..remove('text'))
        }
      }
    }));
  }

  void useStyle(StudioList l, RecordData config) {
    final style = Map<String, dynamic>.from(sheetLayout(l));
    l.data['layout'] = style;
    final source = jsonDecode(jsonEncode(config));
    l.data['paperStyle'] = source['paperStyle'];
    for (final k in ['header', 'metadata', 'sign', 'stats']) {
      if (source['visible']?[k] is bool) l.data[k] = source['visible'][k];
    }
    l.appearance
      ..removeWhere((k, _) => visualKey(k))
      ..addAll(Map<String, dynamic>.from(source['paperAppearance']));
    final items = style['items'] as Map? ?? {};
    final incoming = source['layout'] as Map;
    final next = (incoming.remove('items') ?? <String, dynamic>{}) as Map;
    for (final e in items.entries) {
      if (e.value['text'] != null)
        (next[e.key] ??= <String, dynamic>{})['text'] = e.value['text'];
    }
    style
      ..removeWhere((k, _) => !localLayout.contains(k))
      ..addAll(Map<String, dynamic>.from(incoming))
      ..['items'] = next;
  }

  Future<Set<String>?> chooseCopies(StudioList l, Set<String> initial) {
    final chosen = {...initial};
    return editorDialog<Set<String>>(
        'قوائم أختارها',
        Icons.checklist,
        (ctx, refresh) => Column(children: [
              Expanded(
                  child: ListView(children: [
                for (final t
                    in lists.where((t) => t != l && t.data['locked'] != true))
                  checkSetting(
                      '${t.grade} · ${t.title}',
                      chosen.contains(t.id),
                      (v) => refresh(() {
                            if (v) {
                              chosen.add(t.id);
                            } else {
                              chosen.remove(t.id);
                            }
                          }))
              ])),
              actionsBar(ctx, 'تطبيق', () => Navigator.pop(ctx, chosen))
            ]));
  }

  Future<void> copyStyle(StudioList l) async {
    final targets = lists.where((t) => t != l && t.data['locked'] != true);
    final id = await menu('نسخ تصميم ${l.title}', [
      ('*', 'جميع قوائم الصف ${l.grade}', Icons.folder_open),
      ('+', 'قوائم أختارها', Icons.checklist),
      for (final t in targets)
        (t.id, '${t.grade} · ${t.title}', Icons.description_outlined)
    ]);
    if (id == null || !mounted) return;
    final selected = id == '+' ? await chooseCopies(l, {}) : {id};
    if (!mounted || selected == null) return;
    final config = visual(l);
    await change(() {
      for (final t in targets.where(
          (t) => id == '*' ? t.grade == l.grade : selected.contains(t.id))) {
        useStyle(t, config);
      }
    });
  }

  Future<void> myStyles(StudioList l) async {
    final saved = draft['savedStyles'] as Map? ?? {};
    final item = await menu('تصاميمي', [
      ('', 'حفظ التصميم الحالي', Icons.add),
      for (final n in saved.keys) ('$n', '$n', Icons.palette_outlined)
    ]);
    if (item == null || !mounted) return;
    if (item.isEmpty) {
      final name = await askText('اسم التصميم', '', required: true);
      if (name == null || !mounted) return;
      if (saved.containsKey(name) &&
          !await confirm('استبدال التصميم المحفوظ «$name»؟')) return;
      if (mounted)
        await change(() =>
            (draft['savedStyles'] ??= <String, dynamic>{})[name] = visual(l));
      return;
    }
    final op = await menu(item, [
      ('apply', 'تطبيق', Icons.check),
      ('edit', 'تعديل التصميم', Icons.tune),
      ('delete', 'حذف', Icons.delete_outline)
    ]);
    if (!mounted) return;
    if (op == 'apply') await change(() => useStyle(l, saved[item]));
    if (op == 'edit') await sheetStyles(l, preset: item);
    if (op == 'delete' && await confirm('حذف التصميم «$item»؟') && mounted)
      await change(() => saved.remove(item));
  }

  List<String> issues(StudioList l) => [
        if (l.text('school').trim().isEmpty) 'اسم المدرسة',
        if (l.text('date').trim().isEmpty) 'التاريخ',
        if (l.text(l.isPrimary ? 'advisor' : 'teacher').trim().isEmpty)
          l.isPrimary ? 'مرشد الصف' : 'معلم المادة',
        if (l.text('principal').trim().isEmpty) 'اسم المدير',
        if (l.rows.every((r) => (r['name'] ?? '').toString().trim().isEmpty))
          'أسماء التلاميذ',
        if (l.columns.any((f) => (f['label'] ?? '').toString().trim().isEmpty))
          'عنوان عمود'
      ];
  Future<void> reviewLists(Iterable<StudioList> items) async {
    final reports = items
        .map((l) => (l, issues(l)))
        .where((entry) => entry.$2.isNotEmpty)
        .toList();
    await studioDialog<void>(
        builder: (ctx) => _StudioDialog(
                title: const Text('تدقيق القوائم'),
                content: Column(children: [
                  if (reports.isEmpty) const Text('اكتملت البيانات الأساسية'),
                  for (final (l, fields) in reports)
                    ListTile(
                        leading: const Icon(Icons.info_outline, color: _green),
                        title: Text('${l.grade} · ${l.title}'),
                        subtitle: Text('بيانات فارغة · ${fields.join('، ')}'))
                ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('تم'))
                ]));
  }
}
