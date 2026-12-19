part of 'approved_studio.dart';

const _schoolIcons = [
  Icons.edit_outlined,
  Icons.menu_book_outlined,
  Icons.category_outlined,
  Icons.calculate_outlined,
  Icons.biotech_outlined,
  Icons.school_outlined
];
const _schoolTints = [
  Color(0xfffff0e2),
  Color(0xffe5f4ec),
  Color(0xffe9effd),
  Color(0xfff1ebfc),
  Color(0xfffae9ed),
  Color(0xffdef3f4)
];
const _schoolInk = [
  Color(0xffc76a32),
  Color(0xff24775d),
  Color(0xff4564aa),
  Color(0xff8356ba),
  Color(0xffb35270),
  Color(0xff247d84)
];

// The two notebooks share the 160 × 128 coordinate system of the compact preview.
class _Notebook extends CustomPainter {
  const _Notebook(this.index);
  final int index;
  @override
  void paint(Canvas canvas, Size size) {
    const ink = _accent;
    canvas.save();
    canvas.scale(size.width / 160, size.height / 128);
    void card(double x, double y, double w, double h, double r, Color color) =>
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
            Paint()..color = color);
    void line(double x, double y, double x2, double y2, Color color,
            [double width = 1]) =>
        canvas.drawLine(
            Offset(x, y),
            Offset(x2, y2),
            Paint()
              ..color = color
              ..strokeWidth = width
              ..strokeCap = StrokeCap.round);
    void rotate(double x, double y, double degrees) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(math.pi * degrees / 180);
      canvas.translate(-x, -y);
    }

    canvas.drawCircle(
        const Offset(79, 66), 56, Paint()..color = ink.withValues(alpha: .09));
    final dots = Paint()..color = ink.withValues(alpha: .32);
    for (int i = 0; i < 56; i++) {
      final a = i * math.pi / 28;
      canvas.drawCircle(
          Offset(79 + 62 * math.cos(a), 66 + 62 * math.sin(a)), .9, dots);
    }
    rotate(90, 65, 12);
    card(58, 23, 70, 90, 6, const Color(0x24153a40));
    card(58, 20, 70, 90, 6, const Color(0xffe5a258));
    card(59, 19, 69, 87, 5, const Color(0xfffff9eb));
    for (double y = 31; y <= 95; y += 8) {
      line(65, y, 120, y, const Color(0xffd2dede));
    }
    canvas.restore();
    rotate(73, 66, -10);
    card(36, 20, 76, 96, 7, const Color(0x20142d32));
    card(36, 17, 76, 96, 7, ink);
    card(39, 20, 72, 90, 5, const Color(0xfffffef9));
    card(36, 14, 76, 92, 6, ink);
    line(45, 16, 45, 104, const Color(0x27162f39), 4);
    line(48, 14, 48, 106, Colors.white24);
    canvas.drawPath(
        Path()
          ..moveTo(65, 106)
          ..lineTo(75, 106)
          ..lineTo(75, 120)
          ..lineTo(70, 116)
          ..lineTo(65, 120)
          ..close(),
        Paint()..color = const Color(0xffffbe79));
    card(58, 32, 43, 40, 6, const Color(0xfffffdf9));
    final symbol = _schoolIcons[index];
    final tp = TextPainter(
        text: TextSpan(
            text: String.fromCharCode(symbol.codePoint),
            style: TextStyle(
                fontFamily: symbol.fontFamily,
                color: ink,
                fontSize: 27,
                height: 1)),
        textDirection: TextDirection.ltr)
      ..layout();
    tp.paint(canvas, Offset(79.5 - tp.width / 2, 52 - tp.height / 2));
    tp.dispose();
    line(65, 83, 94, 83, Colors.white70, 2);
    line(71, 89, 88, 89, Colors.white70, 2);
    canvas.restore();
    for (final (x, y, r) in [
      (28.0, 34.0, 5.0),
      (138.0, 86.0, 5.0),
      (118.0, 9.0, 3.0)
    ]) {
      final c = ink.withValues(alpha: .74);
      line(x - r, y, x + r, y, c, 2.4);
      line(x, y - r, x, y + r, c, 2.4);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Notebook oldDelegate) => oldDelegate.index != index;
}

extension _NativeHome on _ApprovedStudioState {
  void openLibrary({String? target}) {
    if (target != null) chooseGrade(target);
    allLibraryGrades = target == null;
    filter = 'الكل';
    query = '';
    switchTab(1);
  }

  Color get focusInk => night ? const Color(0xff77e3c6) : _green;
  Color get homeMuted => night ? const Color(0xffbfd3d5) : _muted;
  Color get homeLine => night ? const Color(0xff395059) : _line;
  Color get tinted => night ? const Color(0xff244e49) : _mint;

  void pickHome(StudioList item) {
    selectNative(item);
    studentQuery = '';
    query = '';
    saveDraft().catchError((Object _) {
      if (mounted) updateView(() => _savingFailed = true);
    });
  }

  void homeGrade(int i) {
    final group = studioListsForGrade(lists, grades[i]);
    if (group.isEmpty) {
      openLibrary(target: grades[i]);
      return;
    }
    final active = current;
    pickHome(group
            .where(
                (l) => l.title == active?.title && l.section == active?.section)
            .firstOrNull ??
        group.where((l) => l.title == active?.title).firstOrNull ??
        group.first);
  }

  Widget campus(bool wide) {
    final exam = draft['examFile'] as Map?;
    String field(String k) =>
        (exam?[k] ?? current?.text(k) ?? '').toString().trim();
    final school = field('school'),
        year = field('year'),
        round = field('round');
    final width = MediaQuery.sizeOf(context).width;
    final book = wide
        ? 132.0
        : width <= 370
            ? 85.0
            : 114.0;
    return Container(
        key: const ValueKey('home-campus'),
        clipBehavior: Clip.antiAlias,
        constraints: BoxConstraints(minHeight: wide ? 156 : 133),
        decoration: BoxDecoration(
            borderRadius: wide
                ? BorderRadius.circular(21)
                : const BorderRadius.vertical(bottom: Radius.circular(25)),
            gradient: LinearGradient(
                colors: wide
                    ? const [Color(0xff235358), _brand]
                    : const [_brand, Color(0xff225158)],
                begin: wide ? Alignment.centerLeft : const Alignment(-.17, -1),
                end: wide ? Alignment.centerRight : const Alignment(.17, 1))),
        child: CustomPaint(
            painter: const _CampusLines(),
            child: Padding(
                padding:
                    EdgeInsets.fromLTRB(20, wide ? 18 : 14, 20, wide ? 18 : 21),
                child: Row(children: [
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                        if (year.isNotEmpty)
                          Row(children: [
                            const Icon(Icons.calendar_month_outlined,
                                color: _orange, size: 16),
                            _space,
                            Flexible(child: label(ar(year), color: _orange))
                          ]),
                        const SizedBox(height: 5),
                        label(school.isEmpty ? 'مدرستي' : school,
                            size: wide
                                ? 23
                                : width <= 370
                                    ? 18
                                    : 19,
                            color: Colors.white,
                            lines: 3),
                        label(
                            [
                              field('exam'),
                              if (round.isNotEmpty)
                                round.startsWith('الدور')
                                    ? round
                                    : 'الدور $round'
                            ].where((v) => v.isNotEmpty).join(' · '),
                            color: const Color(0xffe1f0ee),
                            bold: false,
                            size: 12)
                      ])),
                  RepaintBoundary(
                      child: CustomPaint(
                          size: Size(book, book * .8),
                          painter: _Notebook(gradeIndex)))
                ]))));
  }

  Widget homeMenu<T>(String key, String title, List<T> data, T? active,
      String Function(T) text, Widget Function(T) art, ValueChanged<T> choose) {
    return _ModernSelect<T>(
        key: ValueKey(key),
        name: key,
        title: title,
        items: data,
        selected: active,
        text: text,
        art: art,
        select: choose,
        paper: surface,
        ink: foreground,
        focus: focusInk,
        line: homeLine,
        tint: tinted);
  }

  Widget homeCounts(int count, int listCount, int sheets) {
    Widget cell(int value, String name) => Expanded(
        child: Center(
            child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  label(ar(value), size: 19, color: focusInk),
                  const SizedBox(width: 6),
                  label(name, size: 12, color: homeMuted, bold: false)
                ]))));
    final divider = Container(height: 29, width: 1, color: homeLine);
    return Container(
        decoration: BoxDecoration(
            color: surface,
            border: Border.all(color: homeLine),
            borderRadius: BorderRadius.circular(21)),
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
        child: Row(children: [
          cell(count, 'التلاميذ'),
          divider,
          cell(listCount, 'القوائم'),
          divider,
          cell(sheets, 'أوراق القائمة')
        ]));
  }

  Widget homeButton(String title, IconData icon, VoidCallback? tap,
      {Color? fill, bool shortcut = false, bool? selected, String? key}) {
    final ink = fill == _brand
        ? Colors.white
        : fill == _orange
            ? _brand
            : selected == true
                ? focusInk
                : selected == false
                    ? homeMuted
                    : foreground;
    final glyph = Icon(selected == true ? Icons.check : icon,
        color: shortcut ? focusInk : ink,
        size: shortcut
            ? 21
            : selected != null
                ? 15
                : 17);
    final text = label(title,
        color: ink,
        lines: 1,
        size: shortcut
            ? 11.5
            : selected != null
                ? 12
                : 13);
    return Expanded(
        child: Semantics(
            button: true,
            selected: selected,
            child: Material(
                color: fill ?? (selected == true ? tinted : surface),
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(selected == null ? 14 : 28),
                    side: BorderSide(
                        color:
                            fill ?? (selected == true ? focusInk : homeLine))),
                child: InkWell(
                    key: key == null ? null : ValueKey(key),
                    onTap: tap,
                    child: Container(
                        alignment: Alignment.center,
                        constraints: BoxConstraints(
                            minHeight: shortcut
                                ? 73
                                : selected == null
                                    ? 44
                                    : 39),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 5),
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: shortcut
                                ? Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                        glyph,
                                        const SizedBox(height: 6),
                                        text
                                      ])
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                        glyph,
                                        const SizedBox(width: 6),
                                        text
                                      ])))))));
  }

  Future<void> shareHome(PaperPage page, String title) async {
    await runDocumentJob(
        'تجهيز صورة الورقة', 'تعذّرت المشاركة، جرّب حفظ الورقة من مركز الطباعة',
        () async {
      if (PaperDesignCatalog.all.isEmpty) await _catalog;
      final size = physicalPaperSize(page.v);
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)..scale(2);
      PaperPreviewPainter(page, widget.logo,
              stamp: widget.stamp, images: widget.images)
          .paint(canvas, size);
      final picture = recorder.endRecording();
      final image = await picture
          .toImage((size.width * 2).ceil(), (size.height * 2).ceil())
          .whenComplete(picture.dispose);
      final data = await image
          .toByteData(format: ui.ImageByteFormat.png)
          .whenComplete(image.dispose);
      if (data == null || !mounted) return;
      final bytes =
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      final name = title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_') + '.png';
      if (Theme.of(context).platform == TargetPlatform.windows) {
        await saveAppFile(name, 'image/png', bytes);
      } else {
        await Share.shareXFiles(
            [XFile.fromData(bytes, mimeType: 'image/png', name: name)],
            subject: title,
            fileNameOverrides: [name]);
      }
    });
  }

  Future<void> homeStyle(StudioList l, String id) async {
    if (l.data['locked'] == true) {
      notify('القائمة مقفلة');
      return;
    }
    try {
      if (PaperDesignCatalog.all.isEmpty) await _catalog;
    } catch (_) {
      if (mounted) notify('تعذّر تحميل التصميم');
      return;
    }
    if (!mounted ||
        current != l ||
        l.data['locked'] == true ||
        PaperDesignCatalog.find(id) == null) return;
    await change(() {
      setPaperDesign(l, id);
      compare.clear();
    });
  }

  Widget homeSheet(StudioList item, List<StudioList> choices, int count,
      List<PaperPage> pages) {
    final index = pageIndex.clamp(0, pages.length - 1);
    final painter = PaperPreviewPainter(pages[index], widget.logo,
        stamp: widget.stamp, images: widget.images);
    void skip(int delta) =>
        pickHome(choices[(choices.indexOf(item) + delta) % choices.length]);
    void turn(int delta) =>
        updateView(() => pageIndex = (index + delta) % pages.length);
    Widget arrow(bool next, String what, VoidCallback fn) => IconButton(
        tooltip: what,
        style: IconButton.styleFrom(
            backgroundColor: night ? const Color(0xff243b45) : background,
            foregroundColor: focusInk,
            minimumSize: const Size.square(38)),
        onPressed: fn,
        icon: Icon(next ? Icons.chevron_left : Icons.chevron_right,
            textDirection: TextDirection.ltr, size: 19));
    double distance = 0;
    return Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: homeLine),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x080e3239),
                  blurRadius: 19,
                  offset: Offset(0, 4))
            ]),
        child: Column(children: [
          Row(children: [
            arrow(false, 'القائمة السابقة', () => skip(-1)),
            Expanded(
                child: Column(children: [
              label(item.title, size: 17),
              Text(
                  [
                    '${ar(count)} تلميذًا',
                    'الصف $grade',
                  ].join(' · '),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: homeMuted, fontSize: 12, height: 1.6))
            ])),
            arrow(true, 'القائمة التالية', () => skip(1))
          ]),
          const SizedBox(height: 9),
          Semantics(
              button: true,
              label: 'تكبير الورقة',
              child: GestureDetector(
                  key: ValueKey('home-preview-${item.id}'),
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: (_) => distance = 0,
                  onHorizontalDragUpdate: (d) => distance += d.delta.dx,
                  onHorizontalDragEnd: (d) {
                    if (distance.abs() > 60 ||
                        d.velocity.pixelsPerSecond.dx.abs() > 480)
                      skip(distance > 0 ? 1 : -1);
                  },
                  onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                          builder: (_) => Theme(
                              data: _approvedTheme,
                              child: FullPaperPreview(
                                  pages: pages,
                                  logo: widget.logo,
                                  stamp: widget.stamp,
                                  images: widget.images,
                                  initialPage: index,
                                  onEdit: () => switchTab(2),
                                  onPrint: printCenter)))),
                  child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                          border: Border.all(color: homeLine),
                          borderRadius: BorderRadius.circular(6)),
                      child: AspectRatio(
                          aspectRatio: painter.size.aspectRatio,
                          child: RepaintBoundary(
                              child: CustomPaint(painter: painter)))))),
          if (pages.length > 1)
            Padding(
                padding: const EdgeInsets.only(top: 8),
                child:
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  arrow(false, 'الورقة السابقة', () => turn(-1)),
                  const SizedBox(width: 16),
                  label('${ar(index + 1)} / ${ar(pages.length)}'),
                  const SizedBox(width: 16),
                  arrow(true, 'الورقة التالية', () => turn(1))
                ]))
        ]));
  }

  Widget homePage() {
    final active = current, choices = studioListsForGrade(lists, grade);
    final byId = {for (final l in choices) l.id: l};
    const batch = _ApprovedStudioState._allChoice;
    final pages = active == null ? <PaperPage>[] : pagesFor(active);
    final count = pupils
        .where((p) => (p['name'] ?? '').toString().trim().isNotEmpty)
        .length;
    final wide = MediaQuery.sizeOf(context).width > 780;
    final settings = Row(key: const ValueKey('open-grade'), children: [
      Expanded(
          flex: 94,
          child: homeMenu<int>(
              'home-grades',
              'الصف $grade',
              List.generate(grades.length, (i) => i),
              gradeIndex,
              (i) => 'الصف ${grades[i]}',
              (i) => badge(_schoolIcons[i], i, size: 31),
              homeGrade)),
      _space,
      Expanded(
          flex: 123,
          child: homeMenu<String>(
              'home-list',
              active == null ? 'اختر القائمة' : active.title,
              [if (choices.isNotEmpty) batch, ...byId.keys],
              active?.id,
              (id) => id == batch ? 'جميع القوائم' : listName(byId[id]!),
              (id) => id == batch
                  ? badge(Icons.library_books_outlined, 1, size: 31)
                  : subject(byId[id]!, size: 31), (id) {
            if (id == batch) {
              viewWholeGrade();
            } else {
              pickHome(byId[id]!);
            }
          }))
    ]);
    final shortcuts = Column(children: [
      Row(children: [
        homeButton('خارطة الجلوس', Icons.people_outline, openSeats,
            shortcut: true),
        _space,
        homeButton('ملف الامتحان', Icons.folder_open_outlined, openExamFile,
            shortcut: true),
        _space,
        homeButton('التصاميم', Icons.palette_outlined, () => switchTab(3),
            shortcut: true)
      ]),
      if (active != null) ...[
        _gap,
        Row(children: [
          for (final (id, name) in [
            ('style-37', 'أكاديمي'),
            ('style-34', 'ملكي'),
            ('style-25', 'منحني')
          ]) ...[
            if (id != 'style-37') _space,
            homeButton(
                name, Icons.palette_outlined, () => homeStyle(active, id),
                key: 'home-$id', selected: active.style == id)
          ]
        ])
      ],
      if (_savingFailed)
        TextButton.icon(
            onPressed: backupNow,
            icon: const Icon(Icons.warning_amber),
            label: const Text('تعذّر حفظ التغييرات · تنزيل نسخة احتياطية'))
    ]);
    final controls =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (wide) ...[campus(true), _gap],
      settings,
      _gap,
      homeCounts(count, choices.length, pages.length),
      _gap,
      if (active != null && pages.isNotEmpty)
        Row(children: [
          homeButton(active.data['locked'] == true ? 'فتح' : 'تحرير',
              Icons.edit_outlined, () => switchTab(2),
              fill: _orange, key: 'home-edit'),
          _space,
          homeButton('طباعة', Icons.print_outlined, printCenter,
              fill: _brand, key: 'home-print'),
          _space,
          homeButton(
              'مشاركة',
              Icons.share_outlined,
              () => shareHome(
                  pages[pageIndex.clamp(0, pages.length - 1)], active.title),
              key: 'home-share')
        ]),
      if (wide) ...[_gap, shortcuts]
    ]);
    final sheet = active == null || pages.isEmpty
        ? box(Column(children: [
            label('لا توجد قوائم نشطة لهذا الصف'),
            _gap,
            cmd('إضافة قائمة', Icons.add, () => editList(), color: _orange)
          ]))
        : homeSheet(active, choices, count, pages);
    if (wide)
      return Padding(
          padding: const EdgeInsets.fromLTRB(26, 24, 26, 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
                flex: 86,
                child: SingleChildScrollView(primary: false, child: controls)),
            const SizedBox(width: 24),
            Expanded(
                flex: 100,
                child:
                    SingleChildScrollView(controller: homeScroll, child: sheet))
          ]));
    return SingleChildScrollView(
        controller: homeScroll,
        key: const PageStorageKey('home'),
        child: Column(children: [
          campus(false),
          Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 580),
                  child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                      child: Column(
                          children: [controls, _gap, sheet, _gap, shortcuts]))))
        ]));
  }

  String listName(StudioList item) =>
      item.section.isEmpty ? item.title : '${item.title} · ${item.section}';
}

class _CampusLines extends CustomPainter {
  const _CampusLines();
  @override
  void paint(Canvas c, Size s) {
    final oval = Rect.fromLTWH(-72, s.height - 112, 345, 292);
    for (final r in [14.0, 34.0, 58.0]) {
      c.drawOval(
          oval.inflate(r / 2),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r
            ..color = const Color(0x08ffffff));
    }
    c.drawOval(
        oval,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = const Color(0x25ffffff));
  }

  @override
  bool shouldRepaint(_CampusLines old) => false;
}

class _ModernSelect<T> extends StatefulWidget {
  const _ModernSelect(
      {super.key,
      required this.name,
      required this.title,
      required this.items,
      required this.selected,
      required this.text,
      required this.art,
      required this.select,
      required this.paper,
      required this.line,
      required this.tint,
      required this.focus,
      required this.ink});
  final String name, title;
  final List<T> items;
  final T? selected;
  final String Function(T) text;
  final Widget Function(T) art;
  final ValueChanged<T> select;
  final Color paper, line, tint, focus, ink;
  @override
  State<_ModernSelect<T>> createState() => _ModernSelectState<T>();
}

class _ModernSelectState<T> extends State<_ModernSelect<T>> {
  bool opened = false;
  @override
  Widget build(BuildContext context) {
    final w = widget, viewport = MediaQuery.sizeOf(context);
    return Semantics(
        button: true,
        label: w.name == 'home-grades'
            ? 'اختيار الصف الدراسي'
            : w.name == 'home-list'
                ? 'اختيار قائمة الصف'
                : w.title,
        child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: w.items.isEmpty
                ? null
                : () async {
                    setState(() => opened = true);
                    final choice = await showModernChoices<T>(context,
                        selected: w.selected,
                        dark: w.paper != Colors.white,
                        items: [
                          for (final (i, v) in w.items.indexed)
                            DropdownMenuItem<T>(
                                key: ValueKey(w.name == 'home-grades'
                                    ? 'home-grade-$i'
                                    : '${w.name}-option-$i'),
                                value: v,
                                child: Row(children: [
                                  w.art(v),
                                  _space,
                                  Expanded(child: Text(w.text(v)))
                                ]))
                        ]);
                    if (!mounted) return;
                    setState(() => opened = false);
                    if (choice != null) w.select(choice);
                  },
            child: Container(
                constraints: const BoxConstraints(minHeight: 54),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                decoration: BoxDecoration(
                    color: opened ? w.tint : w.paper,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: opened ? w.focus : w.line)),
                child: Row(children: [
                  Expanded(
                      child: Text(w.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: viewport.width <= 370 ? 12 : 13,
                              fontWeight: FontWeight.w800,
                              color: w.ink))),
                  Icon(opened ? Icons.expand_less : Icons.expand_more,
                      color: w.focus, size: 18)
                ]))));
  }
}
