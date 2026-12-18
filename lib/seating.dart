import 'dart:math' as math;
import 'native_data.dart';

typedef Seat = ({int grade, int index, int number, String name});
typedef Desk = List<Seat?>;

class SeatingPage {
  SeatingPage(this.group, this.index, this.sector, this.count, this.desks);
  final String group;
  final int index, sector, count;
  final List<Desk> desks;
  // Negative indices belong to explicitly assigned groups, independent
  // of how many automatically filled pages precede or follow them.
  bool get assigned => index < 0;
  Iterable<Seat> get students => desks.expand((d) => d).whereType<Seat>();
  Iterable<String> get members => students.map((s) => '${s.grade}:${s.index}');

  /// Desk order is top-down in the rightmost lane and bottom-up in
  /// every second lane. The two places within a desk reverse as well.
  List<List<Desk>> columns(int total) {
    var offset = 0;
    return List.generate(total, (i) {
      final n = desks.length ~/ total + (i < desks.length % total ? 1 : 0);
      final lane = desks.sublist(offset, offset + n);
      offset += n;
      return i.isEven
          ? lane
          : [for (final desk in lane.reversed) desk.reversed.toList()];
    });
  }
}

class SeatingPlan {
  SeatingPlan(this.rosters, this.config, {int focus = 0}) {
    cols = [1, 2, 3, 4].contains(config['cols']) ? config['cols'] as int : 3;
    per = config['per'] == 2 ? 2 : 1;
    mixed = config['mode'] == 'mix';
    allow = config['allow'] == true;
    landscape = config['orientation'] == 'landscape';
    quota = positive(config['sheetSize']);
    first = positive(config['sector'], 1);
    final picks = config['picks'];
    selected = List.generate(rosters.length, (g) {
      final p = picks is List && g < picks.length ? picks[g] : null;
      return p == 'all'
          ? 'all'
          : p is List
              ? p.whereType<int>().toSet()
              : null;
    });
    if (selected.every((s) => s == null)) selected[focus] = 'all';
    final data = config['sheets'] as Map? ?? {};
    for (final e in data.entries) {
      sheets[e.key.toString()] = [
        for (final r in e.value as List)
          <String, dynamic>{
            'sector': positive(r['sector']),
            'size': positive(r['size'])
          }
      ];
    }
    final fixed = config['assignments'];
    if (fixed is Map) {
      for (final entry in fixed.entries) {
        if (entry.value is List) {
          assignments[entry.key.toString()] =
              (entry.value as List).whereType<String>().toSet();
        }
      }
    }
    final saved = config['manual'];
    if (saved is Map) {
      for (final entry in saved.entries) {
        if (entry.value is List)
          _manual[entry.key.toString()] =
              (entry.value as List).whereType<String>().toList();
      }
    }
    build();
  }
  final List<List<RecordData>> rosters;
  final RecordData config;
  late List<Object?> selected;
  late int cols, per, quota, first;
  late bool mixed, allow, landscape;
  final sheets = <String, List<RecordData>>{};
  final pages = <SeatingPage>[];
  int gridRows = 1, total = 0, vacant = 0;
  String? error;
  int get defaultQuota => cols * (landscape ? (per == 2 ? 6 : 7) : 12);
  static int positive(dynamic n, [int fallback = 0]) =>
      n is int && n > 0 && n <= 999999 ? n : fallback;
  List<int> available(int g) => [
        for (final (i, p) in rosters[g].indexed)
          if ((p['name'] ?? '').toString().trim().isNotEmpty) i
      ];
  List<int> ids(int g) {
    final pick = selected[g];
    if (pick == null) return [];
    return available(g)
        .where((i) => pick == 'all' || (pick as Set<int>).contains(i))
        .toList();
  }

  RecordData toJson() => {
        'cols': cols,
        'per': per,
        'mode': mixed ? 'mix' : 'solo',
        'allow': allow,
        'orientation': landscape ? 'landscape' : 'portrait',
        'sheetSize': quota,
        'sector': first,
        'sheets': sheets,
        if (assignments.isNotEmpty)
          'assignments': {
            for (final e in assignments.entries) e.key: e.value.toList()
          },
        if (_manual.isNotEmpty)
          'manual': {
            for (final entry in _manual.entries) entry.key: List.of(entry.value)
          },
        'picks': [for (final s in selected) s is Set<int> ? s.toList() : s]
      };

  void setPage(SeatingPage p, {int? count, int? sector}) {
    if (p.assigned) return;
    final rows = sheets.putIfAbsent(p.group, () => []);
    while (rows.length <= p.index) {
      rows.add(<String, dynamic>{});
    }
    if (count != null) rows[p.index]['size'] = count;
    if (sector != null) rows[p.index]['sector'] = sector;
    build();
  }

  // Save identities, never duplicate names in the seating settings. An order
  // belongs to one sheet only and must be a permutation of its current seats.
  final _manual = <String, List<String>>{};
  String _key(SeatingPage p) => '${p.group}:${p.index}';
  String _id(Seat? p) => p == null ? '-' : '${p.grade}:${p.index}';
  bool hasOrder(SeatingPage page) => _manual.containsKey(_key(page));
  void resetOrder(SeatingPage page) {
    _manual.remove(_key(page));
    build();
  }

  void swap(SeatingPage page, int from, int to) {
    if (!pages.contains(page) || from == to) return;
    final ids = page.desks.expand((d) => d).map(_id).toList();
    if (from < 0 || to < 0 || from >= ids.length || to >= ids.length) return;
    final tmp = ids[from];
    ids[from] = ids[to];
    ids[to] = tmp;
    _manual[_key(page)] = ids;
    build();
  }

  void _restoreOrder(SeatingPage page, int start) {
    final key = _key(page);
    final saved = _manual[key];
    if (saved == null) return;
    final seats = page.desks.expand((d) => d).toList();
    final byId = {
      for (final s in seats)
        if (s != null) _id(s): s
    };
    final people = saved.where((id) => id != '-').toList();
    if (saved.length != seats.length ||
        people.length != byId.length ||
        people.toSet().length != byId.length ||
        !people.every(byId.containsKey)) {
      _manual.remove(key);
      return;
    }
    var slot = 0, number = start;
    for (final desk in page.desks) {
      for (var j = 0; j < desk.length; j++) {
        final p = byId[saved[slot++]];
        desk[j] = p == null
            ? null
            : (grade: p.grade, index: p.index, name: p.name, number: ++number);
      }
    }
  }

  // Explicit sector membership and temporary seat swaps are separate.
  // Only grade/roster references are stored, never copied pupil names.
  final assignments = <String, Set<String>>{};
  int get capacity => quota == 0 ? defaultQuota : quota;
  String groupFor(int g) => mixed ? 'mix' : 'class$g';

  Map<String, Seat> get pool => {
        for (var g = 0; g < rosters.length; g++)
          for (final i in ids(g))
            '$g:$i': (
              grade: g,
              index: i,
              number: 0,
              name: rosters[g][i]['name'] as String
            )
      };

  Map<String, Seat> candidates([SeatingPage? editing]) {
    final choices = pool;
    for (final page in pages.where((p) => p.assigned && p != editing)) {
      for (final id in page.members) {
        choices.remove(id);
      }
    }
    return choices;
  }

  bool assign(int sector, Iterable<String> members, {SeatingPage? replacing}) {
    final keys = members.toSet();
    if (positive(sector) == 0 ||
        keys.isEmpty ||
        (replacing != null && !pages.contains(replacing))) return false;
    final choices = candidates(replacing);
    if (!keys.every(choices.containsKey)) return false;
    final scopes = keys.map((k) => groupFor(choices[k]!.grade)).toSet();
    if (scopes.length != 1 ||
        pages.any((p) => p.assigned && p.sector == sector && p != replacing))
      return false;
    if (replacing != null && replacing.assigned)
      assignments.remove('${replacing.group}:${replacing.sector}');
    assignments['${scopes.single}:$sector'] = keys;
    build();
    return true;
  }

  void release(SeatingPage page) {
    if (!page.assigned) return;
    assignments.remove('${page.group}:${page.sector}');
    build();
  }

  List<Seat> _alternate(Iterable<Seat> members) {
    final queues = <int, List<Seat>>{};
    for (final p in members) {
      queues.putIfAbsent(p.grade, () => []).add(p);
    }
    final cursor = {for (final g in queues.keys) g: 0};
    final result = <Seat>[];
    int previous = -1;
    while (true) {
      int? next;
      var largest = 0;
      for (final g in queues.keys) {
        final count = queues[g]!.length - cursor[g]!;
        if (count > largest && g != previous) {
          next = g;
          largest = count;
        }
      }
      if (next == null) {
        if (previous >= 0)
          result.addAll(queues[previous]!.skip(cursor[previous]!));
        return result;
      }
      result.add(queues[next]![cursor[next]!]);
      cursor[next] = cursor[next]! + 1;
      previous = next;
    }
  }

  void _fill(
      String group, int index, int sector, List<Seat> members, int start) {
    final desks = <Desk>[];
    for (final (i, s) in members.indexed) {
      final person =
          (grade: s.grade, index: s.index, number: start + i + 1, name: s.name);
      if (per == 1) {
        if (allow &&
            mixed &&
            desks.isNotEmpty &&
            desks.last.first?.grade == person.grade) {
          desks.add([null]);
          vacant++;
        }
        desks.add([person]);
      } else if (desks.isNotEmpty &&
          desks.last.length == 1 &&
          (!mixed || desks.last.first!.grade != person.grade)) {
        desks.last.add(person);
      } else {
        // Once the other grade runs out, stack single cards in successive
        // desks. A visible empty partner is added only when requested.
        desks.add([person]);
      }
    }
    if (allow && per == 2) {
      for (final desk in desks) {
        if (desk.length == 1) {
          desk.add(null);
          vacant++;
        }
      }
    }
    gridRows = math.max(gridRows, (desks.length / cols).ceil());
    final page = SeatingPage(group, index, sector, members.length, desks);
    pages.add(page);
    _restoreOrder(page, start);
  }

  void build() {
    pages.clear();
    gridRows = 1;
    vacant = 0;
    error = null;
    final people = pool;
    total = people.length;
    if (total == 0) {
      _manual.clear();
      error = 'اختر أسماء التلاميذ أولًا';
      return;
    }
    final groups = <String, Map<String, Seat>>{};
    for (final e in people.entries) {
      groups.putIfAbsent(groupFor(e.value.grade), () => {})[e.key] = e.value;
    }
    final used = <int>{};
    final offset = <String, int>{};
    // Reserve named groups first so reducing a quota never moves pupils
    // out of another teacher's explicitly assigned sector.
    for (final entry in assignments.entries) {
      final parts = entry.key.split(':');
      if (parts.length != 2) continue;
      final key = parts.first;
      final sector = positive(int.tryParse(parts.last));
      final batch = groups[key];
      if (batch == null || sector == 0 || used.contains(sector)) continue;
      final chosen = [
        for (final e in batch.entries)
          if (entry.value.contains(e.key)) e.value
      ];
      if (chosen.isEmpty) continue;
      batch.removeWhere((id, _) => entry.value.contains(id));
      used.add(sector);
      final start = offset[key] ?? 0;
      _fill(key, -sector, sector, _alternate(chosen), start);
      offset[key] = start + chosen.length;
    }
    var availableSector = first;
    for (final e in groups.entries) {
      final key = e.key;
      final ordered = _alternate(e.value.values);
      var cursor = 0, index = 0;
      while (cursor < ordered.length) {
        final row = sheets[key]?.elementAtOrNull(index);
        final limit = positive(row?['size'], capacity);
        final part =
            ordered.sublist(cursor, math.min(cursor + limit, ordered.length));
        while (used.contains(availableSector)) {
          availableSector++;
        }
        final wanted = positive(row?['sector'], availableSector);
        final sector = used.contains(wanted) ? availableSector : wanted;
        used.add(sector);
        _fill(key, index, sector, part, (offset[key] ?? 0) + cursor);
        cursor += part.length;
        index++;
      }
    }
    final active = pages.map(_key).toSet();
    _manual.removeWhere((key, _) => !active.contains(key));
  }
}
