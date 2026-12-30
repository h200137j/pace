import 'package:flutter/material.dart';

/// Steps through [years] (ascending). Hidden when there is only one.
class YearSwitcher extends StatelessWidget {
  const YearSwitcher({
    super.key,
    required this.years,
    required this.selected,
    required this.onChanged,
  });

  final List<int> years;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    if (years.length < 2) return const SizedBox.shrink();
    final index = years.indexOf(selected);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Previous year',
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: index > 0 ? () => onChanged(years[index - 1]) : null,
        ),
        Text(
          '$selected',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        IconButton(
          tooltip: 'Next year',
          icon: const Icon(Icons.chevron_right_rounded),
          onPressed: index < years.length - 1
              ? () => onChanged(years[index + 1])
              : null,
        ),
      ],
    );
  }
}
