part of 'approved_studio.dart';

extension _NativeRoster on _ApprovedStudioState {
  Future<void> staff([String? currentGrade]) async {
    final g = currentGrade ?? await gradePicker();
    if (g == null || !mounted) return;
    final option = await menu('الصف $g الابتدائي', [
      ('subjects', 'معلمو مواد الصف', Icons.groups_outlined),
      ('advisor', 'مرشد الصف', Icons.badge_outlined)
    ]);
    if (!mounted) return;
    if (option == 'subjects') await assignTeachers(g);
    if (option == 'advisor') await assignAdvisor(g);
  }

  Future<void> identity() async {
    final entry = await menu('هوية المدرسة', [
      ('exam', 'الاسم والمديرية والمدير', Icons.school_outlined),
      ('logo', 'تغيير الشعار', Icons.image_outlined),
      ('stamp', 'تغيير الختم', Icons.verified_outlined),
      ('teacherImage', 'صورة توقيع المعلم', Icons.draw_outlined),
      ('managerImage', 'صورة توقيع المدير', Icons.history_edu),
      for (final k in imageKeys)
        if (draft['schoolIdentity']?[k] != null)
          ('remove-$k', 'إزالة ${elementNames[k]}', Icons.delete_outline),
      ('clear', 'استعادة الشعار وإزالة الختم', Icons.restore)
    ]);
    if (!mounted || entry == null) return;
    if (entry == 'exam') {
      await openExamFile();
      return;
    }
    final art =
        Map<String, dynamic>.from(draft['schoolIdentity'] as Map? ?? {});
    if (entry == 'clear') {
      art.remove('stamp');
      art.remove('logo');
    } else if (entry.startsWith('remove-')) {
      art.remove(entry.substring(7));
    } else {
      try {
        final picked = await FilePicker.platform
            .pickFiles(type: FileType.image, withData: true);
        final bytes = picked?.files.single.bytes;
        if (bytes == null || !mounted) return;
        final codec = await ui.instantiateImageCodec(bytes,
            targetWidth: 1400, allowUpscaling: false);
        try {
          final frame = await codec.getNextFrame();
          try {
            final png =
                await frame.image.toByteData(format: ui.ImageByteFormat.png);
            if (png == null) return;
            art[entry] = base64Encode(Uint8List.sublistView(png));
          } finally {
            frame.image.dispose();
          }
        } finally {
          codec.dispose();
        }
      } catch (_) {
        if (mounted) notify('تعذّر فتح الصورة، اختر ملف PNG أو JPEG صالحًا');
        return;
      }
    }
    if (!mounted) return;
    if (await change(() => draft['schoolIdentity'] = art) && mounted) {
      await widget.reload?.call({
        ...draft,
        'lists': [for (final l in lists) l.data],
        'selected': selected,
        'grade': grade
      });
    }
  }

  Future<void> student([int? index]) async {
    final people = pupils;
    var name = index == null ? '' : people[index]['name'].toString();
    var code = index == null ? '' : (people[index]['code'] ?? '').toString();
    final choice = await studioDialog<String>(
        builder: (ctx) => _StudioDialog(
                title: Text(
                    index == null ? 'إضافة تلميذ' : 'تعديل بيانات التلميذ'),
                content: Column(children: [
                  TextFormField(
                      initialValue: name,
                      autofocus: true,
                      onChanged: (v) => name = v.trim(),
                      decoration:
                          const InputDecoration(labelText: 'اسم التلميذ')),
                  _gap,
                  TextFormField(
                      initialValue: code,
                      onChanged: (v) => code = v.trim(),
                      decoration:
                          const InputDecoration(labelText: 'رقم القيد')),
                ]),
                actions: [
                  if (index != null)
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, 'remove'),
                        child: const Text('حذف')),
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('إلغاء')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, 'save'),
                      child: const Text('حفظ'))
                ]));
    if (!mounted || choice == null) return;
    final from = <int?>[for (int i = 0; i < people.length; i++) i];
    final next = [...people];
    if (choice == 'remove') {
      if (!await confirm('حذف التلميذ ودرجاته من قوائم الصف المرتبطة؟') ||
          !mounted) return;
      next.removeAt(index!);
      from.removeAt(index);
    } else {
      if (name.isEmpty) {
        notify('أدخل اسم التلميذ');
        return;
      }
      if (code.isNotEmpty &&
          people.indexed.any(
              (e) => e.$1 != index && en(e.$2['code'] ?? '') == en(code))) {
        notify('رقم القيد مستخدم');
        return;
      }
      final person = <String, dynamic>{
        if (index != null) ...people[index],
        'name': name,
        'code': code
      };
      if (index != null) {
        next[index] = person;
      } else {
        next.add(person);
        from.add(null);
      }
    }
    await change(() => applyRegister(draft, lists, grade, next, from));
  }

  Future<void> pasteNames() async {
    var text = '';
    final saved = await studioDialog<bool>(
        builder: (ctx) => _StudioDialog(
                title: const Text('إدخال أسماء'),
                content: TextField(
                    onChanged: (v) => text = v,
                    minLines: 5,
                    maxLines: 12,
                    decoration: const InputDecoration(
                        hintText: 'اسم في كل سطر، ويمكن لصق عمودين من Excel')),
                actions: [
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('إضافة الأسماء'))
                ]));
    if (saved != true || !mounted) return;
    appendNames(grade, [
      for (final line in const LineSplitter().convert(text))
        if (line.trim().isNotEmpty)
          <String, dynamic>{
            'name': line.split('\t').first.trim(),
            'code': line.split('\t').elementAtOrNull(1)?.trim() ?? ''
          }
    ]);
  }

  void appendNames(String group, List<RecordData> entries) {
    final people = registerFor(draft, lists, group);
    final names = {for (final p in people) norm(p['name'] ?? '')};
    final codes = {
      for (final p in people)
        if ((p['code'] ?? '') != '') en(p['code'])
    };
    final next = [...people];
    for (final e in entries) {
      final name = norm(e['name'] ?? ''), code = en(e['code'] ?? '');
      if (name.isEmpty ||
          (code.isEmpty ? names.contains(name) : codes.contains(code)))
        continue;
      if (code.isNotEmpty) codes.add(code);
      names.add(name);
      next.add(e);
    }
    if (next.length == people.length) {
      notify('لا توجد أسماء جديدة');
      return;
    }
    change(() => applyRegister(draft, lists, group, next,
        [for (int i = 0; i < next.length; i++) i < people.length ? i : null]));
    notify('أضيف ${ar(next.length - people.length)} تلميذًا');
  }

  Future<void> sortNames() async {
    final direction = await menu('ترتيب الأسماء', [
      (1, 'أبجديًا', Icons.sort_by_alpha),
      (-1, 'أبجديًا بالعكس', Icons.sort),
      (2, 'حسب رقم القيد', Icons.numbers)
    ]);
    if (direction == null || !mounted) return;
    final people = pupils;
    final order = List<int>.generate(people.length, (i) => i)
      ..sort((a, b) {
        final p = people[a], q = people[b];
        final x = norm(p['name'] ?? ''), y = norm(q['name'] ?? '');
        if (x.isEmpty != y.isEmpty) return x.isEmpty ? 1 : -1;
        if (direction == 2)
          return (int.tryParse(en(p['code'] ?? '')) ?? 999999999)
              .compareTo(int.tryParse(en(q['code'] ?? '')) ?? 999999999);
        final result = x.compareTo(y);
        return result == 0 ? a.compareTo(b) : direction * result;
      });
    await change(() => applyRegister(
        draft, lists, grade, [for (final i in order) people[i]], order));
  }

  Widget rosterPage() {
    final roll = pupils;
    final found = [
      for (final (i, p) in roll.indexed)
        if ((p['name'] ?? '') != '' &&
            norm(en("${p['name']} ${p['code'] ?? ''}"))
                .contains(norm(en(studentQuery))))
          i
    ];
    final l = current;
    return ListView.builder(
        key: PageStorageKey('students-$grade'),
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 10),
        itemCount: found.length + 1,
        itemBuilder: (_, index) {
          if (index == 0)
            return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  label('سجل التلاميذ', size: 21),
                  label(
                      'تعديل الاسم هنا يحدّث جميع قوائم الصف ويحافظ على درجاته.',
                      size: 12,
                      bold: false,
                      color: night ? Colors.white70 : _muted),
                  _gap,
                  pair(
                      cmd('استيراد Excel', Icons.file_open_outlined,
                          l == null ? null : () => importNames(l)),
                      cmd('إضافة تلميذ', Icons.person_add_outlined,
                          () => student(),
                          color: _orange)),
                  _gap,
                  box(
                      Row(children: [
                        Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                                color: Colors.white10,
                                borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.grid_view,
                                color: _orange, size: 20)),
                        _space,
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              label('خارطة الجلوس',
                                  color: Colors.white, size: 15),
                              label('توزيع التلاميذ ودمج الصفوف',
                                  color: Colors.white70, size: 11, bold: false)
                            ])),
                        const Icon(Icons.chevron_left,
                            color: _orange,
                            textDirection: TextDirection.ltr,
                            size: 20)
                      ]),
                      color: _brand,
                      tap: openSeats,
                      pad: 12),
                  _gap,
                  box(Column(children: [
                    search(studentQuery, 'ابحث بالاسم أو رقم القيد',
                        (s) => updateView(() => studentQuery = s)),
                    _gap,
                    pair(
                        cmd('المعلمون والمرشد', Icons.groups_outlined, staff,
                            color: const Color(0xfff4f7f6)),
                        cmd('إدخال أسماء', Icons.edit_outlined, pasteNames,
                            color: const Color(0xfff4f7f6))),
                    _gap,
                    for (final row in [0, 1])
                      Row(children: [
                        for (final g in grades.skip(row * 3).take(3))
                          Expanded(
                              child: Padding(
                                  padding: const EdgeInsets.all(3),
                                  child: action('الصف $g', () => chooseGrade(g),
                                      active: g == grade)))
                      ]),
                    _gap,
                    Container(
                        decoration: BoxDecoration(
                            color: night
                                ? const Color(0xff254b50)
                                : const Color(0xfff4f7f6),
                            borderRadius: BorderRadius.circular(11)),
                        padding: const EdgeInsets.all(8),
                        child: Row(children: [
                          Expanded(
                              child: label(
                                  '${ar(found.length)} تلميذًا · ${ar(studioListsForGrade(lists, grade).length)} قوائم',
                                  size: 12)),
                          action('ترتيب الأسماء', sortNames, icon: Icons.sort)
                        ]))
                  ])),
                  _gap,
                  if (found.isEmpty) label('لا توجد أسماء مطابقة', bold: false),
                ]);
          final i = found[index - 1], p = roll[i];
          return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: box(
                  Row(children: [
                    CircleAvatar(
                        radius: 17,
                        backgroundColor: _mint,
                        child: label(ar(i + 1), color: _green, size: 12)),
                    _space,
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          label(p['name']),
                          if ((p['code'] ?? '') != '')
                            label('رقم القيد ${ar(p['code'])}',
                                size: 11, bold: false)
                        ])),
                    Icon(Icons.edit_outlined, size: 18, color: foreground)
                  ]),
                  tap: () => student(i)));
        });
  }
}
