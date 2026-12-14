import 'dart:math' as math;
import 'native_data.dart';

typedef Seat = ({int grade, int index, int number, String name});
typedef Desk = List<Seat?>;

class SeatingPage {
  SeatingPage(this.group, this.index, this.sector, this.count, this.desks);
  final String group;
  final int index, sector, count;
  final List<Desk> desks;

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
        if (_manual.isNotEmpty)
          'manual': {
            for (final entry in _manual.entries) entry.key: List.of(entry.value)
          },
        'picks': [for (final s in selected) s is Set<int> ? s.toList() : s]
      };

  void setPage(SeatingPage p, {int? count, int? sector}) {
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

  void build() {
    pages.clear();
    gridRows = 1;
    total = 0;
    vacant = 0;
    error = null;
    final groups = {for (int i = 0; i < rosters.length; i++) i: ids(i)}
      ..removeWhere((_, v) => v.isEmpty);
    total = groups.values.fold<int>(0, (n, l) => n + l.length);
    if (total == 0) {
      _manual.clear();
      error = 'اختر أسماء التلاميذ أولًا';
      return;
    }
    for (final batch in mixed
        ? [groups]
        : [
            for (final e in groups.entries) {e.key: e.value}
          ]) {
      final key = mixed ? 'mix' : 'class${batch.keys.first}';
      final remaining = {for (final e in batch.entries) e.key: e.value.length};
      final ordered = <Seat>[];
      var previous = -1;
      while (true) {
        int? next;
        for (final g in batch.keys) {
          if (g != previous &&
              remaining[g]! > 0 &&
              (next == null || remaining[g]! > remaining[next]!)) next = g;
        }
        next ??= remaining.keys.where((g) => remaining[g]! > 0).firstOrNull;
        if (next == null) break;
        final g = next;
        final index = batch[g]![batch[g]!.length - remaining[g]!];
        remaining[g] = remaining[g]! - 1;
        ordered.add((
          grade: g,
          index: index,
          number: ordered.length + 1,
          name: rosters[g][index]['name'] as String
        ));
        previous = g;
      }
      var cursor = 0, index = 0;
      while (cursor < ordered.length) {
        final row = sheets[key]?.elementAtOrNull(index);
        final limit = positive(row?['size'], quota == 0 ? defaultQuota : quota);
        final part =
            ordered.sublist(cursor, math.min(cursor + limit, ordered.length));
        final desks = <Desk>[];
        // The greedy order alternates grades as long as there is a partner.
        // When vacancies are off, keep the remaining pupils together. An odd
        // quota ends with a single named card, never a placeholder.
        for (final person in part) {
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
              (!allow || !mixed || desks.last.first!.grade != person.grade)) {
            desks.last.add(person);
          } else {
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
        pages.add(SeatingPage(
            key,
            index,
            positive(row?['sector'], first + pages.length),
            part.length,
            desks));
        _restoreOrder(pages.last, cursor);
        index++;
        cursor += part.length;
      }
    }
    final active = pages.map(_key).toSet();
    _manual.removeWhere((key, _) => !active.contains(key));
  }
}
