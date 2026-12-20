import 'package:material_ui/material_ui.dart';
import '../models/tutor_types.dart';

class ProficiencyChipBar extends StatelessWidget {
  final ProficiencyLevel current;
  final ValueChanged<ProficiencyLevel> onSelect;
  final Widget? trailing;

  const ProficiencyChipBar({
    super.key,
    required this.current,
    required this.onSelect,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.35),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ProficiencyLevel.values.map((lvl) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(lvl.label),
                      selected: lvl == current,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => onSelect(lvl),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
