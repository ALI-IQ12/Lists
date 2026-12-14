import 'dart:convert';
import 'dart:math' as math;

import 'model.dart';
import 'roster_given_names.dart';
import 'studio_data.dart';

typedef StudioJson = Map<String, dynamic>;

/// Convert a copy of a 17.x draft. Never mutate the per-school original.
StudioJson compactSource(StudioJson original, {String? stamp}) {
  final draft = jsonDecode(jsonEncode(original)) as StudioJson;
  migrateStudioPrintSettings(draft);
  final lists = (draft['lists'] as List)
      .cast<StudioJson>()
      .map(StudioList.new)
      .toList();
  final active = lists.where((l) => l.id == draft['selected']).firstOrNull ??
      lists.firstOrNull;
  final exam = draft['examFile'] as Map? ?? {};
  String field(String key) => (exam[key] ?? active?.text(key) ?? '').toString();
  final margins = PaperMargins.fromMap(draft['printMargins'] as Map?);
  final trash = (draft['trash'] as List? ?? []).cast<Map>();
  final advisors = draft['gradeAdvisors'] as Map? ?? {};

  String advisorFor(String grade) {
    final sheet =
        lists.where((l) => l.grade == grade && l.isPrimary).firstOrNull;
    return (advisors[grade] ??
            sheet?.data['advisor'] ??
            sheet?.text('teacher') ??
            '')
        .toString();
  }

  return {
    'legacy': true,
    'selected': active?.id,
    'paper': draft['size'] == 'A3' ? 'A3' : 'A4',
    'margins': [for (final edge in PaperEdge.values) margins[edge]],
    'school': {
      'name': field('school'),
      'area': field('director'),
      'director': field('principal'),
      'exam': field('exam'),
      'round': field('round'),
      'year': field('year'),
      'date': field('date'),
      if (stamp != null && stamp.isNotEmpty)
        'stamp': 'data:image/png;base64,$stamp',
    },
    'advisors': [for (final grade in grades) advisorFor(grade)],
    'lists': [
      for (final list in lists) _convertList(list, draft, false),
      for (final item in trash)
        _convertList(StudioList(item['list'] as StudioJson), draft, true),
    ],
  };
}

/// Read the resolved template rather than guessing column positions or
/// flattening edited headings. Preserve continuation-sheet cell overrides.
StudioJson _convertList(StudioList list, StudioJson draft, bool trashed) {
  final g = grades.indexOf(list.grade);
  if (g < 0) throw const FormatException('صف غير معروف');
  final template = list.template;
  final columns = list.columns;
  final name = columns.indexWhere((field) => field['key'] == 'name');
  final code = columns.indexWhere((field) => field['key'] == 'code');
  final teachers = (draft['gradeTeachers'] as Map?)?[list.grade] as Map? ?? {};
  final roster = <StudioJson>[];
  final values = <String, dynamic>{};
  for (var r = 0; r < list.editableRowCount; r++) {
    final row = <String, String>{};
    final person = <String, String>{'n': '', 'no': ''};
    for (var c = 1; c < columns.length; c++) {
      final value = list.cellValue(r, c);
      if (c == name || c == code) {
        person[c == name ? 'n' : 'no'] = value;
      } else if (value.isNotEmpty) {
        row['$c'] = value;
      }
    }
    if (row.isNotEmpty) values['$r'] = row;
    final gender =
        list.rows.elementAtOrNull(r % list.rowsPerSheet)?['gender'];
    if (gender != null) person['gender'] = gender.toString();
    roster.add(person);
  }
  while (roster.isNotEmpty &&
      roster.last['n'] == '' &&
      roster.last['no'] == '') {
    roster.removeLast();
  }
  final appearance = list.data['paperAppearance'] as Map? ?? {};
  final design = int.tryParse(list.style.replaceFirst('style-', ''));
  return {
    'sourceId': list.id,
    'g': g,
    'title': list.title,
    'sourceTitle': list.originalTitle,
    'general': list.isPrimary,
    'en': norm(list.originalTitle) == 'اللغة الإنجليزية',
    'section': list.section,
    'date': list.text('date'),
    'teacher': list.text('teacher').isNotEmpty
        ? list.text('teacher')
        : ((teachers['subjects'] as Map?)?[norm(list.title)] ??
                teachers['all'] ??
                '')
            .toString(),
    'meta': {
      'name': list.text('school'),
      'area': list.text('director'),
      'director': list.text('principal'),
      'year': list.text('year'),
      'exam': list.text('exam'),
      'round': list.text('round'),
      'date': list.text('date'),
    },
    'status': trashed ? 'trash' : 'live',
    'lock': list.data['approved'] == true,
    'custom': !list.id.startsWith('template-') && list.id != 'github-fifth-math',
    'copies': list.copies,
    'count': list.editableRowCount,
    'capacity': math.min(list.rowsPerSheet, 55),
    'roster': roster,
    'values': values,
    'name': name,
    'code': code,
    'h': template.h,
    'heads': [
      for (final cell in template.cells)
        {
          'x': cell.x,
          'y': cell.y,
          'span': cell.span,
          'rs': cell.rs,
          'label': cell.heading,
          'dir': cell.dir.isEmpty ? 0 : 1,
        }
    ],
    if (list.data['customColumns'] != null || list.data['sourceColumns'] == null)
      'widths': [
        for (final col in columns)
          math.max(0.1, double.tryParse('${col['width']}') ?? 1)
      ],
    if (design != null && design >= 1 && design <= 30) 'theme': design - 1,
    'appearance': {
      for (final key in studioAppearanceKeys)
        if (appearance[key] != null) key: appearance[key]
    },
    for (final key in ['header', 'metadata', 'stats', 'sign'])
      key: list.data[key] != false,
  };
}

Map<String, List<String>> get rosterDictionary => {
      'male': commonMaleGivenNames.toList(),
      'female': commonFemaleGivenNames.toList(),
    };
