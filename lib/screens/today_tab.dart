import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/motion.dart';
import '../state/tutor_controller.dart';
import '../widgets/scale_tap.dart';
import 'settings_screen.dart';

class TodayTab extends StatelessWidget {
  final ValueChanged<int> onNavigateTab;

  const TodayTab({super.key, required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TutorController>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final avgScore = controller.averagePronunciationScore;
    final week = controller.last7DaysActivity;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Namaskara!',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Today in ${controller.language.displayName}',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.local_fire_department_rounded,
                    size: 18,
                    color: colorScheme.secondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${controller.streakCount}d streak',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSecondaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Last 7 Days (${week.where((e) => e).length}/7)',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                TweenAnimationBuilder<double>(
                  tween: Tween(
                    begin: 0,
                    end: week.where((e) => e).length / 7.0,
                  ),
                  duration: MotionSpec.duration(
                    context,
                    const Duration(milliseconds: 450),
                  ),
                  curve: Curves.easeOutCubic,
                  builder: (context, val, _) => ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: val,
                      minHeight: 6,
                      backgroundColor: colorScheme.surfaceContainerHighest,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(7, (i) {
                    final active = week[i];
                    final day = DateTime.now().subtract(Duration(days: 6 - i));
                    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                    final dayLabel = labels[day.weekday - 1];
                    return Column(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: active
                                ? colorScheme.primary
                                : colorScheme.surfaceContainerHighest,
                          ),
                          child: Icon(
                            active ? Icons.check_rounded : Icons.circle_outlined,
                            size: 16,
                            color: active
                                ? colorScheme.onPrimary
                                : colorScheme.onSurfaceVariant
                                    .withValues(alpha: 0.4),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(dayLabel, style: theme.textTheme.labelSmall),
                      ],
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        _RecommendedNextCard(
          controller: controller,
          onNavigateTab: onNavigateTab,
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.bookmarks_rounded,
                label: 'Saved',
                value: '${controller.savedPhrases.length}',
                onTap: () => onNavigateTab(3),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                icon: Icons.theater_comedy_rounded,
                label: 'Roleplays',
                value: '${controller.activeRoleplaysCount}',
                onTap: () => onNavigateTab(2),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                icon: Icons.graphic_eq_rounded,
                label: 'Avg Score',
                value: avgScore == null ? '--' : avgScore.toStringAsFixed(1),
                onTap: () => onNavigateTab(1),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Quick Jump',
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => onNavigateTab(1),
                icon: const Icon(Icons.translate_rounded, size: 18),
                label: const Text('Translate & Chat'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => onNavigateTab(3),
                icon: const Icon(Icons.offline_bolt_rounded, size: 18),
                label: const Text('Offline Phrases'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RecommendedNextCard extends StatelessWidget {
  final TutorController controller;
  final ValueChanged<int> onNavigateTab;

  const _RecommendedNextCard({
    required this.controller,
    required this.onNavigateTab,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    late final String badge;
    late final String title;
    late final String subtitle;
    late final String cta;
    late final VoidCallback action;

    if (!controller.hasApiKey) {
      badge = 'SETUP OR OFFLINE';
      title = 'Connect Gemini or Practice Offline';
      subtitle =
          'Add your Gemini API key for AI voice tutoring, or browse built-in survival phrases.';
      cta = 'Open Settings';
      action = () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const SettingsScreen()),
        );
      };
    } else if (!controller.isTodayLessonCompleted) {
      badge = 'RECOMMENDED NEXT';
      title = 'Today’s 5-Min ${controller.language.displayName} Lesson';
      subtitle = '5 words, 2 phrases, and a quick speaking quiz.';
      cta = 'Start Lesson';
      action = () => onNavigateTab(2);
    } else if (controller.dueReviewPhrases.isNotEmpty) {
      final dueCount = controller.dueReviewPhrases.length;
      badge = 'ADAPTIVE REVIEW';
      title = '$dueCount ${dueCount == 1 ? "Phrase" : "Phrases"} Due for Review';
      subtitle = 'Quick spaced-repetition flashcards to lock them in.';
      cta = 'Review Now';
      action = () => onNavigateTab(3);
    } else if (controller.savedPhrases.isNotEmpty) {
      badge = 'REVIEW';
      title = 'Review ${controller.savedPhrases.length} Saved Phrases';
      subtitle = 'Test your memory with Flashcard Review in Phrasebook.';
      cta = 'Open Flashcards';
      action = () => onNavigateTab(3);
    } else {
      badge = 'PRACTICE';
      title = 'Try a Real-Life Roleplay';
      subtitle = 'Practice everyday conversations with a local character.';
      cta = 'Browse Roleplays';
      action = () => onNavigateTab(2);
    }

    return Card(
      color: colorScheme.primaryContainer.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              badge,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: action,
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: Text(cta),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return ScaleTap(
      haptic: true,
      onTap: onTap,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          child: Column(
            children: [
              Icon(icon, size: 20, color: colorScheme.primary),
              const SizedBox(height: 6),
              Text(
                value,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
