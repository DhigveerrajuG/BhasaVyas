import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/roleplay_scenarios.dart';
import '../state/tutor_controller.dart';
import '../widgets/proficiency_chip_bar.dart';
import 'roleplay_chat_screen.dart';

class RoleplaysTab extends StatefulWidget {
  const RoleplaysTab({super.key});

  @override
  State<RoleplaysTab> createState() => _RoleplaysTabState();
}

class _RoleplaysTabState extends State<RoleplaysTab> {
  String _selectedCategory = 'All';

  static const _categories = ['All', 'Commute', 'Home', 'Food', 'Market', 'Work'];

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TutorController>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final allScenarios = getRoleplaysForLanguage(controller.language);
    final filtered = _selectedCategory == 'All'
        ? allScenarios
        : allScenarios
            .where((s) => s.category == _selectedCategory)
            .toList();

    return Column(
      children: [
        ProficiencyChipBar(
          current: controller.level,
          onSelect: controller.setProficiencyLevel,
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Everyday Roleplays',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Tap any scenario to practice speaking ${controller.language.displayName} (${controller.language.nativeLabel}) with a local character.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _categories.map((cat) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(cat),
                        selected: _selectedCategory == cat,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) =>
                            setState(() => _selectedCategory = cat),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12),
              ...filtered.map((scenario) {
                final hasHistory = controller.hasRoleplayHistory(scenario.id);
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      controller.startRoleplayIfNeeded(scenario);
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              RoleplayChatScreen(scenario: scenario),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 25,
                            backgroundColor:
                                scenario.accentColor.withValues(alpha: 0.14),
                            child: Icon(
                              scenario.icon,
                              color: scenario.accentColor,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: scenario.accentColor
                                            .withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        scenario.category,
                                        style:
                                            theme.textTheme.labelSmall?.copyWith(
                                          color: scenario.accentColor,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    if (hasHistory) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: colorScheme.primaryContainer,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          'Resume',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: colorScheme.primary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  scenario.title,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  scenario.subtitle,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.chevron_right_rounded),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}
