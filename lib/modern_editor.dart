part of 'approved_studio.dart';

extension _ModernEditor on _ApprovedStudioState {
  // The register is shared by several lists, so undo must be atomic across
  // all of them. Bound the total memory used by snapshots on phones.
  void rememberChange(List<String> stack, String state) {
    if (stack.lastOrNull == state) return;
    stack.add(state);
    var size = stack.fold<int>(0, (n, s) => n + s.length);
    while (stack.length > 1 && (size > 4000000 || stack.length > 30)) {
      size -= stack.removeAt(0).length;
    }
  }

  Future<void> stepHistory(bool redo) async {
    final stack = redo ? forwardEdits : backEdits;
    if (stack.isEmpty || restoringEdit) return;
    final target = jsonDecode(stack.removeLast()) as RecordData;
    rememberChange(redo ? backEdits : forwardEdits, jsonEncode(snapshot()));
    restoringEdit = true;
    try {
      await change(() {
        draft
          ..clear()
          ..addAll(target);
        lists
          ..clear()
          ..addAll(
              (target['lists'] as List).cast<RecordData>().map(StudioList.new));
        rememberedLists
          ..clear()
          ..addAll(Map<String, String>.from(target['rememberedLists']));
        selected = target['selected'];
        grade = target['grade'];
        generalOnly = target['listType'] == 'general';
        resetSelection();
      });
    } finally {
      restoringEdit = false;
    }
  }

  Widget tool(String name, IconData icon, VoidCallback? f,
      {bool chosen = false, Color? fill}) {
    final bg = fill ?? (chosen ? _brand : surface);
    final fg = f == null
        ? homeMuted
        : fill == _orange
            ? _ink
            : chosen
                ? Colors.white
                : foreground;
    return Material(
        color: bg,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: fill != null || chosen ? bg : homeLine)),
        child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: f,
            child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, size: 17, color: fg),
                      const SizedBox(width: 5),
                      Flexible(
                          child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child:
                                  label(name, size: 12, lines: 1, color: fg)))
                    ]))));
  }

  Widget mini(String tip, IconData icon, VoidCallback? f,
      {bool active = false}) {
    return IconButton(
        tooltip: tip,
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 34, height: 36),
        iconSize: 19,
        color: active ? focusInk : foreground,
        onPressed: f,
        icon: Icon(icon));
  }

  void setZoom(double value) =>
      updateView(() => paperZoom = value.clamp(.5, 4.0));
  void chooseRange([CellPoint? start]) => updateView(() {
        formatBrush = null;
        picking = start != null || !picking;
        firstCell = start;
      });

  Widget editorPage() {
    final l = current;
    if (l == null)
      return scrollPage(
          [cmd('اختر قائمة', Icons.table_chart, () => pickList())]);
    final targets = allGrade ? studioListsForGrade(lists, grade) : [l];
    final title = allGrade ? 'جميع قوائم الصف $grade' : l.title;
    final locked = allGrade || l.data['locked'] == true;
    final pages = allGrade
        ? [
            for (final item in targets)
              for (int copy = 0; copy < item.copies; copy++) ...pagesFor(item)
          ]
        : pagesFor(l);
    final i = pageIndex.clamp(0, pages.length - 1);
    final p = pages[i];
    final wide = desktop && !focusMode && !allGrade;
    final top = Row(children: [
      if (desktop) mini('المكتبة', Icons.arrow_forward, () => switchTab(1)),
      Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        label(title, lines: 1, size: desktop ? 18 : 14),
        if (desktop)
          label(
              allGrade
                  ? p.t.subject
                  : 'الصف $grade الابتدائي · ${ar(l.rows.length)} صفًا',
              size: 11,
              color: homeMuted)
      ])),
      if (desktop) ...[
        mini('تراجع', Icons.undo,
            backEdits.isEmpty ? null : () => stepHistory(false)),
        mini('إعادة', Icons.redo,
            forwardEdits.isEmpty ? null : () => stepHistory(true))
      ],
      mini('وضع التركيز', focusMode ? Icons.fullscreen_exit : Icons.fullscreen,
          () => updateView(() => focusMode = !focusMode)),
      if (!allGrade && locked)
        mini('فتح القفل', Icons.lock_outline,
            () => change(() => l.data['locked'] = false)),
      FittedBox(
          fit: BoxFit.scaleDown,
          child: tool('طباعة', Icons.print_outlined,
              () => printLists(targets, title: title),
              chosen: true)),
      const SizedBox(width: 6),
      tool(
          'تحميل',
          Icons.file_download_outlined,
          () => download(
              allGrade || l.copies == 1
                  ? pages
                  : studioPrintPages(targets, size, orientation, margins),
              title),
          fill: _orange)
    ]);
    final strip = SingleChildScrollView(
        key: const PageStorageKey("modern-strip"),
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final action in allGrade
              ? [
                  tool('تبديل القائمة', Icons.swap_horiz, () => pickList()),
                  tool('مركز الطباعة', Icons.print_outlined, printCenter),
                  tool('الصف $grade', Icons.school_outlined, changeEditorGrade),
                ]
              : [
                  tool('القائمة', Icons.tune, () => editorMenu(l)),
                  tool('تبديل القائمة', Icons.swap_horiz, () => pickList()),
                  tool('الأنماط', Icons.palette_outlined, () => switchTab(3)),
                  tool('الأساليب', Icons.tune,
                      locked ? null : () => sheetStyles(l)),
                  tool('الترويسة', Icons.vertical_align_top,
                      locked ? null : () => elementMenu(l)),
                  tool('إضافة صف', Icons.table_rows_outlined,
                      locked ? null : () => addRows(l)),
                  tool('إضافة عمود', Icons.view_column_outlined,
                      locked ? null : () => addColumn(l)),
                  tool('تحديد متعدد', Icons.select_all,
                      locked ? null : () => chooseRange(),
                      chosen: picking),
                  tool('تعديل المقاسات', Icons.straighten,
                      locked ? null : () => adjustPaper(l)),
                  tool('تحريك العناصر', Icons.open_with,
                      locked ? null : () => adjustPaper(l, move: true)),
                  tool('تراجع', Icons.undo,
                      backEdits.isEmpty ? null : () => stepHistory(false)),
                  tool('إعادة', Icons.redo,
                      forwardEdits.isEmpty ? null : () => stepHistory(true)),
                  tool('الطباعة والهوامش', Icons.print_outlined,
                      () => updateView(() => showTools = !showTools))
                ])
            Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: action)
        ]));
    final bar = Row(children: [
      Expanded(
          flex: 4,
          child: FittedBox(
              alignment: AlignmentDirectional.centerStart,
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (final mode in [false, if (!allGrade) true])
                  Padding(
                      padding: const EdgeInsetsDirectional.only(end: 4),
                      child: InkWell(
                          onTap: () => updateView(() {
                                table = mode;
                                resetSelection();
                              }),
                          child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 7),
                              decoration: BoxDecoration(
                                  color: table == mode ? tinted : null,
                                  borderRadius: BorderRadius.circular(10)),
                              child: label(mode ? 'الجدول' : 'الورقة',
                                  size: 12,
                                  color:
                                      table == mode ? focusInk : foreground)))),
              ]))),
      const Spacer(),
      if (!table) ...[
        mini('تكبير', Icons.zoom_in, () => setZoom(paperZoom + .15)),
        InkWell(
            onTap: () => setZoom(1),
            child: label('${ar((paperZoom * 100).round())}٪',
                size: 11, color: focusInk)),
        mini('تصغير', Icons.zoom_out, () => setZoom(paperZoom - .15))
      ],
      if (table)
        Expanded(
            flex: 3,
            child: label('اضغط مطوّلًا للتنسيق', size: 10, color: homeMuted)),
      mini('تدقيق القائمة', Icons.checklist, () => reviewLists(targets)),
      if (desktop)
        mini('معاينة', Icons.visibility_outlined,
            () => preview(pages, initialPage: i))
    ]);
    void turn(int index) => updateView(() {
          pageIndex = index;
          firstCell = null;
        });
    final pager = Row(children: [
      Expanded(
          child: label(
              allGrade
                  ? p.t.subject
                  : '$size  ·  ${ar(p.end - p.start)} صفًا في الورقة',
              size: 11,
              color: homeMuted,
              lines: 1)),
      mini('الورقة السابقة', Icons.chevron_right,
          i == 0 ? null : () => turn(i - 1)),
      label('${ar(i + 1)} من ${ar(pages.length)}', size: 11),
      mini('الورقة التالية', Icons.chevron_left,
          i == pages.length - 1 ? null : () => turn(i + 1))
    ]);
    final work = box(
        Column(children: [
          if (formatBrush != null || picking)
            Container(
                color: tinted,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(children: [
                  Expanded(
                      child: label(
                          formatBrush != null
                              ? 'اختر الخلايا لنسخ التنسيق'
                              : firstCell == null
                                  ? 'حدّد أول خلية وآخر خلية'
                                  : 'حدّد آخر خلية في النطاق',
                          size: 12)),
                  TextButton(
                      onPressed: () => updateView(resetSelection),
                      child: const Text('إنهاء'))
                ])),
          Padding(padding: const EdgeInsets.all(6), child: bar),
          Expanded(
              child: table
                  ? editableGrid(l, p)
                  : editorCanvas(l, p, locked, pages)),
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8), child: pager)
        ]),
        pad: 0);
    return Padding(
        key: const PageStorageKey("page-2"),
        padding:
            EdgeInsets.fromLTRB(desktop ? 22 : 10, 10, desktop ? 22 : 10, 8),
        child: Column(children: [
          top,
          const SizedBox(height: 8),
          if (!focusMode) ...[strip, const SizedBox(height: 8)],
          if (showTools && !focusMode)
            ConstrainedBox(
                constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * .35),
                child: SingleChildScrollView(child: printSettings(l))),
          Expanded(
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                if (wide) ...[
                  SizedBox(
                      width: 252,
                      child: box(SingleChildScrollView(child: rightPanel(l)))),
                  _gap,
                  const SizedBox(width: 14)
                ],
                Expanded(child: work),
                if (wide) ...[
                  const SizedBox(width: 14),
                  SizedBox(width: 250, child: box(designPanel(l)))
                ]
              ]))
        ]));
  }

  Future<void> changeEditorGrade() async {
    final g = await gradePicker();
    if (g != null && mounted) chooseGrade(g);
  }

  Widget rightPanel(StudioList l) {
    final locked = l.data['locked'] == true;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      label('القائمة الحالية', size: 16),
      _gap,
      cmd('الصف $grade', Icons.school_outlined, changeEditorGrade),
      _gap,
      cmd(l.title, Icons.swap_horiz, () => pickList()),
      _gap,
      label('أدوات القائمة', size: 15),
      _gap,
      if (!locked) ...[
        pair(cmd('إضافة صف', Icons.table_rows_outlined, () => addRows(l)),
            cmd('إضافة عمود', Icons.view_column_outlined, () => addColumn(l))),
        _gap,
        cmd('إعدادات القائمة', Icons.settings_outlined, () => editList(l)),
        _gap,
        cmd('تخصيص الورقة', Icons.tune, () => sheetStyles(l)),
        _gap,
        cmd('تحديد متعدد', Icons.select_all, () => chooseRange(),
            active: picking),
        _gap,
        cmd('توزيع الأعمدة', Icons.view_week_outlined, () => equalize(l))
      ],
      const Divider(height: 24),
      cmd('الطباعة والهوامش', Icons.print_outlined,
          () => updateView(() => showTools = !showTools),
          active: showTools),
      _gap,
      cmd('مركز الطباعة', Icons.local_print_shop_outlined, printCenter),
      _gap,
      cmd('تدقيق القائمة', Icons.checklist, () => reviewLists([l])),
      _gap,
      cmd('هوية المدرسة', Icons.business_outlined, identity),
      _gap,
      cmd('سجل التعديلات', Icons.history, revisionHistory)
    ]);
  }

  Widget designPanel(StudioList l) {
    final enabled = l.data['locked'] != true;
    final sample = pagesFor(l).first;
    final designs = PaperDesignCatalog.all.toList();
    return Column(children: [
      Row(children: [
        Expanded(child: label('تصميم الورقة', size: 16)),
        mini('المعرض الكامل', Icons.open_in_new, () => switchTab(3))
      ]),
      const SizedBox(height: 6),
      Row(children: [
        for (final (i, title) in ['الأنماط', 'الأساليب', 'الترويسة'].indexed)
          Expanded(
              child: InkWell(
                  onTap: () {
                    if (i == 0) {
                      updateView(() => designTab = 0);
                    } else if (enabled) {
                      if (i == 1) {
                        sheetStyles(l);
                      } else {
                        elementMenu(l);
                      }
                    }
                  },
                  child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                          color: i == designTab ? tinted : null,
                          borderRadius: BorderRadius.circular(8)),
                      child: label(title,
                          size: 12,
                          color: i == designTab ? focusInk : foreground))))
      ]),
      _gap,
      Expanded(
          child: designTab == 0
              ? GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: .64),
                  itemCount: designs.length,
                  itemBuilder: (_, i) {
                    final d = designs[i], key = (sample, d.id);
                    return InkWell(
                        onTap: enabled
                            ? () => change(() => setPaperDesign(l, d.id))
                            : null,
                        child: Container(
                            decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(
                                    color:
                                        d.id == l.style ? focusInk : homeLine,
                                    width: d.id == l.style ? 2 : 1)),
                            padding: const EdgeInsets.all(5),
                            child: Column(children: [
                              Expanded(
                                  child: AspectRatio(
                                      aspectRatio: physicalPaperSize(sample.v)
                                          .aspectRatio,
                                      child: _DesignThumbnail(
                                          key: ValueKey(key),
                                          id: key,
                                          cache: _designCache,
                                          painter: () => PaperPreviewPainter(
                                              designPage(l, d.id), widget.logo,
                                              stamp: widget.stamp,
                                              images: widget.images)))),
                              label(d.name, size: 10, lines: 1)
                            ])));
                  })
              : ListView(children: [
                  if (designTab == 1) ...[
                    cmd('الخطوط والألوان', Icons.text_fields,
                        enabled ? () => sheetStyles(l) : null),
                    _gap,
                    cmd('الحدود والجدول', Icons.grid_on,
                        enabled ? () => sheetStyles(l) : null),
                    _gap,
                    cmd('نسخ التصميم', Icons.copy,
                        enabled ? () => copyStyle(l) : null),
                    _gap,
                    cmd('تصاميمي', Icons.bookmark_border,
                        enabled ? () => myStyles(l) : null)
                  ] else ...[
                    cmd('أعلى الورقة وأسفلها', Icons.vertical_align_top,
                        enabled ? () => elementMenu(l) : null),
                    _gap,
                    cmd('بيانات الامتحان', Icons.folder_open, openExamFile),
                    _gap,
                    cmd('عناصر الورقة', Icons.open_with,
                        enabled ? () => elementMenu(l) : null),
                    _gap,
                    cmd('الشعار والختم', Icons.business_outlined, identity)
                  ]
                ]))
    ]);
  }

  void equalize(StudioList l) =>
      change(() => setWidths(l, List<double>.filled(l.columns.length, 12)));

  Future<void> editorMenu(StudioList l) async {
    final locked = l.data['locked'] == true;
    final action =
        await editorDialog<String>('أدوات القائمة', Icons.tune, (ctx, refresh) {
      VoidCallback open(String key) => () => Navigator.pop(ctx, key);
      Widget button(String k, String name, IconData icon) =>
          SizedBox(height: 38, child: tool(name, icon, open(k)));
      return SingleChildScrollView(
          padding: const EdgeInsets.all(14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: label('القائمة الحالية', size: 16)),
              mini('خيارات القائمة الحالية', Icons.more_horiz, open('options'))
            ]),
            _gap,
            editorSelector('الصف', '$grade الابتدائي', Icons.school_outlined,
                open('grade')),
            editorSelector('المادة أو القائمة', l.title,
                Icons.file_copy_outlined, open('list')),
            Row(children: [
              for (final (k, title, icon, flex) in [
                ('names', 'الأسماء', Icons.people_outline, 3),
                ('staff', 'المعلمون والمرشد', Icons.how_to_reg_outlined, 5),
                ('exam', 'ملف الامتحان', Icons.folder_open, 4)
              ])
                Expanded(
                    flex: flex,
                    child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: button(k, title, icon))))
            ]),
            const Divider(height: 24),
            if (!locked) ...[
              label('أدوات التحرير', size: 16),
              _gap,
              pair(button('row', 'إضافة صف', Icons.table_rows_outlined),
                  button('col', 'إضافة عمود', Icons.view_column_outlined)),
              _gap,
              pair(button('settings', 'الإعدادات', Icons.tune),
                  button('style', 'التنسيق', Icons.palette_outlined)),
              _gap,
              pair(button('range', 'تحديد متعدد', Icons.select_all),
                  button('equal', 'توزيع الأعمدة', Icons.view_week_outlined)),
              const Divider(height: 24),
            ],
            for (final (key, name, icon) in [
              ('check', 'تدقيق القائمة', Icons.checklist),
              ('history', 'سجل التعديلات', Icons.history),
              ('identity', 'هوية المدرسة', Icons.business_outlined),
              if (!locked) ...[
                ('copy', 'نسخ التصميم', Icons.copy),
                ('save', 'تصاميمي', Icons.bookmark_border)
              ],
              ('center', 'مركز الطباعة', Icons.local_print_shop_outlined),
              ('view', 'معاينة مكبّرة', Icons.visibility_outlined),
              if (!locked) ...[
                ('columns', 'الأعمدة والعناوين', Icons.view_column_outlined),
                ('move', 'عناصر الورقة', Icons.open_with)
              ],
              ('margins', 'الطباعة والهوامش', Icons.print_outlined),
            ])
              ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  leading: Icon(icon, color: foreground, size: 21),
                  title: label(name, size: 13),
                  subtitle: key == 'check'
                      ? label(
                          '${ar(l.rows.length)} صفًا · ${ar(l.columns.length)} عمودًا',
                          size: 11,
                          color: homeMuted)
                      : null,
                  trailing: const Icon(Icons.chevron_left),
                  onTap: open(key))
          ]));
    }, height: .82);
    if (!mounted) return;
    switch (action) {
      case 'options':
        await listOptions(l);
      case 'list':
        await pickList();
      case 'names':
        await switchTab(4);
      case 'staff':
        await staff(grade);
      case 'exam':
        await openExamFile();
      case 'identity':
        await identity();
      case 'view':
        preview(pagesFor(l));
      case 'grade':
        await changeEditorGrade();
      case 'settings':
        await editList(l);
      case 'columns':
        await openListEditor(l, initial: 1);
      case 'row':
        await addRows(l);
      case 'col':
        await addColumn(l);
      case 'range':
        chooseRange();
      case 'equal':
        equalize(l);
      case 'style':
        await sheetStyles(l);
      case 'move':
        await elementMenu(l);
      case 'save':
        await myStyles(l);
      case 'copy':
        await copyStyle(l);
      case 'check':
        await reviewLists([l]);
      case 'history':
        await revisionHistory();
      case 'margins':
        updateView(() => showTools = !showTools);
      case 'center':
        await printCenter();
    }
  }
}
