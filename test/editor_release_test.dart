import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:archive/archive.dart';
import 'package:exam_lists/editor_format.dart';
import 'package:exam_lists/exports.dart';
import 'package:exam_lists/model.dart';
import 'package:exam_lists/native_store.dart';
import 'package:exam_lists/paper.dart';
import 'package:exam_lists/paper_designs.dart';
import 'package:exam_lists/studio_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final templates =
      (jsonDecode(File('assets/templates.json').readAsStringSync()) as List)
          .cast<Map<String, dynamic>>()
          .map(Template.new)
          .toList();
  List<StudioList> sheets() => (makeApprovedStudioDraft(
          templates: templates,
          values: defaults(),
          edits: {},
          rosters: {},
          hasSavedDraft: false)['lists'] as List)
      .cast<Map<String, dynamic>>()
      .map(StudioList.new)
      .toList();
  String word(List<PaperPage> pages) => utf8.decode(ZipDecoder()
      .decodeBytes(makeDocx(pages))
      .findFile('word/document.xml')!
      .content);
  setUpAll(PaperDesignCatalog.load);
  test(
      'a closed on-disk school database reopens with the same grades and artwork',
      () async {
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('qawaemi-editor-test-');
    final path = '${dir.path}/exam_lists.db';
    final l = sheets().first;
    l.setCell(0, l.template.nameCol, 'أحمد');
    l.setCell(0, l.columns.length - 1, '٨٥');
    final pic = base64Encode(await File('assets/logo.png').readAsBytes());
    final original = <String, dynamic>{
      'lists': [l.data],
      'schoolIdentity': {for (final k in imageKeys) k: pic}
    };
    try {
      final db = await databaseFactoryFfi.openDatabase(path);
      try {
        final store = NativeStore(db, 'default');
        await store.open();
        await store.write(original);
        final updated = await store.read();
        final work = StudioList(updated!['lists'][0]);
        sheetLayout(work)['headMode'] = 'duo';
        work.appearance[positionKey('teacher')] = '.2,.1';
        setHeights(work, 0, [6, 14]);
        await store.write(updated);
      } finally {
        await db.close();
      }
      final reopened = await databaseFactoryFfi.openDatabase(path);
      try {
        final store = NativeStore(reopened, 'default');
        await store.open();
        final saved = (await store.read())!;
        expect(saved['schoolIdentity'], original['schoolIdentity']);
        final loaded = StudioList(saved['lists'][0]);
        expect(loaded.rows, l.rows);
        expect(loaded.data['layout']['headMode'], 'duo');
        expect(loaded.appearance[positionKey('teacher')], '.2,.1');
        expect(loaded.data['heights']['0'], .6);
      } finally {
        await reopened.close();
      }
    } finally {
      await dir.delete(recursive: true);
    }
  });

  test(
      'real Islamic, general and wide sheets fit both sizes and orientations after resizing',
      () {
    final lists = sheets();
    final islam = lists
        .firstWhere((l) => l.grade == 'الأول' && l.title.contains('الإسلامية'));
    expect(islam.columns.length, 12);
    while (islam.rows.length > 27) {
      islam.removeRow(islam.rows.length - 1);
    }
    if (islam.rows.length < 27)
      islam.insertRows(islam.rows.length, 27 - islam.rows.length);
    expect(islam.rows.length, 27);
    lists.sort((a, b) => b.columns.length.compareTo(a.columns.length));
    for (final l in [
      islam,
      lists.first,
      lists.firstWhere((l) => l.isPrimary),
      lists
          .firstWhere((l) => l.grade == 'الخامس' && l.title.contains('رياضيات'))
    ]) {
      l.setCell(0, l.template.nameCol, 'منى');
      final original = jsonEncode(l.rows);
      for (final paper in ['A4', 'A3']) {
        for (final direction in ['landscape', 'portrait']) {
          final p = l
              .pages(paper, direction,
                  margins:
                      const PaperMargins(top: 5, bottom: 7, left: 6, right: 4))
              .first;
          final r = PaperLayout(p);
          final widths = [
            for (var i = 1; i < r.xs.length; i++) r.xs[i - 1] - r.xs[i]
          ];
          final heights = [
            for (var i = 1; i < r.rowEdges.length; i++)
              r.rowEdges[i] - r.rowEdges[i - 1]
          ];
          setWidths(l, resizePair(widths, 1, 5000));
          setHeights(l, 0, resizePair(heights, 2, -5000));
          final edited = PaperLayout(l
              .pages(paper, direction,
                  margins:
                      const PaperMargins(top: 5, bottom: 7, left: 6, right: 4))
              .first);
          expect(edited.xs.last, closeTo(r.xs.last, .01));
          expect(edited.rowEdges.last, lessThanOrEqualTo(edited.footerTop));
          resetMeasures(l);
          final restored = PaperLayout(l
              .pages(paper, direction,
                  margins:
                      const PaperMargins(top: 5, bottom: 7, left: 6, right: 4))
              .first);
          expect(restored.xs[1], closeTo(r.xs[1], .01));
          expect(jsonEncode(l.rows), original);
        }
      }
    }
  });
  test('large logos and maximum margins leave room for every row in landscape',
      () {
    for (final l in sheets()) {
      l.appearance.addAll({
        'pad': '12',
        'headingFont': '18',
        'headerFont': '20',
        'logoSize': '30'
      });
      l.data['section'] = 'ب';
      final p = l
          .pages('A4', 'landscape',
              margins:
                  const PaperMargins(left: 40, right: 40, top: 40, bottom: 40))
          .first;
      final r = PaperLayout(p);
      expect(r.rowEdges.last, lessThan(r.footerTop));
      expect(r.rowHeight, greaterThan(0));
    }
  });
  test(
      'five heading modes on all 45 palettes meet contrast and preserve geometry',
      () {
    final l = sheets().first;
    final layout = sheetLayout(l);
    expect(PaperDesignCatalog.all.length, 45);
    for (final (i, d) in PaperDesignCatalog.all.indexed) {
      layout
        ..['top'] = i
        ..['bottom'] = (i + 1) % 45
        ..['head'] = (i + 2) % 45;
      for (final mode in ['auto', 'soft', 'bold', 'duo', 'plain']) {
        layout['headMode'] = mode;
        final p = l.pages('A4', 'portrait').first;
        final base = PaperDesignCatalog.find(l.style);
        expect(ornament(p, base, 'top')?.id, d.id);
        expect(ornament(p, base, 'bottom')?.id, isNot(d.id));
        for (final c in p.t.cells) {
          final tone = headingTone(p, base, c);
          final a = tone.ink.computeLuminance() + .05,
              b = tone.fill.computeLuminance() + .05;
          expect(a > b ? a / b : b / a, greaterThanOrEqualTo(4.49));
          if (mode == 'plain') expect(tone.fill, const ui.Color(0xffffffff));
        }
      }
    }
  });
  test(
      'all borders produce native Word rules, independent footer fields and valid portable backups',
      () {
    final l = sheets().first;
    final layout = sheetLayout(l);
    final items = styleBucket(layout, 'items');
    for (final key in elementNames.keys) {
      items[key] = {
        'hidden': false,
        'scale': 350,
        'font': 'Tajawal',
        'opacity': 63
      };
      l.appearance[positionKey(key)] = '1,-1';
    }
    items['school']['text'] = 'اسم تجريبي';
    l.appearance.addAll({'st1': '٢٠', 'st2': '١٥'});
    layout
      ..['stats'] = 'round'
      ..['signature'] = 'left'
      ..['innerColor'] = '#112233'
      ..['outerColor'] = '#516471'
      ..['outerWidth'] = 3.25;
    for (final pattern in {
      'solid': 'single',
      'dotted': 'dotted',
      'dashed': 'dashed',
      'double': 'double',
      'none': 'nil'
    }.entries) {
      layout['inner'] = pattern.key;
      layout['outer'] = 'double';
      final p = l.pages('A4', 'portrait').first;
      final r = PaperLayout(p);
      for (final key in elementNames.keys) {
        final rect = r.elementRect(key);
        expect(rect.left, greaterThanOrEqualTo(-.001));
        expect(rect.bottom, lessThanOrEqualTo(r.size.height + .001));
        expect(rect.right, lessThanOrEqualTo(r.size.width + .001));
        expect(rect.top, greaterThanOrEqualTo(-.001));
      }
      expect(
          r.elements['teacher']!.left, lessThan(r.elements['principal']!.left));
      expect(elementValue(p, 'stat5'), contains('٧٥'));
      expect(p.school, isNot('اسم تجريبي'));
      final document = word([p]);
      XmlDocument.parse(document);
      expect(document, contains('اسم تجريبي'));
      expect(document, contains('Tajawal'));
      expect(document, contains('<w:insideH w:val="${pattern.value}"'));
      expect(document, contains('<w:top w:val="double"'));
      expect(document, contains('112233'));
      expect(document, contains('516471'));
    }
    final data = {
      'lists': [l.data],
      'schoolIdentity': {for (final k in imageKeys) k: 'iVBORw0KGgo='}
    };
    final restored = decodeBackup(encodeBackup(data));
    expect(restored['schoolIdentity'], data['schoolIdentity']);
    expect(restored['lists'].first['layout'], layout);
    final mono = forOutput(l, 'mono', 1);
    expect(mono.data['layout']['outerColor'], isNull);
    expect(layout['outerColor'], '#516471');
  });
  test(
      'hidden signatures never embed their image bytes, stamp is independent from watermark',
      () async {
    final l = sheets().first;
    final codec = await ui
        .instantiateImageCodec(File('assets/logo.png').readAsBytesSync());
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    try {
      final style = sheetLayout(l);
      l.data['paperStyle'] = '';
      style['items'] = {
        'teacherImage': {'hidden': true},
        'managerImage': {'opacity': 37}
      };
      l.appearance['watermark'] = 'مدرسة';
      final pages = l.pages('A4', 'portrait');
      final doc = await makeEditableDocx(pages, image, (_, __) {},
          stamp: image, images: {'teacherImage': image, 'managerImage': image});
      final archive = ZipDecoder().decodeBytes(doc);
      final xml = utf8.decode(archive.findFile('word/document.xml')!.content);
      expect(xml, contains('amt="37000"'));
      expect(RegExp('amt="100000"').allMatches(xml), hasLength(2));
      expect(archive.files.where((f) => f.name.startsWith('word/media/')),
          hasLength(4));
      final pdf = await makePdf(pages, image, (_, __) {},
          stamp: image, images: {'managerImage': image});
      expect(ascii.decode(pdf.take(4).toList()), '%PDF');
    } finally {
      image.dispose();
    }
  });
}
