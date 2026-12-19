part of 'approved_studio.dart';

/// Only the active field owns an input connection. The other rows are lazy,
/// while the shared horizontal offset keeps the name visible in RTL.
class _EntryGrid extends StatefulWidget {
  const _EntryGrid(
      {required super.key,
      required this.list,
      required this.page,
      required this.formatting,
      required this.onFormat,
      required this.onHeading,
      required this.onValue});
  final StudioList list;
  final PaperPage page;
  final bool formatting;
  final void Function(CellPoint) onFormat;
  final ValueChanged<Cell> onHeading;
  final void Function(int, int, String) onValue;
  @override
  State<_EntryGrid> createState() => _EntryGridState();
}

class _EntryGridState extends State<_EntryGrid> {
  final scroll = ScrollController();
  final focus = FocusNode();
  final text = TextEditingController();
  CellPoint? active;
  bool get locked => widget.list.data['locked'] == true;
  @override
  void initState() {
    super.initState();
    focus.addListener(blur);
  }

  void blur() {
    if (!focus.hasFocus && active != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !focus.hasFocus) finish();
      });
    }
  }

  @override
  void dispose() {
    focus.removeListener(blur);
    focus.dispose();
    text.dispose();
    scroll.dispose();
    super.dispose();
  }

  void finish() {
    final a = active;
    if (a == null) return;
    setState(() => active = null);
    if (!locked &&
        a.row < widget.list.editableRowCount &&
        a.col < widget.list.columns.length &&
        text.text != widget.list.cellValue(a.row, a.col)) {
      widget.onValue(a.row, a.col, text.text);
    }
  }

  void start(CellPoint cell) {
    finish();
    if (widget.formatting || cell.col == 0) {
      widget.onFormat(cell);
      return;
    }
    setState(() {
      active = cell;
      text.text = widget.list.cellValue(cell.row, cell.col);
      text.selection =
          TextSelection(baseOffset: 0, extentOffset: text.text.length);
    });
    focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.list, p = widget.page;
    final name = l.columns.indexWhere((c) => c['key'] == 'name');
    final widths = [
      for (final (i, _) in l.columns.indexed)
        i == 0
            ? 42.0
            : i == name
                ? math.min(175.0, MediaQuery.sizeOf(context).width * .37)
                : 108.0
    ];
    final width = widths.fold<double>(0, (a, b) => a + b);
    Widget tile(int r, int c) {
      final head = r < 0, point = (row: r, col: c), editing = active == point;
      final heading = head
          ? p.t.cells.lastWhere((cell) => cell.x <= c && c < cell.x + cell.span)
          : null;
      final tone = heading == null
          ? null
          : headingTone(
              p, PaperDesignCatalog.find(paperDesignId(p.v, p.t)), heading);
      final format =
          heading != null ? headerFormat(p, heading) : p.cellStyle(r, c);
      final style = TextStyle(
          fontSize: 12,
          color: tone?.ink ?? sheetInk(format['fg']) ?? _ink,
          fontFamily: sheetFont(format['font'] ??
              paperStyle(p)[head ? 'headingFamily' : 'bodyFamily']),
          fontWeight: head || format['bold'] == true
              ? FontWeight.w800
              : FontWeight.w500);
      return SizedBox(
          width: widths[c],
          height: 44,
          child: Material(
              color: head
                  ? tone!.fill
                  : sheetInk(format['bg']) ?? (r.isEven ? Colors.white : _mint),
              child: InkWell(
                  onLongPress: head || locked || editing
                      ? null
                      : () {
                          finish();
                          widget.onFormat(point);
                        },
                  onTap: locked || editing
                      ? null
                      : () {
                          if (head) {
                            finish();
                            widget.onHeading(p.t.cells.lastWhere(
                                (h) => h.x <= c && c < h.x + h.span));
                          } else {
                            start(point);
                          }
                        },
                  child: Container(
                      key: ValueKey('field-$r-$c'),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                          border: Border.all(
                              color: editing ? _green : _line,
                              width: editing ? 1.5 : .45)),
                      child: editing
                          ? TextField(
                              key: const ValueKey('entry-input'),
                              controller: text,
                              focusNode: focus,
                              autofocus: true,
                              textAlign: TextAlign.center,
                              style: style,
                              decoration: const InputDecoration(
                                  isCollapsed: true,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none),
                              onTapOutside: (_) => finish(),
                              onSubmitted: (_) => finish())
                          : Text(head ? l.columnHeading(c) : l.cellValue(r, c),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: style)))));
    }

    Widget line(int r) => Stack(children: [
          Row(children: [
            if (name >= 0) SizedBox(width: widths[name]),
            for (int c = 0; c < widths.length; c++)
              if (c != name) tile(r, c)
          ]),
          if (name >= 0)
            AnimatedBuilder(
                animation: scroll,
                child: tile(r, name),
                builder: (_, child) => PositionedDirectional(
                    end: null,
                    start: scroll.hasClients ? scroll.offset : 0,
                    top: 0,
                    child: child!))
        ]);
    return LayoutBuilder(
        builder: (_, box) => SingleChildScrollView(
            key: PageStorageKey("x-${l.id}-${p.index}"),
            controller: scroll,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
                width: math.max(box.maxWidth, width),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (box.maxHeight >= 88) line(-1),
                      Expanded(
                          child: ListView.builder(
                              key: PageStorageKey("y-${l.id}-${p.index}"),
                              primary: false,
                              itemExtent: 44,
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              itemCount: math.max(
                                  0,
                                  math.min(p.end, l.editableRowCount) -
                                      p.start),
                              itemBuilder: (_, i) => line(i + p.start)))
                    ]))));
  }
}
