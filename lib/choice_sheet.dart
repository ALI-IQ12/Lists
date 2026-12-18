part of 'main.dart';

Widget choiceField<T>(BuildContext context, String label, List<T> options,
    T? selected, ValueChanged<T> change,
    {List<String>? labels}) {
  final index = options.indexWhere((x) => x == selected);
  return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: 6),
        Semantics(
            button: true,
            label: label,
            child: Builder(
                builder: (context) => InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: options.isEmpty
                        ? null
                        : () async {
                            final result = await showModernChoices<T>(context,
                                searchTitle: 'اختر $label',
                                selected: selected,
                                items: [
                                  for (final (i, v) in options.indexed)
                                    DropdownMenuItem<T>(
                                        value: v,
                                        child: Text(ar(labels?[i] ?? v)))
                                ]);
                            if (context.mounted && result != null)
                              change(result);
                          },
                    child: InputDecorator(
                        decoration: const InputDecoration(
                            suffixIcon:
                                Icon(Icons.keyboard_arrow_down_rounded)),
                        child: Text(
                            index < 0
                                ? 'اختر $label'
                                : ar(labels?[index] ?? options[index]),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis)))))
      ]));
}
