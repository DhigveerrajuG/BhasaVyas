import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/offline_phrases.dart';
import '../models/tutor_types.dart';
import '../state/tutor_controller.dart';

class SavedPhrasesScreen extends StatelessWidget {
  const SavedPhrasesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TutorController>();
    final saved = controller.savedPhrases;
    final offlineList =
        kOfflineSurvivalPhrases[controller.language] ?? const <LessonItem>[];

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Phrasebook'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Saved'),
              Tab(text: 'Offline Essentials'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _SavedTab(phrases: saved),
            _OfflineTab(
              language: controller.language,
              items: offlineList,
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedTab extends StatelessWidget {
  final List<SavedPhrase> phrases;

  const _SavedTab({required this.phrases});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TutorController>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (phrases.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.bookmark_border_rounded,
                size: 52,
                color: colorScheme.primary.withValues(alpha: 0.7),
              ),
              const SizedBox(height: 12),
              Text(
                'No saved phrases yet',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Tap the bookmark icon on any phrase in Free Chat, Daily Lessons, or Offline Essentials to save it here.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: phrases.length,
      itemBuilder: (context, index) {
        final phrase = phrases[index];
        final isNormal =
            controller.activeSpeakingId == phrase.id && !controller.isSlowSpeaking;
        final isSlow =
            controller.activeSpeakingId == phrase.id && controller.isSlowSpeaking;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${phrase.language.nativeLabel} • ${phrase.language.displayName}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => controller.removeSavedPhrase(phrase.id),
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                      tooltip: 'Remove',
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  phrase.nativeScript,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  phrase.transliteration,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(phrase.meaning, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 8),
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: () => controller.speakMessage(
                        messageId: phrase.id,
                        text: phrase.nativeScript,
                        slow: false,
                      ),
                      icon: Icon(
                        isNormal ? Icons.stop_rounded : Icons.volume_up_rounded,
                        size: 18,
                      ),
                      label: Text(isNormal ? 'Stop' : 'Listen'),
                    ),
                    TextButton.icon(
                      onPressed: () => controller.speakMessage(
                        messageId: phrase.id,
                        text: phrase.nativeScript,
                        slow: true,
                      ),
                      icon: Icon(
                        isSlow
                            ? Icons.stop_rounded
                            : Icons.slow_motion_video_rounded,
                        size: 18,
                      ),
                      label: Text(isSlow ? 'Stop' : '0.75x Slow'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OfflineTab extends StatelessWidget {
  final TutorLanguage language;
  final List<LessonItem> items;

  const _OfflineTab({required this.language, required this.items});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TutorController>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '${language.displayName} (${language.nativeLabel}) Survival Phrases',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Available anytime offline — no internet or API key required.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        ...items.asMap().entries.map((entry) {
          final id = 'offline_${language.name}_${entry.key}';
          final item = entry.value;
          final isNormal =
              controller.activeSpeakingId == id && !controller.isSlowSpeaking;
          final isSlow =
              controller.activeSpeakingId == id && controller.isSlowSpeaking;
          final isSaved = controller.isPhraseSaved(item.nativeScript);

          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.nativeScript,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => controller.toggleSavedPhrase(
                          nativeScript: item.nativeScript,
                          transliteration: item.transliteration,
                          meaning: item.meaning,
                        ),
                        icon: Icon(
                          isSaved
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          size: 20,
                          color: isSaved
                              ? colorScheme.secondary
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.transliteration,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(item.meaning, style: theme.textTheme.bodyMedium),
                  if (item.usageNote != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.usageNote!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => controller.speakMessage(
                          messageId: id,
                          text: item.nativeScript,
                          slow: false,
                        ),
                        icon: Icon(
                          isNormal
                              ? Icons.stop_rounded
                              : Icons.volume_up_rounded,
                          size: 18,
                        ),
                        label: Text(isNormal ? 'Stop' : 'Listen'),
                      ),
                      TextButton.icon(
                        onPressed: () => controller.speakMessage(
                          messageId: id,
                          text: item.nativeScript,
                          slow: true,
                        ),
                        icon: Icon(
                          isSlow
                              ? Icons.stop_rounded
                              : Icons.slow_motion_video_rounded,
                          size: 18,
                        ),
                        label: Text(isSlow ? 'Stop' : '0.75x Slow'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
