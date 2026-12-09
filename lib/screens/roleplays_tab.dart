import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/roleplay_scenarios.dart';
import '../state/tutor_controller.dart';
import 'roleplay_chat_screen.dart';

class RoleplaysTab extends StatelessWidget {
  const RoleplaysTab({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TutorController>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Karnataka Everyday Roleplays',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Tap any scenario to practice speaking ${controller.language.displayName} with a local character.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        ...kKarnatakaRoleplays.map((scenario) {
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
              leading: CircleAvatar(
                radius: 24,
                backgroundColor: colorScheme.primaryContainer,
                child: Icon(scenario.icon, color: colorScheme.primary),
              ),
              title: Text(
                scenario.title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(scenario.subtitle),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                controller.startRoleplayIfNeeded(scenario);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => RoleplayChatScreen(scenario: scenario),
                  ),
                );
              },
            ),
          );
        }),
      ],
    );
  }
}
