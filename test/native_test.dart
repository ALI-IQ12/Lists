import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:exam_lists/approved_studio.dart';
import 'package:exam_lists/exports.dart';
import 'package:exam_lists/model.dart';
import 'package:exam_lists/native_data.dart';
import 'package:exam_lists/native_store.dart';
import 'package:exam_lists/paper_designs.dart';
import 'package:exam_lists/seating.dart';
import 'package:exam_lists/seating_painter.dart';
import 'package:exam_lists/studio_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

List<List<RecordData>> rolls(int n) => List.generate(
    6,
    (g) => List.generate(
        n, (i) => <String, dynamic>{'name': 'تلميذ $g $i', 'code': '$i'}));
RecordData previous() {
  final data = <String, dynamic>{
    'id': 'm0',
    'title': 'الرياضيات',
    'g': 0,
    'name': 2,
    'code': 1,
    'h': 1,
    'widths': [1, 2, 4, 2],
    'count': 4,
    'capacity': 3,
    'heads': [
      for (final (i, k) in ['ت', 'القيد', 'الاسم', 'الدرجة'].indexed)
        {'x': i, 'y': 0, 'span': 1, 'rs': 1, 'label': k, 'dir': 0}
    ],
    'values': {
      '0': {'3': '٩١'},
      '3': {'3': '٨٠'}
    },
    'style': {'theme': 0},
    'status': 'live'
  };
  return {
    'version': 18,
    'school': {'name': 'مدرستي', 'director': 'حسن'},
    'active': 'm0',
    'advisors': List.filled(6, ''),
    'roster': [
      for (final r in rolls(4))
        [
          for (final p in r) {'n': p['name'], 'no': p['code']}
        ]
    ],
    'seating': {
      'cols': 1,
      'picks': [
        [0, 3],
        null,
        null,
        null,
        null,
        null
      ]
    },
    'lists': [
      data,
      {
        ...data,
        'id': 'm1',
        'ownRoster': [
          {'n': 'علي', 'no': '٤'}
        ]
      },
      {...data, 'id': 'm2', 'status': 'trash'}
    ]
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('single lane, quotas and sector overrides survive restart', () {
    final p = SeatingPlan(rolls(17), {'cols': 1, 'sheetSize': 8});
    p.setPage(p.pages.first, count: 6, sector: 35);
    final copy = SeatingPlan(rolls(17), p.toJson());
    expect(copy.cols, 1);
    expect(copy.pages.map((e) => e.count), [6, 8, 3]);
    expect(copy.pages.first.sector, 35);
    expect(copy.gridRows, 8);
    expect(
        copy.pages
            .expand((p) => p.columns(1).single)
            .map((d) => d.single!.number),
        List.generate(17, (i) => i + 1));
  });
  test(
      'alternating numbering starts in the right lane and reverses both places',
      () {
    for (final cols in [1, 2, 3, 4]) {
      for (final per in [1, 2]) {
        final plan = SeatingPlan(rolls(20), {
          'cols': cols,
          'per': per,
          'mode': 'mix',
          'picks': ['all', 'all', 'all'],
          'sheetSize': 24
        });
        expect(plan.vacant, 0);
        final order = <Seat>[];
        for (final page in plan.pages) {
          for (final (i, lane) in page.columns(cols).indexed) {
            final col = lane.expand((d) => d).whereType<Seat>().toList();
            order.addAll(i.isEven ? col : col.reversed);
          }
        }
        expect(order.map((s) => s.number), List.generate(60, (i) => i + 1));
        for (int i = 1; i < order.length; i++) {
          expect(order[i].grade, isNot(order[i - 1].grade));
        }
      }
    }
  });
  test('no silent vacancies or missing names in mixed and separate rooms', () {
    final p = SeatingPlan(rolls(8), {
      'mode': 'mix',
      'picks': [
        'all',
        [1, 2]
      ]
    });
    expect(p.error, isNull);
    expect(p.vacant, 0);
    expect(p.pages.single.desks.map((d) => d.first!.grade),
        [0, 1, 0, 1, 0, 0, 0, 0, 0, 0]);
    p.allow = true;
    p.build();
    expect(p.vacant, 5);
    expect(
        p.pages
            .expand((e) => e.desks)
            .expand((d) => d)
            .whereType<Seat>()
            .length,
        10);
    p.mixed = false;
    p.build();
    expect(p.pages.map((e) => e.group), ['class0', 'class1']);
  });
  test('a 7 + 1 split works without vacancies, including odd page sizes', () {
    for (final per in [1, 2]) {
      final plan = SeatingPlan(rolls(7), {
        'mode': 'mix',
        'per': per,
        'cols': 1,
        'sheetSize': 5,
        'picks': [
          null,
          null,
          null,
          null,
          'all',
          [0]
        ]
      });
      expect(plan.error, isNull);
      expect(plan.pages.map((p) => p.count), [5, 3]);
      final seats = plan.pages.expand((p) => p.desks).expand((d) => d).toList();
      expect(seats.map((p) => p!.grade), [4, 5, 4, 4, 4, 4, 4, 4]);
      expect(seats.map((p) => p!.number), [1, 2, 3, 4, 5, 6, 7, 8]);
      expect(plan.vacant, 0);
      if (per == 2)
        expect(plan.pages.first.desks.map((d) => d.length), [2, 2, 1]);
      plan.mixed = false;
      plan.build();
      expect(plan.pages.map((p) => p.count), [5, 2, 1]);
      expect(plan.vacant, 0);
    }
  });
  test('native PDF paints a one-column plan in either orientation', () async {
    for (final mode in ['portrait', 'landscape']) {
      final plan = SeatingPlan(
          rolls(8), {'cols': 1, 'per': 2, 'orientation': mode, 'sheetSize': 6});
      final bytes = await makeSeatingPdf(
          plan.landscape,
          plan.pages.length,
          (i, c, s) => SeatingPainter(plan, plan.pages[i], {'principal': 'علي'})
              .paint(c, s));
      expect(ascii.decode(bytes.take(4).toList()), '%PDF');
      expect(bytes.length, greaterThan(10000));
    }
  });
  test(
      '17.3 import preserves isolated rolls and names stay with marks when reordered',
      () {
    final draft = nativeDraft(previous());
    final lists = (draft['lists'] as List)
        .cast<RecordData>()
        .map(StudioList.new)
        .toList();
    final active = lists.first;
    expect(active.style, 'style-01');
    expect(active.pages('A4', 'portrait'), hasLength(2));
    expect(active.pages('A4', 'portrait').last.value(3, 3), '٨٠');
    final r = registerFor(draft, lists, grades[0]);
    applyRegister(
        draft, lists, grades.first, [r[1], r[2], r[3], r[0]], [1, 2, 3, 0]);
    expect(active.cellValue(3, 3), '٩١');
    expect(active.cellValue(3, 2), 'تلميذ 0 0');
    expect(lists.last.cellValue(0, 2), 'علي');
    expect(draft['seating']['picks'][0], [3, 2]);
    final restored = decodeBackup(encodeBackup(draft));
    expect(restored['trash'], hasLength(1));
    expect(restored['examFile']['principal'], 'حسن');
  });
  test(
      'SQLite upgrade preserves the old table, serializes writes and separates schools',
      () async {
    sqfliteFfiInit();
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    try {
      await db.execute(
          'CREATE TABLE compact_studio(school TEXT,part INTEGER,data BLOB)');
      final packed = Uint8List.fromList(
          gzip.encode(utf8.encode(jsonEncode({'s': previous(), 'v': []}))));
      await db
          .insert('compact_studio', {'school': 'a', 'part': 0, 'data': packed});
      final store = NativeStore(db, 'a');
      await store.open();
      final converted = (await store.migrateCompact())!;
      await Future.wait([
        store.write({...converted, 'order': 1}),
        store.write({...converted, 'order': 2})
      ]);
      expect((await store.read())!['order'], 2);
      expect((await store.revisions()).length, 3);
      expect(await NativeStore(db, 'b').read(), isNull);
      expect((await db.query('compact_studio')).first['data'], packed);
    } finally {
      await db.close();
    }
  });
  testWidgets(
      'compact native tabs are lazy, navigation does not write a draft and 1200 students stay scrollable',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final logo = (await tester.runAsync(() async {
      await PaperDesignCatalog.load();
      final r = ui.PictureRecorder();
      ui.Canvas(r).drawColor(Colors.white, ui.BlendMode.src);
      final pic = r.endRecording();
      final image = await pic.toImage(16, 16);
      pic.dispose();
      return image;
    }))!;
    addTearDown(logo.dispose);
    final templates =
        (jsonDecode(File('assets/templates.json').readAsStringSync()) as List)
            .cast<RecordData>()
            .map(Template.new)
            .toList();
    final draft = makeApprovedStudioDraft(
        templates: templates,
        values: defaults(),
        edits: {},
        rosters: {},
        hasSavedDraft: false)
      ..['pupils'] = rolls(200);
    int saves = 0;
    await tester.pumpWidget(MaterialApp(
        builder: (_, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: ApprovedStudio(
            draft: draft,
            logo: logo,
            compactNavigation: true,
            onSave: (value) async {
              saves++;
            })));
    for (final width in [320.0, 390.0, 1024.0]) {
      tester.view.physicalSize = Size(width, 820);
      await tester.pumpAndSettle();
      for (final tab in [1, 2, 3, 4, 0]) {
        await tester.tap(find.byKey(ValueKey('nav-$tab')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'width $width tab $tab');
        if (tab == 3) expect(find.text('معرض التصاميم'), findsOneWidget);
        if (tab == 2) expect(find.text('تخصيص الورقة'), findsOneWidget);
        if (tab == 4) {
          expect(find.text('خارطة الجلوس'), findsOneWidget);
          expect(
              find.textContaining('تلميذ 4 ').evaluate().length, lessThan(30));
          await tester.tap(find.text('خارطة الجلوس'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('عمود واحد'));
          await tester.pumpAndSettle();
          expect(draft['seating']['cols'], 1);
          await tester.pageBack();
          await tester.pumpAndSettle();
        }
      }
    }
    expect(saves, 3);
  });
  test(
      'permanent deletion clears this list across local undos only in its school',
      () async {
    sqfliteFfiInit();
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    final school = NativeStore(db, 'west'), other = NativeStore(db, 'east');
    try {
      await school.open();
      final state = nativeDraft(previous());
      final id = state['trash'][0]['list']['id'] as String;
      await school.write(state);
      await other.write(state);
      await school.write({
        ...state,
        'selected': id,
        'lists': [...state['lists'], state['trash'][0]['list']],
        'trash': []
      });
      await school.write({...state, 'trash': []}, purgeId: id);
      final revisions = await school.revisions();
      expect(revisions, hasLength(3));
      for (final rev in revisions) {
        final old = (await school.read(rev))!;
        expect(old['trash'], isEmpty);
        expect(old['selected'], isNot(id));
        expect((old['lists'] as List).map((l) => l['id']), isNot(contains(id)));
        expect(old['pupils'], state['pupils']);
      }
      expect((await other.read())!['trash'], state['trash']);
    } finally {
      await db.close();
    }
  });

  testWidgets(
      'inline home choice, floating menus, print settings and confirmation of permanent deletion',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 766);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final logo = (await tester.runAsync(() async {
      await PaperDesignCatalog.load();
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawColor(Colors.white, ui.BlendMode.src);
      final picture = recorder.endRecording();
      final logo = await picture.toImage(10, 10);
      picture.dispose();
      return logo;
    }))!;
    addTearDown(logo.dispose);
    final templates =
        (jsonDecode(File('assets/templates.json').readAsStringSync()) as List)
            .cast<RecordData>()
            .map(Template.new)
            .toList();
    final data = makeApprovedStudioDraft(
        templates: templates,
        values: defaults(),
        edits: {},
        rosters: {},
        hasSavedDraft: false);
    data['trash'] = [
      {
        'list': <String, dynamic>{
          ...data['lists'][0],
          'id': 'discard-me',
          'title': 'قائمة مؤقتة'
        },
        'index': 0
      }
    ];
    RecordData? saved;
    await tester.pumpWidget(MaterialApp(
        builder: (_, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: ApprovedStudio(
            draft: data,
            logo: logo,
            compactNavigation: true,
            onSave: (v) async {
              saved = v;
            })));
    await tester.pumpAndSettle();
    Future<void> tap(Finder button) async {
      expect(button, findsOneWidget);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    expect(find.text('فتح قوائم الصف'), findsOneWidget);
    await tap(find.byKey(const ValueKey('home-grades')));
    expect(find.byType(BottomSheet), findsNothing);
    await tap(find.byKey(const ValueKey('home-grade-5')));
    expect(find.text('الصف السادس الابتدائي'), findsOneWidget);
    expect(find.text('الرياضيات'), findsOneWidget);
    expect(saved, isNull);
    await tap(find.text('فتح قوائم الصف'));
    expect(find.text('مكتبة القوائم'), findsOneWidget);
    await tap(find.text('كل القوائم'));
    expect(find.byType(BottomSheet), findsNothing);
    await tap(find.text('المحذوفات'));
    expect(find.text('استعادة'), findsOneWidget);
    await tap(find.text('حذف نهائي'));
    await tap(find.text('إلغاء'));
    expect(data['trash'], hasLength(1));
    await tap(find.text('حذف نهائي'));
    await tap(find.byKey(const ValueKey('confirm-discard')));
    expect(saved!['trash'], isEmpty);
    expect(data['trash'], isEmpty);
    await tap(find.byKey(const ValueKey('nav-2')));
    final scroll = find.byKey(const PageStorageKey('page-2'));
    await tester.drag(scroll, const Offset(0, -146));
    await tester.pumpAndSettle();
    await tap(find.text('الطباعة والهوامش'));
    expect(find.text('أوراق متتابعة'), findsOneWidget);
    await tap(find.byKey(const ValueKey('page-count-2')));
    await tap(find.text('نسختان'));
    // Revisit the toolbar after scrolling through the expanded print panel.
    final vertical = find.descendant(of: scroll, matching: find.byType(Scrollable)).first;
    tester.state<ScrollableState>(vertical).position.jumpTo(0);
    await tester.pumpAndSettle();
    await tap(find.text('الطباعة والهوامش'));
    await tap(find.text('الطباعة والهوامش'));
    expect(find.text('أوراق متتابعة'), findsOneWidget);
    expect(find.byType(ErrorWidget), findsNothing);
    final list = (saved!['lists'] as List)
        .firstWhere((l) => l['id'] == saved!['selected']);
    expect(list['pages'], 2);
    expect(list['printCopies'], 2);
  });
}
