part of 'approved_studio.dart';

Future<T?> _showStudioDialog<T>(BuildContext context, WidgetBuilder builder) =>
    showDialog<T>(
      context: context,
      barrierColor: _dark.withValues(alpha: .56),
      builder: (_) =>
          Theme(data: _approvedTheme, child: Builder(builder: builder)),
    );

class _StudioDialog extends StatelessWidget {
  const _StudioDialog(
      {required this.title, required this.content, this.actions = const []});

  final Widget title, content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final phone = MediaQuery.sizeOf(context).width <= 780;
    return Dialog(
      alignment: phone ? Alignment.bottomCenter : Alignment.center,
      insetPadding:
          phone ? const EdgeInsets.only(top: 12) : const EdgeInsets.all(20),
      constraints: BoxConstraints(
          maxWidth: phone ? double.infinity : 520,
          maxHeight: MediaQuery.sizeOf(context).height * .92),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
          borderRadius: phone
              ? const BorderRadius.vertical(top: Radius.circular(20))
              : BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ColoredBox(
                color: Colors.white,
                child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(13, 6, 4, 6),
                    child: Row(children: [
                      Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                              color: const Color(0xffffebdc),
                              borderRadius: BorderRadius.circular(11)),
                          child: const Icon(Icons.tune_rounded,
                              color: Color(0xff88411d), size: 21)),
                      const SizedBox(width: 9),
                      Expanded(
                          child: DefaultTextStyle.merge(
                              style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontWeight: FontWeight.w800,
                                  color: _ink,
                                  fontSize: 16,
                                  height: 1.5),
                              child: title)),
                      IconButton(
                          tooltip: 'إغلاق النافذة',
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close, color: _ink, size: 20)),
                    ]))),
            const Divider(height: 1, thickness: 1, color: _line),
            Flexible(
                child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(13, 13, 13, 13),
                    child: DefaultTextStyle.merge(
                        style: const TextStyle(
                            fontFamily: 'Cairo',
                            color: _ink,
                            fontSize: 13,
                            height: 1.55),
                        child: content))),
            if (actions.isNotEmpty) ...[
              const Divider(height: 1, thickness: 1, color: _line),
              ColoredBox(
                  color: Colors.white,
                  child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 8),
                      child: OverflowBar(
                          spacing: 5,
                          overflowSpacing: 3,
                          alignment: MainAxisAlignment.end,
                          children: actions))),
            ],
          ]),
    );
  }
}

class _StudioDropdown<T> extends StatefulWidget {
  const _StudioDropdown(
      {super.key,
      this.initialValue,
      required this.decoration,
      required this.items,
      required this.onChanged});

  final T? initialValue;
  final InputDecoration decoration;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;

  @override
  State<_StudioDropdown<T>> createState() => _StudioDropdownState<T>();
}

class _StudioDropdownState<T> extends State<_StudioDropdown<T>> {
  late T? value = widget.initialValue;

  @override
  void didUpdateWidget(covariant _StudioDropdown<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue)
      value = widget.initialValue;
  }

  bool get enabled => widget.onChanged != null && widget.items.isNotEmpty;

  bool expanded = false;
  Future<void> open() async {
    setState(() => expanded = true);
    final result = await showModernChoices<T>(context,
        items: widget.items, selected: value, dark: dark);
    if (!mounted) return;
    setState(() => expanded = false);
    if (result == null) return;
    setState(() => value = result);
    widget.onChanged?.call(result);
  }

  bool get dark =>
      context.findAncestorStateOfType<_ApprovedStudioState>()?.night ?? false;
  @override
  Widget build(BuildContext context) {
    final active = widget.items.where((e) => e.value == value).firstOrNull;
    final ink = dark ? Colors.white : _ink;
    final focus = dark ? const Color(0xff77e3c6) : _green;
    final shape = OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
            color: expanded
                ? focus
                : dark
                    ? const Color(0xff395059)
                    : _line));
    return Semantics(
        button: true,
        label: widget.decoration.labelText,
        child: InkWell(
            onTap: enabled ? open : null,
            borderRadius: BorderRadius.circular(14),
            child: InputDecorator(
                decoration: widget.decoration.copyWith(
                    enabled: enabled,
                    filled: true,
                    fillColor: dark ? const Color(0xff192f39) : Colors.white,
                    floatingLabelStyle: TextStyle(
                        color: expanded
                            ? focus
                            : dark
                                ? Colors.white70
                                : _muted,
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w700),
                    enabledBorder: shape,
                    border: shape,
                    floatingLabelBehavior: FloatingLabelBehavior.always),
                child: Row(children: [
                  Expanded(
                      child: DefaultTextStyle(
                          style: TextStyle(
                              color: enabled ? ink : _muted,
                              fontSize: 13,
                              fontFamily: 'Cairo',
                              fontWeight: FontWeight.w700),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          child: active?.child ?? const Text('اختر'))),
                  const SizedBox(width: 4),
                  Icon(expanded ? Icons.expand_less : Icons.expand_more,
                      color: enabled ? focus : _muted, size: 19)
                ]))));
  }
}

// Keep forms centered, with the available height reduced by the keyboard.
Future<T?> _floatingPanel<T>(BuildContext context, WidgetBuilder content) =>
    _showStudioDialog<T>(
        context,
        (dialog) => Dialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            clipBehavior: Clip.antiAlias,
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
            constraints: const BoxConstraints(maxWidth: 620),
            child: MediaQuery.removeViewInsets(
                context: dialog,
                removeBottom: true,
                child: Builder(builder: content))));
