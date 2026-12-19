import 'dart:convert';
import 'dart:math' as math;
import 'studio_data.dart';

typedef CellPoint = ({int row, int col});

/// A selection lives on exactly one sheet. Row indices are absolute so that
/// editing the second page never formats the first.
class SheetRange {
  final int top, left, bottom, right;
  SheetRange(CellPoint a, CellPoint b)
      : top = math.min(a.row, b.row),
        bottom = math.max(a.row, b.row),
        left = math.min(a.col, b.col),
        right = math.max(a.col, b.col);
  bool get single => top == bottom && left == right;
  int get count => (bottom - top + 1) * (right - left + 1);
  bool overlaps(Map m) =>
      m['r'] <= bottom &&
      m['r'] + m['rs'] > top &&
      m['x'] <= right &&
      m['x'] + m['span'] > left;
  bool merge(StudioList l) {
    final blocks = [...?l.data['merges'] as List?];
    if (single ||
        left < 1 ||
        right >= l.columns.length ||
        top < 0 ||
        bottom >= l.editableRowCount ||
        blocks.any((m) => overlaps(m))) return false;
    blocks.add({
      'r': top,
      'x': left,
      'span': right - left + 1,
      'rs': bottom - top + 1
    });
    l.data['merges'] = blocks;
    return true;
  }

  void separate(StudioList l) {
    l.data['merges'] = [
      for (final m in l.data['merges'] as List? ?? [])
        if (!overlaps(m)) m
    ];
  }

  void apply(StudioList l, Map<String, dynamic>? format,
      {String scope = 'cell'}) {
    final layout = sheetLayout(l);
    final cells = styleBucket(layout, 'cells');
    void set(Map target, String k) {
      if (format == null) {
        target.remove(k);
      } else {
        target[k] = Map<String, dynamic>.of(format);
      }
    }

    if (scope != 'cell') {
      final byRow = scope == 'row',
          start = byRow ? top : left,
          end = byRow ? bottom : right;
      final values = styleBucket(layout, scope);
      for (int i = start; i <= end; i++) {
        set(values, '$i');
      }
      cells.removeWhere((k, _) {
        final parts = k.toString().split('_');
        if (parts.length != 2) return false;
        final i = int.tryParse(parts[byRow ? 0 : 1]);
        return i != null && i >= start && i <= end;
      });
    } else {
      for (int r = top; r <= bottom; r++) {
        for (int c = left; c <= right; c++) {
          set(cells, '${r}_$c');
        }
      }
    }
  }
}

Map sheetLayout(StudioList list) => list.data['layout'] ??= <String, dynamic>{};
Map styleBucket(Map layout, String key) => layout[key] ??= <String, dynamic>{};

/// Preserve the total size when dragging a shared divider.
List<double> resizePair(List<double> widths, int boundary, double change,
    {double minimum = 5}) {
  final out = List<double>.of(widths);
  if (!change.isFinite || boundary < 1 || boundary >= out.length) return out;
  final a = out[boundary - 1], b = out[boundary];
  final limit = math.min(minimum, math.min(a, b));
  final delta = change.clamp(limit - a, b - limit);
  out[boundary - 1] = a + delta;
  out[boundary] = b - delta;
  return out;
}

List<double> resizeOne(List<double> values, int index, double value) {
  final total = values.fold<double>(0, (a, b) => a + b);
  if (!value.isFinite ||
      values.length < 2 ||
      index < 0 ||
      index >= values.length ||
      values[index] >= total) return values;
  final width = value.clamp(math.min(total * .1, 3.0), total * .85).toDouble();
  final scale = (total - width) / (total - values[index]);
  return [for (final (i, w) in values.indexed) i == index ? width : w * scale];
}

void setWidths(StudioList list, List<double> widths) {
  if (widths.length != list.columns.length ||
      widths.any((n) => !n.isFinite || n <= 0)) return;
  final originals = styleBucket(list.data, 'originalWidths');
  for (final f in list.columns) {
    originals.putIfAbsent(f['key'], () => f['width']);
  }
  final fields = list.columns.map((f) => Map<String, dynamic>.of(f)).toList();
  for (final (i, w) in widths.indexed) {
    fields[i]['width'] = w;
  }
  list.replaceColumns(fields);
}

void setHeights(StudioList l, int start, List<double> heights) {
  if (heights.isEmpty || heights.any((n) => !n.isFinite || n <= 0)) return;
  final mean = heights.fold<double>(0, (a, b) => a + b) / heights.length;
  if (mean <= 0) return;
  final sizes = styleBucket(l.data, 'heights');
  for (final (i, h) in heights.indexed) {
    sizes['${i + start}'] = h / mean;
  }
}

/// Prepare a transient version for the print centre. Never store ink-saving
/// options or changes to the batch order in the original sheet.
StudioList forOutput(StudioList l, String mode, int copies) {
  final data = <String, dynamic>{...l.data, 'printCopies': copies};
  if (mode != 'color') {
    final mono = mode == 'mono';
    final layout = <String, dynamic>{...?l.data['layout'] as Map?};
    for (final k in ['cells', 'row', 'col', 'headers', 'items']) {
      final bucket = layout[k] as Map?;
      if (bucket != null) {
        layout[k] = {
          for (final e in bucket.entries)
            e.key: ({...e.value as Map}
              ..remove('bg')
              ..remove('fg'))
        };
      }
    }
    layout
      ..remove('innerColor')
      ..remove('outerColor')
      ..remove('schoolColor')
      ..remove('head')
      ..['headMode'] = 'plain';
    data['layout'] = layout;
    data['paperStyle'] = '';
    data['inkMode'] = mode;
    data['paperAppearance'] = <String, dynamic>{
      ...?l.data['paperAppearance'] as Map?,
      'show-ornaments': 'off',
      'backgroundColor': 'FFFFFF',
      'textColor': '101010',
      'headingColor': mono ? '222222' : '254A4B',
      'rowColor': mono ? 'FFFFFF' : 'F3F8F6',
      'borderColor': mono ? '222222' : '859895',
      if (!mono) 'lineWidth': '.55',
    };
  }
  return StudioList(data);
}

void resetMeasures(StudioList l) {
  final source = StudioList({...l.data}..remove('customColumns'));
  final defaults = {for (final c in source.columns) c['key']: c['width']};
  final original = l.data['originalWidths'] as Map? ?? {};
  final fields = [
    for (final c in l.columns)
      <String, dynamic>{
        ...c,
        'width': defaults[c['key']] ?? original[c['key']] ?? c['width']
      }
  ];
  l.replaceColumns(fields);
  l.data.remove('heights');
}

StudioList editorCopy(StudioList list) =>
    StudioList(jsonDecode(jsonEncode(list.data)));
