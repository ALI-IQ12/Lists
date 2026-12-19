part of 'approved_studio.dart';

const _brand = _dark;
const _orange = _accent;
const _mint = Color(0xffe5f4ee);
const _green = Color(0xff087766);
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
  Color get surface => night ? const Color(0xff192f39) : Colors.white;
  Color get background =>
      night ? const Color(0xff0e2129) : const Color(0xfff1f6f5);
  Widget label(String value,
          {double size = 13, Color? color, bool bold = true, int lines = 2}) =>
      Text(value,
          maxLines: lines,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontFamily: 'Cairo',
              fontFamilyFallback: const [paperFontFamily, 'Roboto'],
              fontSize: size,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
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
          {Color? color, bool? active}) =>
      _studioButton(text, onTap,
          icon: icon, fill: color, selected: active, darkSurface: night);

  Widget pair(Widget first, Widget second) =>
      Row(children: [Expanded(child: first), _space, Expanded(child: second)]);
  Widget badge(IconData icon, int index, {double size = 40}) {
    final tone = _schoolInk[index % 6];
    return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
            color: _schoolTints[index % 6],
            borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, size: size * .55, color: tone));
  }

  Widget subject(StudioList l, {double size = 40}) {
    final name = l.title;
    final idx = ['إسلام', 'عرب', 'إنج', 'رياض', 'علوم', 'اجتم']
        .indexWhere(name.contains);
    final i = idx < 0 ? l.title.length % 6 : idx;
    return badge(l.isPrimary ? Icons.assessment_outlined : _icons[i],
        l.isPrimary ? 1 : const [1, 0, 2, 3, 5, 2][i],
        size: size);
  }

  Future<T?> menu<T>(String title, List<(T, String, IconData)> rows,
          {T? active}) =>
      showDialog<T>(
          context: context,
          barrierColor: _brand.withValues(alpha: .48),
          builder: (ctx) {
            var needle = '';
            return StatefulBuilder(builder: (_, refresh) {
              final matches =
                  rows.where((r) => norm(r.$2).contains(norm(needle))).toList();
              final phone = MediaQuery.sizeOf(ctx).width <= 780;
              return Dialog(
                  alignment: phone ? Alignment.bottomCenter : Alignment.center,
                  insetPadding: phone
                      ? const EdgeInsets.only(top: 12)
                      : const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 20),
                  constraints: BoxConstraints(
                      maxWidth: phone ? double.infinity : 460,
                      maxHeight: MediaQuery.sizeOf(ctx).height * .92),
                  backgroundColor: surface,
                  surfaceTintColor: Colors.transparent,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                      borderRadius: phone
                          ? const BorderRadius.vertical(
                              top: Radius.circular(20))
                          : BorderRadius.circular(20)),
                  child: Theme(
                      data: _approvedTheme,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Container(
                            color: surface,
                            padding: const EdgeInsetsDirectional.fromSTEB(
                                16, 6, 6, 6),
                            child: Row(children: [
                              badge(Icons.list_alt_rounded, 1, size: 38),
                              const SizedBox(width: 10),
                              Expanded(
                                  child: label(title,
                                      color: foreground, size: 16)),
                              IconButton(
                                  tooltip: 'إغلاق',
                                  onPressed: () => Navigator.pop(ctx),
                                  icon: Icon(Icons.close, color: foreground))
                            ])),
                        Divider(height: 1, color: homeLine),
                        if (rows.length > 12)
                          Padding(
                              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                              child: search(
                                  needle,
                                  title == 'عناصر الورقة'
                                      ? 'ابحث في الخيارات'
                                      : 'بحث',
                                  (v) => refresh(() => needle = v))),
                        Flexible(
                            child: ListView.separated(
                                padding: const EdgeInsets.all(10),
                                shrinkWrap: true,
                                itemCount: matches.length,
                                separatorBuilder: (_, index) => Divider(
                                    height: 4,
                                    color: night ? Colors.white12 : _line),
                                itemBuilder: (_, i) {
                                  final row = matches[i],
                                      chosen = row.$1 == active;
                                  return Material(
                                      color: chosen
                                          ? (night
                                              ? const Color(0xff254b50)
                                              : _mint)
                                          : surface,
                                      borderRadius: BorderRadius.circular(12),
                                      child: ListTile(
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12)),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 9),
                                          leading: badge(
                                              row.$3, rows.indexOf(row),
                                              size: 36),
                                          title: label(row.$2, size: 14),
                                          trailing: Icon(
                                              chosen
                                                  ? Icons.check_circle
                                                  : Icons.chevron_left,
                                              color: chosen
                                                  ? (night ? _orange : _green)
                                                  : foreground.withValues(
                                                      alpha: .45),
                                              size: 20),
                                          onTap: () =>
                                              Navigator.pop(ctx, row.$1)));
                                })),
                        if (matches.isEmpty)
                          Padding(
                              padding: const EdgeInsets.all(20),
                              child: label('لا توجد نتائج')),
                      ])));
            });
          });

  Widget selector(String title, IconData icon, List<String> choices,
          String active, ValueChanged<String> choose) =>
      homeMenu<String>(
          icon == Icons.school_outlined ? 'library-grades' : 'library-filter',
          title,
          choices,
          active,
          (v) => v, (v) {
        final i = choices.indexOf(v);
        return badge(
            icon == Icons.school_outlined ? _schoolIcons[i % 6] : icon, i,
            size: 31);
      }, choose);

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
      'تحديد الصف الدراسي',
      [
        for (final (i, g) in grades.indexed) (g, 'الصف $g الابتدائي', _icons[i])
      ],
      active: value ?? grade);

  Future<void> viewWholeGrade() async {
    if (tab != 2) await switchTab(2);
    if (!mounted || tab != 2 || current == null) return;
    updateView(() {
      resetEditor();
      pageIndex = 0;
      allGrade = true;
    });
  }

  Future<void> pickList({bool edit = false}) async {
    final batch = tab == 2 && current != null;
    final result = await menu<String>(
        batch ? 'المادة أو القائمة' : 'تغيير القائمة',
        [
          if (batch)
            (
              _ApprovedStudioState._allChoice,
              'جميع القوائم',
              Icons.library_books_outlined
            ),
          for (final l in lists.where((l) => !batch || l.grade == grade))
            (
              l.id,
              batch ? listName(l) : 'الصف ${l.grade} · ${l.title}',
              Icons.table_chart_outlined
            )
        ],
        active: allGrade ? _ApprovedStudioState._allChoice : current?.id);
    if (result == null || !mounted) return;
    if (result == _ApprovedStudioState._allChoice) {
      await viewWholeGrade();
      return;
    }
    final target = lists.where((l) => l.id == result).firstOrNull;
    if (target != null) selectNative(target, edit: edit);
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
      ('roster', 'سجل التلاميذ', Icons.people_outline),
      ('print', 'مركز الطباعة', Icons.print_outlined),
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
        case 'roster':
          await switchTab(4);
        case 'print':
          await printCenter();
        case 'history':
          await revisionHistory();
      }
    } catch (_) {
      if (mounted) notify('تعذّر إكمال العملية. تحقّق من الملف.');
    }
  }

  Future<void> revisionHistory() async {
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
    if (rev != null && mounted && await confirm('استعادة بيانات هذه اللحظة؟'))
      await widget.restoreRevision?.call(rev);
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
  bool get desktop => MediaQuery.sizeOf(context).width >= 980;
  Widget topBar() {
    final narrow = MediaQuery.sizeOf(context).width < 366;
    Widget topIcon(IconData icon, String name, VoidCallback action) => SizedBox(
        width: narrow ? 30 : 33,
        height: 42,
        child: IconButton(
            onPressed: action,
            tooltip: name,
            padding: EdgeInsets.zero,
            iconSize: 19,
            color: Colors.white,
            constraints:
                BoxConstraints.tightFor(width: narrow ? 30 : 33, height: 42),
            icon: Icon(icon)));
    return Container(
        decoration: BoxDecoration(
            color: _brand,
            borderRadius: BorderRadius.vertical(bottom: Radius.zero)),
        padding: EdgeInsets.fromLTRB(narrow ? 8 : 15, 9, narrow ? 8 : 15, 10),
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
                if (desktop) ...[
                  for (final (i, item) in _tabs.indexed)
                    Expanded(
                        flex: 1,
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: TextButton.icon(
                                key: ValueKey('nav-$i'),
                                onPressed: () => switchTab(i),
                                style: TextButton.styleFrom(
                                    foregroundColor:
                                        tab == i ? _orange : Colors.white,
                                    backgroundColor:
                                        tab == i ? Colors.white10 : null),
                                icon: Icon(item.$2, size: 18),
                                label: Text(item.$1,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13))))),
                  const Spacer()
                ],
                topIcon(Icons.search, 'بحث في القوائم', () {
                  openLibrary();
                }),
                if (MediaQuery.sizeOf(context).width >= 320)
                  topIcon(
                      night
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      'تغيير المظهر',
                      () => change(() => draft['night'] = !night)),
                topIcon(Icons.settings_outlined, 'الإعدادات', settings),
                const SizedBox(width: 6),
                SizedBox(
                    width: narrow ? 98 : 116,
                    child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: cmd('إضافة قائمة', Icons.add, () => editList(),
                            color: _orange))),
              ]),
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
                                      color: tab == i
                                          ? const Color(0x17ffffff)
                                          : null,
                                      border:
                                          Border.all(color: Colors.transparent),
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
    final focused = tab == 2 && focusMode;
    return PopScope(
        canPop: false,
        onPopInvokedWithResult: (popped, _) async {
          if (popped || progress != null) return;
          if (focused) {
            updateView(() => focusMode = false);
            return;
          }
          if (tab != 0) {
            switchTab(0);
            return;
          }
          await widget.waitForSave?.call();
          if (mounted &&
              _savingFailed &&
              !await confirm('لم تُحفظ التغييرات. هل تريد الخروج رغم ذلك؟'))
            return;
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
                    bottomNavigationBar: desktop ||
                            focused ||
                            MediaQuery.viewInsetsOf(context).bottom > 0
                        ? null
                        : IgnorePointer(ignoring: busy, child: navBar()),
                    body: Stack(children: [
                      Column(children: [
                        if (!focused) topBar(),
                        Expanded(
                            child: SafeArea(
                                top: focused,
                                bottom: false,
                                child: Center(
                                    child: ConstrainedBox(
                                        constraints: BoxConstraints(
                                            maxWidth: tab == 2 ? 1560 : 1120),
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
                    '${allLibraryGrades || query.isNotEmpty ? "الصف ${l.grade} · " : ""}${ar(l.rows.where((r) => (r['name'] ?? '') != '').length)} تلميذًا · ${(l.requestedPages ?? 1) == 1 ? 'ورقة واحدة' : '${ar(l.requestedPages)} أوراق'}',
                    color: night ? Colors.white70 : _muted,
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
                color: selected ? (night ? _orange : _green) : foreground)
        ]),
        color: !library && selected ? tinted : null,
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
        ('copy', 'إنشاء نسخة مطابقة', Icons.copy_outlined),
        ('style', 'نسخ التصميم فقط', Icons.format_paint_outlined),
        ('names', 'نسخ الأسماء فقط', Icons.people_outline),
        if (!locked) ...[
          ('rename', 'تغيير الاسم', Icons.edit_outlined),
          ('move', 'نقل إلى صف آخر', Icons.swap_horiz),
          ('edit', 'إعدادات القائمة', Icons.tune),
          ('hidden', 'إخفاء', Icons.visibility_off_outlined),
          ('archive', 'نقل إلى الأرشيف', Icons.archive_outlined),
          ('advanced', 'خيارات متقدمة', Icons.more_horiz)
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
    if (result == 'style') {
      await copyStyle(l);
      return;
    }
    if (result == 'names' || result == 'move') {
      await transferList(l, result == 'names');
      return;
    }
    if (result == 'rename') {
      final title = await askText('اسم القائمة', l.title, required: true);
      if (mounted && title != null) await change(() => l.data['title'] = title);
      return;
    }
    if (result == 'advanced') {
      final choice = await menu('خيارات متقدمة',
          [('trash', 'نقل إلى المحذوفات', Icons.delete_outline)]);
      if (mounted && choice == 'trash') await moveToTrash(l);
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

  Future<void> transferList(StudioList l, bool namesOnly) async {
    final target =
        await menu(namesOnly ? 'نسخ الأسماء إلى صف' : 'نقل القائمة إلى صف', [
      for (final g in grades)
        if (g != l.grade) (g, 'الصف $g', Icons.school_outlined)
    ]);
    if (target == null || !mounted) return;
    final group = registerFor(draft, lists, target);
    String name(RecordData item) => (item['name'] ?? '').toString().trim();
    if (namesOnly) {
      final seen = group.map(name).map(norm).toSet();
      final add = [
        for (final row in l.rows)
          if (name(row).isNotEmpty && seen.add(norm(name(row))))
            <String, dynamic>{'name': name(row), 'code': ''}
      ];
      if (add.isEmpty) {
        notify('لا توجد أسماء جديدة لنسخها');
        return;
      }
      if (!await confirm(
              'إضافة ${ar(add.length)} أسماء إلى الصف $target دون درجات أو أرقام قيد؟') ||
          !mounted) return;
      await change(() => applyRegister(draft, lists, target, [
            ...group,
            ...add
          ], [
            ...List<int>.generate(group.length, (i) => i),
            ...List<int?>.filled(add.length, null)
          ]));
      return;
    }
    if (l.data['locked'] == true) return;
    if (!await confirm(
            'سترتبط القائمة بأسماء الصف $target. ستُنقل درجات الأسماء المتطابقة غير المكررة فقط. ستُحفظ نسخة من القائمة الأصلية في الأرشيف. هل تريد المتابعة؟') ||
        !mounted) return;
    await change(() {
      final backup = jsonDecode(jsonEncode(l.data)) as RecordData;
      backup
        ..['id'] = _newColumnKey()
        ..['status'] = 'archive';
      inactive.add(backup);
      final source = <String, RecordData?>{};
      for (final row in l.rows) {
        if (name(row).isNotEmpty)
          source[name(row)] = source.containsKey(name(row)) ? null : row;
      }
      final counts = <String, int>{};
      for (final row in group) {
        counts.update(name(row), (v) => v + 1, ifAbsent: () => 1);
      }
      final next = [
        for (final row in group)
          <String, dynamic>{
            ...row,
            if (counts[name(row)] == 1 && source[name(row)]?['values'] != null)
              'values': source[name(row)]!['values']
          }
      ];
      while (next.length < math.max(1, l.rows.length)) {
        next.add(<String, dynamic>{});
      }
      l.data
        ..addAll({
          'grade': '$target الابتدائي',
          'students': next,
          'teacher': teacherFor(target, l.title),
          'advisor': advisorFor(target),
          'pages': 'auto'
        })
        ..remove('detached')
        ..remove('merges')
        ..remove('continuationCells')
        ..remove('heights');
      (l.data['layout'] as Map?)
        ?..remove('row')
        ..remove('cells');
      lists.remove(l);
      lists.add(l);
      grade = target;
      selected = l.id;
      generalOnly = l.isPrimary;
      pageIndex = 0;
    });
  }

  Widget countBadge(String text) => Container(
      decoration:
          BoxDecoration(color: _mint, borderRadius: BorderRadius.circular(10)),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: label(text, size: 12, color: _green));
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
                ? allLibraryGrades || l.grade == grade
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
    final reorder =
        !allLibraryGrades && !archive && query.isEmpty && filter == 'الكل';
    return CustomScrollView(
        key: PageStorageKey(
            'library-${allLibraryGrades ? 'all' : grade}-$filter'),
        slivers: [
          SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 9),
              sliver: SliverToBoxAdapter(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                    Row(children: [
                      Expanded(child: label('مكتبة القوائم', size: 21)),
                      countBadge(
                          '${ar(shown.length)} ${shown.length >= 3 && shown.length <= 10 ? 'قوائم' : 'قائمة'}')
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
                          selector(
                              allLibraryGrades ? 'كل الصفوف' : 'الصف $grade',
                              Icons.school_outlined,
                              [for (final g in grades) 'الصف $g', 'كل الصفوف'],
                              allLibraryGrades ? 'كل الصفوف' : 'الصف $grade',
                              (value) {
                            if (value == 'كل الصفوف') {
                              updateView(() => allLibraryGrades = true);
                            } else {
                              chooseGrade(value.substring('الصف '.length));
                            }
                          }),
                          selector(
                              filter == 'الكل' ? 'كل القوائم' : filter,
                              Icons.grid_view_outlined,
                              const [
                                'كل القوائم',
                                'المواد',
                                'العامة',
                                'المثبّتة',
                                'الأرشيف',
                                'المخفية',
                                'المحذوفات'
                              ],
                              filter == 'الكل' ? 'كل القوائم' : filter, (v) {
                            if (v == 'المحذوفات') {
                              showTrash();
                            } else {
                              updateView(() =>
                                  filter = v == 'كل القوائم' ? 'الكل' : v);
                            }
                          }))
                    ])),
                    _gap,
                    if (shown.isEmpty)
                      label('لا توجد قوائم مطابقة')
                    else
                      Row(children: [
                        Expanded(
                            child: label(
                                query.isNotEmpty
                                    ? 'نتائج البحث'
                                    : allLibraryGrades
                                        ? 'كل الصفوف'
                                        : 'الصف $grade الابتدائي',
                                size: 14)),
                        if (reorder)
                          label('اسحب لترتيب القوائم',
                              size: 11,
                              bold: false,
                              color: night ? Colors.white70 : _muted)
                      ]),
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
                    if (shown[from].data['pinned'] !=
                            shown[to].data['pinned'] &&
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
    final amounts = <StudioList, int>{};
    var mode = 'color', selection = 'selected';
    int? copies;
    int amount(StudioList l) => amounts[l] ?? copies ?? l.copies;
    void scopeChanged(String v) {
      selection = v;
      group
        ..clear()
        ..addAll(v == 'school' || v == 'custom'
            ? lists
            : studioListsForGrade(lists, grade));
      if (v != 'custom') {
        chosen.clear();
        if (v == 'selected') {
          if (current != null) chosen.add(current!);
        } else {
          chosen.addAll(group);
        }
      }
    }

    if (allGrade) scopeChanged('grade');
    final command = await studioDialog<String>(
        builder: (ctx) => StatefulBuilder(
            builder: (dialog, refresh) => _StudioDialog(
                    title: Text('مركز الطباعة · $grade'),
                    content: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _options(
                              'القوائم المطلوبة',
                              {
                                'selected': 'القائمة الحالية',
                                'grade': 'جميع قوائم الصف',
                                'custom': 'قوائم محددة',
                                'school': 'جميع قوائم المدرسة'
                              },
                              selection,
                              (v) => refresh(() => scopeChanged(v))),
                          const SizedBox(height: 8),
                          Row(children: [
                            for (final (k, title) in [
                              ('color', 'ملوّن'),
                              ('economy', 'اقتصادي'),
                              ('mono', 'أبيض وأسود')
                            ])
                              Expanded(
                                  child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 2),
                                      child: action(
                                          title, () => refresh(() => mode = k),
                                          active: mode == k)))
                          ]),
                          const SizedBox(height: 6),
                          if (chosen.isNotEmpty)
                            action(
                                'تدقيق · ${ar(chosen.where((l) => issues(l).isNotEmpty).length)} قوائم تحتاج مراجعة',
                                () => reviewLists(chosen),
                                icon: Icons.checklist),
                          const SizedBox(height: 6),
                          const Text('عدد النسخ لكل قائمة محددة',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          Row(children: [
                            for (final (n, name) in [
                              (1, 'نسخة واحدة'),
                              (2, 'نسختان'),
                              (
                                3,
                                (copies ?? 0) > 2
                                    ? '${ar(copies)} نسخ'
                                    : 'عدد آخر'
                              )
                            ])
                              Expanded(
                                  child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 2),
                                      child: action(name, () async {
                                        final result = n == 3
                                            ? await askNumber(
                                                'نسخ كل قائمة',
                                                'عدد النسخ الكاملة',
                                                math.max(3, copies ?? 3),
                                                3,
                                                studioMaxCopies)
                                            : n;
                                        if (result != null && dialog.mounted)
                                          refresh(() {
                                            copies = result;
                                            amounts.clear();
                                          });
                                      },
                                          key: ValueKey('batch-copies-$n'),
                                          active: n == 3
                                              ? (copies ?? 0) > 2
                                              : copies == n)))
                          ]),
                          const SizedBox(height: 6),
                          action(
                              'حسب إعداد كل قائمة',
                              () => refresh(() {
                                    copies = null;
                                    amounts.clear();
                                  }),
                              active: copies == null,
                              icon: Icons.tune),
                          const Divider(height: 18),
                          CheckboxListTile(
                              title: const Text('جميع القوائم'),
                              value: group.isNotEmpty &&
                                  chosen.length == group.length,
                              onChanged: (v) => refresh(() {
                                    chosen.clear();
                                    if (v == true) chosen.addAll(group);
                                  })),
                          for (final (index, l) in group.indexed)
                            Row(key: ValueKey('print-${l.id}'), children: [
                              Expanded(
                                  child: CheckboxListTile(
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                      controlAffinity:
                                          ListTileControlAffinity.leading,
                                      title: Text(['custom', 'school']
                                              .contains(selection)
                                          ? '${l.grade} · ${l.title}'
                                          : l.title),
                                      value: chosen.contains(l),
                                      onChanged: (v) => refresh(() {
                                            if (v == true) {
                                              chosen.add(l);
                                            } else {
                                              chosen.remove(l);
                                            }
                                          }))),
                              TextButton(
                                  onPressed: () async {
                                    final v = await askNumber(
                                        l.title,
                                        'عدد النسخ',
                                        amount(l),
                                        1,
                                        studioMaxCopies);
                                    if (v != null && dialog.mounted)
                                      refresh(() => amounts[l] = v);
                                  },
                                  child: Text('${ar(amount(l))} نسخة')),
                              for (final dir in [-1, 1])
                                SizedBox(
                                    width: 28,
                                    child: IconButton(
                                        padding: EdgeInsets.zero,
                                        iconSize: 17,
                                        tooltip: dir < 0
                                            ? 'تقديم القائمة'
                                            : 'تأخير القائمة',
                                        icon: Icon(dir < 0
                                            ? Icons.arrow_upward
                                            : Icons.arrow_downward),
                                        onPressed: index + dir < 0 ||
                                                index + dir >= group.length
                                            ? null
                                            : () => refresh(() {
                                                  group.insert(index + dir,
                                                      group.removeAt(index));
                                                })))
                            ])
                        ]),
                    actions: [
                      Row(children: [
                        for (final item in [
                          ('settings', 'الهوامش'),
                          ('preview', 'معاينة'),
                          ('download', 'تحميل'),
                          ('print', 'طباعة')
                        ])
                          Expanded(
                              child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 2),
                                  child: action(
                                      item.$2,
                                      item.$1 == 'settings'
                                          ? editMargins
                                          : chosen.isEmpty
                                              ? null
                                              : () =>
                                                  Navigator.pop(ctx, item.$1),
                                      background: item.$1 == 'print'
                                          ? _dark
                                          : item.$1 == 'download'
                                              ? _accent
                                              : null)))
                      ])
                    ])));
    if (!mounted || command == null) return;
    final targets = [
      for (final l in group)
        if (chosen.contains(l)) forOutput(l, mode, amount(l))
    ];
    final title = targets.length == 1
        ? targets.first.title
        : targets.map((e) => e.grade).toSet().length == 1
            ? 'قوائم الصف ${targets.first.grade}'
            : 'قوائم المدرسة';
    if (targets.isEmpty) return;
    if (PaperDesignCatalog.all.isEmpty) await _catalog;
    if (!mounted) return;
    if (command == 'print') {
      await printLists(targets, title: title);
      return;
    }
    final pages = studioPrintPages(targets, size, orientation, margins);
    if (command == 'download') {
      await download(pages, title);
    } else {
      preview(pages);
    }
  }
}
