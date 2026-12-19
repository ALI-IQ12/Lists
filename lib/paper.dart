import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'model.dart';
import 'paper_designs.dart';

Paint _imageInk(PaperPage page) {
  final paint = Paint()..filterQuality = FilterQuality.high;
  if (page.formatting?['inkMode'] == 'mono') {
    paint.colorFilter = const ColorFilter.matrix([
      .299,
      .587,
      .114,
      0,
      0,
      .299,
      .587,
      .114,
      0,
      0,
      .299,
      .587,
      .114,
      0,
      0,
      0,
      0,
      0,
      1,
      0
    ]);
  }
  return paint;
}

const mm = 96 / 25.4;
const paperFontFamily = 'StudioArabic';
String _pageFont(Map<String, String> values) =>
    values['paperFont'] == 'serif' ? 'serif' : paperFontFamily;

Color? _paperColor(Map<String, String> values, String key) {
  final hex = (values[key] ?? '').replaceFirst('#', '');
  if (!RegExp(r'^[a-fA-F0-9]{6}$').hasMatch(hex)) return null;
  return Color(0xff000000 | int.parse(hex, radix: 16));
}

Color? sheetInk(dynamic value) {
  if (value is! String) return null;
  return _paperColor({'ink': value}, 'ink');
}

PaperDesign? ornament(PaperPage page, PaperDesign? design, String side) {
  final style = page.formatting?['layout'];
  if ((design != null && design.id != page.formatting?['paperStyle']) ||
      style?[side] is! int) return design;
  return PaperDesignCatalog.find(
          'style-${((style[side] as int) + 1).toString().padLeft(2, '0')}') ??
      design;
}

/// Keep the compact heading geometry. All renderers share this contrast rule.
Color darkHeading(PaperPage page, PaperDesign? design) {
  final chosen = _paperColor(page.v, 'headingColor') ??
      design?.headers[1].fill ??
      const Color(0xff143940);
  if (chosen.a == 0) return const Color(0xff143940);
  final opaque = chosen.withValues(alpha: 1);
  if (opaque.computeLuminance() <= .17) return opaque;
  return Color.lerp(opaque, const Color(0xff102f35), .74)!;
}

String? sheetFont(dynamic font) => switch (font) {
      'Cairo' || 'Tajawal' || 'IBMPlexSansArabic' || 'Amiri' => font as String,
      'Noto' => paperFontFamily,
      'serif' => 'serif',
      'Roboto' => 'Roboto',
      _ => null
    };
Map headerFormat(PaperPage p, Cell c) =>
    p.formatting?['layout']?['headers']?['${c.y}_${c.x}'] as Map? ?? const {};
Size physicalPaperSize(Map<String, String> v) {
  final a3 = v['size'] == 'A3', land = v['orientation'] == 'landscape';
  final w = a3 ? 297 : 210, h = a3 ? 420 : 297;
  return Size((land ? h : w) * mm, (land ? w : h) * mm);
}

Size paperSize(Map<String, String> v) {
  final full = physicalPaperSize(v);
  final margins = PaperMargins.fromPaper(v);
  return Size(full.width - (margins.left + margins.right) * mm,
      full.height - (margins.top + margins.bottom) * mm);
}

class PaperPreviewPainter extends CustomPainter {
  PaperPreviewPainter(PaperPage page, ui.Image logo,
      {String? selectedElement,
      ui.Image? stamp,
      Map<String, ui.Image> images = const {}})
      : _paper = PaperPainter(page, logo,
            stamp: stamp, selectedElement: selectedElement, images: images),
        size = physicalPaperSize(page.v),
        _margins = PaperMargins.fromPaper(page.v);

  final PaperPainter _paper;
  final PaperMargins _margins;
  final Size size;

  Offset get _origin => Offset(_margins.left * mm, _margins.top * mm);

  (int, int)? hit(Offset offset, Size actual) => _paper.layout.hit(Offset(
          offset.dx * size.width / actual.width,
          offset.dy * size.height / actual.height) -
      _origin);

  @override
  void paint(Canvas canvas, Size actual) {
    canvas.drawRect(Offset.zero & actual, Paint()..color = Colors.white);
    canvas.save();
    canvas.scale(actual.width / size.width, actual.height / size.height);
    canvas.translate(_origin.dx, _origin.dy);
    final content = _paper.layout.size;
    canvas.clipRect(Offset.zero & content);
    _paper.paint(canvas, content);
    canvas.restore();
  }

  @override
  bool shouldRepaint(PaperPreviewPainter oldDelegate) =>
      _paper.shouldRepaint(oldDelegate._paper);
}

const elementNames = {
  'bism': 'البسملة',
  'logo': 'الشعار',
  'director': 'المديرية',
  'schoolLabel': 'إدارة مدرسة',
  'school': 'اسم المدرسة',
  'exam': 'عنوان الامتحان',
  'year': 'العام الدراسي',
  'round': 'الدور',
  'grade': 'الصف',
  'subject': 'المادة',
  'date': 'التاريخ',
  'section': 'الشعبة',
  'teacher': 'توقيع المعلم أو المرشد',
  'principal': 'مدير المدرسة',
  'stamp': 'الختم',
  'teacherImage': 'توقيع المعلم المصوّر',
  'managerImage': 'توقيع المدير المصوّر',
  'pageNo': 'رقم الورقة',
  'stat0': 'المشتركون',
  'stat1': 'الممتحنون',
  'stat2': 'الناجحون',
  'stat3': 'الراسبون',
  'stat4': 'المكملون',
  'stat5': 'نسبة النجاح'
};

class PaperLayout {
  final PaperPage page;
  final Size size;
  late final List<double> xs, ys;
  late final List<double> rowEdges;
  final merges = <(int, int), ({int r, int c, int width, int height})>{};
  late final double bodyTop, rowHeight, footerTop, pad, metadataTop;
  late final Map<String, Rect> elements;
  PaperLayout(this.page) : size = paperSize(page.v) {
    final v = page.v;
    pad = setting(v, 'pad', 4, 2, 12) * mm;
    final weights = List<double>.generate(page.t.cols,
        (i) => setting(v, 'width|${page.t.id}|$i', page.t.weights[i], .01, 12));
    final sum = weights.reduce((a, b) => a + b);
    xs = [size.width - pad];
    for (final w in weights) {
      xs.add(xs.last - (size.width - 2 * pad) * w / sum);
    }
    final hf = setting(v, 'headingFont', 10, 7, 18);
    final heights = List<double>.filled(page.t.h, math.max(17.0, hf * 1.55));
    for (final cell in page.t.cells) {
      if (cell.label.isEmpty) continue;
      final cw = xs[cell.x] - xs[cell.x + cell.span];
      final tp = TextPainter(
          text: TextSpan(
              text: ar(cell.label),
              style: TextStyle(
                  fontFamily: _pageFont(v),
                  fontFamilyFallback: const ['Roboto'],
                  fontSize: hf,
                  height: 1.1,
                  fontWeight: FontWeight.bold)),
          textDirection: TextDirection.rtl)
        ..layout(
            maxWidth:
                cell.dir.isEmpty ? math.max(1.0, cw - 5) : double.infinity);
      final have =
          heights.skip(cell.y).take(cell.rs).fold<double>(0, (a, b) => a + b);
      // Match the rendered line spacing. Long labels wrap or scale within
      // their own cell instead of expanding every column on the page.
      final extent = cell.dir.isEmpty
          ? math.min(tp.height, hf * 3.35 * cell.rs)
          : math.min(tp.width, hf * 9 * cell.rs);
      final need = extent + (cell.dir.isEmpty ? 5 : 6);
      tp.dispose();
      if (need > have) heights[cell.y + cell.rs - 1] += need - have;
    }
    final logo = !visibleItem(page, 'logo')
        ? 0.0
        : setting(v, 'logoSize', 16, 9, 30) * mm;
    final col = (size.width - 2 * pad) / 3;
    final line = math.max(18.0, setting(v, 'headerFont', 13, 8, 20) * 1.6);
    final y = pad +
        (!visibleItem(page, 'logo') && !visibleItem(page, 'bism')
            ? 6
            : 26 + logo + 6);

    elements = {
      'bism': Rect.fromLTWH(pad, pad, size.width - 2 * pad, 24),
      'logo': Rect.fromCenter(
          center: Offset(size.width / 2, pad + 26 + logo / 2),
          width: logo,
          height: logo)
    };
    final groups = [
      ['director', 'schoolLabel', 'school'],
      ['exam', 'year', 'round'],
      ['grade', 'subject', if (visibleItem(page, 'section')) 'section', 'date']
    ];
    // The metadata keeps one RTL start line. Shortening this column moves
    // its right edge left by about 4 mm on a portrait A4 sheet.
    final metadataInset = math.min(20.0, size.width * .025);
    for (var g = 0; g < groups.length; g++) {
      final width = g == 2 ? col - metadataInset : col;
      for (var i = 0; i < groups[g].length; i++) {
        final key = groups[g][i];

        elements[key] = Rect.fromLTWH(
            size.width - pad - (g + 1) * col, y + i * line, width, line);
      }
    }
    ys = [
      y +
          (v['show-metadata'] == 'off'
              ? 0
              : (visibleItem(page, "section") ? 4 : 3) * line) +
          8
    ];
    for (final h in heights) {
      ys.add(ys.last + h);
    }
    footerTop = size.height - pad - 64 - (visibleItem(page, "pageNo") ? 16 : 0);
    final rows =
        math.max(1, math.max(page.rowsOnSheet ?? 0, page.end - page.start));
    // On short landscape sheets large margins, a logo and tall grouped
    // headings can exhaust the printable height. Fit these as one block.
    final usable = footerTop - 8 - pad;
    final headerSpace = usable - math.min(usable * .45, rows * 6.0);
    final factor = math.min(1.0, headerSpace / math.max(1.0, ys.last - pad));
    double fitY(double n) => pad + (n - pad) * factor;
    if (factor < 1) {
      for (int i = 0; i < ys.length; i++) {
        ys[i] = fitY(ys[i]);
      }
      elements.updateAll((key, r) => Rect.fromCenter(
          center: Offset(r.center.dx, fitY(r.center.dy)),
          width: key == 'logo' ? r.width * factor : r.width,
          height: r.height * factor));
    }
    metadataTop = fitY(y);
    bodyTop = ys.last;
    final rowScale = setting(v, 'rowHeightScale', 100, 40, 100) / 100;
    rowHeight = (footerTop - 8 - bodyTop) * rowScale / rows;
    final sizes = page.formatting?['heights'] as Map? ?? {};
    final weightsY = [
      for (var r = page.start; r < page.end; r++)
        (sizes['$r'] as num? ?? 1).toDouble().clamp(.2, 10.0)
    ];
    final scaleY = weightsY.length /
        math.max(.001, weightsY.fold<double>(0, (a, b) => a + b));
    rowEdges = [bodyTop];
    for (final w in weightsY) {
      rowEdges.add(rowEdges.last + rowHeight * w * scaleY);
    }
    for (final m in (page.formatting?['merges'] as List? ?? const [])) {
      final r = m['r'] as int, c = m['x'] as int;
      if (r < page.start || r >= page.end || c < 1 || c >= page.t.cols)
        continue;
      final width = (m['span'] as int).clamp(1, page.t.cols - c),
          height = (m['rs'] as int).clamp(1, page.end - r);
      for (int y = r; y < r + height; y++) {
        for (int x = c; x < c + width; x++) {
          merges[(y, x)] = (r: r, c: c, width: width, height: height);
        }
      }
    }
    final indices = [
      0,
      1,
      2,
      3,
      if (page.t.general || itemStyle(page, 'stat4')['hidden'] == false) 4,
      5
    ];
    final sw = (size.width - 2 * pad) / indices.length;
    for (var i = 0; i < indices.length; i++) {
      final id = 'stat${indices[i]}';
      elements[id] =
          Rect.fromLTWH(size.width - pad - (i + 1) * sw, footerTop, sw, 22);
    }
    elements['teacher'] =
        Rect.fromLTWH(size.width / 2, footerTop + 25, size.width / 2 - pad, 23);
    elements['principal'] =
        Rect.fromLTWH(pad, footerTop + 25, size.width / 2 - pad, 23);
    if (paperStyle(page)['signature'] == 'left') {
      final r = elements['teacher']!;
      elements['teacher'] = elements['principal']!;
      elements['principal'] = r;
    }
    elements['pageNo'] = Rect.fromCenter(
        center: Offset(size.width / 2, footerTop + 56),
        width: size.width * .36,
        height: 16);
    elements['stamp'] = Rect.fromCenter(
        center: Offset(size.width / 2, footerTop + 41), width: 46, height: 46);
    for (final pair in [
      ('teacher', 'teacherImage'),
      ('principal', 'managerImage')
    ]) {
      elements[pair.$2] = Rect.fromCenter(
          center: elements[pair.$1]!.center + const Offset(0, 16),
          width: 108,
          height: 29);
    }
  }
  Rect elementRect(String key) {
    final r = elements[key]!;
    final parts = (positionValue(page.v, page.t.id, key) ?? '0,0').split(',');
    final dx = double.tryParse(parts.first) ?? 0,
        dy = parts.length > 1 ? double.tryParse(parts[1]) ?? 0 : 0;
    final factor = itemScale(page, key);
    final w = math.min(size.width, r.width * factor),
        h = math.min(size.height, r.height * factor);
    final moved = r.shift(Offset(
        dx.isFinite ? dx * size.width : 0, dy.isFinite ? dy * size.height : 0));
    final cx = moved.center.dx.clamp(w / 2, size.width - w / 2).toDouble();
    final cy = moved.center.dy.clamp(h / 2, size.height - h / 2).toDouble();
    return Rect.fromCenter(center: Offset(cx, cy), width: w, height: h);
  }

  Rect headerRect(Cell c) =>
      Rect.fromLTRB(xs[c.x + c.span], ys[c.y], xs[c.x], ys[c.y + c.rs]);
  Rect rowRect(int r, int c) {
    final merged = merges[(r, c)];
    final x = merged?.c ?? c, y = (merged?.r ?? r) - page.start;
    return Rect.fromLTRB(xs[x + (merged?.width ?? 1)], rowEdges[y], xs[x],
        rowEdges[y + (merged?.height ?? 1)]);
  }

  (int, int)? hit(Offset p) {
    if (p.dy < bodyTop || p.dy >= rowEdges.last) return null;
    final r = page.start + rowEdges.indexWhere((edge) => edge > p.dy) - 1;
    for (int c = 1; c < page.t.cols; c++) {
      if (p.dx >= xs[c + 1] && p.dx <= xs[c]) {
        final block = merges[(r, c)];
        return block == null ? (r, c) : (block.r, block.c);
      }
    }
    return null;
  }
}

PaperColumn paperColumnRole(Template template, int index) {
  if (index == 0) return PaperColumn.number;
  if (index == template.nameCol) return PaperColumn.name;
  if (template.nameCol == 2 && index == 1) return PaperColumn.registration;
  final label = template.cells
          .where((cell) =>
              index >= cell.x &&
              index < cell.x + cell.span &&
              cell.label.isNotEmpty)
          .lastOrNull
          ?.label
          .replaceAll('ـ', '')
          .trim() ??
      '';
  if (label.contains('ملاحظ')) return PaperColumn.notes;
  if (RegExp(r'^رقم[اً]*$').hasMatch(label)) return PaperColumn.numericGrade;
  if (RegExp(r'^كتاب[ةتاً]*$').hasMatch(label)) return PaperColumn.writtenGrade;
  return PaperColumn.registration;
}

typedef PaperRule = ({Rect rect, Color color, double width});

class PaperPainter extends CustomPainter {
  final List<PaperRule>? pdfRules;
  final PaperPage page;
  final ui.Image logo;
  final ui.Image? stamp;
  final Map<String, ui.Image> images;
  final String? selectedElement;
  final PaperLayout layout;
  PaperPainter(this.page, this.logo,
      {this.stamp, this.images = const {}, this.selectedElement, this.pdfRules})
      : layout = PaperLayout(page);
  Color get base => Color(page.v['paperTheme'] == 'custom'
      ? (int.tryParse(
                  en(page.v['paperColor'] ?? '#427d70').replaceFirst('#', ''),
                  radix: 16) ??
              0x427d70) |
          0xff000000
      : palette[page.v['paperTheme']] ?? palette['mono']!);
  bool active(String k) => page.v['paperTheme'] != 'mono' && page.v[k] == 'on';
  double get strength => setting(page.v, 'colorStrength', 18, 5, 40) / 100;
  Color shade(double factor) => Color.lerp(Colors.white, base, factor)!;
  // Fix the exported PDF alignment: tight paragraph width, not natural glyph width.
  void text(Canvas canvas, String s, Rect box,
      {double font = 11,
      bool bold = false,
      TextAlign align = TextAlign.center,
      bool vertical = false,
      bool reverse = false,
      bool english = false,
      String? family,
      bool rawDigits = false,
      Color color = const Color(0xff111111)}) {
    if (s.isEmpty || box.width < 2 || box.height < 2) return;
    final width = vertical ? box.height : box.width,
        height = vertical ? box.width : box.height;
    var f = font;
    final available = math.max(1.0, width - 3);
    TextPainter make() => TextPainter(
        text: TextSpan(
            text: english || rawDigits ? s : ar(s),
            style: TextStyle(
                fontFamily: family ?? _pageFont(page.v),
                fontFamilyFallback: const ['Roboto'],
                color: color,
                fontSize: f,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                height: 1.10)),
        textDirection: english ? TextDirection.ltr : TextDirection.rtl,
        textAlign: align)
      ..layout(minWidth: available, maxWidth: available);
    var p = make();
    while (p.height > height - 1 && f > 5) {
      p.dispose();
      f -= .5;
      p = make();
    }
    canvas.save();
    canvas.clipRect(box);
    if (vertical) {
      canvas.translate(box.center.dx, box.center.dy);
      canvas.rotate(reverse ? math.pi / 2 : -math.pi / 2);
      canvas.translate(-width / 2, -height / 2);
    } else {
      canvas.translate(box.left, box.top);
    }
    final fit = math.min(1.0, (height - .5) / math.max(1.0, p.height));
    canvas.translate((width - width * fit) / 2, (height - p.height * fit) / 2);
    canvas.scale(fit);
    p.paint(canvas, const Offset(1.5, 0));
    canvas.restore();
    p.dispose();
  }

  void fill(Canvas canvas, Rect rect, Color color) {
    if (color.a > 0) canvas.drawRect(rect, Paint()..color = color);
  }

  Color visible(Color value, Color fallback) => value.a == 0 ? fallback : value;

  @override
  void paint(Canvas canvas, Size actual) {
    final s = layout.size, v = page.v;
    final design = PaperDesignCatalog.find(paperDesignId(v, page.t));
    final p = layout.pad;
    final style = paperStyle(page);
    final showMetadata = v['show-metadata'] != 'off';
    final customInk = _paperColor(v, 'textColor'),
        customBorder = _paperColor(v, 'borderColor');
    final foreground = customInk ?? design?.ink ?? const Color(0xff111111);
    final frame = customBorder ??
        (design != null
            ? design.frame
            : active('colorFrame')
                ? base
                : Colors.black);
    final inner = gridLine(page, design, false),
        outer = gridLine(page, design, true);
    final hf = setting(v, 'headerFont', 13, 8, 20),
        cf = setting(v, 'cellFont', 11, 7, 18),
        tf = setting(v, 'headingFont', 10, 7, 18);

    canvas.save();
    canvas.scale(actual.width / s.width, actual.height / s.height);
    fill(canvas, Offset.zero & s,
        _paperColor(v, 'backgroundColor') ?? design?.paper ?? Colors.white);
    if (v['show-ornaments'] != 'off') {
      ornament(page, design, 'top')
          ?.paintUpper(canvas, s, layout.metadataTop - 2);
      ornament(page, design, 'bottom')
          ?.paintLower(canvas, s, s.height - layout.footerTop + 8);
    }
    if (frame.a > 0 && v['show-frame'] != 'off') {
      canvas.drawRect(
          Rect.fromLTWH(1, 1, s.width - 2, s.height - 2),
          Paint()
            ..color = frame
            ..style = PaintingStyle.stroke
            ..strokeWidth = setting(v, 'frameWidth', 2, .5, 5));
    }

    final boxes = layout.elements;
    final metaColors = design?.metadata;
    final metaHeight = layout.ys.first - layout.metadataTop - 5;
    if (design != null && showMetadata) {
      final col = (s.width - 2 * p) / 3;
      for (int i = 0; i < 3; i++) {
        final block = Rect.fromLTWH(s.width - p - (i + 1) * col,
            layout.metadataTop - 2, col - 2, metaHeight);
        if (design.metadata[i].fill.a > 0) {
          canvas.drawRRect(
              RRect.fromRectAndRadius(
                  block, Radius.circular(design.radius * .75)),
              Paint()..color = design.metadata[i].fill);
        }
        if (design.metadataRule.a > 0) {
          canvas.drawLine(block.bottomLeft, block.bottomRight,
              Paint()..color = design.metadataRule);
        }
      }
    }
    void element(String key,
        {Color? color, TextAlign align = TextAlign.center}) {
      if (!boxes.containsKey(key) || !visibleItem(page, key)) return;
      final r = layout.elementRect(key), f = itemStyle(page, key);
      final section = footerKey(key) ? 'footer' : 'title';
      final back = sheetInk(f['bg']);
      if (back != null) fill(canvas, r, back);
      void write(String value, Rect rect, {TextAlign? fixed}) {
        text(canvas, value, rect,
            font: itemFont(page, key),
            family: sheetFont(f['font'] ?? style['${section}Family']),
            bold: f['bold'] ?? style['${section}Bold'] ?? true,
            vertical: f['dir'] == 1,
            align: fixed ??
                switch (f['align'] ?? style['${section}Align']) {
                  'left' => TextAlign.left,
                  'right' => TextAlign.right,
                  'middle' => TextAlign.center,
                  _ => align
                },
            color: sheetInk(f['fg']) ?? customInk ?? color ?? foreground);
      }

      final value = elementValue(page, key);
      if (leftLabels.containsKey(key)) {
        if (f['dir'] == 1) {
          write('${leftLabels[key]}  $value', r);
          return;
        }
        final width = math.min(r.width * .37, math.max(52.0, hf * 4.2));
        write(leftLabels[key]!,
            Rect.fromLTRB(r.right - width, r.top, r.right, r.bottom),
            fixed: TextAlign.right);
        write(
            value, Rect.fromLTRB(r.left, r.top, r.right - width - 4, r.bottom));
      } else {
        write(value, r);
      }
    }

    void picture(String key, ui.Image? image) {
      if (image == null || !visibleItem(page, key)) return;
      final r = layout.elementRect(key);
      final src = Size(image.width.toDouble(), image.height.toDouble());
      final fit = applyBoxFit(BoxFit.contain, src, r.size).destination;
      canvas.drawImageRect(
          image,
          Offset.zero & src,
          Alignment.center.inscribe(fit, r),
          _imageInk(page)
            ..color = Colors.white.withValues(alpha: imageOpacity(page, key)));
    }

    element('bism', color: ornament(page, design, 'top')?.bism);
    if (design != null && visibleItem(page, 'logo')) {
      final seal = layout.elementRect('logo').inflate(2);
      canvas.drawOval(seal, Paint()..color = Colors.white);
      if (design.seal.a > 0)
        canvas.drawOval(
            seal,
            Paint()
              ..color = design.seal
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.1);
    }
    picture('logo', logo);
    for (final key in ['director', 'schoolLabel', 'school']) {
      element(key, align: TextAlign.right, color: metaColors?[0].ink);
    }
    element('exam',
        color: schoolInk(page) ?? design?.title ?? metaColors?[1].ink);
    for (final key in ['year', 'round']) {
      element(key, color: metaColors?[1].ink);
    }
    for (final key in leftLabels.keys) {
      element(key, align: TextAlign.right, color: metaColors?[2].ink);
    }
    // Draw separators after cell fills. Each shared edge is emitted once,
    // so merged cells and double rules have no crossing strokes.
    final regions = <Rect>[];
    void segment(Offset a, Offset b, GridLine line) {
      if (line.pattern == 'none' || line.color.a == 0) return;
      final vec = b - a, len = vec.distance;
      if (len < .01) return;
      final unit = vec / len;
      void draw(Offset from, Offset to, double w) {
        if (pdfRules != null) {
          pdfRules!.add(
              (rect: Rect.fromPoints(from, to), color: line.color, width: w));
        } else {
          canvas.drawLine(
              from,
              to,
              Paint()
                ..color = line.color
                ..strokeWidth = w);
        }
      }

      if (line.pattern == 'double') {
        final offset =
            Offset(-unit.dy, unit.dx) * math.max(.7, line.width * .7);
        draw(a - offset, b - offset, line.width * .55);
        draw(a + offset, b + offset, line.width * .55);
      } else if (line.pattern == 'dashed' || line.pattern == 'dotted') {
        final dash = line.pattern == 'dotted'
            ? math.max(1.0, line.width)
            : math.max(5.0, line.width * 3);
        for (double t = 0;
            t < len;
            t += dash + math.max(2.6, line.width * 1.5)) {
          draw(a + unit * t, a + unit * math.min(len, t + dash), line.width);
        }
      } else {
        draw(a, b, line.width);
      }
    }

    final roles =
        List.generate(page.t.cols, (index) => paperColumnRole(page.t, index));
    for (final cell in page.t.cells) {
      final rect = layout.headerRect(cell);
      final format = headerFormat(page, cell);
      final tone = headingTone(page, design, cell);
      fill(canvas, rect, tone.fill);
      regions.add(rect);
      text(canvas, cell.heading, rect.deflate(1),
          english: cell.translated,
          font: (format['size'] as num?)?.toDouble() ?? tf,
          family: sheetFont(
              format['font'] ?? page.formatting?['layout']?['headingFamily']),
          bold: format['bold'] ?? style['headingBold'] ?? true,
          vertical:
              format['dir'] == null ? cell.dir.isNotEmpty : format['dir'] == 1,
          reverse: cell.dir == 'tbRl',
          color: tone.ink,
          align: switch (format['align'] ?? style['headingAlign']) {
            'right' => TextAlign.right,
            'left' => TextAlign.left,
            _ => TextAlign.center
          });
    }
    final customRow = _paperColor(v, 'rowColor');
    Color? cellColor(dynamic value) {
      if (value is! String || !RegExp(r'^#[a-fA-F0-9]{6}$').hasMatch(value))
        return null;
      return Color(0xff000000 | int.parse(value.substring(1), radix: 16));
    }

    for (int i = page.start; i < page.end; i++) {
      final rowOnSheet = i - page.start;
      for (int j = 0; j < page.t.cols; j++) {
        final merged = layout.merges[(i, j)];
        if (merged != null && (i != merged.r || j != merged.c)) continue;
        final format = page.cellStyle(i, j);
        final bg =
            cellColor(format['bg']) ?? (rowOnSheet.isOdd ? customRow : null);
        final rect = layout.rowRect(i, j);
        final role = roles[j];
        final tone = design?.row(rowOnSheet, role);
        if (tone != null) {
          fill(canvas, rect, bg ?? tone.fill);
          if (j == 0 && design!.indexFill.a > 0 && bg == null) {
            final side =
                math.min(rect.height * .77, math.min(rect.width * .8, 23.0));
            final badge =
                Rect.fromCenter(center: rect.center, width: side, height: side);
            final radius =
                design.indexRadius.contains('%') ? side / 2 : side * .21;
            canvas.drawRRect(
                RRect.fromRectAndRadius(badge, Radius.circular(radius)),
                Paint()..color = design.indexFill);
          }
        } else {
          if (bg != null) {
            fill(canvas, rect, bg);
          } else if (active('colorRows') && rowOnSheet.isOdd)
            fill(canvas, rect, shade(strength * .48));
        }
        regions.add(rect);
        final valueInk = cellColor(format['fg']) ??
            customInk ??
            (j == 0 && design != null
                ? visible(design.indexInk, tone?.ink ?? foreground)
                : tone?.ink ?? foreground);
        final registration =
            page.formatting != null && page.t.nameCol == 2 && j == 1;
        text(canvas, registration ? en(page.value(i, j)) : page.value(i, j),
            rect.deflate(1),
            rawDigits: registration,
            family: sheetFont(
                format['font'] ?? page.formatting?['layout']?['bodyFamily']),
            font: (format['size'] as num?)?.toDouble() ?? cf,
            bold: (format['bold'] as bool?) ?? v['bodyBold'] == 'on',
            vertical: format['dir'] == 1,
            align: j == 0
                ? TextAlign.center
                : switch (format['align'] ?? v['bodyAlign']) {
                    'right' => TextAlign.right,
                    'left' || 'end' => TextAlign.left,
                    _ => TextAlign.center
                  },
            color: valueInk);
      }
    }

    final bounds = Rect.fromLTRB(
        layout.xs.last, layout.ys.first, layout.xs.first, layout.rowEdges.last);
    for (final rect in regions) {
      if (rect.left > bounds.left + .01 &&
          (style['inner'] != null ||
              design?.verticalRules != false ||
              rect.top < layout.bodyTop ||
              rect.right == bounds.right)) {
        segment(rect.topLeft, rect.bottomLeft, inner);
      }
      if (rect.bottom < bounds.bottom - .01)
        segment(rect.bottomLeft, rect.bottomRight, inner);
    }
    segment(bounds.topLeft, bounds.topRight, outer);
    segment(bounds.topLeft, bounds.bottomLeft, outer);
    segment(bounds.bottomLeft, bounds.bottomRight, outer);
    segment(bounds.topRight, bounds.bottomRight, outer);

    final foot = layout.footerTop;
    final accent = schoolInk(page) ?? design?.accent ?? const Color(0xff143940);
    final statKeys =
        boxes.keys.where((k) => k.startsWith('stat') && visibleItem(page, k));
    if (statKeys.isNotEmpty && style['stats'] != 'round') {
      final bg = style['stats'] == 'bar'
          ? Color.lerp(accent, Colors.white, .9)!
          : design?.statBackground ??
              (active('colorFoot')
                  ? shade(strength * .55)
                  : Colors.transparent);
      fill(canvas, Rect.fromLTWH(p, foot, s.width - 2 * p, 22), bg);
    }
    for (final k in statKeys) {
      final tone = design
          ?.statistics[int.parse(k.substring(4)) % design.statistics.length];
      if (style['stats'] == 'round') {
        final rr = RRect.fromRectAndRadius(
            layout.elementRect(k).deflate(1), const Radius.circular(9));
        canvas.drawRRect(rr, Paint()..color = Colors.white);
        canvas.drawRRect(
            rr,
            Paint()
              ..color = accent
              ..style = PaintingStyle.stroke
              ..strokeWidth = .8);
      } else if (tone != null && style['stats'] == null) {
        fill(canvas, layout.elementRect(k).deflate(.6), tone.fill);
      }
      element(k, color: style['stats'] == null ? tone?.ink : foreground);
    }
    for (final (i, k) in ['teacher', 'principal'].indexed) {
      if (!visibleItem(page, k)) continue;
      final tone = design?.signatures[i];
      if (tone != null)
        fill(canvas, layout.elementRect(k).deflate(.6), tone.fill);
      element(k, color: tone?.ink);
    }
    element('pageNo');
    picture('stamp', stamp);
    for (final k in ['teacherImage', 'managerImage']) {
      picture(k, images[k]);
    }
    final opacity = setting(v, 'waterOpacity', 12, 2, 80) / 100;
    final cy = v['waterPosition'] == 'bottom' ? foot - 65 : s.height / 2;
    final water = Rect.fromCenter(
        center: Offset(s.width / 2, cy), width: s.width * .65, height: 70);
    if ((v['watermark'] ?? '').isNotEmpty)
      text(canvas, v['watermark']!, water,
          font: 32, bold: true, color: Colors.black.withValues(alpha: opacity));
    if (selectedElement != null && boxes.containsKey(selectedElement)) {
      canvas.drawRect(
          layout.elementRect(selectedElement!),
          Paint()
            ..color = const Color(0xff1b9d81)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant PaperPainter oldDelegate) =>
      !identical(oldDelegate.page, page) ||
      oldDelegate.logo != logo ||
      oldDelegate.stamp != stamp ||
      oldDelegate.images != images ||
      oldDelegate.selectedElement != selectedElement;
}

List<PaperPage> fittedPages(
    Template t, Map<String, String> v, Map<String, String> edits,
    {bool blank = false}) {
  final initial = makePages(t, v, edits, blank: blank);
  if (v['autoFit'] != 'on' || pageCount(v, t) != null) return initial;
  final l = PaperLayout(initial.first);
  final available = l.footerTop - 8 - l.bodyTop;
  final minRow = setting(v, 'rowMin', 16, 10, 40);
  final cap = (available / minRow).floor().clamp(1, 200).toInt();
  return makePages(t, v, edits, blank: blank, capacity: cap);
}

class FullPaperPreview extends StatefulWidget {
  final List<PaperPage> pages;
  final ui.Image logo;
  final ui.Image? stamp;
  final Map<String, ui.Image> images;
  final int initialPage;
  final VoidCallback? onEdit, onPrint;
  const FullPaperPreview(
      {super.key,
      required this.pages,
      required this.logo,
      this.stamp,
      this.images = const {},
      this.initialPage = 0,
      this.onEdit,
      this.onPrint});
  @override
  State<FullPaperPreview> createState() => _FullPaperPreviewState();
}

class _FullPaperPreviewState extends State<FullPaperPreview> {
  late int index = widget.initialPage;
  late final controller = PageController(initialPage: index);
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(actions: [
        if (widget.onEdit != null)
          IconButton(
              tooltip: 'تحرير',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () {
                Navigator.pop(context);
                widget.onEdit!();
              }),
        if (widget.onPrint != null)
          IconButton(
              tooltip: 'طباعة',
              icon: const Icon(Icons.print_outlined),
              onPressed: () {
                Navigator.pop(context);
                widget.onPrint!();
              }),
      ], title: Text('معاينة ${ar(index + 1)} / ${ar(widget.pages.length)}')),
      body: PageView.builder(
          controller: controller,
          itemCount: widget.pages.length,
          onPageChanged: (i) => setState(() => index = i),
          itemBuilder: (_, i) => LayoutBuilder(builder: (_, c) {
                final q = widget.pages[i],
                    p = PaperPreviewPainter(q, widget.logo,
                        stamp: widget.stamp, images: widget.images);
                final s = p.size;
                final width = c.maxWidth < c.maxHeight * s.width / s.height
                    ? c.maxWidth
                    : c.maxHeight * s.width / s.height;
                return InteractiveViewer(
                    minScale: 1,
                    maxScale: 5,
                    child: Center(
                        child: CustomPaint(
                            size: Size(width, width * s.height / s.width),
                            painter: p)));
              })),
      bottomNavigationBar: SafeArea(
          child:
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        IconButton(
            onPressed: index == 0
                ? null
                : () => controller.previousPage(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut),
            icon: const Icon(Icons.chevron_right)),
        Text('${ar(index + 1)} من ${ar(widget.pages.length)}'),
        IconButton(
            onPressed: index == widget.pages.length - 1
                ? null
                : () => controller.nextPage(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut),
            icon: const Icon(Icons.chevron_left))
      ])));
}

const imageKeys = {'logo', 'stamp', 'teacherImage', 'managerImage'};
const leftLabels = {
  'grade': 'الصف',
  'subject': 'المادة',
  'section': 'الشعبة',
  'date': 'التاريخ'
};
Map paperStyle(PaperPage p) => p.formatting?['layout'] as Map? ?? const {};
Map itemStyle(PaperPage p, String k) =>
    paperStyle(p)['items']?[k] as Map? ?? const {};
double itemScale(PaperPage p, String k) =>
    ((itemStyle(p, k)['scale'] as num? ?? 100) / 100).clamp(.2, 3.5);
double imageOpacity(PaperPage p, String k) =>
    ((itemStyle(p, k)['opacity'] as num? ?? 100) / 100).clamp(0.0, 1.0);
bool footerKey(String k) =>
    k.startsWith('stat') || ['teacher', 'principal', 'pageNo'].contains(k);
bool visibleItem(PaperPage p, String k) {
  final hidden = itemStyle(p, k)['hidden'];
  if (hidden == true) return false;
  if (k.startsWith('stat') && paperStyle(p)['stats'] == 'hide') return false;
  if (['teacher', 'principal', 'teacherImage', 'managerImage'].contains(k) &&
      paperStyle(p)['signature'] == 'hide') return false;
  if (k == 'logo' && p.v['show-logo'] == 'off' && hidden != false) return false;
  if (hidden == false) return true;
  if (k == 'stamp') return true;
  if (k == 'pageNo') return p.showPageNumber;
  if (k == 'section' && !p.hasSection && itemStyle(p, k)['text'] == null)
    return false;
  if (k == 'stat4' && !p.t.general) return false;

  final group = switch (k) {
    'bism' || 'logo' => 'header',
    'teacher' || 'principal' || 'teacherImage' || 'managerImage' => 'sign',
    _ => k.startsWith('stat') ? 'stats' : 'metadata'
  };
  return p.v['show-$group'] != 'off';
}

String elementValue(PaperPage p, String k) {
  final custom = itemStyle(p, k)['text'];
  if (custom is String && k != 'stat5') return custom;
  return switch (k) {
    'bism' => p.v['topText'] ?? 'بسم الله الرحمن الرحيم',
    'schoolLabel' => p.v['schoolLabelText'] ?? 'إدارة مدرسة',
    'school' => p.school,
    'exam' => 'قائمة امتحان ${p.field("exam")}',
    'year' => 'للعام الدراسي ${p.field("year")}',
    'round' => 'الدور (${p.field("round")})',
    'subject' => p.t.sourceSubject,
    'grade' => p.t.sourceGrade,
    'date' => p.dateText,
    'teacher' => '${p.signatureLabel} / ${p.teacher}',
    'principal' => 'مدير المدرسة / ${p.principal}',
    'pageNo' => 'صفحة ${ar(p.index + 1)} من ${ar(p.pages)}',
    'stat5' => p.statistics.last,
    _ when k.startsWith('stat') =>
      '${elementNames[k]} / ${p.field("st${k.substring(4)}").isEmpty ? "....." : ar(p.field("st${k.substring(4)}"))}',
    _ => p.field(k)
  };
}

double itemFont(PaperPage p, String k) {
  final base = k == 'pageNo'
      ? 10.0
      : footerKey(k)
          ? setting(p.v, 'footerFont', 12, 7, 18)
          : setting(p.v, 'headerFont', 13, 8, 20) + (k == 'bism' ? 4 : 0);
  return ((itemStyle(p, k)['size'] as num?)?.toDouble() ?? base) *
      itemScale(p, k);
}

Color? schoolInk(PaperPage p) => paperStyle(p)['useSchool'] == true
    ? sheetInk(paperStyle(p)['schoolColor'] ?? '#087766')
    : null;

PaperTone headingTone(PaperPage p, PaperDesign? design, Cell c) {
  final s = paperStyle(p), f = headerFormat(p, c);
  final d = ornament(p, design, 'head');
  final accent = schoolInk(p) ??
      sheetInk(p.v['headingColor']) ??
      d?.accent ??
      const Color(0xff143940);
  final ink =
      accent.a == 0 ? const Color(0xff143940) : accent.withValues(alpha: 1);
  Color tint(double n) => Color.lerp(ink, Colors.white, n)!;
  final raw =
      d?.header(gradeGroup: c.span > 1, column: paperColumnRole(p.t, c.x));
  final mode = s['headMode'];
  final base = switch (mode) {
    'plain' => Colors.white,
    'soft' => tint(c.y == 0 ? .82 : .94),
    'duo' => c.x <= p.t.nameCol ? tint(.84) : ink,
    'bold' => c.y == 0 ? ink : tint(.2),
    'auto' => c.y != 0
        ? tint(.85)
        : schoolInk(p) ?? (raw != null && raw.fill.a > 0 ? raw.fill : ink),
    _ => darkHeading(p, d)
  };
  final bg = sheetInk(f['bg']) ?? base;
  final preferred = sheetInk(f['fg']) ??
      (mode == 'plain'
          ? ink
          : mode == 'auto' && raw != null && raw.ink.a != 0
              ? raw.ink
              : Colors.white);
  final a = bg.computeLuminance() + .05, b = preferred.computeLuminance() + .05;
  return PaperTone(
      bg,
      math.max(a, b) / math.min(a, b) >= 4.5
          ? preferred
          : a > .229
              ? Colors.black
              : Colors.white);
}

typedef GridLine = ({String pattern, Color color, double width});
GridLine gridLine(PaperPage p, PaperDesign? d, bool outer) {
  final s = paperStyle(p), v = p.v, kind = outer ? 'outer' : 'inner';
  final standard = d != null && d.grid.a > 0 ? d.grid : const Color(0xff222222);
  return (
    pattern: s[kind] ??
        (v['show-grid'] == 'off'
            ? 'none'
            : !outer && d?.dotted == true
                ? 'dotted'
                : 'solid'),
    color: sheetInk(s['${kind}Color']) ??
        sheetInk(v['borderColor']) ??
        schoolInk(p) ??
        standard,
    width: ((s['${kind}Width'] as num?)?.toDouble() ??
            setting(v, 'lineWidth', .85, .2, 4))
        .clamp(.2, 4.0)
  );
}
