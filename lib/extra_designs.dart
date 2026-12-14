part of 'paper_designs.dart';

const _palettes = [
  ('ديوان التربية', 0xff184d42, 0xffb99255),
  ('المراسيم', 0xff233e58, 0xffa48258),
  ('الختم الرسمي', 0xff4d3e35, 0xffb39770),
  ('التاج الذهبي', 0xff112e4f, 0xffdbbb71),
  ('حرير عنّابي', 0xff692641, 0xffe6bc7c),
  ('الزمرد والذهب', 0xff124f44, 0xffd9b36d),
  ('رواق الجامعة', 0xff1c4c6b, 0xff6bafbc),
  ('دار العلوم', 0xff3c4184, 0xffa3abdf),
  ('المكتبة', 0xff893f2e, 0xffeda25b),
  ('طيات الورق', 0xff14665f, 0xff65c7ac),
  ('مدارات', 0xff383470, 0xffed9965),
  ('شُرَف بغداد', 0xff164564, 0xff50b4ba),
  ('حبر خفيف', 0xff34464c, 0xff93a7a6),
  ('سطر رفيع', 0xff2d5354, 0xff91b0a8),
  ('الورقة الصافية', 0xff383838, 0xff999999),
];

Future<PaperDesign> _extraDesign(Map<String, dynamic> source, int index) async {
  final (name, ink, accent) = _palettes[index];
  final pale = ui.Color.lerp(
          ui.Color(ink), const ui.Color(0xffffffff), index < 12 ? .94 : .98)!
      .toARGB32();
  const white = 0xffffffff;
  final econ = index >= 12;
  final data = <String, dynamic>{
    ...source,
    'id': 'style-${index + 31}',
    'name': name,
    'group': 3 + index ~/ 3,
    'bism': index < 3 || econ ? ink : white,
    'ink': ink,
    'frame': ink,
    'grid':
        ui.Color.lerp(ui.Color(ink), const ui.Color(white), .42)!.toARGB32(),
    'accent': accent,
    'title': ink,
    'metaRule': accent,
    'statBase': pale,
    'header': [
      [econ ? white : ink, econ ? ink : white],
      [pale, ink],
      [pale, ink],
      [pale, ink]
    ],
    'rows': [
      for (final fill in [white, pale])
        [
          for (int j = 0; j < 6; j++) [fill, ink]
        ]
    ],
    'index': [pale, ink, '0'],
    'meta': [
      for (final _ in source['meta']) [white, ink]
    ],
    'stats': [
      for (final _ in source['stats']) [pale, ink]
    ],
    'signatures': [
      for (final _ in source['signatures']) [white, ink]
    ]
  };
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final a = ui.Color(ink), b = ui.Color(accent);
  void draw(ui.Path path, ui.Color color, [double width = 0]) {
    final paint = ui.Paint()..color = color;
    if (width > 0) {
      paint
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = width;
    }
    canvas.drawPath(path, paint);
  }

  for (final top in [true, false]) {
    canvas.save();
    canvas.translate(0, top ? 0 : 227);
    canvas.scale(640 / 794, top ? 125 / 102 : -102 * .69 / 113);
    switch (index) {
      case 0:
        draw(
            ui.Path()
              ..moveTo(18, 48)
              ..lineTo(18, 10)
              ..lineTo(776, 10)
              ..lineTo(776, 48)
              ..moveTo(23, 42)
              ..lineTo(23, 15)
              ..lineTo(771, 15)
              ..lineTo(771, 42),
            a,
            1.6);
        draw(
            ui.Path()
              ..moveTo(45, 36)
              ..lineTo(238, 36)
              ..lineTo(260, 26)
              ..lineTo(282, 36)
              ..lineTo(304, 36)
              ..moveTo(490, 36)
              ..lineTo(512, 36)
              ..lineTo(534, 26)
              ..lineTo(556, 36)
              ..lineTo(749, 36),
            b,
            2);
      case 1:
        draw(
            ui.Path()
              ..moveTo(0, 0)
              ..lineTo(794, 0)
              ..lineTo(794, 8)
              ..lineTo(0, 8)
              ..close()
              ..moveTo(0, 12)
              ..lineTo(232, 12)
              ..lineTo(255, 33)
              ..lineTo(0, 33)
              ..close()
              ..moveTo(794, 12)
              ..lineTo(562, 12)
              ..lineTo(539, 33)
              ..lineTo(794, 33)
              ..close(),
            a);
        draw(
            ui.Path()
              ..moveTo(0, 36)
              ..lineTo(258, 36)
              ..moveTo(536, 36)
              ..lineTo(794, 36),
            b,
            2);
      case 2:
        draw(
            ui.Path()
              ..moveTo(18, 60)
              ..lineTo(18, 12)
              ..lineTo(776, 12)
              ..lineTo(776, 60)
              ..moveTo(38, 30)
              ..lineTo(271, 30)
              ..moveTo(523, 30)
              ..lineTo(756, 30),
            a,
            1.6);
        for (final x in [47.0, 64.0, 81.0, 713.0, 730.0, 747.0]) {
          draw(
              ui.Path()
                ..moveTo(x, 24)
                ..lineTo(x + 6, 30)
                ..lineTo(x, 36)
                ..lineTo(x - 6, 30)
                ..close(),
              b);
        }
      case 3:
        draw(
            ui.Path()
              ..moveTo(0, 0)
              ..lineTo(794, 0)
              ..lineTo(794, 48)
              ..quadraticBezierTo(586, 26, 450, 56)
              ..lineTo(397, 79)
              ..lineTo(344, 56)
              ..quadraticBezierTo(208, 26, 0, 48)
              ..close(),
            b);
        draw(
            ui.Path()
              ..moveTo(0, 0)
              ..lineTo(794, 0)
              ..lineTo(794, 43)
              ..quadraticBezierTo(586, 21, 450, 51)
              ..lineTo(397, 73)
              ..lineTo(344, 51)
              ..quadraticBezierTo(208, 21, 0, 43)
              ..close(),
            a);
        draw(
            ui.Path()
              ..moveTo(0, 9)
              ..lineTo(794, 9)
              ..moveTo(173, 30)
              ..lineTo(260, 30)
              ..lineTo(274, 20)
              ..lineTo(288, 30)
              ..lineTo(306, 30)
              ..moveTo(488, 30)
              ..lineTo(506, 30)
              ..lineTo(520, 20)
              ..lineTo(534, 30)
              ..lineTo(621, 30),
            b,
            1.8);
      case 4:
        draw(
            ui.Path()
              ..moveTo(0, 0)
              ..lineTo(794, 0)
              ..lineTo(794, 50)
              ..quadraticBezierTo(620, 6, 397, 75)
              ..quadraticBezierTo(174, 6, 0, 50)
              ..close(),
            b);
        draw(
            ui.Path()
              ..moveTo(0, 0)
              ..lineTo(794, 0)
              ..lineTo(794, 45)
              ..quadraticBezierTo(620, 1, 397, 70)
              ..quadraticBezierTo(174, 1, 0, 45)
              ..close(),
            a);
        draw(
            ui.Path()
              ..moveTo(0, 37)
              ..quadraticBezierTo(164, -4, 397, 61)
              ..quadraticBezierTo(630, -4, 794, 37),
            b);
      case 5:
        draw(
            ui.Path()
              ..moveTo(0, 0)
              ..lineTo(794, 0)
              ..lineTo(794, 43)
              ..cubicTo(689, 22, 565, 37, 463, 55)
              ..quadraticBezierTo(397, 92, 331, 55)
              ..cubicTo(229, 37, 105, 22, 0, 43)
              ..close(),
            b);
        draw(
            ui.Path()
              ..moveTo(0, 0)
              ..lineTo(794, 0)
              ..lineTo(794, 38)
              ..cubicTo(689, 17, 565, 32, 463, 50)
              ..quadraticBezierTo(397, 87, 331, 50)
              ..cubicTo(229, 32, 105, 17, 0, 38)
              ..close(),
            a);
        draw(
            ui.Path()
              ..moveTo(26, 14)
              ..lineTo(183, 14)
              ..lineTo(210, 28)
              ..lineTo(270, 28)
              ..moveTo(768, 14)
              ..lineTo(611, 14)
              ..lineTo(584, 28)
              ..lineTo(524, 28),
            b,
            1.7);
      case 6:
        draw(
            ui.Path()
              ..moveTo(0, 0)
              ..lineTo(794, 0)
              ..lineTo(794, 10)
              ..lineTo(552, 10)
              ..lineTo(519, 46)
              ..lineTo(275, 46)
              ..lineTo(242, 10)
              ..lineTo(0, 10)
              ..close(),
            a);
        draw(
            ui.Path()
              ..moveTo(0, 29)
              ..lineTo(242, 29)
              ..moveTo(552, 29)
              ..lineTo(794, 29),
            b,
            4);
      case 7:
        draw(
            ui.Path()
              ..moveTo(0, 0)
              ..lineTo(794, 0)
              ..lineTo(794, 34)
              ..lineTo(556, 20)
              ..lineTo(485, 43)
              ..lineTo(309, 43)
              ..lineTo(238, 20)
              ..lineTo(0, 34)
              ..close(),
            a);
        draw(
            ui.Path()
              ..moveTo(0, 40)
              ..lineTo(231, 27)
              ..moveTo(563, 27)
              ..lineTo(794, 40),
            b,
            4);
      case 8:
        draw(
            ui.Path()
              ..moveTo(0, 0)
              ..lineTo(794, 0)
              ..lineTo(794, 11)
              ..lineTo(0, 11)
              ..close()
              ..moveTo(260, 11)
              ..lineTo(534, 11)
              ..lineTo(508, 47)
              ..lineTo(286, 47)
              ..close(),
            a);
        draw(
            ui.Path()
              ..moveTo(23, 20)
              ..lineTo(243, 20)
              ..lineTo(228, 37)
              ..lineTo(23, 37)
              ..close()
              ..moveTo(771, 20)
              ..lineTo(551, 20)
              ..lineTo(566, 37)
              ..lineTo(771, 37)
              ..close(),
            b);
      case 9:
        draw(
            ui.Path()
              ..moveTo(0, 0)
              ..lineTo(794, 0)
              ..lineTo(688, 52)
              ..lineTo(559, 25)
              ..lineTo(397, 71)
              ..lineTo(235, 25)
              ..lineTo(106, 52)
              ..close(),
            b);
        draw(
            ui.Path()
              ..moveTo(0, 0)
              ..lineTo(794, 0)
              ..lineTo(555, 19)
              ..lineTo(397, 65)
              ..lineTo(239, 19)
              ..close(),
            a);
      case 10:
        draw(
            ui.Path()
              ..moveTo(0, 0)
              ..lineTo(794, 0)
              ..lineTo(794, 54)
              ..quadraticBezierTo(689, 0, 516, 38)
              ..quadraticBezierTo(343, 76, 0, 38)
              ..close(),
            b);
        draw(
            ui.Path()
              ..moveTo(0, 0)
              ..lineTo(794, 0)
              ..lineTo(794, 32)
              ..quadraticBezierTo(663, -3, 527, 32)
              ..quadraticBezierTo(391, 67, 0, 26)
              ..close(),
            a);
      case 11:
        draw(
            ui.Path()
              ..moveTo(0, 0)
              ..lineTo(794, 0)
              ..lineTo(794, 49)
              ..lineTo(745, 25)
              ..lineTo(656, 47)
              ..lineTo(563, 18)
              ..lineTo(397, 59)
              ..lineTo(231, 18)
              ..lineTo(138, 47)
              ..lineTo(49, 25)
              ..lineTo(0, 49)
              ..close(),
            b);
        draw(
            ui.Path()
              ..moveTo(0, 0)
              ..lineTo(794, 0)
              ..lineTo(652, 40)
              ..lineTo(566, 8)
              ..lineTo(397, 54)
              ..lineTo(228, 8)
              ..lineTo(142, 40)
              ..close(),
            a);
      case 12:
        draw(
            ui.Path()
              ..moveTo(30, 26)
              ..lineTo(288, 26)
              ..moveTo(506, 26)
              ..lineTo(764, 26)
              ..moveTo(30, 31)
              ..lineTo(233, 31)
              ..moveTo(561, 31)
              ..lineTo(764, 31),
            a,
            1.1);
      case 13:
        draw(
            ui.Path()
              ..moveTo(23, 50)
              ..lineTo(23, 21)
              ..lineTo(278, 21)
              ..moveTo(516, 21)
              ..lineTo(771, 21)
              ..lineTo(771, 50)
              ..moveTo(28, 50)
              ..lineTo(28, 26)
              ..lineTo(224, 26)
              ..moveTo(570, 26)
              ..lineTo(766, 26)
              ..lineTo(766, 50),
            a,
            1);
      case 14:
        draw(
            ui.Path()
              ..moveTo(27, 25)
              ..lineTo(210, 25)
              ..moveTo(584, 25)
              ..lineTo(767, 25),
            b,
            1.1);
    }
    canvas.restore();
  }
  final picture = recorder.endRecording();
  try {
    return PaperDesign(data, await picture.toImage(640, 227));
  } finally {
    picture.dispose();
  }
}
