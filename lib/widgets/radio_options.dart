import 'package:material_ui/material_ui.dart';

/// One choice among [values], as a column of radio buttons.
class RadioOptions<T extends Object> extends StatelessWidget {
  const RadioOptions({
    super.key,
    required this.values,
    required this.selected,
    required this.onChanged,
    required this.title,
    this.subtitle,
    this.dense = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 12),
  });

  final List<T> values;
  final T selected;
  final ValueChanged<T> onChanged;
  final String Function(T value) title;
  final String Function(T value)? subtitle;
  final bool dense;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => RadioGroup<T>(
    groupValue: selected,
    onChanged: (v) => onChanged(v!),
    child: Column(
      children: [
        for (final v in values)
          RadioListTile<T>(
            value: v,
            dense: dense,
            contentPadding: padding,
            title: Text(title(v)),
            subtitle: subtitle == null
                ? null
                : Text(subtitle!(v), maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
      ],
    ),
  );
}
