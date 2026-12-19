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
import 'package:exam_lists/paper.dart';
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
  test(
      'named sectors leave every other pupil in one automatic room and survive restart',
      () {
    final p = SeatingPlan(rolls(9), {
      'mode': 'mix',
      'picks': ['all', 'all'],
      'cols': 2,
      'per': 2,
      'sheetSize': 4
    });
    expect(p.assign(1, ['0:2', '0:7', '1:0']), isTrue);
    expect(p.assign(2, ['1:0', '0:1']), isFalse);
    expect(p.assign(1, ['0:5']), isFalse);
    expect(p.assign(2, ['0:0', '1:1', '1:2', '1:5', '1:6', '1:8']), isTrue);
    p.quota = 3;
    p.build();
    expect(p.pages.map((x) => x.sector), [1, 2, 3, 4, 5]);
    expect(p.pages.map((x) => x.count), [3, 6, 3, 3, 3]);
    expect(p.pages.expand((x) => x.members).toSet(), p.pool.keys.toSet());
    p.swap(p.pages.first, 0, 1);
    final restored = SeatingPlan(rolls(9), jsonDecode(jsonEncode(p.toJson())));
    expect(restored.pages.first.members, p.pages.first.members);
    expect(restored.pages[1].members.toSet(),
        {'0:0', '1:1', '1:2', '1:5', '1:6', '1:8'});
    expect(restored.assign(5, ['1:0', '0:7'], replacing: restored.pages.first),
        isTrue);
    expect(restored.pages.map((x) => x.sector).toSet().length,
        restored.pages.length);
    restored.release(restored.pages.singleWhere((page) => page.sector == 5));
    expect(restored.pages.expand((x) => x.members), hasLength(18));
    expect(restored.pages.where((x) => x.assigned).single.sector, 2);
    restored.mixed = false;
    restored.build();
    expect(restored.assign(1, ['0:1', '1:3']), isFalse);
    expect(restored.assign(1, ['1:7', '1:8']), isTrue);
    expect(restored.pages.first.members, ['1:7', '1:8']);
    restored.mixed = true;
    restored.build();
    expect(restored.pages.first.sector, 2);
  });
  test(
      'uneven grades, both desk sizes, vacancies and odd room capacities keep every identity',
      () {
    for (final n in [0, 1, 2, 6, 21, 55]) {
      for (final m in [0, 1, 2, 7, 20]) {
        for (final pair in [1, 2]) {
          for (final holes in [false, true]) {
            final p = SeatingPlan(rolls(55), {
              'cols': 1,
              'mode': 'mix',
              'allow': holes,
              'per': pair,
              'sheetSize': 7,
              'picks': [List.generate(n, (i) => i), List.generate(m, (i) => i)]
            });
            final people = p.pages.expand((x) => x.students).toList();
            expect(people.length, n + m);
            expect(p.pages.expand((x) => x.members).toSet().length, n + m);
            expect(people.map((s) => s.number),
                List.generate(n + m, (i) => i + 1));
            if (!holes) expect(p.vacant, 0);
            for (final page in p.pages) {
              expect(page.count, lessThanOrEqualTo(7));
              for (final d in page.desks) {
                if (!holes) expect(d.contains(null), isFalse);
                if (d.length == 2 && d.last != null)
                  expect(d.first!.grade, isNot(d.last!.grade));
              }
            }
          }
        }
      }
    }
  });
  test('room groups follow register sorting and pupil removal', () {
    final draft = nativeDraft(previous());
    final lists = (draft['lists'] as List)
        .cast<RecordData>()
        .map(StudioList.new)
        .toList();
    final r = registerFor(draft, lists, grades.first);
    draft['seating'] = {
      'assignments': {
        'class0:8': ['0:0', '0:3', '0:1']
      }
    };
    applyRegister(draft, lists, grades.first, [r[1], r[2], r[0]], [1, 2, 0]);
    expect(draft['seating']['assignments']['class0:8'], ['0:2', '0:0']);
  });
  test(
      'default list headings stay compact without changing user-selected typography',
      () {
    final draft = nativeDraft(previous());
    final item = StudioList(draft['lists'][0]);
    final first = PaperLayout(item.pages('A4', 'portrait').first);
    expect(first.ys.last - first.ys.first, lessThanOrEqualTo(20));
    item.appearance['headingFont'] = '15';
    final large = PaperLayout(item.pages('A4', 'portrait').first);
    expect(large.ys.last - large.ys.first,
        greaterThan(first.ys.last - first.ys.first));
  });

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
        expect(plan.pages.first.desks.map((d) => d.length), [2, 1, 1, 1]);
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
  test(
      'batch copies repeat every complete subject and recover the general roster',
      () {
    final state = previous();
    final first = state['lists'][0] as RecordData;
    first['copies'] = 2;
    first['title'] = 'التربية الإسلامية';
    state['lists'] = [
      first,
      {...first, 'id': 'arabic', 'title': 'اللغة العربية', 'copies': 1},
      {
        ...first,
        'id': 'general',
        'general': true,
        'title': 'النتائج العامة',
        'count': 1,
        'capacity': 1,
        'ownRoster': [],
        'copies': 1
      }
    ];
    final draft = nativeDraft(state);
    final lists = (draft['lists'] as List)
        .cast<RecordData>()
        .map(StudioList.new)
        .toList();
    repairGeneralLists(draft, lists);
    final pages = studioPrintPages(
        lists, 'A4', 'portrait', const PaperMargins(),
        copies: 2);
    expect(pages.map((p) => p.v['subject']), [
      ...List.filled(4, 'التربية الإسلامية'),
      ...List.filled(4, 'اللغة العربية'),
      'النتائج العامة',
      'النتائج العامة'
    ]);
    expect(pages.last.end, 4);
    for (var i = 0; i < 4; i++) {
      expect(pages.last.value(i, 2), ar('تلميذ 0 $i'));
      expect(pages.last.value(i, 1), ar(i));
    }
    expect(pages.last.value(0, 3), '٩١');
    expect(lists.map((l) => l.copies), [2, 1, 1]);
    expect(identical(pages[0], pages[2]), isTrue);
    expect(identical(pages[4], pages[6]), isTrue);
    // Preserve independent names and never fill from a different class.
    lists.last.data['detached'] = true;
    lists.last.rows.first['name'] = 'سارة';
    repairGeneralLists(draft, lists);
    expect(lists.last.rows.first['name'], 'سارة');
  });
  test(
      'all six genuine general templates include the register without an extra blank sheet',
      () {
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
        hasSavedDraft: false);
    migrateStudioPrintSettings(draft);
    final lists = (draft['lists'] as List)
        .cast<RecordData>()
        .map(StudioList.new)
        .toList();
    final rosters = rolls(9);
    draft['pupils'] = rosters;
    repairGeneralLists(draft, lists);
    for (final (i, grade) in grades.indexed) {
      final group = studioListsForGrade(lists, grade);
      final general = group.singleWhere((l) => l.isPrimary);
      group.first.data['printCopies'] = 2;
      final batch = studioPrintPages(
          group, 'A4', 'portrait', const PaperMargins(),
          copies: 2);
      final results = batch.where((p) => p.v['subject'] == general.title);
      expect(results, hasLength(2), reason: grade);
      for (final page in results) {
        for (final (row, person) in rosters[i].indexed) {
          expect(page.value(row, page.t.nameCol), ar(person['name']));
        }
      }
    }
  });

  test(
      'paired desks are horizontal, numbered in snake order and move with their pupils',
      () {
    for (final orientation in ['portrait', 'landscape']) {
      for (final cols in [1, 2, 3, 4]) {
        final plan = SeatingPlan(rolls(19), {
          'per': 2,
          'cols': cols,
          'orientation': orientation,
          'sheetSize': 13
        });
        final page = plan.pages.first;
        final cards = SeatingPainter(plan, page, {}).cards().toList();
        expect(cards, hasLength(13));
        for (final c in cards) {
          expect(c.slot, c.person!.index);
          if (c.slot.isOdd) {
            final partner =
                cards.singleWhere((other) => other.slot == c.slot - 1);
            expect(c.rect.top, partner.rect.top);
            expect(c.rect.overlaps(partner.rect), isFalse);
            expect(c.desk, partner.desk);
          }
        }
        plan.swap(page, 0, 12);
        final restored =
            SeatingPlan(rolls(19), jsonDecode(jsonEncode(plan.toJson())));
        final seats =
            restored.pages.first.desks.expand((d) => d).whereType<Seat>();
        expect(seats.first.index, 12);
        expect(seats.last.index, 0);
        expect(seats.map((s) => s.number), List.generate(13, (i) => i + 1));
        expect(restored.pages.last.desks.first.first!.index, 13);
        restored.resetOrder(restored.pages.first);
        expect(restored.pages.first.desks.first.first!.index, 0);
      }
    }
    final plan = SeatingPlan(rolls(3), {'per': 2, 'allow': true});
    plan.swap(plan.pages.first, 0, 3);
    expect(plan.pages.first.desks.first.first, isNull);
    expect(plan.pages.first.desks.last.last!.number, 3);
    plan.selected[0] = <int>{0, 1};
    plan.build();
    expect(plan.hasOrder(plan.pages.first), isFalse);
  });

  testWidgets(
      'mobile preview, batch selection, gallery, six grades and long-press seat exchange',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 766);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final logo = (await tester.runAsync(() async {
      await PaperDesignCatalog.load();
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawColor(Colors.white, ui.BlendMode.src);
      final picture = recorder.endRecording();
      final image = await picture.toImage(10, 10);
      picture.dispose();
      return image;
    }))!;
    addTearDown(logo.dispose);
    final data = nativeDraft(previous());
    data['lists'][1]['title'] = 'العلوم';
    data['seating'] = {'per': 2, 'cols': 1};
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
    Finder key(String id) => find.byKey(ValueKey(id));
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    expect(tester.getTopLeft(key('home-preview-m0')).dy,
        greaterThan(tester.getBottomLeft(key('open-grade')).dy));
    await tap(find.byTooltip('الورقة التالية'));
    await tap(key('home-preview-m0'));
    expect(
        tester
            .widget<FullPaperPreview>(find.byType(FullPaperPreview))
            .initialPage,
        1);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(key('home-list'));
    await tap(find.text('العلوم'));
    expect(key('home-preview-m1'), findsOneWidget);
    await tester.drag(key('home-preview-m1'), const Offset(120, 0));
    await tester.pumpAndSettle();
    expect(key('home-preview-m0'), findsOneWidget);
    await tap(key('home-style-34'));
    expect(data['lists'][0]['paperStyle'], 'style-34');
    await tap(key('nav-1'));
    await tap(find.text('مركز الطباعة'));
    await tap(find.text('جميع القوائم'));
    await tap(key('batch-copies-2'));
    expect(find.text('٢ نسخة'), findsNWidgets(2));
    await tap(find.text('معاينة'));
    await tester.pumpAndSettle();
    expect(find.byType(FullPaperPreview), findsOneWidget);
    expect(tester.widget<FullPaperPreview>(find.byType(FullPaperPreview)).pages,
        hasLength(8));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(key('nav-3'));
    expect(find.byType(RawImage), findsWidgets);
    await tester.drag(
        find.byType(CustomScrollView).first, const Offset(0, -540));
    await tester.pumpAndSettle();
    await tap(key('nav-4'));
    await tap(find.text('خارطة الجلوس'));
    final centers = [
      for (var g = 0; g < 6; g++) tester.getCenter(key('seating-grade-$g'))
    ];
    for (var i = 0; i < 3; i++) {
      expect(centers[i].dx, centers[i + 3].dx);
      expect(centers[i].dy, centers.first.dy);
      expect(centers[i + 3].dy, centers.last.dy);
    }
    expect(centers.first.dx, greaterThan(centers[2].dx));
    await tap(find.byTooltip('تكبير'));
    Finder zoomSeat(int slot) => find.descendant(
        of: find.byType(InteractiveViewer), matching: key('seat-$slot'));
    final from = tester.getCenter(zoomSeat(0));
    final to = tester.getCenter(zoomSeat(1));
    expect(from.dy, to.dy);
    expect(from.dx, greaterThan(to.dx));
    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 650));
    await gesture.moveTo(to);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final restored = SeatingPlan(rolls(4), saved!['seating']);
    expect(restored.pages.first.desks.first.first!.index, 1);
    expect(restored.pages.first.desks.first.last!.index, 0);
    Navigator.of(tester.element(zoomSeat(0))).pop();
    await tester.pumpAndSettle();
    await tap(find.text('القاعات والقطاعات'));
    await tap(key('room-size'));
    await tester.enterText(key('sector-capacity'), '٢');
    await tap(key('apply-capacity'));
    expect(find.text('قطاع رقم ٢'), findsOneWidget);
    await tap(key('add-sector'));
    await tap(key('member-0:0'));
    await tap(key('member-0:2'));
    await tap(key('confirm-sector'));
    await tap(key('add-sector'));
    expect(key('member-0:0'), findsNothing);
    expect(key('member-0:2'), findsNothing);
    await tap(key('member-0:1'));
    await tap(key('member-0:3'));
    await tap(key('confirm-sector'));
    await tap(key('save-sectors'));
    final savedPlan = SeatingPlan(rolls(4), saved!['seating']);
    expect(savedPlan.capacity, 2);
    expect(savedPlan.pages.first.members, ['0:0', '0:2']);
    expect(savedPlan.pages.last.members, ['0:1', '0:3']);
    expect(savedPlan.pages.map((p) => p.sector), [1, 2]);
  });

  testWidgets('fixed sector bar, RTL paging, zoom, jump and seat order',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 680);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final logo = (await tester.runAsync(() async {
      await PaperDesignCatalog.load();
      final r = ui.PictureRecorder();
      ui.Canvas(r).drawColor(Colors.white, ui.BlendMode.src);
      final pic = r.endRecording();
      final img = await pic.toImage(12, 12);
      pic.dispose();
      return img;
    }))!;
    addTearDown(logo.dispose);
    final draft = nativeDraft(previous());
    draft['seating'] = {
      'cols': 1,
      'per': 2,
      'sheetSize': 2,
      'sector': 7,
      'sheets': {
        'class0': [
          {'sector': 7},
          {'sector': 21}
        ]
      }
    };
    RecordData? last;
    await tester.pumpWidget(MaterialApp(
        builder: (_, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: ApprovedStudio(
            draft: draft,
            logo: logo,
            compactNavigation: true,
            onSave: (value) async {
              last = jsonDecode(jsonEncode(value));
            })));
    await tester.pumpAndSettle();
    Finder key(String k) => find.byKey(ValueKey(k));
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f.last);
      await tester.pumpAndSettle();
      await tester.tap(f.last);
      await tester.pumpAndSettle();
    }

    await tap(find.text('خارطة الجلوس'));
    expect(find.text('القطاع ٧'), findsOneWidget);
    expect(tester.widget<FilledButton>(key('sector-prev')).onPressed, isNull);
    final fixed = tester.getCenter(key('sector-picker'));
    await tap(key('sector-next'));
    expect(find.text('القطاع ٢١'), findsOneWidget);
    expect(find.text('الورقة ٢ من ٢'), findsOneWidget);
    expect(tester.widget<FilledButton>(key('sector-next')).onPressed, isNull);
    await tap(key('sector-picker'));
    await tap(key('sector-choice-7'));
    final normal = key('sector-normal-7');
    expect(normal.hitTestable(), findsOneWidget);
    await tester.pumpAndSettle();
    expect(tester.getCenter(key('sector-picker')), fixed);
    await tester.drag(normal, const Offset(120, 0));
    await tester.pumpAndSettle();
    expect(find.text('القطاع ٢١'), findsOneWidget);
    await tester.drag(key('sector-normal-21'), const Offset(-120, 0));
    await tester.pumpAndSettle();
    await tap(find.byTooltip('تكبير'));
    Finder slot(int i) => find.descendant(
        of: find.byType(InteractiveViewer), matching: key('seat-$i'));
    final gesture = await tester.startGesture(tester.getCenter(slot(0)));
    await tester.pump(const Duration(milliseconds: 650));
    await gesture.moveTo(tester.getCenter(slot(1)));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('قطاع رقم ٧'), findsOneWidget);
    final stored = jsonEncode(last!['seating']);
    expect(SeatingPlan(rolls(4), last!['seating']).pages.first.members,
        ['0:1', '0:0']);
    await tester.drag(find.byType(InteractiveViewer), const Offset(118, 0));
    await tester.pumpAndSettle();
    expect(find.text('قطاع رقم ٢١'), findsOneWidget);
    final viewer =
        tester.widget<InteractiveViewer>(find.byType(InteractiveViewer));
    viewer.transformationController!.value = Matrix4.diagonal3Values(2, 2, 1);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(InteractiveViewer), const Offset(-110, 0));
    await tester.pumpAndSettle();
    expect(find.text('قطاع رقم ٢١'), findsOneWidget);
    await tap(key('sector-prev'));
    expect(find.text('قطاع رقم ٧'), findsOneWidget);
    await tap(key('sector-picker'));
    await tap(key('sector-choice-21'));
    Navigator.of(tester.element(find.byType(InteractiveViewer))).pop();
    await tester.pumpAndSettle();
    expect(find.text('القطاع ٢١'), findsOneWidget);
    await tap(key('sector-prev'));
    expect(find.text('إعادة ترتيب هذه الورقة تلقائيًا'), findsOneWidget);
    expect(jsonEncode(last!['seating']), stored);
    expect(tester.takeException(), isNull);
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
        if (tab == 2) expect(find.text('تعديل المقاسات'), findsOneWidget);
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

    expect(find.byKey(const ValueKey('home-campus')), findsOneWidget);
    await tap(find.byKey(const ValueKey('home-grades')));
    expect(find.byType(BottomSheet), findsNothing);
    await tap(find.byKey(const ValueKey('home-grade-5')));
    expect(find.text('الصف السادس'), findsOneWidget);
    expect(find.text('الرياضيات'), findsWidgets);
    expect(saved!['grade'], grades.last);
    await tap(find.byKey(const ValueKey('nav-1')));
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
    final vertical =
        find.descendant(of: scroll, matching: find.byType(Scrollable)).first;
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
