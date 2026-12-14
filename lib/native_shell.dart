part of 'approved_studio.dart';

const _brand = Color(0xff142e33);
const _orange = Color(0xfffaa66f);
const _mint = Color(0xffe3f3ee);
const _green = Color(0xff086b5e);
const _icons = [
  Icons.menu_book_outlined,
  Icons.text_fields,
  Icons.translate,
  Icons.calculate_outlined,
  Icons.science_outlined,
  Icons.public
];
const _tabs = [
  ('الرئيسية', Icons.home_outlined),
  ('القوائم', Icons.library_books_outlined),
  ('المحرّر', Icons.design_services_outlined),
  ('التصاميم', Icons.palette_outlined),
  ('التلاميذ', Icons.people_outline)
];
const _gap = SizedBox(height: 12);
const _space = SizedBox(width: 8);

extension _NativeShell on _ApprovedStudioState {
  bool get night => draft['night'] == true;
  Color get foreground => night ? Colors.white : _ink;
  Color get surface => night ? const Color(0xff203d42) : Colors.white;
  Color get background =>
      night ? const Color(0xff10272b) : const Color(0xfff5f6f4);
  Widget label(String value,
          {double size = 13, Color? color, bool bold = true, int lines = 2}) =>
      Text(value,
          maxLines: lines,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontSize: size,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
              color: color ?? foreground,
              height: 1.55));

  Widget box(Widget child,
          {double pad = 12, Color? color, VoidCallback? tap}) =>
      Material(
          color: color ?? surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: night ? Colors.white12 : _line)),
          child: InkWell(
              onTap: tap,
              child: Padding(padding: EdgeInsets.all(pad), child: child)));

  Widget cmd(String text, IconData icon, VoidCallback? onTap,
          {Color color = Colors.white}) =>
      FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(
              minimumSize: const Size(0, 42),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              foregroundColor: color == _brand ? Colors.white : _brand,
              backgroundColor: color,
              side:
                  color == Colors.white ? const BorderSide(color: _line) : null,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12))),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 18),
            const SizedBox(width: 5),
            Flexible(
                child: Text(text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.bold)))
          ]));

  Widget pair(Widget first, Widget second) =>
      Row(children: [Expanded(child: first), _space, Expanded(child: second)]);
  Widget badge(IconData icon, int index, {double size = 40}) {
    final tone = gradeColors[index % 6];
    return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
            color: Color.lerp(Colors.white, tone, .11),
            borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, size: size * .55, color: tone));
  }

  Widget subject(StudioList l) {
    final name = l.title;
    final idx = ['إسلام', 'عرب', 'إنج', 'رياض', 'علوم', 'اجتم']
        .indexWhere(name.contains);
    final i = idx < 0 ? l.title.length % 6 : idx;
    return badge(l.isPrimary ? Icons.assessment_outlined : _icons[i], i);
  }

  Future<T?> menu<T>(String title, List<(T, String, IconData)> rows,
          {T? active}) =>
      showModalBottomSheet<T>(
          context: context,
          useSafeArea: true,
          isScrollControlled: true,
          showDragHandle: true,
          backgroundColor: surface,
          builder: (ctx) => SafeArea(
              child: ConstrainedBox(
                  constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(ctx).height * .74),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Row(children: [
                          Expanded(child: label(title, size: 18)),
                          IconButton(
                              onPressed: () => Navigator.pop(ctx),
                              icon: Icon(Icons.close, color: foreground))
                        ])),
                    Flexible(
                        child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: rows.length,
                            itemBuilder: (_, i) {
                              final option = rows[i];
                              return ListTile(
                                  leading: badge(option.$3, i),
                                  title: label(option.$2, size: 14),
                                  trailing: option.$1 == active
                                      ? Icon(Icons.check, color: foreground)
                                      : null,
                                  onTap: () => Navigator.pop(ctx, option.$1));
                            }))
                  ]))));
  Future<bool> confirm(String question) async =>
      await studioDialog<bool>(
          builder: (ctx) => _StudioDialog(
                  title: const Text('تأكيد'),
                  content: Text(question),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('إلغاء')),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('متابعة'))
                  ])) ==
      true;

  Future<String?> gradePicker([String? value]) => menu(
      'اختر الصف الدراسي',
      [
        for (final (i, g) in grades.indexed) (g, 'الصف $g الابتدائي', _icons[i])
      ],
      active: value ?? grade);

  Future<void> pickList({bool edit = false}) async {
    final result = await menu(
        'تغيير القائمة',
        [
          for (final l in lists)
            (l, 'الصف ${l.grade} · ${l.title}', Icons.table_chart_outlined)
        ],
        active: current);
    if (result != null && mounted) selectNative(result, edit: edit);
  }

  Future<void> backupNow() async {
    try {
      if (await widget.onBackup?.call() == true && mounted)
        notify('حُفظت النسخة الاحتياطية');
    } catch (_) {
      if (mounted) notify('تعذّر حفظ النسخة الاحتياطية');
    }
  }

  Future<void> settings() async {
    final result = await menu('الإعدادات والأدوات', [
      ('exam', 'ملف الامتحان', Icons.folder_open),
      ('identity', 'هوية المدرسة', Icons.business_outlined),
      ('staff', 'المعلمون ومرشد الصف', Icons.groups_outlined),
      ('seats', 'خارطة الجلوس', Icons.grid_view),
      ('history', 'سجل التعديلات', Icons.history),
      ('backup', 'تنزيل نسخة احتياطية', Icons.save_alt),
      ('restore', 'استعادة نسخة احتياطية', Icons.file_open_outlined),
      ('trash', 'المحذوفات', Icons.delete_outline),
      (
        'night',
        night ? 'الوضع النهاري' : 'الوضع الليلي',
        night ? Icons.sunny : Icons.dark_mode_outlined
      )
    ]);
    if (!mounted) return;
    try {
      switch (result) {
        case 'exam':
          await openExamFile();
        case 'staff':
          await staff();
        case 'identity':
          await identity();
        case 'seats':
          await openSeats();
        case 'trash':
          await showTrash();
        case 'night':
          await change(() => draft['night'] = !night);
        case 'backup':
          await backupNow();
        case 'restore':
          if (await confirm('استبدال بيانات المدرسة بالنسخة المحفوظة؟'))
            await widget.onRestore?.call();
        case 'history':
          final previous = await widget.revisions?.call() ?? [];
          if (!mounted) return;
          if (previous.length < 2) {
            notify('لا توجد تعديلات سابقة بعد');
            return;
          }
          final rev = await menu<int>('سجل التعديلات', [
            for (final stamp in previous.skip(1))
              (
                stamp,
                ar(DateTime.fromMillisecondsSinceEpoch(stamp)
                    .toString()
                    .split('.')
                    .first),
                Icons.restore
              )
          ]);
          if (rev != null &&
              mounted &&
              await confirm('استعادة بيانات هذه اللحظة؟'))
            await widget.restoreRevision?.call(rev);
      }
    } catch (_) {
      if (mounted) notify('تعذّر إكمال العملية. تحقّق من الملف.');
    }
  }

  Widget search(String initial, String hint, ValueChanged<String> onChanged) =>
      TextFormField(
          initialValue: initial,
          onChanged: onChanged,
          style: const TextStyle(color: _ink, fontSize: 13),
          decoration: InputDecoration(
              hintText: hint,
              filled: true,
              fillColor: Colors.white,
              prefixIcon: const Icon(Icons.search, size: 21)));
  Widget topBar() {
    final l = current;
    final narrow = MediaQuery.sizeOf(context).width < 370;
    Widget topIcon(IconData icon, String name, VoidCallback action) =>
        SizedBox(width:narrow?34:40,height:42,child:IconButton(
            onPressed: action,
            tooltip: name,
            padding: EdgeInsets.zero,
            iconSize: 21,
            color: Colors.white,
            constraints:
                BoxConstraints.tightFor(width: narrow ? 34 : 40, height: 42),
            icon: Icon(icon)));
    return Container(
        decoration: BoxDecoration(
            color: _brand,
            borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(tab == 0 ? 24 : 0))),
        padding: const EdgeInsets.fromLTRB(11, 7, 11, 8),
        child: SafeArea(
            bottom: false,
            child: Column(children: [
              Row(children: [
                Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                        color: _orange,
                        borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.grid_on_rounded,
                        color: _brand, size: 23)),
                _space,
                Expanded(
                    child: label('قوائمي',
                        size: narrow ? 17 : 21, color: Colors.white, lines: 1)),
                topIcon(Icons.search, 'بحث في القوائم', () {
                  query = '';
                  filter = 'الكل';
                  switchTab(1);
                }),
                if (!narrow)
                  topIcon(
                      night
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      'تغيير المظهر',
                      () => change(() => draft['night'] = !night)),
                topIcon(Icons.settings_outlined, 'الإعدادات', settings),
                const SizedBox(width: 6),
                SizedBox(width:narrow?98:116,child:FittedBox(fit:BoxFit.scaleDown,child:cmd('إضافة قائمة', Icons.add, () => editList(), color: _orange))),
              ]),
              if (tab == 0 && l != null) ...[
                const Divider(color: Colors.white12, height: 23),
                Row(children: [
                  subject(l),
                  _space,
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        label(l.title, color: Colors.white, size: 18),
                        label('الصف $grade',
                            color: Colors.white70, bold: false, size: 12)
                      ])),
                  const Icon(Icons.people_outline, color: _orange, size: 20),
                  _space,
                  label(
                      '${ar(pupils.where((p) => (p['name'] ?? '') != '').length)} تلميذًا',
                      color: Colors.white,
                      size: 12)
                ]),
                _gap,
                pair(
                    cmd('متابعة التحرير', Icons.edit_outlined,
                        () => switchTab(2), color: _orange),
                    cmd('مركز الطباعة', Icons.print_outlined, printCenter,
                        color: _brand)),
              ]
            ])));
  }

  Widget navBar() => SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 6, 12, 12),
      child: Center(
          heightFactor: 1,
          child: Container(
              constraints: const BoxConstraints(maxWidth: 670),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                  color: _brand,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x2910282c),
                        blurRadius: 16,
                        offset: Offset(0, 5))
                  ]),
              child: Row(children: [
                for (final (i, item) in _tabs.indexed)
                  Expanded(
                      child: Semantics(
                          selected: tab == i,
                          button: true,
                          child: InkWell(
                              key: ValueKey('nav-$i'),
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => switchTab(i),
                              child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 6),
                                  decoration: BoxDecoration(
                                      color: tab == i ? Colors.white10 : null,
                                      borderRadius: BorderRadius.circular(17)),
                                  child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(item.$2,
                                            color: tab == i
                                                ? _orange
                                                : Colors.white,
                                            size: 22),
                                        FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: label(item.$1,
                                                size: 11,
                                                color: tab == i
                                                    ? _orange
                                                    : Colors.white,
                                                lines: 1))
                                      ])))))
              ]))));

  Widget scrollPage(List<Widget> children) => ListView(
      key: PageStorageKey('page-$tab'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      children: children);
  Widget nativeScaffold() {
    final busy = progress != null;
    return PopScope(
        canPop: false,
        onPopInvokedWithResult: (popped, _) async {
          if (popped || progress != null) return;
          if (tab != 0) {
            switchTab(0);
            return;
          }
          await widget.waitForSave?.call();
          if (mounted && _savingFailed && !await confirm('لم تُحفظ التغييرات. هل تريد الخروج رغم ذلك؟'))return;
          if (mounted) SystemNavigator.pop();
        },
        child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light.copyWith(
                statusBarColor: _brand,
                systemNavigationBarColor: background,
                systemNavigationBarIconBrightness:
                    night ? Brightness.light : Brightness.dark),
            child: Theme(
                data: _approvedTheme,
                child: Scaffold(
                    backgroundColor: background,
                    resizeToAvoidBottomInset: true,
                    bottomNavigationBar:
                        MediaQuery.viewInsetsOf(context).bottom > 0
                            ? null
                            : IgnorePointer(ignoring: busy, child: navBar()),
                    body: Stack(children: [
                      Column(children: [
                        if (tab != 0) topBar(),
                        Expanded(
                            child: SafeArea(
                                top: false,
                                bottom: false,
                                child: Center(
                                    child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                            maxWidth: 1050),
                                        child: switch (tab) {
                                          1 => libraryPage(),
                                          2 => editorPage(),
                                          3 => galleryPage(),
                                          4 => rosterPage(),
                                          _ => homePage(),
                                        }))))
                      ]),
                      if (busy)
                        Positioned.fill(
                            child: ColoredBox(
                                color: Colors.black45,
                                child: Center(
                                    child: Card(
                                        child: Padding(
                                            padding: const EdgeInsets.all(24),
                                            child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const CircularProgressIndicator(),
                                                  _gap,
                                                  ValueListenableBuilder<
                                                          String>(
                                                      valueListenable:
                                                          progressText,
                                                      builder: (_, v, __) =>
                                                          Text(v))
                                                ]))))))
                    ])))));
  }

  Widget homePage() {
    final options = studioListsForGrade(lists, grade);
    final exam = draft['examFile'] as Map? ?? current?.data ?? {};
    return ListView(
        key: const PageStorageKey('home'),
        padding: EdgeInsets.zero,
        children: [
          topBar(),
          Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Expanded(child: label('مساحة العمل', size: 21)),
                      cmd('ملف الامتحان', Icons.folder_open, openExamFile)
                    ]),
                    label(
                        [exam['school'], exam['year']]
                            .where((s) => s != null && s != '')
                            .join(' · '),
                        size: 12,
                        bold: false),
                    _gap,
                    Row(children: [
                      Expanded(child: label('الصفوف الدراسية', size: 17)),
                      TextButton(
                          onPressed: () => switchTab(1),
                          child: label('كل القوائم  ←',
                              size: 12, color: night ? _orange : _green))
                    ]),
                    box(
                        Row(children: [
                          badge(Icons.school_outlined, gradeIndex),
                          _space,
                          Expanded(
                              child: label('الصف $grade الابتدائي', size: 15)),
                          const CircleAvatar(
                              radius: 18,
                              backgroundColor: _mint,
                              child: Icon(Icons.expand_more, color: _green))
                        ]), tap: () async {
                      final g = await gradePicker();
                      if (g != null && mounted) chooseGrade(g);
                    }),
                    _gap,
                    if (options.isEmpty) label('لا توجد قوائم في هذا الصف'),
                    for (final l in options)
                      Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: listRow(l)),
                    _gap,
                    Align(
                        child: cmd(
                            'تنزيل نسخة احتياطية', Icons.save_alt, backupNow)),
                  ]))
        ]);
  }

  Widget listRow(StudioList l, {bool library = false, int? drag}) {
    final selected = l.id == this.selected;
    return box(
        Row(children: [
          if (drag != null)
            ReorderableDragStartListener(
                index: drag,
                child: Icon(Icons.drag_indicator,
                    color: foreground.withValues(alpha: .45), size: 19)),
          subject(l),
          _space,
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                label(l.title, size: 14),
                label(
                    'الصف ${l.grade} · ${ar(l.rows.where((r) => (r['name'] ?? '') != '').length)} تلميذًا',
                    bold: false,
                    size: 11),
              ])),
          if (l.data['pinned'] == true)
            Icon(Icons.push_pin_outlined, size: 16, color: foreground),
          if (l.data['locked'] == true)
            Icon(Icons.lock_outline, size: 16, color: foreground),
          if (library)
            IconButton(
                onPressed: () => listOptions(l),
                icon: Icon(Icons.more_horiz, color: foreground))
          else
            Icon(selected ? Icons.check_circle : Icons.chevron_left,
                color: selected ? _green : foreground)
        ]),
        color: selected && !night ? const Color(0xffe5f3ee) : null,
        pad: 10,
        tap: () => l.data['status'] == null
            ? selectNative(l, edit: true)
            : listOptions(l));
  }

  List<RecordData> get inactive =>
      ((draft['inactive'] ??= <RecordData>[]) as List).cast<RecordData>();
  Future<void> listOptions(StudioList l) async {
    final locked = l.data['locked'] == true;
    final active = lists.contains(l);
    final result = await menu(l.title, [
      if (!active)
        ('restore', 'استعادة إلى القوائم', Icons.restore)
      else ...[
        ('open', 'فتح القائمة', Icons.edit_outlined),
        (
          'pin',
          l.data['pinned'] == true ? 'إلغاء التثبيت' : 'تثبيت القائمة',
          Icons.push_pin_outlined
        ),
        ('lock', locked ? 'فتح القفل' : 'قفل القائمة', Icons.lock_outline),
        ('copy', 'نسخ القائمة', Icons.copy_outlined),
        if (!locked) ...[
          ('edit', 'إعدادات القائمة', Icons.tune),
          ('hidden', 'إخفاء', Icons.visibility_off_outlined),
          ('archive', 'نقل إلى الأرشيف', Icons.archive_outlined),
          ('trash', 'نقل إلى المحذوفات', Icons.delete_outline)
        ]
      ]
    ]);
    if (!mounted || result == null) return;
    if (result == 'edit') {
      await editList(l);
      return;
    }
    if (result == 'open') {
      selectNative(l, edit: true);
      return;
    }
    if (result == 'trash') {
      await moveToTrash(l);
      return;
    }
    if ((result == 'archive' || result == 'hidden') && lists.length < 2) {
      notify('احتفظ بقائمة نشطة واحدة');
      return;
    }
    await change(() {
      switch (result) {
        case 'restore':
          inactive.remove(l.data);
          l.data.remove('status');
          lists.add(l);
          filter = 'الكل';
        case 'pin':
          l.data['pinned'] = l.data['pinned'] != true;
        case 'lock':
          l.data['locked'] = !locked;
        case 'copy':
          final copy = StudioList(jsonDecode(jsonEncode(l.data)) as RecordData);
          copy.data.addAll({
            'id': 'copy-${DateTime.now().microsecondsSinceEpoch}',
            'title': '${l.title} · نسخة',
            'locked': false
          });
          lists.insert(lists.indexOf(l) + 1, copy);
        case 'hidden':
        case 'archive':
          lists.remove(l);
          inactive.add(l.data..['status'] = result);
          if (selected == l.id) {
            final next = lists.first;
            selected = next.id;
            generalOnly = next.isPrimary;
            grade = next.grade;
          }
      }
    });
  }

  Widget libraryPage() {
    final archive = filter == 'الأرشيف' || filter == 'المخفية';
    final matches = archive
        ? inactive
            .where((m) =>
                m['status'] == (filter == 'الأرشيف' ? 'archive' : 'hidden'))
            .map(StudioList.new)
        : lists;
    final found = matches
        .where((l) =>
            (query.isEmpty
                ? l.grade == grade
                : norm('${l.title} ${l.grade} ${l.section}')
                    .contains(norm(query))) &&
            switch (filter) {
              'المواد' => !l.isPrimary,
              'العامة' => l.isPrimary,
              'المثبّتة' => l.data['pinned'] == true,
              _ => true
            })
        .toList();
    final shown = [
      ...found.where((l) => l.data['pinned'] == true),
      ...found.where((l) => l.data['pinned'] != true)
    ];
    final reorder = !archive && query.isEmpty && filter == 'الكل';
    return CustomScrollView(key: const PageStorageKey('library'), slivers: [
      SliverPadding(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 9),
          sliver: SliverToBoxAdapter(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                Row(children: [
                  Expanded(child: label('مكتبة القوائم', size: 21)),
                  label('${ar(shown.length)} قائمة')
                ]),
                _gap,
                pair(
                    cmd('مركز الطباعة', Icons.print_outlined, printCenter,
                        color: _brand),
                    cmd('إدارة الصف', Icons.tune, manageLists)),
                _gap,
                box(Column(children: [
                  search(query, 'ابحث باسم القائمة أو الصف',
                      (v) => updateView(() => query = v.trim())),
                  _gap,
                  pair(
                      cmd('الصف $grade', Icons.school_outlined, () async {
                        final g = await gradePicker();
                        if (mounted && g != null) chooseGrade(g);
                      }, color: _mint),
                      cmd(filter == 'الكل' ? 'كل القوائم' : filter,
                          Icons.filter_list, () async {
                        final v = await menu(
                            'تصفية القوائم',
                            [
                              for (final k in [
                                'الكل',
                                'المواد',
                                'العامة',
                                'المثبّتة',
                                'الأرشيف',
                                'المخفية',
                                'المحذوفات'
                              ])
                                (k, k, Icons.folder_outlined)
                            ],
                            active: filter);
                        if (!mounted || v == null) return;
                        if (v == 'المحذوفات') {
                          await showTrash();
                        } else {
                          updateView(() => filter = v);
                        }
                      }, color: _mint))
                ])),
                _gap,
                if (shown.isEmpty)
                  label('لا توجد قوائم مطابقة')
                else
                  label(reorder ? 'اسحب المقبض لترتيب القوائم' : 'نتائج البحث',
                      size: 12, bold: false),
              ]))),
      SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          sliver: SliverReorderableList(
              itemCount: shown.length,
              itemBuilder: (ctx, i) => Padding(
                  key: ValueKey(shown[i].id),
                  padding: const EdgeInsets.only(bottom: 9),
                  child: listRow(shown[i],
                      library: true, drag: reorder ? i : null)),
              onReorderItem: (from, to) {
                if (!reorder) return;
                if (shown[from].data['pinned'] != shown[to].data['pinned'] &&
                    (shown[from].data['pinned'] == true ||
                        shown[to].data['pinned'] == true)) return;
                final indices = shown.map(lists.indexOf).toList();
                shown.insert(to, shown.removeAt(from));
                change(() {
                  for (final (i, pos) in indices.indexed) {
                    lists[pos] = shown[i];
                  }
                });
              })),
    ]);
  }

  Future<void> printCenter() async {
    final group = studioListsForGrade(lists, grade);
    final chosen = {if (current != null) current!};
    final command = await studioDialog<String>(
        builder: (ctx) => StatefulBuilder(
            builder: (_, refresh) => _StudioDialog(
                    title: Text('مركز الطباعة · $grade'),
                    content: Column(children: [
                      CheckboxListTile(
                          title: const Text('جميع القوائم'),
                          value:
                              group.isNotEmpty && chosen.length == group.length,
                          onChanged: (v) => refresh(() {
                                chosen.clear();
                                if (v == true) chosen.addAll(group);
                              })),
                      for (final l in group)
                        CheckboxListTile(
                            title: Text(l.title),
                            subtitle: Text('${ar(l.copies)} نسخة'),
                            value: chosen.contains(l),
                            onChanged: (v) => refresh(() {
                                  if (v == true) {
                                    chosen.add(l);
                                  } else {
                                    chosen.remove(l);
                                  }
                                }))
                    ]),
                    actions: [
                      for (final item in [
                        ('settings', 'الإعدادات'),
                        ('preview', 'معاينة'),
                        ('download', 'تحميل'),
                        ('print', 'طباعة')
                      ])
                        TextButton(
                            onPressed: chosen.isEmpty
                                ? null
                                : () => Navigator.pop(ctx, item.$1),
                            child: Text(item.$2))
                    ])));
    if (!mounted || command == null) return;
    final targets = group.where(chosen.contains).toList();
    if (targets.isEmpty) return;
    await _catalog;
    if (!mounted) return;
    if (command == 'settings') {
      selectNative(targets.first);
      await switchTab(2);
      if (mounted) updateView(() => showTools = true);
      return;
    }
    if (command == 'print') {
      await printLists(targets);
      return;
    }
    final pages = targets.expand(pagesFor).toList();
    if (command == 'download') {
      await download(pages, 'قوائم الصف $grade');
    } else {
      preview(pages);
    }
  }

  Widget editorPage() {
    final l = current;
    if (l == null)
      return scrollPage([
        label('اختر قائمة'),
        cmd('تغيير القائمة', Icons.table_chart_outlined, () => pickList())
      ]);
    final pages = pagesFor(l);
    final i = pageIndex.clamp(0, pages.length - 1);
    final locked = l.data['locked'] == true;
    return scrollPage([
      Row(children: [
        Expanded(child: label(l.title, size: 18)),
        SizedBox(width:36,child:IconButton(
            tooltip: 'معاينة مكبّرة',
            onPressed: () => preview(pages),padding:EdgeInsets.zero,
            icon: Icon(Icons.fullscreen, color: foreground))),
        SizedBox(width:76,child:FittedBox(fit:BoxFit.scaleDown,child:cmd('طباعة', Icons.print_outlined, () => printLists([l]),color:_brand))),
        _space,
        SizedBox(width:81,child:FittedBox(fit:BoxFit.scaleDown,child:cmd('تحميل', Icons.download_outlined, () => download(pages, l.title),color:_orange))),
      ]),
      _gap,
      SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            cmd('تبديل القائمة', Icons.swap_horiz, () => pickList()),
            _space,
            cmd('تخصيص الورقة', Icons.tune,
                locked ? null : () => openListEditor(l)),
            _space,
            cmd('الأنماط', Icons.palette_outlined, () => switchTab(3)),
            _space,
            cmd('الطباعة والهوامش', Icons.settings_outlined,
                () => updateView(() => showTools = !showTools)),
          ])),
      _gap,
      if (showTools) ...[printSettings(l), _gap],
      if (locked)
        box(Row(children: [
          Expanded(child: label('القائمة مقفلة')),
          cmd('فتح القفل', Icons.lock_open,
              () => change(() => l.data['locked'] = false))
        ])),
      if (locked)
        compactPaper(l, pages[i])
      else
        RepaintBoundary(child: workbench(l, pages, i)),
      _gap,
      cmd('مركز الطباعة', Icons.print_outlined, printCenter),
    ]);
  }
}
