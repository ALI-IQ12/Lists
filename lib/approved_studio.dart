import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart' show Share, XFile;

import 'app_files.dart';
import 'exports.dart';
import 'editor_format.dart';
import 'model.dart';
import 'modern_picker.dart';
import 'native_data.dart';
import 'seating.dart';
import 'seating_painter.dart';
import 'paper.dart';
import 'paper_designs.dart';
import 'roster_excel.dart';
import 'roster_import.dart';
import 'studio_data.dart';
import 'studio_interface.dart';
import 'studio_trash.dart';

part 'native_shell.dart';
part 'modern_editor.dart';
part 'entry_grid.dart';
part 'modern_cells.dart';
part 'modern_style.dart';
part 'native_home.dart';
part 'native_roster.dart';
part 'native_seating.dart';
part 'sector_pager.dart';
part 'native_sectors.dart';
part 'native_gallery.dart';
part 'approved_studio_forms.dart';
part 'approved_studio_exam.dart';
part 'approved_studio_components.dart';
part 'approved_studio_editor.dart';
part 'approved_studio_columns.dart';
part 'approved_studio_roster.dart';

const _ink = Color(0xff172f33);
const _dark = Color(0xff143940);
const _cream = Color(0xfff1f6f5);
const _accent = Color(0xffffb078);
const _line = Color(0xffdde5e2);
const _canvas = Color(0xffdfe5df);
const _muted = Color(0xff607573);

// The same check, shape and palette are used by all mutually exclusive controls.
const _buttonShape =
    RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12)));

Widget _studioButton(
  String text,
  VoidCallback? onPressed, {
  Key? key,
  Color? fill,
  IconData? icon,
  bool? selected,
  bool compact = false,
  bool darkSurface = false,
  Color? iconColor,
}) {
  final active = selected == true;
  final dark = active || fill == _dark;
  final base = active
      ? _dark
      : fill ?? (darkSurface ? const Color(0xff203f43) : Colors.white);
  final lightText = dark || (darkSurface && fill == null);
  final border = active
      ? _accent
      : darkSurface && fill == null
          ? Colors.white24
          : dark
              ? const Color(0xff416064)
              : fill ?? _line;
  final glyph = active ? Icons.check_circle_rounded : icon;
  final label = Row(mainAxisSize: MainAxisSize.min, children: [
    if (glyph != null) ...[
      Icon(glyph,
          size: compact ? 16 : 18,
          color: active
              ? _accent
              : onPressed == null
                  ? null
                  : iconColor),
      const SizedBox(width: 4),
    ],
    Flexible(
        child: Text(text,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: TextStyle(
                fontSize: compact ? 11.5 : 12, fontWeight: FontWeight.w700))),
  ]);
  return Semantics(
      selected: selected,
      button: true,
      child: FilledButton(
        key: key,
        onPressed: onPressed,
        style: FilledButton.styleFrom(
            foregroundColor: lightText ? Colors.white : _ink,
            backgroundColor: base,
            disabledBackgroundColor:
                darkSurface ? Colors.white10 : const Color(0xffeff2f1),
            disabledForegroundColor: darkSurface ? Colors.white54 : _muted,
            minimumSize: Size(0, compact ? 36 : 42),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding:
                EdgeInsets.symmetric(horizontal: compact ? 5 : 9, vertical: 6),
            side: BorderSide(color: border, width: active ? 1.5 : 1),
            shape: _buttonShape),
        child: selected == null
            ? label
            : FittedBox(fit: BoxFit.scaleDown, child: label),
      ));
}

final _approvedTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: _dark, surface: Colors.white)
      .copyWith(primary: _dark, onPrimary: Colors.white, onSurface: _ink),
  checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      checkColor: const WidgetStatePropertyAll(_accent),
      fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? _dark : null)),
  switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? _accent : null),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? _brand : null),
      thumbIcon: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected)
              ? const Icon(Icons.check, color: _brand)
              : null)),
  fontFamily: 'Cairo',
  fontFamilyFallback: const [paperFontFamily, 'Roboto'],
  scaffoldBackgroundColor: _cream,
  filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
    backgroundColor: _dark,
    foregroundColor: Colors.white,
    minimumSize: const Size(0, 38),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    shape: _buttonShape,
    textStyle: const TextStyle(
        fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.w700),
  )),
  outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
    foregroundColor: _dark,
    minimumSize: const Size(0, 38),
    side: const BorderSide(color: _line),
    shape: _buttonShape,
    textStyle: const TextStyle(
        fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.w700),
  )),
  textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
    foregroundColor: _dark,
    minimumSize: const Size(0, 38),
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    shape: _buttonShape,
    textStyle: const TextStyle(
        fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.w600),
  )),
  inputDecorationTheme: const InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        borderSide: BorderSide(color: _line)),
    focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        borderSide: BorderSide(color: _dark, width: 1.5)),
    labelStyle:
        TextStyle(color: _muted, fontSize: 13, fontWeight: FontWeight.w600),
    isDense: true,
    border:
        OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(7))),
    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 11),
  ),
);

class ApprovedStudio extends StatefulWidget {
  const ApprovedStudio({
    super.key,
    required this.draft,
    required this.logo,
    required this.onSave,
    this.onBackup,
    this.onPurge,
    this.onRestore,
    this.stamp,
    this.images = const {},
    this.compactNavigation = false,
    this.revisions,
    this.restoreRevision,
    this.reload,
    this.waitForSave,
    this.originalTemplates = const [],
  });

  final bool compactNavigation;
  final Future<List<int>> Function()? revisions;
  final Future<void> Function(int)? restoreRevision;
  final Future<void> Function(RecordData)? reload;
  final Future<void> Function()? waitForSave;
  final Map<String, dynamic> draft;
  final ui.Image logo;
  final ui.Image? stamp;
  final Map<String, ui.Image> images;
  final Future<void> Function(Map<String, dynamic>) onSave;
  final Future<bool> Function()? onBackup;
  final Future<void> Function(RecordData, String)? onPurge;
  final Future<bool> Function()? onRestore;
  final List<Template> originalTemplates;

  @override
  State<ApprovedStudio> createState() => _ApprovedStudioState();
}

class _ApprovedStudioState extends State<ApprovedStudio> {
  late final Map<String, dynamic> draft;
  late final List<StudioList> lists;
  late final Map<String, String> rememberedLists;
  late String grade;
  String? selected;
  int pageIndex = 0;
  bool table = false;
  int tab = 0, category = -1;
  String query = '', filter = 'الكل', studentQuery = '', designQuery = '';
  bool showTools = false;
  bool focusMode = false, picking = false, restoringEdit = false;
  int designTab = 0;
  double paperZoom = 1;
  CellPoint? firstCell;
  RecordData? formatBrush;
  final backEdits = <String>[], forwardEdits = <String>[];
  void resetSelection() {
    firstCell = null;
    formatBrush = null;
    picking = false;
  }

  void resetEditor() {
    if (allGrade) pageIndex = 0;
    allGrade = false;
    resetSelection();
    focusMode = false;
    paperZoom = 1;
    showTools = false;
    table = false;
    backEdits.clear();
    forwardEdits.clear();
  }

  bool allLibraryGrades = false;
  final compare = <String>{};
  final _pageCache = <StudioList, List<PaperPage>>{};
  final _designCache = _ThumbnailCache();
  Future<void> get _catalog => PaperDesignCatalog.load();
  int _switchRequest = 0;
  bool _savingFailed = false;
  int get gradeIndex => math.max(0, grades.indexOf(grade));
  List<RecordData> get pupils => registerFor(draft, lists, grade);
  Future<void> switchTab(int next) async {
    final request = ++_switchRequest;
    if ((next == 2 || next == 3) && PaperDesignCatalog.all.isEmpty) {
      try {
        await _catalog;
      } catch (_) {
        if (mounted) notify('تعذّر فتح التصاميم');
        return;
      }
    }
    if (!mounted || request != _switchRequest) return;
    setState(() {
      if (tab != next) resetEditor();
      tab = next;
      showTools = false;
    });
    FocusManager.instance.primaryFocus?.unfocus();
  }

  void updateView(VoidCallback fn) => setState(fn);
  void selectNative(StudioList list, {bool edit = false}) {
    setState(() {
      if (allGrade || selected != list.id) resetEditor();
      grade = list.grade;
      generalOnly = list.isPrimary;
      selected = list.id;
      rememberedLists[scope] = selected!;
      allGrade = false;
      pageIndex = 0;
      table = false;
      compare.clear();
    });
    if (edit) switchTab(2);
  }

  void chooseGrade(String next) {
    final options = studioListsForGrade(lists, next);
    final match = options
            .where((l) => l.id == rememberedLists['$next|subject'])
            .firstOrNull ??
        options.firstOrNull;
    if (match != null) selectNative(match);
    setState(() {
      grade = next;
      allLibraryGrades = false;
      studentQuery = '';
      query = '';
    });
  }

  late bool generalOnly;
  // Batch output is a temporary view, never a list id in the saved draft.
  bool allGrade = false;
  static const _allChoice = 'scope:all-grade';
  String? progress;
  final progressText = ValueNotifier<String>('');
  final scroll = ScrollController();
  final homeScroll = ScrollController();
  final editorAnchor = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.compactNavigation) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && PaperDesignCatalog.all.isEmpty) {
          _catalog.then((_) {
            if (mounted && tab == 0) setState(() {});
          }).catchError((Object _) {});
        }
      });
    }
    draft = widget.compactNavigation
        ? widget.draft
        : jsonDecode(jsonEncode(widget.draft)) as Map<String, dynamic>;
    migrateStudioPrintSettings(draft);
    lists = (draft['lists'] as List)
        .cast<Map<String, dynamic>>()
        .map(StudioList.new)
        .toList();
    if (widget.compactNavigation) repairGeneralLists(draft, lists);
    rememberedLists =
        Map<String, String>.from(draft['rememberedLists'] as Map? ?? {});
    selected = draft['selected'] as String?;
    final previous = lists.where((list) => list.id == selected).firstOrNull;
    grade = draft['grade'] as String? ?? previous?.grade ?? grades.first;
    generalOnly = draft['listType'] == null
        ? previous?.isPrimary ?? false
        : draft['listType'] == 'general';
  }

  String get scope => '$grade|${generalOnly ? 'general' : 'subject'}';

  List<StudioList> get visibleLists => studioListsForGrade(lists, grade)
      .where((list) => list.isPrimary == generalOnly)
      .toList();
  StudioList? get current {
    final options = visibleLists;
    return options.where((list) => list.id == selected).firstOrNull ??
        options.firstOrNull ??
        (widget.compactNavigation
            ? lists.where((l) => l.grade == grade).firstOrNull
            : null);
  }

  String get size => draft['size'] == 'A3' ? 'A3' : 'A4';
  String get orientation =>
      draft['orientation'] == 'landscape' ? 'landscape' : 'portrait';
  PaperMargins get margins =>
      PaperMargins.fromMap(draft['printMargins'] as Map?);

  List<PaperPage> pagesFor(StudioList list) => widget.compactNavigation
      ? _pageCache.putIfAbsent(
          list, () => list.pages(size, orientation, margins: margins))
      : list.pages(size, orientation, margins: margins);

  void focusEditor() {
    if (editorAnchor.currentContext case final section?) {
      Scrollable.ensureVisible(section,
          duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    homeScroll.dispose();
    _designCache.clear();
    progressText.dispose();
    super.dispose();
  }

  Future<bool> change(VoidCallback update) async {
    _designCache.clear();
    _pageCache.clear();
    final before = tab == 2 && widget.compactNavigation && !restoringEdit
        ? jsonEncode(snapshot())
        : null;
    final previous = selected;
    setState(() {
      update();
      if (before != null) {
        if (selected != previous) {
          resetEditor();
        } else {
          rememberChange(backEdits, before);
          forwardEdits.clear();
        }
      }
    });
    if (current case final list?) rememberedLists[scope] = list.id;
    try {
      await saveDraft();
      _savingFailed = false;
      return true;
    } catch (_) {
      _savingFailed = true;
      if (mounted)
        notify(
            'تعذّر حفظ التغييرات على الجهاز. احفظ نسخة احتياطية قبل الخروج.');
      return false;
    }
  }

  Future<void> saveDraft(
          {Map<StudioList, StudioList> replacements = const {}}) =>
      widget.onSave(snapshot(replacements));

  RecordData snapshot([Map<StudioList, StudioList> replacements = const {}]) =>
      {
        ...draft,
        'grade': grade,
        'listType': generalOnly ? 'general' : 'subject',
        'rememberedLists': Map.of(rememberedLists),
        'selected': current?.id,
        'lists': [for (final list in lists) (replacements[list] ?? list).data],
      };

  void switchScope({String? newGrade, bool? general}) => change(() {
        if (current case final list?) rememberedLists[scope] = list.id;
        allGrade = false;
        grade = newGrade ?? grade;
        generalOnly = general ?? generalOnly;
        selected = rememberedLists[scope];
        pageIndex = 0;
      });

  void select(StudioList list) => change(() {
        allGrade = false;
        grade = list.grade;
        generalOnly = list.isPrimary;
        selected = list.id;
        pageIndex = 0;
      });

  void notify(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  Future<void> showDesigns(StudioList list) async {
    final template = list.template;
    final result =
        await Navigator.of(context).push<(String, bool)>(MaterialPageRoute(
      builder: (_) => PaperDesignGallery(
        template: template,
        values: list.paperValues(template, size, orientation),
        current: list.style,
        logo: widget.logo,
        approvedColors: true,
      ),
    ));
    if (result == null || !mounted) return;
    await change(() {
      for (final item in result.$2 ? lists : [list]) {
        item.data['paperStyle'] = result.$1;
      }
    });
  }

  Future<void> runDocumentJob(
      String start, String failure, Future<void> Function() job) async {
    if (progress != null) return;
    progressText.value = start;
    setState(() => progress = start);
    try {
      await job();
    } catch (_) {
      if (mounted) notify(failure);
    } finally {
      if (mounted) setState(() => progress = null);
    }
  }

  void updateDocumentProgress(int page, int total) {
    if (mounted)
      progressText.value = 'إعداد الورقة ${ar(page)} من ${ar(total)}';
  }

  Future<Uint8List> makeStudioPdf(List<PaperPage> pages) =>
      makePdf(pages, widget.logo, updateDocumentProgress,
          stamp: widget.stamp, images: widget.images);

  String documentName(String title, String extension) {
    final safe = title.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), ' ').trim();
    return '${safe.isEmpty ? 'قوائمي' : safe}.$extension';
  }

  Future<void> printLists(List<StudioList> items,
      {String? title, int? copies}) async {
    if (items.isEmpty) return;
    await runDocumentJob('إعداد الطباعة', 'تعذّر إعداد الطباعة', () async {
      await _catalog;
      final pages =
          studioPrintPages(items, size, orientation, margins, copies: copies);
      final pdf = await makeStudioPdf(pages);
      if (!mounted) return;
      await Printing.layoutPdf(
        name: documentName(
            title ??
                (items.length == 1 ? items.single.title : 'قوائم الصف $grade'),
            'pdf'),
        dynamicLayout: false,
        format: pdfFormat(pages.first.v),
        onLayout: (_) => pdf,
      );
    });
  }

  Future<void> download(List<PaperPage> pages, String title) async {
    final word = await studioDialog<bool>(
        builder: (dialog) => _StudioDialog(
              title: const Text('صيغة التحميل'),
              content: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('$title · ${ar(pages.length)} ورقة',
                        style: const TextStyle(color: _muted)),
                    const SizedBox(height: 12),
                    for (final (format, label, detail, icon, color) in [
                      (
                        false,
                        'PDF عالي الدقة',
                        'للطباعة والأرشفة',
                        Icons.picture_as_pdf_outlined,
                        const Color(0xff9c462c)
                      ),
                      (
                        true,
                        'Word قابل للتعديل',
                        'عدّل العناوين والأسماء والدرجات داخل الجدول',
                        Icons.description_outlined,
                        const Color(0xff265590)
                      ),
                    ])
                      Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Material(
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: const BorderSide(color: _line)),
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              leading: Icon(icon, color: color),
                              title: Text(label,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold)),
                              subtitle: Text(detail,
                                  style: const TextStyle(
                                      fontSize: 11, color: _muted)),
                              onTap: () => Navigator.pop(dialog, format),
                            ),
                          )),
                  ]),
            ));
    if (word == null || !mounted) return;
    await runDocumentJob('إعداد الملف', 'تعذّر حفظ الملف', () async {
      final bytes = word
          ? await makeEditableDocx(pages, widget.logo, updateDocumentProgress,
              stamp: widget.stamp, images: widget.images)
          : await makeStudioPdf(pages);
      if (!mounted) return;
      final saved = await saveAppFile(
        documentName(title, word ? 'docx' : 'pdf'),
        word
            ? 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
            : 'application/pdf',
        bytes,
      );
      if (mounted && saved) notify('تم حفظ الملف');
    });
  }

  void preview(List<PaperPage> pages, {int initialPage = 0}) =>
      Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) => Theme(
            data: _approvedTheme,
            child: FullPaperPreview(
                initialPage: initialPage,
                pages: pages,
                logo: widget.logo,
                stamp: widget.stamp,
                images: widget.images)),
      ));

  Widget action(String label, VoidCallback? callback,
          {Color? background, IconData? icon, Key? key, bool? active}) =>
      _studioButton(label, callback,
          key: key,
          fill: background,
          icon: icon,
          selected: active,
          compact: true);

  Widget panel(Widget child,
          {EdgeInsetsGeometry padding = const EdgeInsets.all(10)}) =>
      Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: _line),
          borderRadius: BorderRadius.circular(10),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      );

  Widget dropdown<T>(String label, T? value, List<DropdownMenuItem<T>> items,
          ValueChanged<T?> onChanged, {Key? key}) =>
      _StudioDropdown<T>(
          key: key,
          initialValue: value,
          decoration: InputDecoration(labelText: label),
          items: items,
          onChanged: onChanged);

  Widget header(StudioList? list) => ColoredBox(
        color: _dark,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(9, 6, 9, 4),
            child: Column(children: [
              Row(children: [
                Image.asset('assets/app_icon.png',
                    width: 35, height: 35, excludeFromSemantics: true),
                const SizedBox(width: 8),
                const Expanded(
                    child: Text('قوائمي',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 22))),
                action('إضافة قائمة', () => editList(),
                    background: _accent, icon: Icons.add),
              ]),
              Row(children: [
                for (final item in <(String, VoidCallback?)>[
                  ('ملف الامتحان', openExamFile),
                  ('القوائم', manageLists),
                  ('التصاميم', list == null ? null : () => showDesigns(list)),
                  ('المحرّر', list == null ? null : () => openListEditor(list)),
                ])
                  Expanded(
                    child: TextButton(
                      onPressed: item.$2,
                      style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 32),
                          padding: EdgeInsets.zero),
                      child: Text(item.$1,
                          style: const TextStyle(
                              fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                  ),
              ]),
            ]),
          ),
        ),
      );

  Widget selectors(StudioList? list) {
    final gradeLists = visibleLists;
    final allGradeLists = studioListsForGrade(lists, grade);
    final gradeOptions = {...grades, ...lists.map((item) => item.grade), grade};
    return panel(
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      dropdown('الصف', grade, [
        for (final option in gradeOptions)
          DropdownMenuItem(value: option, child: Text(option))
      ], (option) {
        if (option != null) switchScope(newGrade: option);
      }, key: const ValueKey('approved-grade')),
      const SizedBox(height: 9),
      Row(children: [
        for (final (general, label) in [
          (false, 'قوائم المواد'),
          (true, 'القوائم العامة')
        ])
          Expanded(
              child: Padding(
            padding: const EdgeInsetsDirectional.only(end: 4),
            child: action(label, () => switchScope(general: general),
                active: generalOnly == general),
          )),
      ]),
      const SizedBox(height: 9),
      dropdown('القائمة الحالية', allGrade ? _allChoice : list?.id, [
        if (allGradeLists.isNotEmpty)
          const DropdownMenuItem(
              value: _allChoice, child: Text('جميع القوائم')),
        for (final item in gradeLists)
          DropdownMenuItem(
              value: item.id,
              child: Text(item.title, overflow: TextOverflow.ellipsis))
      ], (id) {
        if (id == _allChoice) {
          setState(() {
            pageIndex = 0;
            allGrade = true;
            table = false;
          });
        } else if (id != null) {
          select(gradeLists.firstWhere((item) => item.id == id));
        }
      }, key: const ValueKey('approved-list')),
      const SizedBox(height: 7),
      Wrap(spacing: 5, runSpacing: 5, children: [
        if (list != null)
          action('استيراد Excel', () => importNames(list),
              icon: Icons.upload_file_outlined),
        action('معلمو مواد الصف', assignTeachers, icon: Icons.person_outline),
        action('مرشد الصف', assignAdvisor, icon: Icons.badge_outlined),
      ]),
    ]));
  }

  Widget heading(StudioList list, List<PaperPage> pages) {
    final targets = allGrade ? studioListsForGrade(lists, grade) : [list];
    final title = allGrade ? 'قوائم الصف $grade' : list.title;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(allGrade ? 'جميع قوائم الصف $grade' : 'قائمة ${list.title}',
          style: const TextStyle(
              fontWeight: FontWeight.bold, fontSize: 24, height: 1.4)),
      Text(
          allGrade
              ? '${ar(targets.length)} قائمة · ${ar(pages.length)} ورقة · جميع المواد والقوائم العامة'
              : [
                  '${list.grade} الابتدائي',
                  if (list.section.isNotEmpty) 'شعبة ${list.section}',
                  PaperDesignCatalog.find(list.style)?.name ??
                      'قالب المشروع الأصلي'
                ].join(' · '),
          style: const TextStyle(color: _muted, fontSize: 11)),
      const SizedBox(height: 6),
      Wrap(spacing: 5, runSpacing: 5, children: [
        action('معاينة مكبّرة', () => preview(pages)),
        action('طباعة', () => printLists(targets, title: title),
            key: const ValueKey('approved-print'),
            background: _dark,
            icon: Icons.print_outlined),
        action('تحميل', () => download(pages, title),
            key: const ValueKey('approved-download'),
            background: _accent,
            icon: Icons.file_download_outlined),
      ])
    ]);
  }

  Widget workbench(StudioList list, List<PaperPage> pages, int index) {
    final page = pages[index];
    if (allGrade) {
      return panel(Column(children: [
        Row(children: [
          Expanded(
              child: Text(list.title,
                  style: const TextStyle(fontWeight: FontWeight.bold))),
          action('فتح القائمة', () => select(list), icon: Icons.edit_outlined),
        ]),
        const SizedBox(height: 6),
        compactPaper(list, page),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton(
              tooltip: 'الورقة السابقة',
              onPressed: index == 0
                  ? null
                  : () => setState(() => pageIndex = index - 1),
              icon: const Icon(Icons.chevron_right)),
          Text('${ar(index + 1)} من ${ar(pages.length)}',
              key: const ValueKey('approved-pager')),
          IconButton(
              tooltip: 'الورقة التالية',
              onPressed: index + 1 == pages.length
                  ? null
                  : () => setState(() => pageIndex = index + 1),
              icon: const Icon(Icons.chevron_left)),
        ])
      ]));
    }
    return panel(
        Column(children: [
          Padding(
            padding: const EdgeInsets.all(6),
            child: Row(children: [
              Expanded(
                  child: action('إضافة صف', () => addRows(list),
                      background: _accent, icon: Icons.add)),
              const SizedBox(width: 5),
              Expanded(
                  child: action('إضافة عمود', () => addColumn(list),
                      icon: Icons.add)),
              const SizedBox(width: 5),
              Expanded(
                  child: action('إعدادات القائمة', () => editList(list),
                      icon: Icons.edit_outlined)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: Row(children: [
              Expanded(
                  child: action('الورقة', () => setState(() => table = false),
                      active: !table)),
              const SizedBox(width: 4),
              Expanded(
                  child: action('الجدول', () => setState(() => table = true),
                      active: table)),
              IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'الورقة السابقة',
                  onPressed: index == 0
                      ? null
                      : () => setState(() => pageIndex = index - 1),
                  icon: const Icon(Icons.chevron_right, size: 18)),
              Flexible(
                  child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('${ar(index + 1)} من ${ar(pages.length)}',
                          key: const ValueKey('approved-pager'),
                          style: const TextStyle(fontSize: 11)))),
              IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'الورقة التالية',
                  onPressed: index + 1 == pages.length
                      ? null
                      : () => setState(() => pageIndex = index + 1),
                  icon: const Icon(Icons.chevron_left, size: 18)),
            ]),
          ),
          if (table) editableGrid(list, page) else compactPaper(list, page),
          Padding(
            padding: const EdgeInsets.all(7),
            child: Row(children: [
              Expanded(
                  child: Text(
                      '$size · ${orientation == 'landscape' ? 'أفقي' : 'عمودي'}',
                      style: const TextStyle(color: _muted, fontSize: 10))),
              Text('${ar(list.rows.length)} صفًا في القائمة',
                  key: const ValueKey('approved-row-total'),
                  style: const TextStyle(color: _muted, fontSize: 10)),
            ]),
          ),
        ]),
        padding: EdgeInsets.zero);
  }

  Widget compactPaper(StudioList list, PaperPage page) =>
      LayoutBuilder(builder: (context, constraints) {
        final painter = PaperPreviewPainter(page, widget.logo,
            stamp: widget.stamp, images: widget.images);
        final ratio = painter.size.aspectRatio;
        final width = widget.compactNavigation
            ? math.min(constraints.maxWidth - 20, ratio > 1 ? 850.0 : 520.0)
            : MediaQuery.sizeOf(context).width >= 960
                ? math.min(constraints.maxWidth - 32, ratio > 1 ? 740.0 : 470.0)
                : math.min(
                    constraints.maxWidth * .75, ratio > 1 ? 302.0 : 246.0);
        final dimensions = Size(width, width / ratio);
        return ColoredBox(
          color: _canvas,
          child: SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Center(
                child: Semantics(
                  label: 'معاينة ورقة الامتحان',
                  child: GestureDetector(
                    onTapUp: allGrade || list.data['locked'] == true
                        ? null
                        : (event) {
                            final hit =
                                painter.hit(event.localPosition, dimensions);
                            if (hit != null) editCell(list, hit.$1, hit.$2);
                          },
                    child: DecoratedBox(
                      decoration: const BoxDecoration(boxShadow: [
                        BoxShadow(
                            color: Color(0x2714282e),
                            blurRadius: 10,
                            offset: Offset(0, 3))
                      ]),
                      child: CustomPaint(
                          key: const ValueKey('approved-native-paper'),
                          size: dimensions,
                          painter: painter),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      });

  Widget printSettings(StudioList list) => panel(Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('إعدادات الطباعة',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
                child: dropdown(
                    'الورق',
                    size,
                    const [
                      DropdownMenuItem(value: 'A4', child: Text('A4')),
                      DropdownMenuItem(value: 'A3', child: Text('A3'))
                    ],
                    (value) => change(() {
                          draft['size'] = value;
                          pageIndex = 0;
                        }))),
            const SizedBox(width: 8),
            Expanded(
                child: dropdown(
                    'الاتجاه',
                    orientation,
                    const [
                      DropdownMenuItem(value: 'portrait', child: Text('عمودي')),
                      DropdownMenuItem(value: 'landscape', child: Text('أفقي'))
                    ],
                    (value) => change(() {
                          draft['orientation'] = value;
                          pageIndex = 0;
                        }))),
          ]),
          const SizedBox(height: 9),
          if (allGrade)
            const Text(
                'تُطبع كل قائمة بعدد نسخها المحدّد. يشمل التحميل نسخة واحدة من كل قائمة بجميع أوراقها.',
                style: TextStyle(color: _muted, fontSize: 12))
          else ...[
            const Text('نسخ القائمة الكاملة',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            const SizedBox(height: 5),
            Wrap(spacing: 6, runSpacing: 5, children: [
              for (final (count, label) in [
                (1, 'نسخة واحدة'),
                (2, 'نسختان'),
                (3, list.copies > 2 ? '${ar(list.copies)} نسخ' : 'عدد آخر')
              ])
                action(label, () => setCopies(list, count),
                    active:
                        count == 3 ? list.copies > 2 : list.copies == count),
            ]),
          ],
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 5, children: [
            action(
                'بلا هوامش',
                () => change(() =>
                    draft['printMargins'] = const PaperMargins().toJson()),
                active: margins.isZero),
            action('ضبط الهوامش', editMargins,
                icon: Icons.tune, active: !margins.isZero),
          ]),
          if (!allGrade) ...[
            const Divider(height: 24, color: _line),
            const Text('أوراق متتابعة',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
            const SizedBox(height: 5),
            const Text('تتكرر الحقول ويستمر تسلسل التلاميذ في الورقة التالية.',
                style: TextStyle(color: _muted, fontSize: 12)),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final (count, caption) in <(int?, String)>[
                (null, 'تلقائي'),
                (1, 'ورقة واحدة'),
                (2, 'ورقتان'),
                (
                  3,
                  (list.requestedPages ?? 0) > 2
                      ? '${ar(list.requestedPages)} أوراق'
                      : 'عدد آخر'
                )
              ])
                action(caption, () => setPageCount(list, count),
                    key: ValueKey('page-count-$count'),
                    active: count == 3
                        ? (list.requestedPages ?? 0) > 2
                        : list.requestedPages == count)
            ]),
          ],
        ],
      ));

  Widget workspace(StudioList? list, List<PaperPage>? pages, bool wide) {
    final editor = KeyedSubtree(
      key: editorAnchor,
      child: list == null
          ? panel(Text(generalOnly
              ? 'لا توجد قوائم عامة لهذا الصف.'
              : 'لا توجد قوائم مواد لهذا الصف.'))
          : workbench(list, pages!, pageIndex.clamp(0, pages.length - 1)),
    );
    final controls = [
      if (list != null) ...[heading(list, pages!), const SizedBox(height: 8)],
      selectors(list),
      const SizedBox(height: 8),
      if (!wide) editor,
      if (list != null) ...[
        if (!wide) const SizedBox(height: 8),
        printSettings(list),
      ],
    ];
    final settings = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: controls,
    );
    if (!wide) return settings;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 374, child: settings),
      const SizedBox(width: 16),
      Expanded(child: editor),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.compactNavigation) return nativeScaffold();
    var list = current;
    List<PaperPage>? pages;
    if (allGrade) {
      final batch = <PaperPage>[];
      list = null;
      for (final item in studioListsForGrade(lists, grade)) {
        batch.addAll(pagesFor(item));
        if (list == null && pageIndex < batch.length) list = item;
      }
      if (batch.isNotEmpty) {
        pages = batch;
        list ??= studioListsForGrade(lists, grade).last;
      }
    } else if (list != null) {
      pages = pagesFor(list);
    }
    final wide = MediaQuery.sizeOf(context).width >= 960;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: _dark,
          systemNavigationBarColor: _cream,
          systemNavigationBarIconBrightness: Brightness.dark),
      child: Theme(
        data: _approvedTheme,
        child: Scaffold(
          body: Stack(children: [
            Column(children: [
              header(list),
              Expanded(
                  child: SafeArea(
                      top: false,
                      child: Center(
                          child: ConstrainedBox(
                        constraints:
                            BoxConstraints(maxWidth: wide ? 1280 : 620),
                        child: SingleChildScrollView(
                          key: const ValueKey('approved-scroll'),
                          controller: scroll,
                          padding: EdgeInsets.all(wide ? 16 : 8),
                          child: workspace(list, pages, wide),
                        ),
                      )))),
            ]),
            if (progress != null)
              Positioned.fill(
                  child: ColoredBox(
                color: const Color(0x66000000),
                child: Center(
                    child: Card(
                        child: Padding(
                  padding: const EdgeInsets.all(21),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 12),
                    ValueListenableBuilder<String>(
                        valueListenable: progressText,
                        builder: (_, message, __) => Text(message)),
                  ]),
                ))),
              )),
          ]),
        ),
      ),
    );
  }
}
