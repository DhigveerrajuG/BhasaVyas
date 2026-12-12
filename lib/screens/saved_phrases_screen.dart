import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/motion.dart';
import '../data/offline_phrases.dart';
import '../models/tutor_types.dart';
import '../state/tutor_controller.dart';

class SavedPhrasesScreen extends StatelessWidget {
  final bool embedded;

  const SavedPhrasesScreen({super.key, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TutorController>();
    final saved = controller.savedPhrases;
    final offlineList =
        kOfflineSurvivalPhrases[controller.language] ?? const <LessonItem>[];

    const tabs = TabBar(
      tabs: [
        Tab(text: 'Review'),
        Tab(text: 'Saved'),
        Tab(text: 'Offline'),
      ],
    );

    final body = TabBarView(
      children: [
        _FlashcardReviewTab(
          saved: saved,
          offlineFallback: offlineList,
        ),
        _SavedTab(phrases: saved),
        _OfflineTab(
          language: controller.language,
          items: offlineList,
        ),
      ],
    );

    if (embedded) {
      return DefaultTabController(
        length: 3,
        child: Column(
          children: [
            tabs,
            Expanded(child: body),
          ],
        ),
      );
    }

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Phrasebook'),
          bottom: tabs,
        ),
        body: body,
      ),
    );
  }
}

class _FlashcardReviewTab extends StatefulWidget {
  final List<SavedPhrase> saved;
  final List<LessonItem> offlineFallback;

  const _FlashcardReviewTab({
    required this.saved,
    required this.offlineFallback,
  });

  @override
  State<_FlashcardReviewTab> createState() => _FlashcardReviewTabState();
}

class _FlashcardReviewTabState extends State<_FlashcardReviewTab> {
  int _index = 0;
  bool _revealed = false;

  void _handleReview(
    TutorController controller,
    SavedPhrase? savedPhrase,
    bool remembered,
    int total,
  ) {
    HapticFeedback.lightImpact();
    if (savedPhrase != null) {
      controller.reviewSavedPhrase(id: savedPhrase.id, remembered: remembered);
    }
    setState(() {
      _revealed = false;
      _index = (_index + 1) % total;
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TutorController>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final dueSaved = controller.dueReviewPhrases;
    final activeSaved = dueSaved.isNotEmpty ? dueSaved : widget.saved;
    final usingSaved = activeSaved.isNotEmpty;

    final cards = usingSaved
        ? activeSaved
            .map(
              (s) => LessonItem(
                nativeScript: s.nativeScript,
                transliteration: s.transliteration,
                meaning: s.meaning,
              ),
            )
            .toList()
        : widget.offlineFallback;

    if (cards.isEmpty) {
      return const Center(child: Text('No phrases available to review.'));
    }

    final safeIndex = _index % cards.length;
    final card = cards[safeIndex];
    final currentSaved = usingSaved ? activeSaved[safeIndex] : null;
    final cardId = 'flashcard_${safeIndex}_${card.nativeScript.hashCode}';

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                dueSaved.isNotEmpty
                    ? 'Due Today (${dueSaved.length})'
                    : (usingSaved
                        ? 'All Caught Up • Reviewing Saved'
                        : 'Offline Starter Flashcards'),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${safeIndex + 1} / ${cards.length}',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Dismissible(
              key: ValueKey('swipe_${safeIndex}_${card.nativeScript.hashCode}'),
              direction: DismissDirection.horizontal,
              background: Container(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(left: 24),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.check_circle_rounded,
                    color: Colors.green, size: 32),
              ),
              secondaryBackground: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 24),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.replay_rounded,
                    color: Colors.orange, size: 32),
              ),
              onDismissed: (dir) => _handleReview(
                controller,
                currentSaved,
                dir == DismissDirection.startToEnd,
                cards.length,
              ),
              child: GestureDetector(
                onTap: () => setState(() => _revealed = !_revealed),
                child: AnimatedSwitcher(
                  duration: MotionSpec.duration(context),
                  child: Card(
                    key: ValueKey('${safeIndex}_$_revealed'),
                    elevation: 1,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            card.nativeScript,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              height: 1.45,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          if (_revealed) ...[
                            Text(
                              card.transliteration,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              card.meaning,
                              style: theme.textTheme.bodyLarge,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 18),
                            Wrap(
                              spacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => controller.speakMessage(
                                    messageId: cardId,
                                    text: card.nativeScript,
                                    slow: false,
                                  ),
                                  icon: const Icon(Icons.volume_up_rounded,
                                      size: 18),
                                  label: const Text('Listen'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => controller.speakMessage(
                                    messageId: cardId,
                                    text: card.nativeScript,
                                    slow: true,
                                  ),
                                  icon: const Icon(
                                      Icons.slow_motion_video_rounded,
                                      size: 18),
                                  label: const Text('0.75x'),
                                ),
                              ],
                            ),
                          ] else
                            Text(
                              'Tap card to reveal • Swipe right if remembered',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _handleReview(
                    controller,
                    currentSaved,
                    false,
                    cards.length,
                  ),
                  child: const Text('Practice Again'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => _handleReview(
                    controller,
                    currentSaved,
                    true,
                    cards.length,
                  ),
                  child: const Text('Got It →'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SavedTab extends StatefulWidget {
  final List<SavedPhrase> phrases;

  const _SavedTab({required this.phrases});

  @override
  State<_SavedTab> createState() => _SavedTabState();
}

class _SavedTabState extends State<_SavedTab> {
  TutorLanguage? _filterLanguage;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TutorController>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (widget.phrases.isEmpty) {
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
                'Tap the bookmark icon on any phrase in Tutor, Daily Lessons, or Offline Essentials to save it here.',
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

    final filtered = _filterLanguage == null
        ? widget.phrases
        : widget.phrases.where((p) => p.language == _filterLanguage).toList();

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: const Text('All'),
                  selected: _filterLanguage == null,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => setState(() => _filterLanguage = null),
                ),
              ),
              ...TutorLanguage.values.map((lang) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(lang.nativeLabel),
                    selected: _filterLanguage == lang,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => setState(() => _filterLanguage = lang),
                  ),
                );
              }),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final phrase = filtered[index];
              final isNormal = controller.activeSpeakingId == phrase.id &&
                  !controller.isSlowSpeaking;
              final isSlow = controller.activeSpeakingId == phrase.id &&
                  controller.isSlowSpeaking;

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
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(
                                  text:
                                      '${phrase.nativeScript}\n${phrase.transliteration}\n${phrase.meaning}',
                                ),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Copied phrase to clipboard'),
                                  duration: Duration(seconds: 1),
                                ),
                              );
                            },
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            tooltip: 'Copy',
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () =>
                                controller.removeSavedPhrase(phrase.id),
                            icon: const Icon(Icons.delete_outline_rounded,
                                size: 20),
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
                              isNormal
                                  ? Icons.stop_rounded
                                  : Icons.volume_up_rounded,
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
          ),
        ),
      ],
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
