part of 'approved_studio.dart';

/// A sector's printable number may differ from its position in the plan.
class _SectorPager extends StatelessWidget {
  const _SectorPager(this.pages, this.index, this.onSelect);
  final List<SeatingPage> pages;
  final int index;
  final ValueChanged<int> onSelect;

  Future<void> pick(BuildContext anchor) async {
    final next = await showModernChoices<int>(anchor,
        selected: index,
        searchTitle: pages.length > 8 ? 'بحث برقم القطاع' : null,
        items: [
          for (final (i, p) in pages.indexed)
            DropdownMenuItem(
                key: ValueKey('sector-choice-${p.sector}'),
                value: i,
                child: Text('القطاع ${ar(p.sector)} · ${ar(p.count)} تلميذًا'))
        ]);
    if (anchor.mounted && next != null && next != index) onSelect(next);
  }

  @override
  Widget build(BuildContext context) {
    final page = pages[index], n = pages.length;
    Widget step(bool forward) {
      final target = index + (forward ? 1 : -1);
      return Expanded(
          flex: 3,
          child: FilledButton(
              key: ValueKey(forward ? 'sector-next' : 'sector-prev'),
              onPressed:
                  target >= 0 && target < n ? () => onSelect(target) : null,
              style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: const Size(0, 48),
                  backgroundColor: forward ? _brand : _mint,
                  foregroundColor: forward ? Colors.white : _brand,
                  disabledBackgroundColor: _cream,
                  disabledForegroundColor: const Color(0xff849693)),
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (!forward)
                      const Icon(Icons.chevron_right_rounded,
                          textDirection: TextDirection.ltr, size: 20),
                    Text(forward ? 'التالي' : 'السابق',
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 13)),
                    if (forward)
                      const Icon(Icons.chevron_left_rounded,
                          textDirection: TextDirection.ltr, size: 20),
                  ]))));
    }

    return Material(
        elevation: 8,
        color: Colors.white,
        shadowColor: _dark.withValues(alpha: .2),
        child: SafeArea(
            top: false,
            child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                          Row(children: [
                            step(false),
                            _space,
                            Expanded(
                                flex: 5,
                                child: Builder(
                                    builder: (ctx) => Material(
                                        color: const Color(0xfffff0e2),
                                        borderRadius: BorderRadius.circular(13),
                                        child: InkWell(
                                            key:
                                                const ValueKey('sector-picker'),
                                            onTap: () => pick(ctx),
                                            borderRadius:
                                                BorderRadius.circular(13),
                                            child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 5,
                                                        vertical: 5),
                                                child: Semantics(
                                                    liveRegion: true,
                                                    button: true,
                                                    hint: 'اختر قطاعًا',
                                                    child: Column(children: [
                                                      FittedBox(
                                                          fit: BoxFit.scaleDown,
                                                          child: Row(
                                                              mainAxisSize:
                                                                  MainAxisSize
                                                                      .min,
                                                              children: [
                                                                Text(
                                                                    'القطاع ${ar(page.sector)}',
                                                                    style: const TextStyle(
                                                                        fontSize:
                                                                            15,
                                                                        fontWeight:
                                                                            FontWeight
                                                                                .w900,
                                                                        color:
                                                                            _ink)),
                                                                const Icon(
                                                                    Icons
                                                                        .expand_more_rounded,
                                                                    size: 18,
                                                                    color: _ink)
                                                              ])),
                                                      FittedBox(
                                                          fit: BoxFit.scaleDown,
                                                          child: Text(
                                                              '${ar(page.count)} تلميذًا',
                                                              style: const TextStyle(
                                                                  fontSize: 12,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700,
                                                                  color:
                                                                      _ink))),
                                                    ]))))))),
                            _space,
                            step(true)
                          ]),
                          if (n > 1)
                            Padding(
                                padding: const EdgeInsets.only(top: 5),
                                child: Row(children: [
                                  Text('الورقة ${ar(index + 1)} من ${ar(n)}',
                                      style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: _muted)),
                                  _space,
                                  Expanded(
                                      child: n > 24
                                          ? LinearProgressIndicator(
                                              value: (index + 1) / n,
                                              minHeight: 5,
                                              color: _green,
                                              backgroundColor: _line,
                                              borderRadius:
                                                  BorderRadius.circular(4))
                                          : Row(children: [
                                              for (int i = 0; i < n; i++)
                                                Expanded(
                                                    child: Container(
                                                        height: 5,
                                                        margin: const EdgeInsets
                                                            .symmetric(
                                                            horizontal: 1.5),
                                                        decoration:
                                                            BoxDecoration(
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            4),
                                                                color: i ==
                                                                        index
                                                                    ? _accent
                                                                    : i < index
                                                                        ? _green
                                                                        : _line)))
                                            ]))
                                ]))
                        ]))))));
  }
}

/// Horizontal motion changes pages at fit-to-screen scale. Pinching, panning
/// a magnified paper and long-pressing a desk never select another sector.
class _SectorSurface extends StatefulWidget {
  const _SectorSurface(
      {required super.key,
      required this.zoom,
      required this.turn,
      required this.child});
  final bool zoom;
  final ValueChanged<int> turn;
  final Widget child;

  @override
  State<_SectorSurface> createState() => _SectorSurfaceState();
}

class _SectorSurfaceState extends State<_SectorSurface> {
  final transform = TransformationController();
  Offset travel = Offset.zero;
  bool navigating = false;
  @override
  void dispose() {
    transform.dispose();
    super.dispose();
  }

  void finish(double speed) {
    final dx = travel.dx;
    if (navigating &&
        dx.abs() > travel.dy.abs() * 1.35 &&
        (dx.abs() >= 45 || (dx.abs() > 12 && speed.abs() > 480))) {
      widget.turn(dx > 0 ? 1 : -1);
    }
    navigating = false;
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.zoom) {
      return GestureDetector(
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onHorizontalDragStart: (_) {
            travel = Offset.zero;
            navigating = true;
          },
          onHorizontalDragUpdate: (d) => travel += d.delta,
          onHorizontalDragEnd: (d) => finish(d.primaryVelocity ?? 0),
          child: widget.child);
    }
    return InteractiveViewer(
        transformationController: transform,
        maxScale: 9,
        onInteractionStart: (d) {
          navigating = d.pointerCount == 1 &&
              transform.value.getMaxScaleOnAxis() <= 1.001;
          travel = Offset.zero;
        },
        onInteractionUpdate: (d) {
          if (d.pointerCount != 1 || (d.scale - 1).abs() > .001)
            navigating = false;
          travel += d.focalPointDelta;
        },
        onInteractionEnd: (d) => finish(d.velocity.pixelsPerSecond.dx),
        child: widget.child);
  }
}
