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
    final ink = _schoolInk[index];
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
  String gradeCounts(int i) {
    final group = studioListsForGrade(lists, grades[i]);
    final saved = (draft['pupils'] as List?)?.elementAtOrNull(i) as List?;
    int count(Iterable rows) => rows
        .where((p) => (p['name'] ?? '').toString().trim().isNotEmpty)
        .length;
    final n = saved == null
        ? group.fold<int>(0, (m, l) => math.max(m, count(l.rows)))
        : count(saved);
    final total = group.length;
    return '${ar(n)} تلميذًا · ${ar(total)} ${total >= 3 && total <= 10 ? "قوائم" : "قائمة"}';
  }

  void openLibrary({String? target}) {
    if (target != null) chooseGrade(target);
    allLibraryGrades = target == null;
    filter = 'الكل';
    query = '';
    switchTab(1);
  }

  Widget gradeSelector(int active) => box(
      Column(children: [
        InkWell(
            key: const ValueKey('home-grades'),
            onTap: () => updateView(() => homeExpanded = !homeExpanded),
            child: Ink(
                decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                  night ? const Color(0xff254b50) : const Color(0xffeff8f5),
                  surface
                ], begin: Alignment.centerRight, end: Alignment.centerLeft)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(children: [
                  Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                          color: _brand,
                          borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.school_outlined,
                          color: _orange, size: 24)),
                  const SizedBox(width: 11),
                  Expanded(child: label('اختر الصف الدراسي', size: 15)),
                  CircleAvatar(
                      radius: 17,
                      backgroundColor: _mint,
                      child: AnimatedRotation(
                          turns: homeExpanded ? 0.5 : 0,
                          duration: const Duration(milliseconds: 170),
                          child: const Icon(Icons.expand_more,
                              color: _green, size: 21)))
                ]))),
        if (homeExpanded)
          for (final (i, g) in grades.indexed)
            Material(
                color: i == active
                    ? (night ? const Color(0xff254b50) : _mint)
                    : surface,
                child: InkWell(
                    key: ValueKey('home-grade-$i'),
                    onTap: () {
                      updateView(() {
                        pickedHomeGrade = g;
                        homeExpanded = false;
                      });
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted && homeScroll.hasClients) {
                          homeScroll.animateTo(0,
                              duration: const Duration(milliseconds: 180),
                              curve: Curves.easeOut);
                        }
                      });
                    },
                    child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 13, vertical: 10),
                        decoration: BoxDecoration(
                            border: Border(
                                top: BorderSide(
                                    color: night ? Colors.white12 : _line))),
                        child: Row(children: [
                          badge(_schoolIcons[i], i),
                          const SizedBox(width: 11),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                label('الصف $g الابتدائي', size: 15),
                                label(gradeCounts(i),
                                    size: 12,
                                    bold: false,
                                    color: night ? Colors.white70 : _muted)
                              ])),
                          Icon(i == active ? Icons.check : Icons.chevron_left,
                              color: night ? Colors.white70 : _green, size: 20)
                        ]))))
      ]),
      pad: 0);

  Widget gradeCard(int i) {
    final g = grades[i];
    final narrow = MediaQuery.sizeOf(context).width < 366;
    return Material(
        color: surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: night ? Colors.white12 : _line)),
        child: InkWell(
            key: const ValueKey('open-grade'),
            onTap: () => openLibrary(target: g),
            child: Ink(
                padding: EdgeInsets.symmetric(
                    horizontal: narrow ? 13 : 17, vertical: 16),
                decoration: BoxDecoration(
                    gradient: LinearGradient(
                        colors: [
                      night
                          ? Color.lerp(surface, _schoolInk[i], .32)!
                          : _schoolTints[i],
                      surface
                    ],
                        begin: const Alignment(-.92, .24),
                        end: const Alignment(.7, -.2))),
                child: LayoutBuilder(builder: (_, bounds) {
                  final width =
                      math.min(142.0, bounds.maxWidth * (narrow ? 0.35 : 0.38));
                  return Row(children: [
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          FittedBox(
                              fit: BoxFit.scaleDown,
                              child: label('الصف $g الابتدائي',
                                  size: narrow ? 16 : 18, lines: 1)),
                          const SizedBox(height: 3),
                          label(gradeCounts(i),
                              size: 13,
                              bold: false,
                              color: night ? Colors.white70 : _muted),
                          const SizedBox(height: 11),
                          Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 11, vertical: 8),
                              decoration: BoxDecoration(
                                  color:
                                      night ? const Color(0xff254b50) : _brand,
                                  borderRadius: BorderRadius.circular(11)),
                              child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                        child: label('فتح قوائم الصف',
                                            size: 12, color: Colors.white)),
                                    const SizedBox(width: 12),
                                    const Icon(Icons.arrow_back,
                                        textDirection: TextDirection.ltr,
                                        color: _orange,
                                        size: 17)
                                  ]))
                        ])),
                    _space,
                    RepaintBoundary(
                        child: CustomPaint(
                            size: Size(width, width * .8),
                            painter: _Notebook(i)))
                  ]);
                }))));
  }

  Widget selectedPaper(int active) {
    final name = grades[active];
    final choices = studioListsForGrade(lists, name);
    if (choices.isEmpty) return box(label('لا توجد قوائم للصف $name'));
    final item = choices.where((l) => l.id == selected).firstOrNull ??
        choices
            .where((l) => l.id == rememberedLists['$name|subject'])
            .firstOrNull ??
        choices.first;
    final pages = pagesFor(item);
    final painter =
        PaperPreviewPainter(pages.first, widget.logo, stamp: widget.stamp);
    return box(
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PopupMenuButton<StudioList>(
          key: const ValueKey('home-list'),
          tooltip: 'اختيار قائمة الصف',
          position: PopupMenuPosition.under,
          color: surface,
          surfaceTintColor: Colors.transparent,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          onSelected: (l) {
            selectNative(l);
          },
          itemBuilder: (_) => [
                for (final l in choices)
                  PopupMenuItem(
                      value: l,
                      child: Semantics(
                          selected: l == item,
                          child: Row(children: [
                            subject(l, size: 30),
                            _space,
                            Expanded(
                                child: label(l.title +
                                    (l.section.isEmpty
                                        ? ''
                                        : ' · ${l.section}'))),
                            if (l == item)
                              Icon(Icons.check_circle_rounded,
                                  color: night ? _orange : _green, size: 18)
                          ])))
              ],
          child: Row(children: [
            subject(item, size: 37),
            _space,
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  label('قائمة ${item.title}', size: 15),
                  label(
                      [
                        'الصف $name',
                        if (item.section.isNotEmpty) 'شعبة ${item.section}',
                        'الورقة ١ من ${ar(pages.length)}'
                      ].join(' · '),
                      size: 11,
                      bold: false,
                      color: night ? Colors.white70 : _muted),
                ])),
            Icon(Icons.expand_more_rounded, color: night ? _orange : _green)
          ])),
      _gap,
      Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Semantics(
                  button: true,
                  label: 'معاينة قائمة ${item.title}',
                  child: GestureDetector(
                      key: ValueKey('home-preview-${item.id}'),
                      onTap: () => preview(pages),
                      child: DecoratedBox(
                          decoration:
                              BoxDecoration(border: Border.all(color: _line)),
                          child: Padding(
                              padding: const EdgeInsets.all(1),
                              child: AspectRatio(
                                  aspectRatio: painter.size.aspectRatio,
                                  child: RepaintBoundary(
                                      child:
                                          CustomPaint(painter: painter))))))))),
      _gap,
      pair(
          cmd(
              item.data['locked'] == true ? 'فتح القائمة' : 'تحرير القائمة',
              item.data['locked'] == true
                  ? Icons.lock_outline
                  : Icons.edit_outlined,
              () => selectNative(item, edit: true),
              color: _brand),
          cmd('تكبير المعاينة', Icons.fullscreen, () => preview(pages))),
    ]));
  }

  Widget homePage() {
    final exam = draft['examFile'] as Map? ?? current?.data ?? {};
    final school = (exam['school'] ?? '').toString().trim();
    final year = (exam['year'] ?? '').toString().trim();
    final active = math.max(0, grades.indexOf(pickedHomeGrade ?? grade));
    return ListView(
        controller: homeScroll,
        key: const PageStorageKey('home'),
        padding: EdgeInsets.zero,
        children: [
          topBar(),
          Padding(
              padding: const EdgeInsets.fromLTRB(14, 18, 14, 22),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                label('مساحة العمل', size: 21),
                                const SizedBox(height: 3),
                                label(
                                    [
                                      school.isEmpty ? 'مدرستي' : school,
                                      if (year.isNotEmpty)
                                        'العام الدراسي ${ar(year)}'
                                    ].join(' · '),
                                    color: night ? Colors.white70 : _muted,
                                    size: 11,
                                    bold: false)
                              ])),
                          _space,
                          cmd('ملف الامتحان', Icons.folder_open, openExamFile)
                        ]),
                    const SizedBox(height: 13),
                    Row(children: [
                      Expanded(child: label('الصفوف الدراسية', size: 17)),
                      TextButton(
                          onPressed: () => openLibrary(),
                          child: Row(children: [
                            label('كل القوائم',
                                size: 12, color: night ? _orange : _green),
                            _space,
                            Icon(Icons.arrow_back,
                                textDirection: TextDirection.ltr,
                                size: 16,
                                color: night ? _orange : _green)
                          ]))
                    ]),
                    const SizedBox(height: 6),
                    gradeSelector(active),
                    _gap,
                    gradeCard(active),
                    _gap,
                    selectedPaper(active),
                    const SizedBox(height: 18),
                    Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 10,
                        runSpacing: 6,
                        children: [
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(
                                _savingFailed ? Icons.cloud_off : Icons.storage,
                                size: 17,
                                color: night ? Colors.white70 : _muted),
                            const SizedBox(width: 5),
                            Flexible(
                                child: label(
                                    _savingFailed
                                        ? 'تعذّر حفظ التغييرات'
                                        : 'يُحفظ عملك على هذا الجهاز',
                                    bold: false,
                                    size: 11,
                                    color: night ? Colors.white70 : _muted))
                          ]),
                          OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                  backgroundColor: surface,
                                  foregroundColor:
                                      night ? Colors.white70 : _muted,
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 9),
                                  minimumSize: const Size(0, 32),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap),
                              onPressed: backupNow,
                              icon:
                                  const Icon(Icons.download_outlined, size: 16),
                              label: const Text('تنزيل نسخة احتياطية',
                                  style: TextStyle(fontSize: 11)))
                        ])
                  ]))
        ]);
  }
}
