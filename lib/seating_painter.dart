import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'model.dart';
import 'paper.dart';
import 'seating.dart';

const gradeColors = [
  Color(0xffb64c16),
  Color(0xff107458),
  Color(0xff3456ab),
  Color(0xff8054ba),
  Color(0xffac3b64),
  Color(0xff087880)
];

/// The same drawing is used for previews, saved files and printing.
class SeatingPainter extends CustomPainter {
  SeatingPainter(this.plan, this.page, this.fields);
  final SeatingPlan plan;
  final SeatingPage page;
  final Map fields;
  static const ink = Color(0xff142e32);

  Size get paperSize =>
      plan.landscape ? const Size(1123, 794) : const Size(794, 1123);
  static const gap = 14.0;
  double get columnWidth =>
      (paperSize.width - 48 - gap * (plan.cols - 1)) / plan.cols;
  double left(int col) =>
      paperSize.width - 24 - columnWidth - col * (columnWidth + gap);

  // The preview's hit targets and the PDF share the very same desk geometry.
  Iterable<({Rect rect, Rect desk, int slot, Seat? person})> cards() sync* {
    final step = math.min(145.0, (paperSize.height - 298) / plan.gridRows);
    final height = step - math.min(22.0, step * .14);
    final width = (columnWidth - 10) / plan.per;
    final inset = math.min(3.0, height * .05);
    final lanes = page.columns(plan.cols);
    var offset = 0;
    for (final (c, lane) in lanes.indexed) {
      final x = left(c) + 5;
      final base = <int>[];
      for (final desk in c.isEven ? lane : lane.reversed) {
        base.add(offset);
        offset += desk.length;
      }
      for (final (row, desk) in lane.indexed) {
        final y = 211 + row * step;
        final right = x + columnWidth - 10;
        final frame = Rect.fromLTWH(
            right - width * desk.length, y, width * desk.length, height);
        for (final (j, person) in desk.indexed) {
          final slot = c.isEven
              ? base[row] + j
              : base[lane.length - row - 1] + desk.length - 1 - j;
          yield (
            rect: Rect.fromLTWH(right - (j + 1) * width, y, width, height)
                .deflate(inset),
            desk: frame,
            slot: slot,
            person: person
          );
        }
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = paperSize.width, h = paperSize.height;
    canvas.save();
    canvas.scale(size.width / w, size.height / h);
    void box(Rect rect, Color color, [double r = 12]) {
      canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(r)),
          Paint()..color = color);
    }

    void label(String value, Rect rect, double font, [Color color = ink]) {
      if (rect.height <= 0 || rect.width <= 0) return;
      final p = TextPainter(
          text: TextSpan(
              text: value,
              style: TextStyle(
                  fontFamily: paperFontFamily,
                  fontSize: font,
                  color: color,
                  fontWeight: FontWeight.bold,
                  height: 1.36)),
          textDirection: TextDirection.rtl,
          maxLines: 1)
        ..layout();
      final scale = math.min(
          1.0,
          math.min(rect.width / math.max(1.0, p.width),
              rect.height / math.max(1.0, p.height)));
      canvas.save();
      canvas.translate(rect.center.dx - p.width * scale / 2,
          rect.center.dy - p.height * scale / 2);
      canvas.scale(scale);
      p.paint(canvas, Offset.zero);
      canvas.restore();
      p.dispose();
    }

    box(Rect.fromLTWH(0, 0, w, h), Colors.white, 0);
    final title = Rect.fromLTWH(w / 2 - 150, 20, 300, 62);
    box(title, ink, 18);
    label('قطاع رقم ${ar(page.sector)}', title, 34, Colors.white);
    label('${fields['school'] ?? ''}', Rect.fromLTWH(w * .7, 28, w * .27, 45),
        21);
    label(ar(fields['year']), Rect.fromLTWH(w * .03, 28, w * .27, 45), 19);
    final scope = plan.mixed
        ? 'الصفوف المدمجة'
        : 'الصف ${grades[int.parse(page.group.substring(5))]} الابتدائي';
    label('خارطة الجلوس · $scope', Rect.fromLTWH(22, 88, w - 44, 33), 20);
    final board = Rect.fromLTWH(w * .31, 130, w * .38, 32);
    box(board, const Color(0xff28685f), 9);
    label('السبورة', board, 17, Colors.white);
    for (var c = 0; c < plan.cols; c++) {
      final x = left(c), width = columnWidth;
      box(Rect.fromLTWH(x, 175, width, h - 255), const Color(0xfff1f5f4));
      label('العمود ${grades[c]}  ${c.isEven ? '↓' : '↑'}',
          Rect.fromLTWH(x, 175, width, 34), 16);
    }
    Rect? last;
    for (final card in cards()) {
      final rect = card.rect, p = card.person;
      if (card.desk != last) {
        box(card.desk, const Color(0xffbdcfcb),
            math.min(12.0, rect.height * .18));
        last = card.desk;
      }
      final tone = p == null ? Colors.blueGrey : gradeColors[p.grade];
      box(rect, Color.lerp(Colors.white, tone, p == null ? .03 : .12)!,
          math.min(10.0, rect.height * .16));
      if (p == null) {
        label('شاغر', rect, 16, Colors.blueGrey);
        continue;
      }
      final narrow = rect.width < 160;
      final tag = math.min(
          34.0, math.min(rect.width * .22, rect.height * (narrow ? .26 : .53)));
      final number = Rect.fromLTWH(
          narrow ? rect.center.dx - tag / 2 : rect.right - tag - 5,
          narrow ? rect.top + rect.height * .045 : rect.center.dy - tag / 2,
          tag,
          tag);
      box(number, tone, tag * .29);
      label(ar(p.number), number.deflate(tag * .09), tag * .61, Colors.white);
      final x = rect.left + 3, width = rect.width - (narrow ? 6 : tag + 14);
      final top = narrow ? number.bottom : rect.top;
      final height = rect.bottom - top;
      label(p.name, Rect.fromLTWH(x, top + height * .03, width, height * .52),
          26);
      label('الصف ${grades[p.grade]}',
          Rect.fromLTWH(x, top + height * .55, width, height * .39), 19, tone);
    }
    label('${ar(page.count)} تلميذًا  ·  ${ar(page.desks.length)} رحلة',
        Rect.fromLTWH(w * .54, h - 65, w * .42, 32), 18);
    label('مدير المدرسة', Rect.fromLTWH(20, h - 72, w * .43, 24), 15);
    label(
        (fields['principal'] ?? '').toString().isEmpty
            ? '........................'
            : fields['principal'].toString(),
        Rect.fromLTWH(20, h - 46, w * .43, 32),
        21);
    canvas.restore();
  }

  @override
  bool shouldRepaint(SeatingPainter oldDelegate) =>
      oldDelegate.page != page || oldDelegate.fields != fields;
}
