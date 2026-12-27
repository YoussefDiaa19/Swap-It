import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';

/// Single-select chip group used for Category and Condition.
class ChoiceChipsField extends StatelessWidget {
  final List<String> options;
  final String? selected;
  final ValueChanged<String> onSelected;

  const ChoiceChipsField({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          ChoiceChip(
            label: Text(option),
            selected: option == selected,
            showCheckmark: false,
            onSelected: (_) => onSelected(option),
            backgroundColor: c.fill,
            selectedColor: c.ink,
            labelStyle: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: option == selected ? c.onInk : c.inkSoft,
            ),
            side: BorderSide(
              color: option == selected ? c.ink : c.border,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
      ],
    );
  }
}
