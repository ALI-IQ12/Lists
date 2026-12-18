import 'dart:math' as math;
import 'model.dart';
import 'studio_data.dart';

typedef RecordData = Map<String, dynamic>;

/// Convert a copy of a 17.3 backup. Never rewrite the original database table.
RecordData nativeDraft(RecordData state) {
  if (state['version'] != 18 ||
      state['roster'] is! List ||
      (state['roster'] as List).length != grades.length) {
    throw const FormatException('ملف غير صالح');
  }
  final rolls = (state['roster'] as List)
      .map((group) => [
            for (final person in group as List)
              <String, dynamic>{
                'name': person['n'] ?? '',
                'code': person['no'] ?? '',
                if (person['gender'] != null) 'gender': person['gender']
              }
          ])
      .toList();
  final school = state['school'] as Map;
  RecordData fields(Map meta) => {
        for (final entry in const {
          'school': 'name',
          'principal': 'director',
          'director': 'area',
          'exam': 'exam',
          'year': 'year',
          'round': 'round',
          'date': 'date'
        }.entries)
          entry.key:
              (meta[entry.value] ?? school[entry.value] ?? '').toString(),
      };
  final lists = <RecordData>[],
      trash = <RecordData>[],
      inactive = <RecordData>[];
  final advisors = <String, dynamic>{
    for (final (i, g) in grades.indexed) g: state['advisors'][i] ?? ''
  };
  final ordered = (state['lists'] as List).cast<RecordData>().toList()
    ..sort(
        (a, b) => (a['order'] as num? ?? 0).compareTo(b['order'] as num? ?? 0));
  for (final l in ordered) {
    final g = l['g'] as int;
    final people = l['ownRoster'] as List?;
    final names = people == null
        ? rolls[g]
        : [
            for (final p in people)
              <String, dynamic>{'name': p['n'] ?? '', 'code': p['no'] ?? ''}
          ];
    final values = l['values'] as Map;
    final length = math.max(math.max(l['count'] as int, names.length), 1);
    if (length > 10000) throw const FormatException('عدد الصفوف غير صالح');
    final heads = [
      for (final cell in l['heads'] as List)
        <String, dynamic>{
          ...Map<String, dynamic>.from(cell as Map),
          'dir': cell['dir'] == 1 ? 'btLr' : ''
        }
    ];
    final widths = l['widths'] as List;
    if (widths.isEmpty || widths.length > 200)
      throw const FormatException('أعمدة غير صالحة');
    final code = l['code'] ?? (l['name'] == 2 ? 1 : -1);
    final columns = List.generate(widths.length, (c) {
      final leaf =
          heads.where((h) => h['x'] <= c && h['x'] + h['span'] > c).lastOrNull;
      return <String, dynamic>{
        'key': c == 0
            ? 'sequence'
            : c == l['name']
                ? 'name'
                : c == code
                    ? 'code'
                    : 'col-$c',
        'label': leaf?['label'] ?? '',
        'width': widths[c],
        'sourceIndex': c
      };
    });
    final style = l['style'] as Map;
    final items = style['items'] as Map? ?? {};
    final data = <String, dynamic>{
      'id': l['id'],
      'title': l['title'],
      'grade': grades[g],
      'section': l['section'] ?? '',
      'design': 'github',
      'sourceTitle': l['en'] == true ? 'اللغة الإنجليزية' : l['title'],
      'general': l['general'] == true,
      'sourceColumns': columns,
      'source': {'depth': l['h'], 'cells': heads},
      'students': List.generate(length, (i) {
        final row = values['$i'] as Map? ?? {};
        return <String, dynamic>{
          if (i < names.length) ...names[i],
          if (row.isNotEmpty)
            'values': <String, dynamic>{
              for (final entry in row.entries)
                'col-${entry.key}': entry.value.toString()
            }
        };
      }),
      if (people != null) 'detached': true,
      'teacher': l['teacher'] ?? '',
      'advisor': advisors[grades[g]],
      ...fields(l['meta'] as Map? ?? {}),
      if ((l['date'] ?? '') != '') 'date': l['date'],
      'capacity': l['capacity'],
      'pages': 'auto',
      'printCopies': l['copies'] ?? 1,
      'locked': l['lock'] == true,
      'pinned': l['pin'] == true,
      'paperStyle':
          'style-${((style['theme'] as int) + 1).toString().padLeft(2, '0')}',
      'paperAppearance': <String, dynamic>{
        for (final e in const {
          'grid': 'borderColor',
          'stripe': 'rowColor',
          'iw': 'lineWidth',
          'ow': 'frameWidth',
          'nameSize': 'cellFont',
          'headSize': 'headingFont',
          'titleSize': 'headerFont',
        }.entries)
          if (style[e.key] != null) e.value: style[e.key].toString(),
        if (style['logo'] is num)
          'logoSize': ((style['logo'] as num) * 25.4 / 96).toString(),
        if (items['logo']?['hidden'] == true) 'show-logo': 'off',
        for (final e in items.entries)
          if (e.value['x'] != null || e.value['y'] != null)
            'pos|${e.key == 'area' ? 'director' : e.key == 'director' ? 'principal' : e.key}':
                '${(e.value['x'] ?? 0) / 794},${(e.value['y'] ?? 0) / 1123}',
      },
      'stats': style['stats'] != 2,
      'header': items['bism']?['hidden'] != true ||
          items['school']?['hidden'] != true,
      'sign': items['teacher']?['hidden'] != true ||
          items['director']?['hidden'] != true,
      'metadata': items['grade']?['hidden'] != true ||
          items['subject']?['hidden'] != true,
      'layout': style,
      'labels': l['labels'],
      'merges': l['merges'],
      'heights': l['heights'],
    };
    if (l['status'] == 'trash') {
      trash.add({'list': data, 'index': lists.length});
    } else if (l['status'] == 'archive' || l['status'] == 'hidden') {
      inactive.add(data..['status'] = l['status']);
    } else {
      lists.add(data);
    }
  }
  if (lists.isEmpty) throw const FormatException('لا توجد قوائم نشطة');
  final active = lists.firstWhere((l) => l['id'] == state['active'],
      orElse: () => lists.first);
  return {
    'selected': active['id'],
    'grade': active['grade'],
    'lists': lists,
    'trash': trash,
    'inactive': inactive,
    'gradeAdvisors': advisors,
    'pupils': rolls,
    'examFile': fields(school),
    'schoolIdentity': school,
    'night': state['night'] == true,
    'seating': state['seating'],
    'designs': state['designs'],
    'mode': state['mode'],
    'size': state['paper'] ?? 'A4',
    'printSettingsVersion': 2,
    'printMargins': <String, dynamic>{
      if (state['margins'] is List)
        for (final e in PaperEdge.values) e.name: state['margins'][e.index]
    },
  };
}

List<RecordData> registerFor(
    RecordData draft, List<StudioList> lists, String grade) {
  final rolls = draft['pupils'] ??= List<dynamic>.filled(grades.length, null);
  final index = grades.indexOf(grade);
  if (index < 0) return [];
  if (rolls[index] == null) {
    final matching = studioListsForGrade(lists, grade);
    final result = <RecordData>[];
    final longest = matching.fold<int>(0, (m, l) => math.max(m, l.rows.length));
    for (var i = 0; i < longest; i++) {
      final row = matching
          .where((l) => l.rows.length > i)
          .map((l) => l.rows[i])
          .where((r) => (r['name'] ?? '') != '' || (r['code'] ?? '') != '')
          .firstOrNull;
      result.add({'name': row?['name'] ?? '', 'code': row?['code'] ?? ''});
    }
    while (result.isNotEmpty &&
        result.last['name'] == '' &&
        result.last['code'] == '') {
      result.removeLast();
    }
    rolls[index] = result;
    for (final l in matching) {
      for (final (i, r) in l.rows.indexed) {
        if (i < result.length &&
            ((r['name'] ?? '') != '' || (r['code'] ?? '') != '') &&
            ((r['name'] ?? '') != result[i]['name'] ||
                (r['code'] ?? '') != result[i]['code'])) {
          l.data['detached'] = true;
          break;
        }
      }
    }
  }
  return (rolls[index] as List).cast<RecordData>();
}

/// Reconnect a blank general template to its own class. Some older drafts
/// saved an empty private roster (one placeholder row) and a capacity of one.
/// Leave independent names, marks, locks and other sections untouched.
void repairGeneralLists(RecordData draft, List<StudioList> lists) {
  bool named(RecordData row) =>
      (row['name'] ?? '').toString().trim().isNotEmpty;
  for (final item
      in lists.where((l) => l.isPrimary && l.data['locked'] != true)) {
    final original = item.rows;
    final blank = !original.any(named);
    if (!blank && item.data['detached'] == true) continue;
    final index = grades.indexOf(item.grade);
    if (index < 0) continue;
    final shared = (draft['pupils'] as List?)?.elementAtOrNull(index) as List?;
    final peers = lists.where((l) =>
        !l.isPrimary &&
        l.grade == item.grade &&
        l.section == item.section &&
        l.data['detached'] != true);
    List<RecordData> source = [];
    if (item.section.isEmpty && shared != null)
      source = shared.cast<RecordData>();
    if (!source.any(named)) {
      for (final peer in peers) {
        if (peer.rows.where(named).length > source.where(named).length)
          source = peer.rows;
      }
    }
    if (!source.any(named)) continue;
    bool compatible = true;
    for (final (i, row) in original.indexed) {
      for (final key in ['name', 'code']) {
        final text = (row[key] ?? '').toString().trim();
        if (text.isNotEmpty &&
            (i >= source.length ||
                text != (source[i][key] ?? '').toString().trim())) {
          compatible = false;
          break;
        }
      }
      if (!compatible) break;
    }
    if (!compatible) continue;
    if (blank && (item.data['continuationCells'] as Map? ?? {}).isEmpty) {
      item.data.remove('detached');
    }
    if (item.data['detached'] == true) continue;
    item.data['students'] = List.generate(
        math.max(original.length, source.length),
        (i) => <String, dynamic>{
              if (i < original.length) ...original[i],
              if (i < source.length)
                for (final k in ['name', 'code', 'gender'])
                  if (source[i].containsKey(k)) k: source[i][k],
            });
    if (item.data['capacity'] == 1 && source.length > 1)
      item.data.remove('capacity');
  }
}

// The permutation follows pupils, including their marks and seating choices.
void applyRegister(RecordData draft, List<StudioList> lists, String grade,
    List<RecordData> pupils, List<int?> from) {
  assert(pupils.length == from.length);
  final g = grades.indexOf(grade);
  final old = registerFor(draft, lists, grade);
  final indices = {
    for (final (i, j) in from.indexed)
      if (j != null) j: i
  };
  final assignments = draft['seating']?['assignments'];
  if (assignments is Map) {
    for (final key in assignments.keys.toList()) {
      final group = assignments[key];
      if (group is! List) continue;
      final updated = <String>[];
      for (final id in group.whereType<String>()) {
        if (!id.startsWith('$g:')) {
          updated.add(id);
          continue;
        }
        final next = indices[int.tryParse(id.split(':').last)];
        if (next != null) updated.add('$g:$next');
      }
      if (updated.isEmpty) {
        assignments.remove(key);
      } else {
        assignments[key] = updated;
      }
    }
  }
  final manual = draft['seating']?['manual'];
  if (manual is Map) {
    for (final key in manual.keys.toList()) {
      final order = manual[key];
      if (order is! List) continue;
      manual[key] = [
        for (final id in order)
          if (id is String && id.startsWith('$g:'))
            '$g:${indices[int.tryParse(id.substring(id.indexOf(':') + 1))] ?? -1}'
          else
            id
      ];
    }
  }
  final picks = draft['seating']?['picks'];
  if (picks is List && g < picks.length && picks[g] is List) {
    picks[g] = <int>[
      for (final i in picks[g])
        if (indices.containsKey(i)) indices[i]!
    ];
  }
  for (final item in studioListsForGrade(lists, grade)) {
    if (item.data['detached'] == true) continue;
    if ((item.requestedPages != null &&
            (!item.isPrimary ||
                (item.data['continuationCells'] as Map? ?? {}).isNotEmpty)) ||
        item.data['locked'] == true) {
      item.data['detached'] = true;
      continue;
    }
    final rows = item.rows;
    final next = <RecordData>[];
    for (final (i, person) in pupils.indexed) {
      final pos = from[i];
      next.add(<String, dynamic>{
        if (pos != null && pos < rows.length) ...rows[pos],
        ...person
      });
    }
    // Rows after the register may already contain marks entered before names.
    for (var i = old.length; i < rows.length; i++) {
      if (i < pupils.length && from[i] == null) {
        next[i] = {...rows[i], ...next[i]};
      } else {
        next.add(rows[i]);
      }
    }
    while (next.length > math.max(pupils.length, rows.length) &&
        (next.last['values'] as Map? ?? {}).isEmpty &&
        (next.last['name'] ?? '') == '') {
      next.removeLast();
    }
    while (next.length < math.max(rows.length, 1)) {
      next.add(<String, dynamic>{});
    }
    if (indices.length != old.length ||
        indices.entries.any((e) => e.key != e.value)) {
      remapSheet(item.data,
          row: (r) => r < old.length
              ? indices[r]
              : r < next.length
                  ? r
                  : null);
    }
    item.data['students'] = next;
    if (item.isPrimary && next.length > 1 && item.data['capacity'] == 1)
      item.data.remove('capacity');
  }
  draft['pupils'][g] = pupils;
  repairGeneralLists(draft, studioListsForGrade(lists, grade));
}
