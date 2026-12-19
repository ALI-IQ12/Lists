part of 'exports.dart';

// Only the logo, stamp and decorative borders are pictures. All headings,
// student values, marks, metadata and signatures remain Word text.
Future<Uint8List> makeEditableDocx(
    List<PaperPage> pages, ui.Image logo, void Function(int, int) progress,
    {ui.Image? stamp, Map<String, ui.Image> images = const {}}) async {
  final media = <String, Uint8List>{};
  Future<void> add(String id, ui.Image image) async {
    if (media.containsKey(id)) return;
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw StateError('تعذّر تجهيز شعار الورقة');
    media[id] = Uint8List.sublistView(data);
  }

  if (pages.any((p) => visibleItem(p, 'logo'))) {
    await add('logo', logo);
  }
  if (stamp != null && pages.any((p) => visibleItem(p, 'stamp')))
    await add('stamp', stamp);
  for (final entry in images.entries) {
    if (pages.any((p) => visibleItem(p, entry.key)))
      await add(entry.key, entry.value);
  }
  for (final page in pages) {
    final watermark = page.v['watermark'] ?? '';
    final key = 'watermark:$watermark';
    if (watermark.isNotEmpty && !media.containsKey(key)) {
      final width = (paperSize(page.v).width * .65).ceil();
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder)..scale(2);
      PaperPainter(page, logo).text(
          canvas, watermark, ui.Rect.fromLTWH(0, 0, width.toDouble(), 70),
          font: 32, bold: true);
      final picture = recorder.endRecording();
      try {
        final image = await picture.toImage(width * 2, 140);
        try {
          await add(key, image);
        } finally {
          image.dispose();
        }
      } finally {
        picture.dispose();
      }
    }
    final design = PaperDesignCatalog.find(paperDesignId(page.v, page.t));
    if (design != null && page.v['show-ornaments'] != 'off') {
      for (final side in ['top', 'bottom']) {
        final part = ornament(page, design, side)!;
        await add(part.id, part.art);
      }
    }
  }
  final doc = _WordFile(media);
  for (final e
      in {'logo': logo, if (stamp != null) 'stamp': stamp, ...images}.entries) {
    doc.ratios[e.key] = e.value.width / e.value.height;
  }
  for (final (i, page) in pages.indexed) {
    doc.sheet(page, i);
    progress(i + 1, pages.length);
    await Future<void>.delayed(Duration.zero);
  }
  return doc.finish(pages.first);
}

Uint8List makeDocx(List<PaperPage> pages) {
  final doc = _WordFile({});
  for (final (i, page) in pages.indexed) {
    doc.sheet(page, i);
  }
  return doc.finish(pages.first);
}

String _rgb(ui.Color color) => color
    .toARGB32()
    .toRadixString(16)
    .padLeft(8, '0')
    .substring(2)
    .toUpperCase();
String? _wordColor(Map<String, String> v, String key) {
  final hex = v[key]?.replaceFirst('#', '');
  return hex != null && RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex) ? hex : null;
}

String _shading(String? color) =>
    color == null ? '' : '<w:shd w:val="clear" w:fill="$color"/>';

String _paragraph(String value,
    {int size = 18,
    int line = 300,
    String ink = '111111',
    bool bold = true,
    bool newPage = false,
    String? background,
    String align = 'center',
    String family = 'Arial',
    String art = ''}) {
  final rtl = RegExp(r'[ء-ي]').hasMatch(value);
  final safe = value.replaceAll(RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f]'), '');
  return '''<w:p><w:pPr>${newPage ? '<w:pageBreakBefore/>' : ''}${_shading(background)}${rtl ? '<w:bidi/>' : ''}<w:spacing w:before="0" w:after="0" w:line="$line" w:lineRule="exact"/><w:jc w:val="$align"/></w:pPr>$art<w:r><w:rPr><w:rFonts w:ascii="$family" w:hAnsi="$family" w:cs="$family"/>${bold ? '<w:b/><w:bCs/>' : ''}<w:color w:val="$ink"/><w:sz w:val="$size"/><w:szCs w:val="$size"/>${rtl ? '<w:rtl/>' : ''}</w:rPr><w:t xml:space="preserve">${x(safe)}</w:t></w:r></w:p>''';
}

class _WordFile {
  _WordFile(this.media);
  final Map<String, Uint8List> media;
  final body = StringBuffer();
  int drawingId = 0;
  final ratios = <String, double>{};

  String picture(String key, ui.Rect rect,
      {String crop = '', int opacity = 100000}) {
    if (!media.containsKey(key) || rect.isEmpty) return '';
    final id = ++drawingId;
    final ref = media.keys.toList().indexOf(key) + 1;
    final extent =
        'cx="${(rect.width * 9525).round()}" cy="${(rect.height * 9525).round()}"';
    return '''<w:r><w:drawing>
<wp:anchor distT="0" distB="0" distL="0" distR="0" simplePos="0" relativeHeight="$id" behindDoc="${opacity < 100000 ? 0 : 1}" locked="0" layoutInCell="1" allowOverlap="1">
<wp:simplePos x="0" y="0"/><wp:positionH relativeFrom="margin"><wp:posOffset>${(rect.left * 9525).round()}</wp:posOffset></wp:positionH>
<wp:positionV relativeFrom="margin"><wp:posOffset>${(rect.top * 9525).round()}</wp:posOffset></wp:positionV>
<wp:extent $extent/><wp:wrapNone/><wp:docPr id="$id" name="Decoration $id"/>
<a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture"><pic:pic>
<pic:nvPicPr><pic:cNvPr id="$id" name="art-$ref.png"/><pic:cNvPicPr/></pic:nvPicPr>
<pic:blipFill><a:blip r:embed="art$ref"><a:alphaModFix amt="$opacity"/></a:blip>$crop<a:stretch><a:fillRect/></a:stretch></pic:blipFill>
<pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext $extent/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr>
</pic:pic></a:graphicData></a:graphic></wp:anchor></w:drawing></w:r>''';
  }

  void sheet(PaperPage page, int index) {
    final v = page.v, t = page.t;
    final layout = PaperLayout(page);
    final design = PaperDesignCatalog.find(paperDesignId(v, t));
    final width = layout.size.width, height = layout.size.height;
    final ink = _wordColor(v, 'textColor') ??
        _rgb(design?.ink ?? const ui.Color(0xff111111));
    final art = StringBuffer();
    final background = sheetInk(v['backgroundColor']) ?? design?.paper;
    if (background != null &&
        background.a > 0 &&
        _rgb(background) != 'FFFFFF') {
      art.write(
          '<w:r><w:pict><v:rect id="paper${++drawingId}" style="position:absolute;margin-left:0pt;margin-top:0pt;width:${width * .75}pt;height:${height * .75}pt;z-index:-251658240;mso-position-horizontal-relative:margin;mso-position-vertical-relative:margin" filled="t" fillcolor="#${_rgb(background)}" stroked="f"/></w:pict></w:r>');
    }
    final ornaments = design != null && v['show-ornaments'] != 'off';
    if (ornaments) {
      final top = math.min(width * 154 / 790, layout.metadataTop - 2);
      final bottom = math.min(width * 126 / 790, height - layout.footerTop + 8);
      art.write(picture(
          ornament(page, design, 'top')!.id, ui.Rect.fromLTWH(0, 0, width, top),
          crop: '<a:srcRect b="44934"/>'));
      art.write(picture(ornament(page, design, 'bottom')!.id,
          ui.Rect.fromLTWH(0, height - bottom, width, bottom),
          crop: '<a:srcRect t="55066"/>'));
    }
    for (final key in imageKeys) {
      if (!visibleItem(page, key) || !media.containsKey(key)) continue;
      final rect = layout.elementRect(key);
      final ratio = ratios[key] ?? 1;
      final w = math.min(rect.width, rect.height * ratio);
      art.write(picture(key,
          ui.Rect.fromCenter(center: rect.center, width: w, height: w / ratio),
          opacity: (imageOpacity(page, key) * 100000).round()));
    }
    final cy =
        v['waterPosition'] == 'bottom' ? layout.footerTop - 65 : height / 2;
    if ((v['watermark'] ?? '').isNotEmpty) {
      art.write(picture(
          'watermark:${v['watermark']}',
          ui.Rect.fromCenter(
              center: ui.Offset(width / 2, cy), width: width * .65, height: 70),
          opacity: (setting(v, 'waterOpacity', 12, 2, 80) * 1000).round()));
    }
    // Anchor editable text boxes to the very same printable area as the
    // Flutter painter. No raster copy of a name, grade or label is needed.
    final style = paperStyle(page);
    final accent =
        schoolInk(page) ?? design?.accent ?? const ui.Color(0xff143940);
    String pt(double value) => '${(value * .75).toStringAsFixed(3)}pt';
    for (final k in layout.elements.keys) {
      if (imageKeys.contains(k) || !visibleItem(page, k)) continue;
      final f = itemStyle(page, k), r = layout.elementRect(k);
      final section = footerKey(k) ? 'footer' : 'title';
      final value = ar(
          '${leftLabels.containsKey(k) ? "${leftLabels[k]}   " : ""}${elementValue(page, k)}');
      final stat = k.startsWith('stat');
      final rounded = stat && style['stats'] == 'round';
      final bg = sheetInk(f['bg']) ??
          (stat
              ? (rounded
                  ? const ui.Color(0xffffffff)
                  : style['stats'] == 'bar'
                      ? ui.Color.lerp(accent, const ui.Color(0xffffffff), .9)
                      : design?.statBackground)
              : null);
      final color = sheetInk(f['fg']) ??
          sheetInk(v['textColor']) ??
          switch (k) {
            'bism' => ornament(page, design, 'top')?.bism,
            'exam' => schoolInk(page) ?? design?.title,
            _ => null
          };
      final align = switch (f['align'] ?? style['${section}Align']) {
        'left' => 'left',
        'right' => 'right',
        'middle' => 'center',
        _ => leftLabels.containsKey(k) ||
                ['director', 'schoolLabel', 'school'].contains(k)
            ? 'right'
            : 'center'
      };
      final vertical = f['dir'] == 1;
      final length = vertical ? r.height : r.width;
      final height = vertical ? r.width : r.height;
      final font = math.min(itemFont(page, k),
          math.min(height * .74, length / math.max(1, value.length * .54)));
      final line = _paragraph(value,
          size: math.max(3, (font * 1.5).round()),
          line: math.max(15, (font * 19).floor()),
          ink: color == null ? ink : _rgb(color),
          bold: f['bold'] ?? style['${section}Bold'] ?? true,
          align: align,
          family: _wordFamily(f['font'] ?? style['${section}Family']));
      final shape = rounded ? 'roundrect' : 'rect';
      final fill =
          bg == null || bg.a == 0 ? 'filled="f"' : 'fillcolor="#${_rgb(bg)}"';
      final stroke = rounded
          ? 'strokecolor="#${_rgb(accent)}" strokeweight="0.6pt"'
          : 'stroked="f"';
      final position =
          'position:absolute;margin-left:${pt(r.left)};margin-top:${pt(r.top)};width:${pt(r.width)};height:${pt(r.height)};mso-position-horizontal-relative:margin;mso-position-vertical-relative:margin;v-text-anchor:middle';
      final flow = vertical
          ? 'layout-flow:vertical;mso-layout-flow-alt:bottom-to-top'
          : '';
      art.write(
          '<w:r><w:pict><v:$shape id="field${++drawingId}" style="$position" $fill $stroke><v:textbox inset="0,0,0,0" style="$flow"><w:txbxContent>$line</w:txbxContent></v:textbox></v:$shape></w:pict></w:r>');
    }
    body.write(_paragraph('',
        line: (layout.ys.first * 15).floor(),
        newPage: index > 0,
        art: art.toString()));
    _table(page, layout, design, ink);
    body.write(_paragraph('', line: 15));
  }

  void _table(
      PaperPage page, PaperLayout layout, PaperDesign? design, String ink) {
    final t = page.t, v = page.v;
    final grid = layout.xs.map((x) => (x * 15).round()).toList();
    final inner = gridLine(page, design, false),
        outer = gridLine(page, design, true);
    final rowColor = _wordColor(v, 'rowColor');
    final textColor = _wordColor(v, 'textColor');
    final background = _wordColor(v, 'backgroundColor') ??
        (design == null ? null : _rgb(design.paper));
    final roles = List.generate(t.cols, (i) => paperColumnRole(t, i));
    final headingSize = (setting(v, 'headingFont', 10, 7, 18) * 1.5).round();
    final cellSize = (setting(v, 'cellFont', 11, 7, 18) * 1.5).round();
    // Physical left-to-right grid with the sequence column on the right.
    // This preserves vertical text in readers that mishandle bidiVisual.
    body.write(
        '<w:tbl><w:tblPr><w:tblW w:w="${grid.first - grid.last}" w:type="dxa"/><w:jc w:val="center"/><w:tblBorders>');
    for (final edge in [
      'top',
      'left',
      'bottom',
      'right',
      'insideH',
      'insideV'
    ]) {
      final rule = edge.startsWith('inside') ? inner : outer;
      final stroke = switch (rule.pattern) {
        'none' => 'nil',
        'solid' => 'single',
        'double' => 'double',
        'dashed' => 'dashed',
        _ => 'dotted'
      };
      body.write(
          '<w:$edge w:val="$stroke" w:sz="${(rule.width * 6).round().clamp(2, 96)}" w:color="${_rgb(rule.color)}"/>');
    }
    body.write('</w:tblBorders><w:tblLayout w:type="fixed"/><w:tblCellMar>');
    for (final side in ['top', 'left', 'bottom', 'right']) {
      body.write('<w:$side w:w="0" w:type="dxa"/>');
    }
    body.write('</w:tblCellMar></w:tblPr><w:tblGrid>');
    for (int i = t.cols - 1; i >= 0; i--) {
      body.write('<w:gridCol w:w="${grid[i] - grid[i + 1]}"/>');
    }
    body.write('</w:tblGrid>');
    void row(double height, {bool header = false}) {
      body.write(
          '<w:tr><w:trPr><w:cantSplit/><w:trHeight w:val="${math.max(1, (height * 15).floor())}" w:hRule="exact"/>${header ? '<w:tblHeader/>' : ''}</w:trPr>');
    }

    void cell(int col, String value, PaperTone? tone,
        {Cell? heading,
        bool continued = false,
        int bodySpan = 1,
        int bodyRows = 1,
        int r = 0}) {
      final header = heading != null;
      final span = heading?.span ?? bodySpan;
      final width = grid[col] - grid[col + span];
      final format =
          header ? headerFormat(page, heading) : page.cellStyle(r, col);
      String? hex(dynamic c) {
        final color = sheetInk(c);
        return color == null ? null : _rgb(color);
      }

      final fill = header
          ? _rgb(headingTone(page, design, heading).fill)
          : hex(format['bg']) ??
              ((r - page.start).isOdd ? rowColor : null) ??
              (tone != null && tone.fill.a > 0 ? _rgb(tone.fill) : background);
      final color = header
          ? _rgb(headingTone(page, design, heading).ink)
          : hex(format['fg']) ??
              textColor ??
              (tone != null && tone.ink.a > 0 ? _rgb(tone.ink) : ink);
      final vertical = format['dir'] == null
          ? header && heading.dir.isNotEmpty
          : format['dir'] == 1;
      final family = _wordFamily(format['font'] ??
          paperStyle(page)[header ? 'headingFamily' : 'bodyFamily']);
      final font = format['size'] is num
          ? ((format['size'] as num) * 1.5).round()
          : header
              ? headingSize
              : cellSize;

      final height = header
          ? layout.ys[heading.y + heading.rs] - layout.ys[heading.y]
          : layout.rowRect(r, col).height;
      body.write('<w:tc><w:tcPr><w:tcW w:w="$width" w:type="dxa"/>');
      if (span > 1) body.write('<w:gridSpan w:val="$span"/>');
      if ((header && heading.rs > 1) || bodyRows > 1)
        body.write('<w:vMerge w:val="${continued ? 'continue' : 'restart'}"/>');
      body.write(_shading(fill));
      // Several Word readers rotate Arabic fragments separately inside
      // merged vertical cells. Keep full Arabic words together in the grid.
      final stacked = vertical && RegExp(r'[ء-ي]').hasMatch(value);
      if (vertical && !stacked)
        body.write(
            '<w:textDirection w:val="${heading?.dir == 'tbRl' ? 'tbRl' : 'btLr'}"/>');
      body.write('<w:vAlign w:val="center"/></w:tcPr>');
      final double room = vertical && !stacked ? width / 15 : height;
      final double length = vertical && !stacked ? height : width / 15;
      final lines = stacked
          ? value
              .replaceAll('ـ', '')
              .replaceAll('(', ' (')
              .trim()
              .split(RegExp(r'\s+'))
          : [value];
      // Break long English captions inside their original cells, without
      // increasing the height of the table or changing the grading scheme.
      if (vertical &&
          heading?.translated == true &&
          value.length * headingSize * .36 > length - 4 &&
          value.contains(' ')) {
        final spaces = RegExp(' ').allMatches(value).map((m) => m.start);
        final cut = spaces.reduce((a, b) =>
            (2 * a - value.length).abs() < (2 * b - value.length).abs()
                ? a
                : b);
        lines
          ..clear()
          ..add(value.substring(0, cut))
          ..add(value.substring(cut + 1));
      }
      final longest = lines.fold<int>(1, (n, s) => math.max(n, s.length));
      final fit = ((length - 3) / (longest * .39)).floor();
      final size = math.max(
          4,
          math.min(math.min(font, fit),
              ((room - 1) * 15 / (13.5 * lines.length)).floor()));
      for (final part in lines) {
        body.write(_paragraph(part,
            size: size,
            line: (size * 13.5).floor(),
            ink: color,
            family: family,
            bold: (format['bold'] as bool?) ??
                (header
                    ? paperStyle(page)['headingBold'] != false
                    : v['bodyBold'] == 'on'),
            align: col == 0
                ? 'center'
                : switch (format['align'] ??
                    (header
                        ? paperStyle(page)['headingAlign']
                        : v['bodyAlign'])) {
                    'right' => 'right',
                    'left' || 'end' => 'left',
                    _ => 'center'
                  }));
      }
      body.write('</w:tc>');
    }

    for (int y = 0; y < t.h; y++) {
      row(layout.ys[y + 1] - layout.ys[y], header: true);
      final headers = t.cells.where((c) => c.y <= y && y < c.y + c.rs).toList()
        ..sort((a, b) => b.x.compareTo(a.x));
      for (final c in headers) {
        final group = c.span > 1 &&
            (c.label.contains('درجة') || c.label.contains('المجموع'));
        cell(
            c.x,
            c.y != y
                ? ''
                : c.translated
                    ? c.heading
                    : ar(c.heading),
            design?.header(gradeGroup: group, column: roles[c.x]),
            heading: c,
            continued: c.y != y);
      }
      body.write('</w:tr>');
    }
    for (int r = page.start; r < page.end; r++) {
      row(layout.rowRect(r, 0).height);
      for (int c = t.cols - 1; c >= 0; c--) {
        final block = layout.merges[(r, c)];
        if (block != null && c != block.c) continue;
        final continuation = block != null && block.r != r;
        cell(
            c,
            continuation
                ? ''
                : page.formatting != null && c == 1 && page.t.nameCol == 2
                    ? en(page.value(r, c))
                    : page.value(r, c),
            design?.row(r - page.start, roles[c]),
            r: block?.r ?? r,
            continued: continuation,
            bodySpan: block?.width ?? 1,
            bodyRows: block?.height ?? 1);
      }
      body.write('</w:tr>');
    }
    body.write('</w:tbl>');
  }

  Uint8List finish(PaperPage first) {
    final format = pdfFormat(first.v);
    int twips(double pt) => (pt * 20).round();
    final land = first.v['orientation'] == 'landscape';
    body.write(
        '<w:sectPr><w:pgSz w:w="${twips(format.width)}" w:h="${twips(format.height)}"${land ? ' w:orient="landscape"' : ''}/><w:pgMar w:top="${twips(format.marginTop)}" w:bottom="${twips(format.marginBottom)}" w:left="${twips(format.marginLeft)}" w:right="${twips(format.marginRight)}" w:header="0" w:footer="0" w:gutter="0"/></w:sectPr>');
    final archive = Archive();
    void add(String path, List<int> data) =>
        archive.addFile(ArchiveFile(path, data.length, data));
    void markup(String path, String content) =>
        add(path, utf8.encode('$xml$content'));
    final images = StringBuffer();
    for (final (i, png) in media.values.indexed) {
      final id = 'art${i + 1}';
      add('word/media/$id.png', png);
      images.write(
          '<Relationship Id="$id" Type="$officeRel/image" Target="media/$id.png"/>');
    }
    markup('[Content_Types].xml',
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Default Extension="png" ContentType="image/png"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>');
    markup('_rels/.rels',
        '<Relationships xmlns="$rel"><Relationship Id="rId1" Type="$officeRel/officeDocument" Target="word/document.xml"/></Relationships>');
    markup('word/_rels/document.xml.rels',
        '<Relationships xmlns="$rel">$images</Relationships>');
    markup('word/document.xml',
        '<w:document xmlns:v="urn:schemas-microsoft-com:vml" xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" xmlns:r="$officeRel" xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing" xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture"><w:body>$body</w:body></w:document>');
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }
}

String _wordFamily(dynamic name) => switch (name) {
      'Tajawal' || 'Amiri' || 'Cairo' || 'Roboto' => name as String,
      'IBMPlexSansArabic' => 'IBM Plex Sans Arabic',
      'Noto' => 'Noto Sans Arabic',
      'serif' => 'Times New Roman',
      _ => 'Arial'
    };
