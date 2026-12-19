import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    show databaseFactoryFfi, sqfliteFfiInit;

import 'app_files.dart';
import 'native_store.dart';
import 'package:flutter/foundation.dart' show compute;
import 'approved_studio.dart';
import 'model.dart';
import 'modern_picker.dart';
import 'studio_data.dart';

part 'choice_sheet.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isWindows) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  runApp(const ExamApp());
}

class ExamApp extends StatelessWidget {
  const ExamApp({super.key});

  @override
  Widget build(BuildContext context) => const MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'قوائمي',
        locale: Locale('ar', 'IQ'),
        supportedLocales: [Locale('ar', 'IQ'), Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: _Workspace(),
      );
}

class _Store {
  late final Database _db;

  Future<void> open() async {
    final directory = Platform.isWindows
        ? (await getApplicationSupportDirectory()).path
        : await getDatabasesPath();
    _db = await openDatabase('$directory/exam_lists.db',
        version: 1,
        onCreate: (db, _) => db.execute(
            'CREATE TABLE data (k TEXT PRIMARY KEY, v TEXT NOT NULL)'));
  }

  Future<Map<String, dynamic>> readAll() async => {
        for (final row in await _db.query('data'))
          row['k'] as String: jsonDecode(row['v'] as String),
      };
}

class _Workspace extends StatefulWidget {
  const _Workspace();

  @override
  State<_Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<_Workspace> {
  final _store = _Store();
  late final List<Template> _originals;
  ui.Image? _logo, _stamp;
  Map<String, ui.Image> _images = {};
  Map<String, dynamic>? _draft;
  late NativeStore _native;
  bool _failed = false;
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<ui.Image> _decode(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  Future<void> _load() async {
    try {
      final raw =
          jsonDecode(await rootBundle.loadString('assets/templates.json'))
              as List;
      _originals = raw.cast<Map<String, dynamic>>().map(Template.new).toList();
      await _store.open();
      final row = await _store._db.query('data',
          columns: ['v'], where: 'k=?', whereArgs: ['workspace']);
      final workspace = row.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(row.first['v'] as String) as Map<String, dynamic>;
      final school = workspace['activeSchool'] as String? ?? 'default';
      _native = NativeStore(_store._db, school);
      await _native.open();
      var draft = await _native.read() ?? await _native.migrateCompact();
      if (draft == null) {
        final data = await _store.readAll();
        draft = (data['approved-studio/$school'] as Map<String, dynamic>?) ??
            _legacyDraft(data, workspace);
        if (workspace['stamp'] != null)
          draft['schoolIdentity'] = {'stamp': workspace['stamp']};
        await _native.write(draft);
      }
      await _useDraft(draft);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  List<Template> _templates(Map workspace) {
    final indexed = {for (final item in _originals) item.id: item};
    for (final raw in (workspace['customTemplates'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()) {
      final item = Template(raw);
      indexed[item.id] = item;
    }
    final order = workspace['templateOrder'] as Map? ?? const {};
    return [
      for (final grade in grades) ...[
        for (final id in (order[grade] as List? ?? const []))
          if (indexed[id]?.grade == grade) indexed.remove(id)!,
        ...indexed.values.where((item) => item.grade == grade),
      ],
      ...indexed.values.where((item) => !grades.contains(item.grade)),
    ];
  }

  Map<String, dynamic> _legacyDraft(Map<String, dynamic> data, Map workspace) {
    final legacy = data['draft'] as Map?;
    final values = defaults()
      ..addAll(Map<String, String>.from(legacy?['values'] as Map? ?? {}));
    final rosters = Map<String, String>.from(data['rosters'] as Map? ?? {});
    for (final entry in rosters.entries.toList()) {
      if (entry.key.split('|').length == 2) {
        rosters.putIfAbsent(
            '${values['year']}|${entry.key}', () => entry.value);
      }
    }
    return makeApprovedStudioDraft(
      templates: _templates(workspace),
      values: values,
      edits: Map<String, String>.from(legacy?['edits'] as Map? ?? {}),
      rosters: rosters,
      hasSavedDraft: legacy != null,
    );
  }

  Future<void> _useDraft(Map<String, dynamic> draft) async {
    Future<ui.Image?> readArt(String key) async {
      final value = draft['schoolIdentity']?[key];
      if (value is! String || value.isEmpty) return null;
      try {
        return await _decode(base64Decode(value.split(',').last));
      } catch (_) {
        return null;
      }
    }

    final images = <String, ui.Image>{};
    for (final k in ['teacherImage', 'managerImage']) {
      final pic = await readArt(k);
      if (pic != null) images[k] = pic;
    }
    final stamp = await readArt('stamp');
    final logo = await readArt('logo') ??
        await _decode(
            (await rootBundle.load('assets/logo.png')).buffer.asUint8List());
    if (!mounted) {
      logo.dispose();
      stamp?.dispose();
      for (final i in images.values) {
        i.dispose();
      }
      return;
    }
    final oldImages = _images;
    final oldLogo = _logo, oldStamp = _stamp;
    setState(() {
      _draft = draft;
      _logo = logo;
      _stamp = stamp;
      _images = images;
      _revision++;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldLogo?.dispose();
      oldStamp?.dispose();
      for (final i in oldImages.values) {
        i.dispose();
      }
    });
  }

  Future<bool> _backup() async {
    await _native.idle;
    final bytes = await compute(encodeBackup, _draft!);
    return saveAppFile('قوائمي-نسخة-احتياطية.json', 'application/json', bytes);
  }

  Future<bool> _restore() async {
    final result = await FilePicker.platform.pickFiles(
        type: FileType.custom, allowedExtensions: ['json'], withData: true);
    final bytes = result?.files.single.bytes;
    if (bytes == null || !mounted) return false;
    final value = await compute(decodeBackup, bytes);
    await _native.write(value);
    await _useDraft(value);
    return true;
  }

  Future<void> _restoreRevision(int revision) async {
    final data = await _native.read(revision);
    if (data == null) throw const FormatException();
    await _native.write(data);
    await _useDraft(data);
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    if (draft == null) {
      return Scaffold(
          body: Center(
              child: _failed
                  ? const Text('تعذّر فتح بيانات التطبيق')
                  : const CircularProgressIndicator()));
    }

    return ApprovedStudio(
      key: ValueKey(_revision),
      draft: draft,
      compactNavigation: true,
      revisions: _native.revisions,
      restoreRevision: _restoreRevision,
      reload: _useDraft,
      waitForSave: () => _native.idle,
      logo: _logo!,
      originalTemplates: _originals,
      stamp: _stamp,
      images: _images,
      onSave: (draft) async {
        final rev = _revision;
        await _native.write(draft);
        if (_revision == rev) _draft = draft;
      },
      onPurge: (draft, id) async {
        final rev = _revision;
        await _native.write(draft, purgeId: id);
        if (_revision == rev) _draft = draft;
      },
      onBackup: _backup,
      onRestore: _restore,
    );
  }

  @override
  void dispose() {
    _logo?.dispose();
    _stamp?.dispose();
    for (final i in _images.values) {
      i.dispose();
    }
    super.dispose();
  }
}
