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
  if (design?.id != page.formatting?['paperStyle'] || style?[side] is! int)
    return design;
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
      'Cairo' => 'Cairo',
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
  PaperPreviewPainter(PaperPage page, ui.Image logo, {ui.Image? stamp})
      : _paper = PaperPainter(page, logo, stamp: stamp),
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
  'logo': 'شعار الجمهورية',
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
  'teacher': 'معلم المادة',
  'principal': 'مدير المدرسة',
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
    final logo =
        v['show-logo'] == 'off' ? 0.0 : setting(v, 'logoSize', 16, 9, 30) * mm;
    final col = (size.width - 2 * pad) / 3;
    final line = math.max(18.0, setting(v, 'headerFont', 13, 8, 20) * 1.6);
    final y = pad + (v['show-header'] == 'off' ? 6 : 26 + logo + 6);
    metadataTop = y;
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
      ['grade', 'subject', if (page.hasSection) 'section', 'date']
    ];
    // The metadata keeps one RTL start line. Shortening this column moves
    // its right edge left by about 4 mm on a portrait A4 sheet.
    final metadataInset = math.min(20.0, size.width * .025);
    for (var g = 0; g < groups.length; g++) {
      final width = g == 2 ? col - metadataInset : col;
      for (var i = 0; i < groups[g].length; i++) {
        final key = groups[g][i];
        if (key == 'section' && !page.hasSection) continue;
        elements[key] = Rect.fromLTWH(
            size.width - pad - (g + 1) * col, y + i * line, width, line);
      }
    }
    ys = [
      y +
          (v['show-metadata'] == 'off' ? 0 : (page.hasSection ? 4 : 3) * line) +
          8
    ];
    for (final h in heights) {
      ys.add(ys.last + h);
    }
    bodyTop = ys.last;
    footerTop = size.height - pad - 64 - (page.showPageNumber ? 16 : 0);
    final rowScale = setting(v, 'rowHeightScale', 100, 40, 100) / 100;
    rowHeight = math.max(
        1.0,
        (footerTop - 8 - bodyTop) *
            rowScale /
            math.max(1, page.rowsOnSheet ?? page.end - page.start));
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
    final sw = (size.width - 2 * pad) / page.statistics.length;
    for (var i = 0; i < page.statistics.length; i++) {
      final id = i == page.statistics.length - 1 ? 'stat5' : 'stat$i';
      elements[id] =
          Rect.fromLTWH(size.width - pad - (i + 1) * sw, footerTop, sw, 22);
    }
    elements['teacher'] =
        Rect.fromLTWH(size.width / 2, footerTop + 25, size.width / 2 - pad, 23);
    elements['principal'] =
        Rect.fromLTWH(pad, footerTop + 25, size.width / 2 - pad, 23);
  }
  Rect elementRect(String key) {
    final r = elements[key]!;
    final parts = (positionValue(page.v, page.t.id, key) ?? '0,0').split(',');
    final dx = double.tryParse(parts.first) ?? 0,
        dy = parts.length > 1 ? double.tryParse(parts[1]) ?? 0 : 0;
    final w = r.width;
    final h =
        r.height; // normalized displacement, independent of paper orientation
    // Allow moving a centered single line horizontally, while keeping its anchor on the page.
    final moved = r.shift(Offset(dx * size.width, dy * size.height));
    final cx = moved.center.dx.clamp(pad / 2, size.width - pad / 2).toDouble();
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
  final String? selectedElement;
  final PaperLayout layout;
  PaperPainter(this.page, this.logo,
      {this.stamp, this.selectedElement, this.pdfRules})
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
    p.paint(canvas, Offset(1.5, (height - p.height) / 2));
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
    final showHeader = v['show-header'] != 'off',
        showMetadata = v['show-metadata'] != 'off';
    final showStats = v['show-stats'] != 'off',
        showSign = v['show-sign'] != 'off';
    final customInk = _paperColor(v, 'textColor'),
        customBorder = _paperColor(v, 'borderColor');
    final showGrid = v['show-grid'] != 'off';
    final foreground = customInk ?? design?.ink ?? const Color(0xff111111);
    final frame = customBorder ??
        (design != null
            ? design.frame
            : active('colorFrame')
                ? base
                : Colors.black);
    final grid = customBorder ??
        (design != null
            ? visible(design.grid, const Color(0xffa0afb1))
            : active('colorFrame')
                ? shade(.83)
                : const Color(0xff222222));
    final border = Paint()
      ..color = showGrid ? grid : Colors.transparent
      ..style = PaintingStyle.stroke
      ..strokeWidth = setting(v, 'lineWidth', .85, .3, 3);
    final hf = setting(v, 'headerFont', 13, 8, 20),
        ff = setting(v, 'footerFont', 12, 7, 18),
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
    void element(String key, String value,
        {double? font, TextAlign align = TextAlign.center, Color? color}) {
      if (boxes.containsKey(key))
        text(canvas, value, layout.elementRect(key),
            font: font ?? hf,
            family: sheetFont(page.formatting?["layout"]?["titleFamily"]),
            bold: true,
            align: align,
            color: customInk ?? color ?? foreground);
    }

    void metadata(String key, String label, String value) {
      if (!boxes.containsKey(key)) return;
      final r = layout.elementRect(key),
          labelWidth = math.min(r.width * .37, math.max(52.0, hf * 4.2));
      final color = customInk ?? metaColors?[2].ink ?? foreground;
      final labelBox =
          Rect.fromLTRB(r.right - labelWidth, r.top, r.right, r.bottom);
      final valueBox =
          Rect.fromLTRB(r.left, r.top, labelBox.left - 4, r.bottom);
      text(canvas, label, labelBox,
          font: hf, bold: true, align: TextAlign.right, color: color);
      text(canvas, value, valueBox,
          font: hf, bold: true, align: TextAlign.right, color: color);
    }

    if (showHeader) {
      element('bism', v['topText'] ?? 'بسم الله الرحمن الرحيم',
          font: hf + 4, color: design?.bism);
      final logoRect = layout.elementRect('logo');
      if (design != null && v['show-logo'] != 'off') {
        final seal = logoRect.inflate(2);
        canvas.drawOval(seal, Paint()..color = Colors.white);
        if (design.seal.a > 0) {
          canvas.drawOval(
              seal,
              Paint()
                ..color = design.seal
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.1);
        }
      }
      if (v['show-logo'] != 'off')
        canvas.drawImageRect(
            logo,
            Rect.fromLTWH(0, 0, logo.width.toDouble(), logo.height.toDouble()),
            logoRect,
            _imageInk(page));
    }
    if (showMetadata) {
      final adminInk = metaColors?[0].ink;
      final examInk = metaColors?[1].ink;
      element('director', page.field('director'),
          align: TextAlign.right, color: adminInk);
      element('schoolLabel', v['schoolLabelText'] ?? 'إدارة مدرسة',
          align: TextAlign.right, color: adminInk);
      element('school', page.school, align: TextAlign.right, color: adminInk);
      element('exam', 'قائمة امتحان ' + page.field('exam'),
          color: design?.title ?? examInk);
      element('year', 'للعام الدراسي ' + page.field('year'), color: examInk);
      element('round', 'الدور (' + page.field('round') + ')', color: examInk);
      metadata('grade', 'الصف', page.t.sourceGrade);
      metadata('subject', 'المادة', page.t.sourceSubject);
      metadata('date', 'التاريخ', page.dateText);
      if (page.hasSection)
        metadata('section', 'الشعبة', page.field('section').trim());
    }

    void ruleRect(Rect rect, Paint pen) {
      if (pdfRules == null) {
        canvas.drawRect(rect, pen);
      } else if (pen.color.a > 0) {
        pdfRules!.add((rect: rect, color: pen.color, width: pen.strokeWidth));
      }
    }

    void ruleLine(Offset a, Offset b, Paint pen) {
      if (pdfRules == null) {
        canvas.drawLine(a, b, pen);
      } else if (pen.color.a > 0) {
        pdfRules!.add((
          rect: Rect.fromPoints(a, b),
          color: pen.color,
          width: pen.strokeWidth
        ));
      }
    }

    final roles =
        List.generate(page.t.cols, (index) => paperColumnRole(page.t, index));
    for (final cell in page.t.cells) {
      final rect = layout.headerRect(cell);
      final format = headerFormat(page, cell);
      fill(canvas, rect, darkHeading(page, design));
      ruleRect(rect, border);
      text(canvas, cell.heading, rect.deflate(1),
          english: cell.translated,
          font: (format['size'] as num?)?.toDouble() ?? tf,
          family: sheetFont(
              format['font'] ?? page.formatting?['layout']?['headingFamily']),
          bold: format['bold'] != false,
          vertical:
              format['dir'] == null ? cell.dir.isNotEmpty : format['dir'] == 1,
          reverse: cell.dir == 'tbRl',
          color: Colors.white,
          align: switch (format['align']) {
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
          final rule = Paint()
            ..color = showGrid
                ? customBorder ?? visible(tone.rule, grid)
                : Colors.transparent
            ..strokeWidth = border.strokeWidth;
          if (design!.dotted) {
            for (double x = rect.left; x < rect.right; x += 4) {
              ruleLine(Offset(x, rect.bottom),
                  Offset(math.min(x + 1.1, rect.right), rect.bottom), rule);
            }
          } else {
            ruleLine(rect.bottomLeft, rect.bottomRight, rule);
          }
          if (design.verticalRules || j == 0 || j == page.t.cols - 1) {
            ruleLine(rect.topLeft, rect.bottomLeft, border);
            if (j == 0) ruleLine(rect.topRight, rect.bottomRight, border);
          }
          if (j == 0 && design.indexFill.a > 0 && bg == null) {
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
          ruleRect(rect, border);
        }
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

    final foot = layout.footerTop;
    if (showStats && design != null) {
      fill(canvas, Rect.fromLTWH(p, foot, s.width - 2 * p, 22),
          design.statBackground);
    } else if ((showStats || showSign) && active('colorFoot')) {
      fill(canvas, Rect.fromLTWH(p, foot, s.width - 2 * p, 48),
          shade(strength * .55));
    }
    if (showStats)
      for (int i = 0; i < page.statistics.length; i++) {
        final key = i == page.statistics.length - 1 ? 'stat5' : 'stat$i';
        final tone = design?.statistics[i % design.statistics.length];
        if (tone != null)
          fill(canvas, layout.elementRect(key).deflate(.6), tone.fill);
        element(key, page.statistics[i], font: ff, color: tone?.ink);
      }
    if (showSign)
      for (final entry in ['teacher', 'principal'].indexed) {
        final tone = design?.signatures[entry.$1];
        if (tone != null)
          fill(canvas, layout.elementRect(entry.$2).deflate(.6), tone.fill);
        final label =
            entry.$2 == 'teacher' ? page.signatureLabel : 'مدير المدرسة';
        final value = entry.$2 == 'teacher' ? page.teacher : page.principal;
        element(entry.$2, '$label / $value', font: ff, color: tone?.ink);
      }
    if (page.showPageNumber)
      text(canvas, 'صفحة ' + ar(page.index + 1) + ' من ' + ar(page.pages),
          Rect.fromLTWH(p, foot + 50, s.width - 2 * p, 16),
          font: 10, color: foreground);
    final opacity = setting(v, 'waterOpacity', 12, 2, 80) / 100;
    final cy = v['waterPosition'] == 'bottom' ? foot - 65 : s.height / 2;
    final water = Rect.fromCenter(
        center: Offset(s.width / 2, cy), width: s.width * .65, height: 70);
    if ((v['watermark'] ?? '').isNotEmpty)
      text(canvas, v['watermark']!, water,
          font: 32, bold: true, color: Colors.black.withValues(alpha: opacity));
    if (stamp != null) {
      final image = stamp!;
      final target = Rect.fromCenter(
          center: Offset(s.width * .75, cy), width: 90, height: 90);
      canvas.drawImageRect(
          image,
          Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
          target,
          Paint()..color = Colors.white.withValues(alpha: opacity));
    }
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
  final int initialPage;
  final VoidCallback? onEdit, onPrint;
  const FullPaperPreview(
      {super.key,
      required this.pages,
      required this.logo,
      this.stamp,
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
                        stamp: widget.stamp);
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
