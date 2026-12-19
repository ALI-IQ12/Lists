import 'dart:convert';
import 'dart:io' as io show ZLibEncoder;
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/src/pdf/format/num.dart' show PdfNum;
import 'package:pdf/src/pdf/obj/xobject.dart' show PdfXObject;

import 'model.dart';
import 'paper.dart';
import 'paper_designs.dart';

part 'editable_word.dart';

PdfPageFormat pdfFormat(Map<String, String> values) {
  final paper = values['size'] == 'A3' ? PdfPageFormat.a3 : PdfPageFormat.a4;
  final oriented =
      values['orientation'] == 'landscape' ? paper.landscape : paper;
  final margins = PaperMargins.fromPaper(values);
  return PdfPageFormat(oriented.width, oriented.height,
      marginTop: margins.top * PdfPageFormat.mm,
      marginRight: margins.right * PdfPageFormat.mm,
      marginBottom: margins.bottom * PdfPageFormat.mm,
      marginLeft: margins.left * PdfPageFormat.mm);
}

// The public PdfImage factory stores every uncompressed RGB bitmap until
// the entire document is saved. Feed it an already-deflated image instead.
class _SheetImage extends PdfXObject implements PdfImage {
  _SheetImage(PdfDocument document, this.width, this.height)
      : super(document, '/Image', isBinary: true) {
    params['/Width'] = PdfNum(width);
    params['/Height'] = PdfNum(height);
    params['/ColorSpace'] = const PdfName('/DeviceRGB');
    params['/BitsPerComponent'] = const PdfNum(8);
    params['/Filter'] = const PdfName('/FlateDecode');
  }
  @override
  final int width;
  @override
  final int height;
  @override
  PdfImageOrientation get orientation => PdfImageOrientation.topLeft;
  @override
  String get name => '/I$objser';
}

typedef _Sheet = ({PdfImage image, List<PaperRule> rules});

Future<_Sheet> _renderSheet(PdfDocument document, PaperPage page, ui.Image logo,
    ui.Image? stamp, Map<String, ui.Image> images) async {
  final size = paperSize(page.v);
  const scale = 300 / 96;
  final width = (size.width * scale).round(),
      height = (size.height * scale).round();
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder)
    ..scale(width / size.width, height / size.height);
  final rules = <PaperRule>[];
  PaperPainter(page, logo, stamp: stamp, images: images, pdfRules: rules)
      .paint(canvas, size);
  final picture = recorder.endRecording();
  final image = await _compressPicture(document, picture, width, height);
  return (image: image, rules: rules);
}

Future<PdfImage> _compressPicture(
    PdfDocument document, ui.Picture picture, int width, int height) async {
  final image = _SheetImage(document, width, height);
  final sink = io.ZLibEncoder().startChunkedConversion(
      ByteConversionSink.withCallback(image.buf.putBytes));
  // Render in bounded strips. A3 landscape must not require a full 70 MB
  // framebuffer, and every strip contributes to a single seamless image.
  const bandHeight = 256;
  final rgb = Uint8List(width * bandHeight * 3);
  try {
    for (int y = 0; y < height; y += bandHeight) {
      final rows = math.min(bandHeight, height - y);
      final band = ui.PictureRecorder();
      ui.Canvas(band)
        ..translate(0, -y.toDouble())
        ..drawColor(const ui.Color(0xffffffff), ui.BlendMode.src)
        ..drawPicture(picture);
      final part = band.endRecording();
      final ui.Image tile;
      try {
        tile = await part.toImage(width, rows);
      } finally {
        part.dispose();
      }
      final ByteData? data;
      try {
        data = await tile.toByteData(format: ui.ImageByteFormat.rawRgba);
      } finally {
        tile.dispose();
      }
      if (data == null) throw StateError('تعذّر رسم الورقة');
      final rgba = Uint8List.sublistView(data);
      for (int src = 0, dst = 0; src < rgba.length; src += 4) {
        rgb[dst++] = rgba[src];
        rgb[dst++] = rgba[src + 1];
        rgb[dst++] = rgba[src + 2];
      }
      sink.add(Uint8List.sublistView(rgb, 0, width * rows * 3));
    }
  } finally {
    picture.dispose();
    sink.close();
  }
  return image;
}

Future<Uint8List> makeSeatingPdf(bool landscape, int count,
    void Function(int, ui.Canvas, ui.Size) draw) async {
  final format = landscape ? PdfPageFormat.a4.landscape : PdfPageFormat.a4;
  final dimensions = ui.Size(format.width, format.height);
  final doc = PdfDocument();
  const scale = 3.0;
  for (var i = 0; i < count; i++) {
    final recorder = ui.PictureRecorder();
    draw(i, ui.Canvas(recorder)..scale(scale), dimensions);
    final image = await _compressPicture(doc, recorder.endRecording(),
        (dimensions.width * scale).ceil(), (dimensions.height * scale).ceil());
    PdfPage(doc, pageFormat: format)
        .getGraphics()
        .drawImage(image, 0, 0, format.width, format.height);
    await Future<void>.delayed(Duration.zero);
  }
  return doc.save();
}

Future<Uint8List> makePdf(
    List<PaperPage> pages, ui.Image logo, void Function(int, int) progress,
    {ui.Image? stamp, Map<String, ui.Image> images = const {}}) async {
  final doc = PdfDocument();
  final sheets = Map<PaperPage, _Sheet>.identity();
  for (final (i, page) in pages.indexed) {
    final sheet =
        sheets[page] ??= await _renderSheet(doc, page, logo, stamp, images);
    final format = pdfFormat(page.v);
    final graphics = PdfPage(doc, pageFormat: format).getGraphics();
    graphics.drawImage(sheet.image, format.marginLeft, format.marginBottom,
        format.availableWidth, format.availableHeight);
    // Keep the table lines sharp at any zoom. The native painter supplies
    // identical coordinates for merged headings, custom widths and dotted rows.
    const points = 72 / 96;
    for (final rule in sheet.rules) {
      final rect = rule.rect;
      final x = format.marginLeft + rect.left * points;
      final y = format.height - format.marginTop - rect.bottom * points;
      graphics
        ..setStrokeColor(PdfColor.fromInt(rule.color.toARGB32()))
        ..setLineWidth(rule.width * points);
      if (rect.isEmpty) {
        graphics.drawLine(
            x, y, x + rect.width * points, y + rect.height * points);
      } else {
        graphics.drawRect(x, y, rect.width * points, rect.height * points);
      }
      graphics.strokePath();
    }
    progress(i + 1, pages.length);
  }
  return doc.save();
}

String x(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');
const xml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
const rel = 'http://schemas.openxmlformats.org/package/2006/relationships';
const officeRel =
    'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
Uint8List pack(Map<String, String> files) {
  final a = Archive();
  for (final e in files.entries) {
    final b = utf8.encode(e.value);
    a.addFile(ArchiveFile(e.key, b.length, b));
  }
  return Uint8List.fromList(ZipEncoder().encode(a));
}

String colName(int i) {
  String s = '';
  for (i++; i > 0; i = (i - 1) ~/ 26) {
    s = String.fromCharCode(65 + (i - 1) % 26) + s;
  }
  return s;
}

Uint8List makeXlsx(List<PaperPage> pages) {
  final files = <String, String>{};
  final types = StringBuffer(), sheets = StringBuffer(), rels = StringBuffer();
  for (int k = 0; k < pages.length; k++) {
    final q = pages[k], t = q.t, n = k + 1;
    types.write(
        '<Override PartName="/xl/worksheets/sheet$n.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>');
    sheets.write(
        '<sheet name="${x('${q.t.grade} $n')}" sheetId="$n" r:id="rId$n"/>');
    rels.write(
        '<Relationship Id="rId$n" Type="$officeRel/worksheet" Target="worksheets/sheet$n.xml"/>');
    final rows = <int, Map<int, (String, int)>>{}, merges = <String>[];
    void set(int r, int c, String s, [int style = 0, bool translated = false]) {
      (rows[r] ??= {})[c] = (translated ? s : ar(s), style);
    }

    void merge(int r, int c, int re, int ce) {
      if (r != re || c != ce) merges.add('${colName(c)}$r:${colName(ce)}$re');
    }

    final title = [
      'بسم الله الرحمن الرحيم',
      '${q.field('director')} — إدارة مدرسة ${q.school}',
      'قائمة امتحان ${q.field('exam')} — العام الدراسي ${q.field('year')} — الدور ${q.field('round')}',
      'الصف / ${q.gradeText} — المادة / ${t.sourceSubject} — التاريخ / ${q.dateText}'
    ];
    for (int i = 0; i < title.length; i++) {
      set(i + 1, 0, title[i], 1);
      merge(i + 1, 0, i + 1, t.cols - 1);
    }
    const offset = 5;
    for (final c in t.cells) {
      set(offset + c.y, c.x, c.heading, c.dir.isEmpty ? 1 : 2, c.translated);
      merge(offset + c.y, c.x, offset + c.y + c.rs - 1, c.x + c.span - 1);
    }
    for (int r = q.start; r < q.end; r++) {
      for (int c = 0; c < t.cols; c++) {
        set(offset + t.h + r - q.start, c, q.value(r, c), 3);
      }
    }
    final foot = offset + t.h + q.end - q.start;
    set(foot, 0, q.statistics.join('    '), 1);
    merge(foot, 0, foot, t.cols - 1);
    set(
        foot + 1,
        0,
        '${t.general ? 'مرشد الصف' : 'معلم المادة'} / ${q.teacher}         مدير المدرسة / ${q.principal}',
        1);
    merge(foot + 1, 0, foot + 1, t.cols - 1);
    final data = StringBuffer();
    final keys = rows.keys.toList()..sort();
    for (final r in keys) {
      data.write(
          '<row r="$r"${r >= offset && r < offset + t.h ? ' ht="48" customHeight="1"' : ''}>');
      final cs = rows[r]!.keys.toList()..sort();
      for (final c in cs) {
        final val = rows[r]![c]!;
        data.write(
            '<c r="${colName(c)}$r" s="${val.$2}" t="inlineStr"><is><t xml:space="preserve">${x(val.$1)}</t></is></c>');
      }
      data.write('</row>');
    }
    files['xl/worksheets/sheet$n.xml'] =
        '$xml<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetViews><sheetView workbookViewId="0" rightToLeft="1"/></sheetViews><cols>${List.generate(t.cols, (i) => '<col min="${i + 1}" max="${i + 1}" width="${(t.weights[i] * 8).clamp(5, 40)}" customWidth="1"/>').join()}</cols><sheetData>$data</sheetData><mergeCells count="${merges.length}">${merges.map((m) => '<mergeCell ref="$m"/>').join()}</mergeCells><pageMargins left="0.39" right="0.39" top="0.39" bottom="0.39" header="0" footer="0"/><pageSetup paperSize="${q.v['size'] == 'A3' ? 8 : 9}" orientation="${q.v['orientation']}" fitToWidth="1" fitToHeight="1"/></worksheet>';
  }
  files.addAll({
    '[Content_Types].xml':
        '$xml<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>$types</Types>',
    '_rels/.rels':
        '$xml<Relationships xmlns="$rel"><Relationship Id="rId1" Type="$officeRel/officeDocument" Target="xl/workbook.xml"/></Relationships>',
    'xl/workbook.xml':
        '$xml<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="$officeRel"><sheets>$sheets</sheets></workbook>',
    'xl/_rels/workbook.xml.rels':
        '$xml<Relationships xmlns="$rel">$rels<Relationship Id="style1" Type="$officeRel/styles" Target="styles.xml"/></Relationships>',
    'xl/styles.xml':
        '$xml<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><fonts count="2"><font><sz val="11"/><name val="Arial"/></font><font><b/><sz val="11"/><name val="Arial"/></font></fonts><fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills><borders count="2"><border/><border><left style="thin"/><right style="thin"/><top style="thin"/><bottom style="thin"/></border></borders><cellStyleXfs count="1"><xf/></cellStyleXfs><cellXfs count="4"><xf fontId="0" fillId="0" borderId="0" xfId="0"/><xf fontId="1" fillId="0" borderId="1" xfId="0" applyAlignment="1"><alignment horizontal="center" vertical="center" wrapText="1"/></xf><xf fontId="1" fillId="0" borderId="1" xfId="0" applyAlignment="1"><alignment horizontal="center" vertical="center" textRotation="90" wrapText="1"/></xf><xf fontId="0" fillId="0" borderId="1" xfId="0" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf></cellXfs></styleSheet>'
  });
  return pack(files);
}
