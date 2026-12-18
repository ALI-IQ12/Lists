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

  Future<void> elementMenu(StudioList l) async {
    final layout = PaperLayout(pagesFor(l).first);
    final key = await menu('عناصر الورقة', [
      for (final k in layout.elements.keys)
        (k, elementNames[k] ?? k, Icons.open_with),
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
    if (key == 'grade') {
      await editList(l);
      return;
    }
    if (key == 'stat5') {
      notify('تُحسب نسبة النجاح من عدد الناجحين والممتحنين');
      return;
    }
    if (key == 'logo') {
      final value = await askNumber('الشعار', 'الحجم بالملّيمتر',
          int.tryParse(l.appearance['logoSize'].toString()) ?? 16, 9, 30);
      if (value != null && mounted)
        await change(() => l.appearance['logoSize'] = '$value');
      return;
    }
    final field = switch (key) {
      'bism' => 'topText',
      'schoolLabel' => 'schoolLabelText',
      'subject' => 'title',
      'teacher' when l.isPrimary => 'advisor',
      _ => key.startsWith('stat') ? key.replaceFirst('stat', 'st') : key
    };
    final appearance =
        key == 'bism' || key == 'schoolLabel' || key.startsWith('stat');
    final initial = appearance
        ? l.appearance[field]?.toString() ??
            (key == 'bism'
                ? 'بسم الله الرحمن الرحيم'
                : key == 'schoolLabel'
                    ? 'إدارة مدرسة'
                    : '')
        : l.text(field);
    final out = await askText(
        field == 'advisor' ? 'مرشد الصف' : elementNames[key] ?? key, initial,
        required: field == 'title');
    if (!mounted || out == null) return;
    await change(() {
      if (field == 'advisor') {
        (draft['gradeAdvisors'] ??= <String, dynamic>{})[l.grade] = out;
        for (final item
            in lists.where((e) => e.grade == l.grade && e.isPrimary)) {
          item.data['advisor'] = out;
        }
      } else if (appearance) {
        l.appearance[field] = out;
      } else {
        l.data[field] = out;
      }
    });
  }

  Future<void> sheetStyles(StudioList l, {bool header = false}) async {
    if (l.data['locked'] == true) return;
    final appearance = Map<String, dynamic>.of(l.appearance);
    final style = <String, dynamic>{...?l.data['layout'] as Map?};
    final designs = {
      for (final (i, d) in PaperDesignCatalog.all.indexed) '$i': d.name
    };
    final form = GlobalKey<FormState>();
    final base =
        PaperDesignCatalog.all.toList().indexWhere((d) => d.id == l.style);
    final command = await studioDialog<String>(
        builder: (ctx) => StatefulBuilder(builder: (ctx, refresh) {
              final copy = StudioList({
                ...l.data,
                'layout': style,
                'paperAppearance': appearance,
                if ((style['top'] != null || style['bottom'] != null) &&
                    l.style.isEmpty)
                  'paperStyle': 'style-01'
              });
              final page =
                  copy.pages(size, orientation, margins: margins).first;
              Widget palette(String key, String label, String fallback) =>
                  OutlinedButton.icon(
                      icon: Container(
                          width: 14,
                          height: 14,
                          color: sheetInk(appearance[key] ?? fallback)),
                      label: Text(label),
                      onPressed: () async {
                        final c = await pickColor(
                            label, '${appearance[key] ?? fallback}');
                        if (c != null && ctx.mounted)
                          refresh(() => appearance[key] = c);
                      });
              return _StudioDialog(
                  title: Text(header ? 'الترويسة والتذييل' : 'تخصيص الورقة'),
                  content: Form(
                      key: form,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                      flex: 6,
                                      child: Column(children: [
                                        for (final (side, title) in [
                                          ('top', 'الترويسة العلوية'),
                                          ('bottom', 'الترويسة السفلية')
                                        ]) ...[
                                          _options(
                                              title,
                                              {'-1': 'حسب التصميم', ...designs},
                                              '${style[side] ?? base}',
                                              (v) => refresh(() {
                                                    if (v == '-1') {
                                                      style.remove(side);
                                                    } else {
                                                      style[side] =
                                                          int.parse(v);
                                                    }
                                                  })),
                                          _gap
                                        ],
                                        _quick('عناصر الورقة', Icons.open_with,
                                            () {
                                          if (form.currentState!.validate())
                                            Navigator.pop(ctx, 'elements');
                                        })
                                      ])),
                                  _space,
                                  Expanded(
                                      flex: 5,
                                      child: AspectRatio(
                                          aspectRatio: physicalPaperSize(page.v)
                                              .aspectRatio,
                                          child: CustomPaint(
                                              painter: PaperPreviewPainter(
                                                  page, widget.logo,
                                                  stamp: widget.stamp))))
                                ]),
                            _gap,
                            for (final (family, key, name, defaultSize) in [
                              ('titleFamily', 'headerFont', 'خط العنوان', 13),
                              (
                                'headingFamily',
                                'headingFont',
                                'خط رؤوس الأعمدة',
                                10
                              ),
                              (
                                'bodyFamily',
                                'cellFont',
                                'خط الأسماء والحقول',
                                11
                              )
                            ]) ...[
                              Row(children: [
                                Expanded(
                                    flex: 3,
                                    child: _options(
                                        name,
                                        _families,
                                        style[family] ?? 'Noto',
                                        (v) =>
                                            refresh(() => style[family] = v))),
                                _space,
                                Expanded(
                                    flex: 2,
                                    child: _measure(
                                        'الحجم',
                                        '${appearance[key] ?? defaultSize}',
                                        (v) => appearance[key] =
                                            en(v).replaceAll('٫', '.'),
                                        min: key == 'headerFont' ? 8 : 7,
                                        max: key == 'headerFont' ? 20 : 18))
                              ]),
                              _gap
                            ],
                            pair(
                                _measure(
                                    'حدود الجدول',
                                    '${appearance['lineWidth'] ?? .85}',
                                    (s) => appearance['lineWidth'] =
                                        en(s).replaceAll('٫', '.'),
                                    min: .3,
                                    max: 3),
                                _measure(
                                    'الإطار الخارجي',
                                    '${appearance['frameWidth'] ?? 2}',
                                    (s) => appearance['frameWidth'] =
                                        en(s).replaceAll('٫', '.'),
                                    min: .5,
                                    max: 5)),
                            _gap,
                            Wrap(spacing: 5, children: [
                              palette(
                                  'rowColor', 'الصفوف المتناوبة', '#e5f4ee'),
                              palette('borderColor', 'الحدود', '#143940'),
                              palette('textColor', 'النص', '#143940'),
                              palette('headingColor', 'رؤوس داكنة', '#143940')
                            ]),
                            const Divider(),
                            _quick('الشعار والإحصائيات والتوقيعات',
                                Icons.settings_outlined, () {
                              if (form.currentState!.validate())
                                Navigator.pop(ctx, 'more');
                            }),
                            _gap,
                            _quick('حفظ ضمن تصاميمي', Icons.bookmark_border,
                                () {
                              if (form.currentState!.validate())
                                Navigator.pop(ctx, 'save');
                            })
                          ])),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('إلغاء')),
                    FilledButton(
                        onPressed: () {
                          if (form.currentState!.validate())
                            Navigator.pop(ctx, 'ok');
                        },
                        child: const Text('اعتماد التعديلات'))
                  ]);
            }));
    if (command == null || !mounted) return;
    await change(() {
      l.data['paperAppearance'] = appearance;
      if ((style['top'] != null || style['bottom'] != null) && l.style.isEmpty)
        l.data['paperStyle'] = 'style-01';
      l.data['layout'] = style;
    });
    if (!mounted) return;
    if (command == 'more') await openListEditor(l, initial: 3);
    if (command == 'elements') await elementMenu(l);
    if (command == 'save') await saveStyle(l);
  }

  RecordData visual(StudioList l) {
    final layout = l.data['layout'] as Map? ?? {};
    return jsonDecode(jsonEncode({
      'paperStyle': l.style,
      'paperAppearance': {
        for (final e in l.appearance.entries)
          if (!e.key.startsWith('st') &&
              !['topText', 'schoolLabelText', 'watermark'].contains(e.key))
            e.key: e.value
      },
      'layout': {
        for (final key in [
          'top',
          'bottom',
          'headingFamily',
          'bodyFamily',
          'titleFamily'
        ])
          key: layout[key]
      }
    })) as RecordData;
  }

  void useStyle(StudioList target, RecordData config) {
    target.data['paperStyle'] = config['paperStyle'];
    target.appearance.removeWhere((k, v) =>
        !k.startsWith('st') &&
        !['topText', 'schoolLabelText', 'watermark'].contains(k));
    target.appearance
        .addAll(Map<String, dynamic>.from(config['paperAppearance']));
    sheetLayout(target).addAll(config['layout']);
  }

  Future<void> copyStyle(StudioList l) async {
    final targets = lists.where((t) => t != l && t.data['locked'] != true);
    final id = await menu('نسخ تصميم ${l.title}', [
      ('*', 'جميع قوائم الصف ${l.grade}', Icons.folder_open),
      for (final t in targets)
        (t.id, '${t.grade} · ${t.title}', Icons.description_outlined)
    ]);
    if (id == null || !mounted) return;
    final config = visual(l);
    await change(() {
      for (final t in targets
          .where((t) => id == '*' ? l.grade == t.grade : t.id == id)) {
        useStyle(t, config);
      }
    });
  }

  Future<void> saveStyle(StudioList l) async {
    final name = await askText('اسم التصميم', '', required: true);
    if (name != null && mounted)
      await change(() =>
          (draft['savedStyles'] ??= <String, dynamic>{})[name] = visual(l));
  }

  Future<void> myStyles(StudioList l) async {
    final saved = draft['savedStyles'] as Map? ?? {};
    final item = await menu('تصاميمي', [
      ('', 'حفظ التصميم الحالي', Icons.add),
      for (final name in saved.keys) ('$name', '$name', Icons.palette_outlined)
    ]);
    if (item == null || !mounted) return;
    if (item.isEmpty) {
      await saveStyle(l);
    } else {
      await change(() => useStyle(l, saved[item]));
    }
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
