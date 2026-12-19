import 'dart:convert';
import 'dart:ui' as ui;
import 'package:archive/archive.dart';
import 'package:exam_lists/approved_studio.dart';
import 'package:exam_lists/editor_format.dart';
import 'package:exam_lists/exports.dart';
import 'package:exam_lists/model.dart';
import 'package:exam_lists/native_data.dart';
import 'package:exam_lists/paper.dart';
import 'package:exam_lists/paper_designs.dart';
import 'package:exam_lists/studio_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

RecordData sheet(String id) => {
      'id': id,
      'grade': grades.first,
      'title': id,
      'design': 'formal',
      'capacity': 12,
      'students': [
        for (int i = 0; i < 12; i++)
          <String, dynamic>{
            'name': 'اسم $i',
            'code': '$i',
            'values': <String, dynamic>{'score': '${81 + i}'}
          }
      ]
    };
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('range formatting, merges, structural edits and editable Word agree',
      () {
    final l = StudioList(sheet('math'));
    final range = SheetRange((row: 2, col: 4), (row: 1, col: 3));
    expect(range.merge(l), true);
    expect(range.merge(l), false);
    range.apply(l, {'bg': '#cdefff', 'fg': '#123456', 'bold': true});
    expect(l.insertRows(0, 1), true);
    final cols = [for (final f in l.columns) Map<String, dynamic>.of(f)];
    cols.insert(3, {'key': 'new', 'label': 'مهمة', 'width': 14});
    l.replaceColumns(cols);
    final p = StudioList(jsonDecode(jsonEncode(l.data)))
        .pages('A4', 'portrait')
        .first;
    final layout = PaperLayout(p);
    expect(layout.merges[(3, 5)]?.r, 2);
    expect(layout.merges[(2, 4)]?.width, 2);
    expect(p.cellStyle(2, 4)['bg'], '#cdefff');
    expect(p.cellStyle(1, 3), isEmpty);
    final archive = ZipDecoder().decodeBytes(makeDocx([p]));
    final xml = utf8.decode(archive.findFile('word/document.xml')!.content);
    expect(xml, contains('w:fill="CDEFFF"'));
    expect(xml, contains('w:fill="143940"'));
    expect(xml, contains('w:gridSpan w:val="2"'));
    expect(xml, contains('w:vMerge w:val="restart"'));
    SheetRange((row: 2, col: 4), (row: 2, col: 4)).separate(l);
    expect(l.cellValue(3, 4), '83');
    expect(l.data['merges'], isEmpty);
    expect(resizePair([10, 30], 1, 50), [35, 5]);
    expect(resizeOne([10, 20, 10], 1, 30), [5, 30, 5]);
  });
  test(
      'heading ranges round trip through draft and Word without removing the original columns',
      () {
    final l = StudioList(sheet('math'));
    final h = l.template.cells;
    expect(l.mergeTitles(h[2], h[4], 'التحصيل'), isTrue);
    final restored = StudioList(jsonDecode(jsonEncode(l.data)));
    final merged = restored.template.cells.last;
    expect(merged.heading, 'التحصيل');
    expect(merged.span, 3);
    final xml = utf8.decode(ZipDecoder()
        .decodeBytes(makeDocx(restored.pages('A4', 'portrait')))
        .findFile('word/document.xml')!
        .content);
    expect(xml, contains('w:gridSpan w:val="3"'));
    expect(xml, contains('التحصيل'));
    restored.separateTitle(merged);
    expect(
        restored.template.cells.map((c) => c.heading), h.map((c) => c.heading));
    expect(restored.cellValue(1, 3), '82');
  });
  test('print colour and copy overrides do not affect the saved list', () {
    final l = StudioList(sheet('math'));
    final at = (row: 1, col: 3);
    SheetRange(at, at).apply(l, {'bg': '#f3f3ff', 'bold': true});
    final out = forOutput(l, 'mono', 3);
    final field = out.pages('A4', 'portrait').first.cellStyle(1, 3);
    expect(field['bg'], isNull);
    expect(field['bold'], isTrue);
    expect(out.data['printCopies'], 3);
    expect(l.data['printCopies'], isNull);
    expect(l.pages('A4', 'portrait').first.cellStyle(1, 3)['bg'], '#f3f3ff');
  });
  test('all heading palettes keep readable white text', () async {
    await PaperDesignCatalog.load();
    final l = StudioList(sheet('math'));
    final p = l.pages('A4', 'portrait').first;
    for (final design in PaperDesignCatalog.all) {
      expect(darkHeading(p, design).computeLuminance(), lessThan(.18),
          reason: design.name);
    }
  });
  testWidgets(
      'mobile paper direct editing, shared register, undo, format brush, resize and merge',
      (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 860);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final logo = (await t.runAsync(() async {
      await PaperDesignCatalog.load();
      final r = ui.PictureRecorder();
      ui.Canvas(r).drawColor(Colors.white, ui.BlendMode.src);
      final pic = r.endRecording();
      final im = await pic.toImage(20, 20);
      pic.dispose();
      return im;
    }))!;
    addTearDown(logo.dispose);
    final draft = <String, dynamic>{
      'lists': [sheet('math'), sheet('art')],
      'grade': grades.first,
      'selected': 'math'
    };
    RecordData? last;
    await t.pumpWidget(MaterialApp(
        builder: (_, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: ApprovedStudio(
            draft: draft,
            logo: logo,
            compactNavigation: true,
            onSave: (v) async {
              last = jsonDecode(jsonEncode(v));
            })));
    await t.pumpAndSettle();
    Finder key(String k) => find.byKey(ValueKey(k));
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f.first);
      await t.pumpAndSettle();
      await t.tap(f.first);
      await t.pumpAndSettle();
    }

    Future<void> button(String s) => tap(find.text(s));
    await tap(key('nav-2'));
    expect(find.byTooltip('التحرير المباشر'), findsNothing);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    expect(find.text('طباعة'), findsOneWidget);
    expect(find.text('تحميل'), findsOneWidget);
    StudioList current() => StudioList(draft['lists'][0]);
    final paper = key('approved-native-paper');
    Future<void> cell(int row, int col) async {
      final page = current().pages('A4', 'portrait').first;
      final layout = PaperLayout(page);
      final pos = layout.rowRect(row, col).center;
      await t.tapAt(t.getTopLeft(paper) +
          pos * (t.getSize(paper).width / layout.size.width));
      await t.pumpAndSettle();
    }

    Future<void> heading(int col) async {
      final page = current().pages('A4', 'portrait').first;
      final layout = PaperLayout(page);
      final pos =
          layout.headerRect(page.t.cells.firstWhere((h) => h.x == col)).center;
      await t.tapAt(t.getTopLeft(paper) +
          pos * (t.getSize(paper).width / layout.size.width));
      await t.pumpAndSettle();
    }

    await heading(3);
    await button('دمج عناوين الأعمدة');
    await heading(4);
    await t.enterText(find.byType(TextFormField).first, 'التقييم');
    await button('حفظ');
    expect(current().template.cells.last.heading, 'التقييم');
    await heading(3);
    await button('فك الدمج');
    expect(current().template.cells.length, 5);
    await cell(0, 2);
    expect(find.text('تحديد نطاق'), findsOneWidget);
    await t.enterText(key('direct-value'), 'نور');
    await tap(key('direct-apply'));
    expect(last!['lists'][1]['students'][0]['name'], 'نور');
    expect(current().cellValue(0, 3), '81');
    await button('تراجع');
    expect(current().cellValue(0, 2), 'اسم 0');
    await button('إعادة');
    expect(current().cellValue(0, 2), 'نور');
    await cell(1, 3);
    await button('خط عريض');
    await button('فرشاة التنسيق');
    await cell(2, 3);
    await button('إنهاء');
    expect(current().pages('A4', 'portrait').first.cellStyle(2, 3)['bold'],
        isTrue);
    await cell(1, 3);
    await button('تحديد نطاق');
    await cell(2, 4);
    await button('دمج الخلايا');
    await button('متابعة');
    expect(current().data['merges'], hasLength(1));
    await cell(1, 3);
    await button('فك الدمج');
    expect(current().data['merges'], isEmpty);
    expect(key('col-edge-3'), findsNothing);
    expect(key('row-edge-4'), findsNothing);
    expect(key('move-school'), findsNothing);
    final before = jsonEncode(current().data);
    final layout = PaperLayout(current().pages('A4', 'portrait').first);
    final scale = t.getSize(paper).width / layout.size.width;
    final cross =
        t.getTopLeft(paper) + Offset(layout.xs[3], layout.rowEdges[4]) * scale;
    await t.dragFrom(cross, const Offset(0, -90));
    await t.pumpAndSettle();
    final center = t.getCenter(paper);
    final a = await t.startGesture(center - const Offset(40, 0), pointer: 31);
    final b = await t.startGesture(center + const Offset(40, 0), pointer: 32);
    for (int i = 0; i < 8; i++) {
      await a.moveBy(const Offset(-6, 0));
      await b.moveBy(const Offset(6, 0));
      await t.pump();
    }
    await a.up();
    await b.up();
    await t.pumpAndSettle();
    expect(find.text('١٠٠٪'), findsNothing);
    await t.dragFrom(center, const Offset(-70, 0));
    await t.pumpAndSettle();
    expect(jsonEncode(current().data), before);
    await button('تعديل المقاسات');
    await t.drag(key('col-edge-3'), const Offset(30, 0));
    await t.pumpAndSettle();
    await button('إلغاء');
    expect(jsonEncode(current().data), before);
    await button('تعديل المقاسات');
    await t.dragFrom(t.getCenter(key('col-edge-3')), const Offset(32, 0));
    await t.pumpAndSettle();
    expect(jsonEncode(current().data), before);
    await t.drag(key('row-edge-4'), const Offset(0, 36));
    await t.pumpAndSettle();
    await button('اعتماد التعديلات');
    expect(key('row-edge-4'), findsNothing);
    expect(current().data['customColumns'], isNotEmpty);
    expect(current().data['heights'], isNotEmpty);
    await button('الأساليب');
    await button('اعتماد التعديلات');
    await button('الجدول');
    await tap(key('field-0-2'));
    await t.enterText(key('entry-input'), 'قمر');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(current().cellValue(0, 2), 'قمر');
    expect(current().cellValue(0, 3), '81');
    await button('الورقة');
    await button('تحريك العناصر');
    await button('البسملة');
    await button('اسم المدرسة');
    await t.drag(key('move-school'), const Offset(18, 58));
    await t.pumpAndSettle();
    await button('اعتماد التعديلات');
    expect(current().appearance['pos|school'], isNotEmpty);
    await button('تبديل القائمة');
    await button('جميع القوائم');
    expect(find.text('الجدول'), findsNothing);
    expect(find.text('١ من ٢'), findsOneWidget);
    await tap(find.byTooltip('الورقة التالية'));
    expect(find.text('art'), findsOneWidget);
    await button('تحميل');
    expect(find.textContaining('٢ ورقة'), findsOneWidget);
    await tap(find.byTooltip('إغلاق النافذة'));
    await button('تبديل القائمة');
    await button('math');
    expect(find.text('الجدول'), findsOneWidget);
    expect(current().cellValue(0, 2), 'قمر');

    final beforeStyle = jsonEncode(current().data);
    await button('الأساليب');
    await button('داكن');
    await button('بلونين');
    await button('إلغاء');
    expect(jsonEncode(current().data), beforeStyle);
    await button('الأساليب');
    await button('داكن');
    await button('هادئ');
    final preset =
        find.widgetWithText(TextFormField, 'حفظ نسخة في «تصاميمي» (اختياري)');
    await t.ensureVisible(preset);
    await t.pumpAndSettle();
    await t.enterText(preset, 'نمط تجريبي');
    await button('اعتماد التعديلات');
    expect(current().data['layout']['headMode'], 'soft');
    expect(last!['savedStyles']['نمط تجريبي']['layout']['headMode'], 'soft');
    await button('القائمة');
    await button('نسخ التصميم');
    await button('جميع قوائم الصف ${grades.first}');
    expect(last!['lists'][1]['layout']['headMode'], 'soft');
    await button('الترويسة');
    expect(find.text('عناصر الورقة'), findsOneWidget);
    expect(find.text('تخصيص الورقة'), findsNothing);
    await button('اسم المدرسة');
    final name =
        find.widgetWithText(TextFormField, 'النص المعروض في القائمة الحالية');
    await t.enterText(name, 'اسم على الورقة فقط');
    await button('تطبيق');
    expect(current().text('school'), isEmpty);
    expect(elementValue(current().pages('A4', 'portrait').first, 'school'),
        'اسم على الورقة فقط');
    final beforeMove = jsonEncode(current().data);
    await button('تحريك العناصر');
    await t.drag(key('move-bism'), const Offset(0, 70));
    await t.pumpAndSettle();
    await button('إلغاء');
    expect(jsonEncode(current().data), beforeMove);
    await button('تعديل المقاسات');
    await button('استعادة المقاسات الأصلية');
    await tap(find.byTooltip('تراجع'));
    await tap(find.byTooltip('إعادة'));
    await button('اعتماد التعديلات');
    expect(current().data['heights'], isNull);
    await button('تراجع');
    expect(current().data['heights'], isNotEmpty);
    await button('إعادة');
    expect(current().data['heights'], isNull);
    expect(t.takeException(), isNull);
  });
}
