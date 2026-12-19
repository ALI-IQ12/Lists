part of 'approved_studio.dart';

extension _NativeSeating on _ApprovedStudioState {
  Future<void> openSeats() async {
    final rolls = [for (final g in grades) registerFor(draft, lists, g)];
    final fields = Map<String, dynamic>.from(draft['examFile'] as Map? ?? {});
    for (final (k, _) in _examFields) {
      fields.putIfAbsent(k, () => current?.text(k) ?? '');
    }
    final plan = SeatingPlan(
        rolls, Map<String, dynamic>.from(draft['seating'] as Map? ?? {}),
        focus: gradeIndex);
    await Navigator.push<void>(
        context,
        MaterialPageRoute(
            builder: (_) => Theme(
                data: _approvedTheme,
                child: _SeatingScreen(
                    plan,
                    fields,
                    (data, director) => change(() {
                          draft['seating'] = data;
                          draft['examFile'] = <String, dynamic>{
                            ...fields,
                            'principal': director
                          };
                        })))));
  }
}

class _SeatingScreen extends StatefulWidget {
  const _SeatingScreen(this.plan, this.fields, this.save);
  final SeatingPlan plan;
  final RecordData fields;
  final Future<bool> Function(RecordData, String) save;
  @override
  State<_SeatingScreen> createState() => _SeatingScreenState();
}

class _SeatingScreenState extends State<_SeatingScreen> {
  late SeatingPlan plan = widget.plan;
  int index = 0;
  final paperAnchor = GlobalKey();
  bool busy = false;
  void update(VoidCallback edit) {
    setState(() {
      edit();
      plan.build();
      index = index.clamp(0, math.max(0, plan.pages.length - 1));
    });
    widget.save(plan.toJson(), widget.fields['principal'] ?? '');
  }

  Widget options<T>(String label, List<(T, String)> choices, T value,
          ValueChanged<T> assign) =>
      Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 5),
            Row(children: [
              for (final e in choices)
                Expanded(
                    child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: _studioButton(
                            e.$2, () => update(() => assign(e.$1)),
                            key: ValueKey('seat-option-$label-${e.$1}'),
                            selected: e.$1 == value,
                            compact: true)))
            ])
          ]));

  Widget gradeButton(int g) {
    final count = plan.ids(g).length;
    return Expanded(
        child: Padding(
            padding: const EdgeInsets.all(3),
            child: _studioButton('${grades[g]} · ${ar(count)}',
                plan.available(g).isEmpty ? null : () => pick(g),
                key: ValueKey('seating-grade-$g'),
                compact: true,
                selected: count > 0,
                icon: Icons.add_circle_outline,
                iconColor: gradeColors[g])));
  }

  void rearrange(VoidCallback change, [StateSetter? refresh]) {
    setState(change);
    refresh?.call(() {});
    widget.save(plan.toJson(), widget.fields['principal'] ?? '');
  }

  Widget seatingView([StateSetter? refresh]) {
    final page = plan.pages[index];
    final painter = SeatingPainter(plan, page, widget.fields);
    final paper = painter.paperSize;
    return AspectRatio(
        aspectRatio: paper.aspectRatio,
        child: LayoutBuilder(builder: (_, bounds) {
          final sx = bounds.maxWidth / paper.width,
              sy = bounds.maxHeight / paper.height;
          return Stack(fit: StackFit.expand, children: [
            RepaintBoundary(child: CustomPaint(painter: painter)),
            for (final cell in painter.cards())
              Positioned.fromRect(
                  rect: Rect.fromLTWH(cell.rect.left * sx, cell.rect.top * sy,
                      cell.rect.width * sx, cell.rect.height * sy),
                  child: DragTarget<int>(
                      key: ValueKey('seat-${cell.slot}'),
                      onWillAcceptWithDetails: (event) =>
                          event.data != cell.slot,
                      onAcceptWithDetails: (event) => rearrange(
                          () => plan.swap(page, event.data, cell.slot),
                          refresh),
                      builder: (_, over, __) {
                        final p = cell.person;
                        final area = DecoratedBox(
                            decoration: BoxDecoration(
                                color: over.isEmpty
                                    ? Colors.transparent
                                    : _accent.withValues(alpha: .38),
                                borderRadius: BorderRadius.circular(5),
                                border: over.isEmpty
                                    ? null
                                    : Border.all(color: _green, width: 2)),
                            child: const SizedBox.expand());
                        if (p == null) return area;
                        return Semantics(
                            label:
                                '${p.name}، الصف ${grades[p.grade]}، مقعد ${ar(p.number)}',
                            child: LongPressDraggable<int>(
                                data: cell.slot,
                                maxSimultaneousDrags: 1,
                                dragAnchorStrategy: pointerDragAnchorStrategy,
                                feedback: FractionalTranslation(
                                    translation: const Offset(-.5, -1.25),
                                    child: Material(
                                        elevation: 6,
                                        color: _schoolTints[p.grade],
                                        borderRadius: BorderRadius.circular(12),
                                        child: Container(
                                            constraints: const BoxConstraints(
                                                maxWidth: 190),
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 15, vertical: 8),
                                            child: Text(
                                                '${p.name}\nالصف ${grades[p.grade]}',
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                    fontFamily: 'Cairo',
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 13,
                                                    color: _ink))))),
                                childWhenDragging:
                                    const ColoredBox(color: Colors.white60),
                                child: area));
                      }))
          ]);
        }));
  }

  void selectPage(int target, [StateSetter? refresh]) {
    if (!mounted ||
        busy ||
        target == index ||
        target < 0 ||
        target >= plan.pages.length) return;
    setState(() => index = target);
    refresh?.call(() {});
    final paper = paperAnchor.currentContext;
    if (refresh == null && paper != null) {
      Scrollable.ensureVisible(paper,
          alignment: .5,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut);
    }
  }

  Widget? pager([StateSetter? refresh]) => plan.pages.isEmpty
      ? null
      : AbsorbPointer(
          absorbing: busy,
          child:
              _SectorPager(plan.pages, index, (i) => selectPage(i, refresh)));

  Widget sheet([StateSetter? refresh]) => _SectorSurface(
      key: ValueKey(
          'sector-${refresh == null ? 'normal' : 'zoom'}-${plan.pages[index].sector}'),
      zoom: refresh != null,
      turn: (by) => selectPage(index + by, refresh),
      child: seatingView(refresh));

  Future<void> zoom() => showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
          builder: (_, refresh) => Dialog.fullscreen(
              child: Theme(
                  data: _approvedTheme,
                  child: Scaffold(
                      appBar: AppBar(
                          title:
                              Text('قطاع رقم ${ar(plan.pages[index].sector)}'),
                          backgroundColor: _dark,
                          foregroundColor: Colors.white),
                      bottomNavigationBar: pager(refresh),
                      body: SafeArea(child: Center(child: sheet(refresh))))))));

  Future<void> pick(int g) async {
    final possible = plan.available(g);
    final picked = plan.ids(g).toSet();
    var query = '';
    final result = await _floatingPanel<bool>(
        context,
        (ctx) => StatefulBuilder(builder: (ctx, refresh) {
              final visible = possible
                  .where((i) =>
                      norm(plan.rosters[g][i]['name']).contains(norm(query)))
                  .toList();
              return SafeArea(
                  child: Padding(
                      padding: EdgeInsets.fromLTRB(
                          16, 18, 16, MediaQuery.viewInsetsOf(ctx).bottom + 10),
                      child: SizedBox(
                          height: MediaQuery.sizeOf(ctx).height * .79,
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                    'الصف ${grades[g]} · ${ar(picked.length)} من ${ar(possible.length)}',
                                    style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold)),
                                _gap,
                                TextField(
                                    decoration: const InputDecoration(
                                        labelText: 'البحث بالاسم',
                                        prefixIcon: Icon(Icons.search)),
                                    onChanged: (v) => refresh(() => query = v)),
                                _gap,
                                Row(children: [
                                  Expanded(
                                      child: TextField(
                                          key: ValueKey('quota-$g'),
                                          keyboardType: TextInputType.number,
                                          decoration: const InputDecoration(
                                              labelText: 'أول عدد من التلاميذ'),
                                          onChanged: (v) {
                                            final n = int.tryParse(en(v));
                                            if (n != null)
                                              refresh(() {
                                                picked
                                                  ..clear()
                                                  ..addAll(possible.take(
                                                      n.clamp(
                                                          0, possible.length)));
                                              });
                                          })),
                                  TextButton(
                                      onPressed: () =>
                                          refresh(() => picked.addAll(visible)),
                                      child: const Text('الكل')),
                                  TextButton(
                                      onPressed: () =>
                                          refresh(() => picked.clear()),
                                      child: const Text('مسح'))
                                ]),
                                Expanded(
                                    child: ListView.builder(
                                        itemCount: visible.length,
                                        itemBuilder: (_, j) {
                                          final i = visible[j];
                                          return CheckboxListTile(
                                              value: picked.contains(i),
                                              title: Text(
                                                  plan.rosters[g][i]['name']),
                                              onChanged: (v) => refresh(() {
                                                    if (v == true) {
                                                      picked.add(i);
                                                    } else {
                                                      picked.remove(i);
                                                    }
                                                  }));
                                        })),
                                FilledButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: const Text('تأكيد الاختيار'))
                              ]))));
            }));
    if (result == true && mounted)
      update(() =>
          plan.selected[g] = picked.length == possible.length ? 'all' : picked);
  }

  Future<void> sectors() async {
    final work = SeatingPlan(plan.rosters, plan.toJson());
    final principal = await Navigator.push<String>(
        context,
        MaterialPageRoute(
            builder: (_) => Theme(
                data: _approvedTheme,
                child: _SectorEditor(
                    work, widget.fields['principal']?.toString() ?? ''))));
    if (principal == null || !mounted) return;
    update(() {
      plan = work;
      index = 0;
      widget.fields['principal'] = principal;
    });
  }

  Future<void> output(bool print, {bool one = false}) async {
    setState(() => busy = true);
    try {
      final pages = one ? [plan.pages[index]] : plan.pages;
      final bytes = await makeSeatingPdf(
          plan.landscape,
          pages.length,
          (i, canvas, size) => SeatingPainter(plan, pages[i], widget.fields)
              .paint(canvas, size));
      if (!mounted) return;
      if (print) {
        await Printing.layoutPdf(
            name: 'خارطة الجلوس',
            dynamicLayout: false,
            format: pdfFormat(
                {'orientation': plan.landscape ? 'landscape' : 'portrait'}),
            onLayout: (_) => bytes);
      } else {
        final ok =
            await saveAppFile('خارطة الجلوس.pdf', 'application/pdf', bytes);
        if (mounted && ok)
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('تم حفظ خارطة الجلوس')));
      }
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('تعذر إعداد الخارطة')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = plan.pages;
    final view = pages.isEmpty ? null : sheet();
    return PopScope(
        canPop: !busy,
        child: Scaffold(
            appBar: AppBar(
                title: const Text('خارطة الجلوس'),
                backgroundColor: _brand,
                foregroundColor: Colors.white),
            bottomNavigationBar: pager(),
            body: SafeArea(
                child: Center(
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 790),
                        child: AbsorbPointer(
                            absorbing: busy,
                            child: SingleChildScrollView(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      options(
                                          'طريقة التوزيع',
                                          [
                                            (false, 'كل صف لوحده'),
                                            (true, 'دمج الصفوف')
                                          ],
                                          plan.mixed,
                                          (v) => plan.mixed = v),
                                      Text(
                                          'اختيار التلاميذ · ${ar(plan.total)}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 4),
                                      for (var row = 0; row < 2; row++)
                                        Row(children: [
                                          for (var col = 0; col < 3; col++)
                                            gradeButton(row * 3 + col)
                                        ]),
                                      _gap,
                                      options(
                                          'عدد الأعمدة',
                                          [
                                            (1, 'عمود واحد'),
                                            (2, 'عمودان'),
                                            (3, '٣ أعمدة'),
                                            (4, '٤ أعمدة')
                                          ],
                                          plan.cols,
                                          (v) => plan.cols = v),
                                      options(
                                          'في كل رحلة',
                                          [(1, 'تلميذ واحد'), (2, 'تلميذان')],
                                          plan.per,
                                          (v) => plan.per = v),
                                      options(
                                          'اتجاه الورقة',
                                          [(false, 'عمودي'), (true, 'أفقي')],
                                          plan.landscape,
                                          (v) => plan.landscape = v),
                                      SwitchListTile(
                                          contentPadding: EdgeInsets.zero,
                                          title:
                                              const Text('السماح بمقاعد شاغرة'),
                                          value: plan.allow,
                                          onChanged: (v) =>
                                              update(() => plan.allow = v)),
                                      if (plan.error != null)
                                        Text(plan.error!,
                                            style: const TextStyle(
                                                color: Color(0xff9d4820))),
                                      if (plan.mixed &&
                                          !plan.allow &&
                                          plan.total > 0)
                                        const Text(
                                            'يتناوب التلاميذ من صفوف مختلفة ما أمكن، ثم يجلس الباقون واحدًا أسفل الآخر.',
                                            style: TextStyle(
                                                fontSize: 12, color: _muted)),
                                      if (plan.vacant > 0)
                                        Text(
                                            'المقاعد الشاغرة ${ar(plan.vacant)}'),
                                      if (view != null) ...[
                                        FilledButton.icon(
                                            onPressed: sectors,
                                            icon: const Icon(Icons.edit_note),
                                            label: const Text(
                                                'القاعات والقطاعات')),
                                        Row(children: [
                                          Expanded(
                                              child: Text(
                                                  pages.length > 1
                                                      ? 'اسحب الخريطة للتقليب. اضغط مطوّلًا على بطاقة واسحبها لتبديل المقعد.'
                                                      : 'اضغط مطوّلًا على بطاقة واسحبها لتبديل المقعد.',
                                                  style: const TextStyle(
                                                      fontSize: 12,
                                                      color: _muted))),
                                          _space,
                                          IconButton(
                                              tooltip: 'تكبير',
                                              onPressed: zoom,
                                              icon:
                                                  const Icon(Icons.fullscreen))
                                        ]),
                                        const SizedBox(height: 6),
                                        KeyedSubtree(
                                            key: paperAnchor, child: view),
                                        if (plan.hasOrder(pages[index]))
                                          TextButton.icon(
                                              onPressed: () => rearrange(() =>
                                                  plan.resetOrder(
                                                      pages[index])),
                                              icon:
                                                  const Icon(Icons.restart_alt),
                                              label: const Text(
                                                  'إعادة ترتيب هذه الورقة تلقائيًا')),
                                        _gap,
                                        if (busy)
                                          const LinearProgressIndicator()
                                        else
                                          Wrap(
                                              spacing: 8,
                                              alignment: WrapAlignment.center,
                                              children: [
                                                FilledButton.icon(
                                                    onPressed: () =>
                                                        output(true),
                                                    label: const Text(
                                                        'طباعة الكل'),
                                                    icon: const Icon(
                                                        Icons.print_outlined)),
                                                OutlinedButton(
                                                    onPressed: () =>
                                                        output(false),
                                                    child:
                                                        const Text('حفظ PDF')),
                                                if (pages.length > 1)
                                                  OutlinedButton(
                                                      onPressed: () => output(
                                                          true,
                                                          one: true),
                                                      child: const Text(
                                                          'طباعة الورقة الحالية'))
                                              ]),
                                      ]
                                    ]))))))));
  }
}
