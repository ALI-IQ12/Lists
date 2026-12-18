part of 'approved_studio.dart';

// Work on a private plan until the teacher confirms the whole room.
class _SectorEditor extends StatefulWidget {
  const _SectorEditor(this.plan, this.principal);
  final SeatingPlan plan;
  final String principal;
  @override
  State<_SectorEditor> createState() => _SectorEditorState();
}

class _SectorEditorState extends State<_SectorEditor> {
  SeatingPlan get work => widget.plan;
  late String director = widget.principal;

  Future<void> editMembers([SeatingPage? editing]) async {
    final options = work.candidates(editing);
    final used = work.pages
        .where((p) => p.assigned && p != editing)
        .map((p) => p.sector)
        .toSet();
    var number = work.first;
    while (used.contains(number)) {
      number++;
    }
    final result = await Navigator.push<(int, Set<String>)>(
        context,
        MaterialPageRoute(
            builder: (_) => Theme(
                data: _approvedTheme,
                child: _SectorMembers(
                    options: options,
                    blocked: used,
                    number: editing?.sector ?? number,
                    selected: editing?.members.toSet() ?? {},
                    mixed: work.mixed))));
    if (result != null && mounted) {
      setState(() {
        if (!work.assign(result.$1, result.$2, replacing: editing)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('تحقّق من رقم القطاع والأسماء المختارة')));
        }
      });
    }
  }

  Future<void> limits([SeatingPage? page]) async {
    var n = page?.count ?? work.capacity;
    var sector = page?.sector ?? work.first;
    final form = GlobalKey<FormState>();
    Widget field(String label, int start, ValueChanged<int> set,
            {bool number = false}) =>
        TextFormField(
            key: ValueKey(number ? 'sector-number' : 'sector-capacity'),
            initialValue: ar(start),
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: label),
            validator: (value) {
              final v =
                  SeatingPlan.positive(int.tryParse(en(value?.trim() ?? '')));
              if (v == 0) return 'أدخل عددًا من ١ إلى ٩٩٩٩٩٩';
              if (number &&
                  page != null &&
                  work.pages.any((other) => other != page && other.sector == v))
                return 'هذا الرقم مستخدم لقطاع آخر';
              return null;
            },
            onSaved: (v) => set(int.parse(en(v!.trim()))));
    final saved = await _showStudioDialog<bool>(
        context,
        (dialog) => _StudioDialog(
                title: Text(page == null ? 'سعة القاعات' : 'تعديل القطاع'),
                content: Form(
                    key: form,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      field(
                          page == null
                              ? 'عدد التلاميذ في كل قاعة'
                              : 'عدد التلاميذ في هذا القطاع',
                          n,
                          (v) => n = v),
                      _gap,
                      field(
                          page == null ? 'بدء ترقيم القطاعات من' : 'رقم القطاع',
                          sector,
                          (v) => sector = v,
                          number: true),
                      _gap,
                      Text(
                          page == null
                              ? 'ينطبق على التوزيع التلقائي فقط. تبقى مجموعات الأسماء المخصّصة كما هي.'
                              : 'ينتقل العدد الزائد إلى القطاع التالي تلقائيًا.',
                          style: const TextStyle(fontSize: 12, color: _muted))
                    ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialog),
                      child: const Text('إلغاء')),
                  FilledButton(
                      key: const ValueKey('apply-capacity'),
                      onPressed: () {
                        if (form.currentState!.validate()) {
                          form.currentState!.save();
                          Navigator.pop(dialog, true);
                        }
                      },
                      child: const Text('تطبيق'))
                ]));
    if (saved != true || !mounted) return;
    setState(() {
      if (page != null) {
        work.setPage(page, count: n, sector: sector);
        return;
      }
      work.quota = n;
      work.first = sector;
      work.sheets.removeWhere(
          (key, _) => work.mixed ? key == 'mix' : key.startsWith('class'));
      work.build();
    });
  }

  Widget summary(SeatingPage p) {
    final counts = <int, int>{};
    for (final person in p.students) {
      counts.update(person.grade, (n) => n + 1, ifAbsent: () => 1);
    }
    return Card(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 10),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
            side: const BorderSide(color: _line)),
        child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                            color: p.assigned ? _mint : _cream,
                            borderRadius: BorderRadius.circular(12)),
                        child: Icon(
                            p.assigned
                                ? Icons.group_outlined
                                : Icons.auto_awesome_outlined,
                            color: _green,
                            size: 21)),
                    _space,
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text('قطاع رقم ${ar(p.sector)}',
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w800)),
                          Text(p.assigned ? 'أسماء مخصّصة' : 'توزيع تلقائي',
                              style:
                                  const TextStyle(color: _muted, fontSize: 11))
                        ])),
                    Text('${ar(p.count)} تلميذًا',
                        style: const TextStyle(
                            color: _green, fontWeight: FontWeight.bold))
                  ]),
                  _gap,
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final e in counts.entries)
                      Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                              color: _schoolTints[e.key],
                              borderRadius: BorderRadius.circular(10)),
                          child: Text('${grades[e.key]} · ${ar(e.value)}',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: gradeColors[e.key],
                                  fontWeight: FontWeight.bold)))
                  ]),
                  _gap,
                  Row(children: [
                    Expanded(
                        child: _studioButton(
                            'اختيار الأسماء', () => editMembers(p),
                            icon: Icons.person_add_alt_1_outlined,
                            key: ValueKey('members-${p.sector}'),
                            fill: _dark,
                            compact: true)),
                    _space,
                    Expanded(
                        child: p.assigned
                            ? _studioButton('إلغاء التخصيص',
                                () => setState(() => work.release(p)),
                                icon: Icons.undo, compact: true)
                            : _studioButton('العدد والرقم', () => limits(p),
                                icon: Icons.tune, compact: true))
                  ])
                ])));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          backgroundColor: _brand,
          foregroundColor: Colors.white,
          title: const Text('القاعات والقطاعات')),
      body: SafeArea(
          child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 650),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                            child: ListView(
                                padding: const EdgeInsets.all(14),
                                children: [
                              Text(
                                  'التلاميذ ${ar(work.total)}  ·  القطاعات ${ar(work.pages.length)}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16)),
                              _gap,
                              _studioButton(
                                  'سعة القاعة · ${ar(work.capacity)} تلميذًا',
                                  () => limits(),
                                  key: const ValueKey('room-size'),
                                  icon: Icons.meeting_room_outlined),
                              const SizedBox(height: 8),
                              _studioButton(
                                  'تخصيص قطاع بالأسماء',
                                  work.pages.any((p) => !p.assigned)
                                      ? () => editMembers()
                                      : null,
                                  key: const ValueKey('add-sector'),
                                  fill: _accent,
                                  icon: Icons.group_add_outlined),
                              _gap,
                              const Text(
                                  'اختر أسماء كل قطاع، وسنوزّع الباقين تلقائيًا. لكل قطاع ورقة مستقلة.',
                                  style:
                                      TextStyle(fontSize: 12, color: _muted)),
                              _gap,
                              for (final p in work.pages) summary(p),
                              _gap,
                              TextFormField(
                                  initialValue: director,
                                  decoration: const InputDecoration(
                                      labelText: 'اسم مدير المدرسة'),
                                  onChanged: (v) => director = v.trim())
                            ])),
                        Padding(
                            padding: const EdgeInsets.all(12),
                            child: _studioButton('حفظ التوزيع',
                                () => Navigator.pop(context, director),
                                icon: Icons.check,
                                key: const ValueKey('save-sectors'),
                                fill: _dark))
                      ])))));
}

class _SectorMembers extends StatefulWidget {
  const _SectorMembers(
      {required this.options,
      required this.blocked,
      required this.number,
      required this.selected,
      required this.mixed});
  final Map<String, Seat> options;
  final Set<int> blocked;
  final int number;
  final Set<String> selected;
  final bool mixed;
  @override
  State<_SectorMembers> createState() => _SectorMembersState();
}

class _SectorMembersState extends State<_SectorMembers> {
  late int sector = widget.number;
  late final picked = Set.of(widget.selected);
  late int filter = picked.isNotEmpty && !widget.mixed
      ? widget.options[picked.first]!.grade
      : -1;
  String query = '';
  int? get onlyGrade => widget.mixed || picked.isEmpty
      ? null
      : widget.options[picked.first]!.grade;
  bool get valid => sector > 0 && !widget.blocked.contains(sector);
  @override
  Widget build(BuildContext context) {
    final shown = widget.options.entries
        .where((e) =>
            (filter < 0 || filter == e.value.grade) &&
            norm(e.value.name).contains(norm(query)))
        .toList();
    final gset = widget.options.values.map((p) => p.grade).toSet();
    return Scaffold(
        appBar: AppBar(
            title: const Text('اختيار أسماء القطاع'),
            backgroundColor: _brand,
            foregroundColor: Colors.white),
        body: SafeArea(
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 650),
                    child: CustomScrollView(slivers: [
                      SliverPadding(
                          padding: const EdgeInsets.fromLTRB(14, 16, 14, 6),
                          sliver: SliverToBoxAdapter(
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                TextFormField(
                                    key: const ValueKey('custom-number'),
                                    initialValue: ar(sector),
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                        labelText: 'رقم القطاع',
                                        errorText: valid
                                            ? null
                                            : sector == 0
                                                ? 'أدخل رقمًا موجبًا'
                                                : 'رقم القطاع محجوز لمجموعة أخرى'),
                                    onChanged: (s) => setState(() => sector =
                                        SeatingPlan.positive(
                                            int.tryParse(en(s.trim()))))),
                                _gap,
                                TextField(
                                    decoration: const InputDecoration(
                                        labelText: 'ابحث بالاسم',
                                        prefixIcon: Icon(Icons.search)),
                                    onChanged: (s) =>
                                        setState(() => query = s.trim())),
                                _gap,
                                Wrap(spacing: 6, runSpacing: 6, children: [
                                  for (final g in [-1, ...gset])
                                    _studioButton(
                                        g < 0
                                            ? 'الكل'
                                            : '${grades[g]} · ${ar(picked.where((k) => widget.options[k]!.grade == g).length)}',
                                        () => setState(() => filter = g),
                                        selected: filter == g,
                                        compact: true)
                                ]),
                                const SizedBox(height: 8),
                                Text(
                                    widget.mixed
                                        ? 'تظهر الأسماء المتاحة فقط. لن يتكرّر أي تلميذ في قطاع آخر.'
                                        : 'اختر من صف واحد أو فعّل دمج الصفوف في الخارطة.',
                                    style: const TextStyle(
                                        color: _muted, fontSize: 12)),
                                _gap,
                                Row(children: [
                                  Expanded(
                                      child: TextField(
                                          key: ValueKey('take-$filter-$query'),
                                          keyboardType: TextInputType.number,
                                          decoration: const InputDecoration(
                                              labelText: 'أول عدد من النتائج'),
                                          onChanged: (value) {
                                            final n =
                                                int.tryParse(en(value.trim()));
                                            if (n == null || n < 0) return;
                                            setState(() {
                                              picked.removeAll(
                                                  shown.map((e) => e.key));
                                              for (final e in shown.take(n)) {
                                                if (onlyGrade == null ||
                                                    onlyGrade == e.value.grade)
                                                  picked.add(e.key);
                                              }
                                            });
                                          })),
                                  TextButton(
                                      onPressed: () => setState(() {
                                            for (final e in shown) {
                                              if (onlyGrade == null ||
                                                  onlyGrade == e.value.grade)
                                                picked.add(e.key);
                                            }
                                          }),
                                      child: const Text('الكل')),
                                  TextButton(
                                      onPressed: () => setState(() => picked
                                          .removeAll(shown.map((e) => e.key))),
                                      child: const Text('مسح'))
                                ]),
                                if (shown.isEmpty)
                                  const Padding(
                                      padding: EdgeInsets.all(20),
                                      child: Text('لا توجد أسماء مطابقة',
                                          textAlign: TextAlign.center))
                              ]))),
                      SliverList.builder(
                          itemCount: shown.length,
                          itemBuilder: (_, i) {
                            final e = shown[i], g = e.value.grade;
                            final on = picked.contains(e.key);
                            return CheckboxListTile(
                                key: ValueKey('member-${e.key}'),
                                value: on,
                                selected: on,
                                selectedTileColor: _mint,
                                title: Text(e.value.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14)),
                                subtitle: Text('الصف ${grades[g]}',
                                    style: TextStyle(
                                        color: gradeColors[g], fontSize: 12)),
                                onChanged: onlyGrade != null && onlyGrade != g
                                    ? null
                                    : (checked) => setState(() {
                                          if (checked == true) {
                                            picked.add(e.key);
                                          } else {
                                            picked.remove(e.key);
                                          }
                                        }));
                          })
                    ])))),
        bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
                padding: const EdgeInsets.all(12),
                child: _studioButton(
                    'تأكيد المجموعة · ${ar(picked.length)} تلميذًا',
                    picked.isEmpty || !valid
                        ? null
                        : () => Navigator.pop(context, (sector, picked)),
                    key: const ValueKey('confirm-sector'),
                    icon: Icons.check,
                    fill: _dark))));
  }
}
