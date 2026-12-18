import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'model.dart' show ar;

/// A field-anchored, searchable RTL menu. Refit when the keyboard appears
/// or the device rotates. Reuse the actual option widgets (including icons).
Future<T?> showModernChoices<T>(
  BuildContext field, {
  required List<DropdownMenuItem<T>> items,
  required T? selected,
  String? searchTitle,
  bool dark = false,
}) {
  final box = field.findRenderObject()! as RenderBox;
  final initial = box.localToGlobal(Offset.zero) & box.size;
  final search = searchTitle != null || items.length > 12;
  final color = dark ? const Color(0xff192f39) : Colors.white;
  final ink = dark ? Colors.white : const Color(0xff172f33);
  final accent = dark ? const Color(0xff77e3c6) : const Color(0xff087766);
  final tint = dark ? const Color(0xff244e49) : const Color(0xffe5f4ee);
  final border = dark ? const Color(0xff395059) : const Color(0xffdde5e2);
  var query = '';
  FocusScope.of(field).unfocus();
  return showGeneralDialog<T>(
      context: field,
      barrierDismissible: true,
      barrierLabel: 'إغلاق القائمة',
      barrierColor: const Color(0x18143940),
      transitionDuration: const Duration(milliseconds: 145),
      pageBuilder: (ctx, _, __) => Directionality(
          textDirection: TextDirection.rtl,
          child: StatefulBuilder(builder: (ctx, refresh) {
            final media = MediaQuery.of(ctx), size = media.size;
            final anchor = box.attached && box.hasSize
                ? box.localToGlobal(Offset.zero) & box.size
                : initial;
            final minY = media.padding.top + 8,
                maxY = size.height -
                    math.max(media.viewInsets.bottom, media.padding.bottom) -
                    8;
            final below = maxY - anchor.bottom - 5,
                above = anchor.top - minY - 5;
            final minX = media.padding.left + 10;
            final maxX = size.width - media.padding.right - 10;
            final width = math.min(
                math.max(285.0, anchor.width), math.max(1.0, maxX - minX));
            final left = (anchor.center.dx > size.width / 2
                    ? anchor.right - width
                    : anchor.left)
                .clamp(minX, math.max(minX, maxX - width));
            final need =
                math.min(315.0, items.length * 49.0 + 12 + (search ? 64 : 0));
            final down = below >= need || below >= above;
            final free = math.max(1.0, maxY - minY);
            final floating = math.max(above, below) < math.min(need, 185.0) ||
                anchor.top >= maxY ||
                anchor.bottom <= minY;
            final height = math.max(
                1.0,
                math.min(floating ? free : (down ? below : above),
                    math.min(free, search ? 385.0 : 315.0)));
            final visible = items
                .where((e) =>
                    query.isEmpty ||
                    e.child is! Text ||
                    ar((e.child as Text).data)
                        .toLowerCase()
                        .contains(ar(query).toLowerCase()))
                .toList();
            final content = Material(
                color: color,
                surfaceTintColor: Colors.transparent,
                shadowColor: const Color(0x55102c39),
                elevation: 13,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: border)),
                child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: height),
                    child: ListView(
                        shrinkWrap: true,
                        primary: false,
                        padding: const EdgeInsets.all(6),
                        children: [
                          if (search)
                            Padding(
                                padding: const EdgeInsets.fromLTRB(3, 6, 3, 6),
                                child: TextField(
                                    style: TextStyle(color: ink, fontSize: 14),
                                    decoration: InputDecoration(
                                        labelText: searchTitle ?? 'بحث',
                                        labelStyle: TextStyle(color: accent),
                                        prefixIcon: Icon(Icons.search,
                                            color: accent, size: 19),
                                        filled: true,
                                        fillColor: color,
                                        isDense: true,
                                        border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(12))),
                                    onChanged: (v) =>
                                        refresh(() => query = v.trim()))),
                          if (visible.isEmpty)
                            Padding(
                                padding: const EdgeInsets.all(12),
                                child: Text('لا توجد خيارات مطابقة',
                                    style: TextStyle(color: ink))),
                          for (final item in visible)
                            Semantics(
                                key: item.key,
                                button: true,
                                selected: item.value == selected,
                                child: Ink(
                                    decoration: BoxDecoration(
                                        color: item.value == selected
                                            ? tint
                                            : null,
                                        borderRadius:
                                            BorderRadius.circular(11)),
                                    child: InkWell(
                                        borderRadius: BorderRadius.circular(11),
                                        onTap: !item.enabled
                                            ? null
                                            : () {
                                                item.onTap?.call();
                                                Navigator.pop(ctx, item.value);
                                              },
                                        child: Container(
                                            constraints: const BoxConstraints(
                                                minHeight: 48),
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 7),
                                            child: Row(children: [
                                              Expanded(
                                                  child: DefaultTextStyle(
                                                      style: TextStyle(
                                                          fontFamily: 'Cairo',
                                                          fontSize: 13,
                                                          height: 1.5,
                                                          color: !item.enabled
                                                              ? ink.withValues(
                                                                  alpha: .45)
                                                              : item.value ==
                                                                      selected
                                                                  ? accent
                                                                  : ink,
                                                          fontWeight: item
                                                                      .value ==
                                                                  selected
                                                              ? FontWeight.w800
                                                              : FontWeight
                                                                  .w600),
                                                      child: item.child)),
                                              if (item.value == selected) ...[
                                                const SizedBox(width: 5),
                                                Icon(Icons.check_circle_rounded,
                                                    color: accent, size: 19)
                                              ]
                                            ])))))
                        ])));
            return Stack(children: [
              Positioned(
                  left: left.toDouble(),
                  width: width,
                  top: floating
                      ? minY
                      : down
                          ? anchor.bottom + 5
                          : null,
                  bottom:
                      floating || down ? null : size.height - anchor.top + 5,
                  child: content)
            ]);
          })));
}
