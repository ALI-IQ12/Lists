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

  @override
  void paint(Canvas canvas, Size size) {
    final w = plan.landscape ? 1123.0 : 794.0,
        h = plan.landscape ? 794.0 : 1123.0;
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
    final lanes = page.columns(plan.cols);
    const gap = 14.0;
    final width = (w - 48 - gap * (plan.cols - 1)) / plan.cols;
    final step = math.min(145.0 * plan.per, (h - 298) / plan.gridRows);
    final space = math.min(22.0, step * .14);
    final child = (step - space) / plan.per;
    for (final (c, lane) in lanes.indexed) {
      final x = w - 24 - width - c * (width + gap);
      box(Rect.fromLTWH(x, 175, width, h - 255), const Color(0xfff1f5f4));
      label('العمود ${grades[c]}  ${c.isEven ? '↓' : '↑'}',
          Rect.fromLTWH(x, 175, width, 34), 16);
      for (final (r, desk) in lane.indexed) {
        final y = 211 + step * r;
        final deskRect =
            Rect.fromLTWH(x + 5, y, width - 10, child * desk.length);
        box(deskRect, const Color(0xffbdcfcb), math.min(12, child * .18));
        final inset = math.min(3.0, child * .05);
        for (final (j, p) in desk.indexed) {
          final rect = Rect.fromLTWH(x + 5, y + child * j, width - 10, child)
              .deflate(inset);
          final tone = p == null ? Colors.blueGrey : gradeColors[p.grade];
          box(rect, Color.lerp(Colors.white, tone, p == null ? .03 : .12)!,
              math.min(10, child * .16));
          if (p == null) {
            label('شاغر', rect, 16, Colors.blueGrey);
            continue;
          }
          final tag =
              math.min(34.0, math.min(rect.width * .19, rect.height * .53));
          final number = Rect.fromLTWH(
              rect.right - tag - 5, rect.center.dy - tag / 2, tag, tag);
          box(number, tone, tag * .29);
          label(
              ar(p.number), number.deflate(tag * .09), tag * .61, Colors.white);
          final tx = rect.left + 4, tw = rect.width - tag - 16;
          label(
              p.name,
              Rect.fromLTWH(
                  tx, rect.top + rect.height * .06, tw, rect.height * .49),
              26);
          label(
              'الصف ${grades[p.grade]}',
              Rect.fromLTWH(
                  tx, rect.top + rect.height * .55, tw, rect.height * .37),
              19,
              tone);
        }
      }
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
