import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../core/motion.dart';
import '../models/tutor_types.dart';
import '../state/tutor_controller.dart';
import '../widgets/proficiency_chip_bar.dart';
import '../widgets/state_view.dart';
import 'settings_screen.dart';

class DailyLessonTab extends StatefulWidget {
  const DailyLessonTab({super.key});

  @override
  State<DailyLessonTab> createState() => _DailyLessonTabState();
}

class _DailyLessonTabState extends State<DailyLessonTab> {
  String? _quizTranscript;
  PronunciationFeedback? _quizFeedback;
  bool _isEvaluatingQuiz = false;
  final Set<String> _practicedIds = {};

  void _markPracticed(String id) {
    if (_practicedIds.contains(id)) return;
    setState(() => _practicedIds.add(id));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final controller = context.read<TutorController>();
      if (controller.hasApiKey && controller.dailyLesson == null) {
        controller.fetchDailyLesson();
      }
    });
  }

  Future<void> _submitQuizAttempt(
    TutorController controller,
    LessonItem target,
    String spoken,
  ) async {
    if (spoken.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No speech detected. Tap to speak clearly.'),
          ),
        );
      }
      return;
    }

    setState(() {
      _quizTranscript = spoken;
      _isEvaluatingQuiz = true;
      _quizFeedback = null;
    });

    try {
      final fb = await controller.evaluateSpeakingQuiz(
        target: target,
        spokenText: spoken,
      );
      if (mounted) {
        HapticFeedback.mediumImpact();
        setState(() => _quizFeedback = fb);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _isEvaluatingQuiz = false);
    }
  }

  Future<void> _toggleQuizMic(
    TutorController controller,
    LessonItem target,
  ) async {
    if (!controller.isListening) {
      final started = await controller.startListening(
        onAutoComplete: (spoken) => _submitQuizAttempt(controller, target, spoken),
      );
      if (!started && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Microphone permission is required for the speaking quiz.'),
            action: SnackBarAction(label: 'Settings', onPressed: openAppSettings),
          ),
        );
      }
    } else {
      final spoken = await controller.stopListening();
      await _submitQuizAttempt(controller, target, spoken);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TutorController>();
    final lesson = controller.dailyLesson;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (!controller.hasApiKey) {
      return StateView(
        icon: Icons.auto_stories_rounded,
        title: 'Daily 5-Minute ${controller.language.displayName} Lesson',
        message:
            'Add your Gemini API key in Settings to generate today’s bite-sized lesson and speaking quiz.',
        actionLabel: 'Open Settings',
        onAction: () {
          Navigator.of(context).push(
            MotionSpec.slideFadeRoute(const SettingsScreen()),
          );
        },
      );
    }

    if (controller.isLoadingLesson) {
      return const _LessonSkeletonView();
    }

    if (lesson == null) {
      return StateView(
        icon: controller.lessonError != null
            ? Icons.cloud_off_rounded
            : Icons.auto_stories_rounded,
        iconColor:
            controller.lessonError != null ? colorScheme.error : colorScheme.primary,
        title: controller.lessonError != null
            ? 'Could not load lesson'
            : 'Ready for today’s lesson',
        message:
            controller.lessonError ?? 'Tap below to generate today’s 5-minute lesson.',
        actionLabel: 'Generate Lesson',
        onAction: () => controller.fetchDailyLesson(forceRefresh: true),
      );
    }

    return Column(
      children: [
        ProficiencyChipBar(
          current: controller.level,
          onSelect: (lvl) async {
            await controller.setProficiencyLevel(lvl);
            if (controller.hasApiKey && controller.dailyLesson == null) {
              controller.fetchDailyLesson();
            }
          },
          trailing: IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => controller.fetchDailyLesson(forceRefresh: true),
            icon: const Icon(Icons.refresh_rounded, size: 20),
            tooltip: 'New Lesson',
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => controller.fetchDailyLesson(forceRefresh: true),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'TODAY’S 5-MIN LESSON',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            lesson.topicTitle,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (controller.isTodayLessonCompleted) ...[
                      TweenAnimationBuilder<double>(
                        tween: Tween(
                          begin: MotionSpec.reduceMotion(context) ? 1.0 : 0.8,
                          end: 1.0,
                        ),
                        duration: MotionSpec.duration(
                          context,
                          const Duration(milliseconds: 360),
                        ),
                        curve: Curves.easeOutBack,
                        builder: (context, scale, child) => Transform.scale(
                          scale: scale,
                          child: child,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                size: 16,
                                color: theme.brightness == Brightness.dark
                                    ? Colors.green.shade300
                                    : Colors.green.shade800,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                controller.todayBestQuizScore != null
                                    ? 'Done (${controller.todayBestQuizScore}/10)'
                                    : 'Completed',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.brightness == Brightness.dark
                                      ? Colors.green.shade300
                                      : Colors.green.shade800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.local_fire_department_rounded,
                            size: 16,
                            color: colorScheme.secondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${controller.streakCount}d',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSecondaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Builder(
                  builder: (context) {
                    final totalItems =
                        lesson.vocabulary.length + lesson.phrases.length;
                    final doneCount = _practicedIds.length.clamp(0, totalItems);
                    final ratio = totalItems == 0 ? 0.0 : doneCount / totalItems;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Lesson Progress',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              '$doneCount / $totalItems listened',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.0, end: ratio),
                          duration: MotionSpec.duration(context),
                          curve: Curves.easeOutCubic,
                          builder: (context, val, _) => ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: val,
                              minHeight: 6,
                              backgroundColor:
                                  colorScheme.surfaceContainerHighest,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
          Text(
            '5 Essential Words',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          ...lesson.vocabulary.asMap().entries.map(
                (entry) {
                  final id = 'vocab_${entry.key}';
                  return _LessonItemCard(
                    id: id,
                    item: entry.value,
                    practiced: _practicedIds.contains(id),
                    onPracticed: () => _markPracticed(id),
                  );
                },
              ),
          const SizedBox(height: 18),
          Text(
            '2 Common Phrases',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          ...lesson.phrases.asMap().entries.map(
                (entry) {
                  final id = 'phrase_${entry.key}';
                  return _LessonItemCard(
                    id: id,
                    item: entry.value,
                    practiced: _practicedIds.contains(id),
                    onPracticed: () => _markPracticed(id),
                  );
                },
              ),
          const SizedBox(height: 18),
          Card(
            color: colorScheme.primaryContainer.withValues(alpha: 0.35),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.record_voice_over_rounded,
                          color: colorScheme.primary),
                      const SizedBox(width: 8),
                      Text(
                        'Quick Speaking Quiz',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text('Listen and repeat this phrase out loud:'),
                  const SizedBox(height: 10),
                  _LessonItemCard(
                    id: 'quiz_target',
                    item: lesson.speakingQuizPhrase,
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: controller.isListening
                            ? colorScheme.error
                            : colorScheme.primary,
                      ),
                      onPressed: () =>
                          _toggleQuizMic(controller, lesson.speakingQuizPhrase),
                      icon: Icon(
                        controller.isListening
                            ? Icons.stop_rounded
                            : Icons.mic_rounded,
                      ),
                      label: Text(
                        controller.isListening
                            ? 'Tap to Stop & Check'
                            : 'Tap to Repeat Aloud',
                      ),
                    ),
                  ),
                  if (controller.isListening &&
                      controller.liveTranscript.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      controller.liveTranscript,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                  if (_quizTranscript != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      'You said: "$_quizTranscript"',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                  if (_isEvaluatingQuiz)
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: LinearProgressIndicator(),
                    ),
                  if (_quizFeedback != null) ...[
                    const SizedBox(height: 12),
                    Semantics(
                      label:
                          'Pronunciation score ${_quizFeedback!.score} out of 10. ${_quizFeedback!.tip}',
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colorScheme.surface,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            TweenAnimationBuilder<double>(
                              tween: Tween(
                                begin: 0.0,
                                end: _quizFeedback!.score / 10.0,
                              ),
                              duration: MotionSpec.duration(
                                context,
                                const Duration(milliseconds: 500),
                              ),
                              curve: Curves.easeOutCubic,
                              builder: (context, val, _) {
                                final scoreColor = _quizFeedback!.score >= 8
                                    ? Colors.green.shade600
                                    : _quizFeedback!.score >= 5
                                        ? Colors.orange.shade700
                                        : colorScheme.error;
                                return SizedBox(
                                  width: 48,
                                  height: 48,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      CircularProgressIndicator(
                                        value: val,
                                        strokeWidth: 4.5,
                                        color: scoreColor,
                                        backgroundColor:
                                            colorScheme.surfaceContainerHighest,
                                      ),
                                      Text(
                                        '${_quizFeedback!.score}/10',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _quizFeedback!.score >= 8
                                        ? 'Great pronunciation!'
                                        : 'Nice effort — keep going!',
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _quizFeedback!.tip,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LessonItemCard extends StatelessWidget {
  final String id;
  final LessonItem item;
  final bool practiced;
  final VoidCallback? onPracticed;

  const _LessonItemCard({
    required this.id,
    required this.item,
    this.practiced = false,
    this.onPracticed,
  });

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TutorController>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isNormal =
        controller.activeSpeakingId == id && !controller.isSlowSpeaking;
    final isSlow =
        controller.activeSpeakingId == id && controller.isSlowSpeaking;
    final saved = controller.isPhraseSaved(item.nativeScript);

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
                    saved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    size: 20,
                    color: saved
                        ? colorScheme.secondary
                        : colorScheme.onSurfaceVariant,
                  ),
                  tooltip: saved ? 'Remove bookmark' : 'Save phrase',
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              item.transliteration,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Text(item.meaning, style: theme.textTheme.bodyMedium),
            if (item.usageNote != null && item.usageNote!.isNotEmpty) ...[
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
                  onPressed: () {
                    onPracticed?.call();
                    controller.speakMessage(
                      messageId: id,
                      text: item.nativeScript,
                      slow: false,
                    );
                  },
                  icon: Icon(
                    isNormal ? Icons.stop_rounded : Icons.volume_up_rounded,
                    size: 18,
                  ),
                  label: Text(isNormal ? 'Stop' : 'Listen'),
                ),
                TextButton.icon(
                  onPressed: () {
                    onPracticed?.call();
                    controller.speakMessage(
                      messageId: id,
                      text: item.nativeScript,
                      slow: true,
                    );
                  },
                  icon: Icon(
                    isSlow
                        ? Icons.stop_rounded
                        : Icons.slow_motion_video_rounded,
                    size: 18,
                  ),
                  label: Text(isSlow ? 'Stop' : '0.75x Slow'),
                ),
                if (practiced) ...[
                  const Spacer(),
                  Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: Colors.green.shade600,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LessonSkeletonView extends StatefulWidget {
  const _LessonSkeletonView();

  @override
  State<_LessonSkeletonView> createState() => _LessonSkeletonViewState();
}

class _LessonSkeletonViewState extends State<_LessonSkeletonView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
      lowerBound: 0.4,
      upperBound: 0.9,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MotionSpec.reduceMotion(context);
    final baseColor = Theme.of(context)
        .colorScheme
        .surfaceContainerHighest
        .withValues(alpha: 0.65);

    Widget box(double height, {double? width}) {
      return Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: baseColor,
          borderRadius: BorderRadius.circular(10),
        ),
      );
    }

    final list = ListView(
      padding: const EdgeInsets.all(16),
      children: [
        box(14, width: 140),
        const SizedBox(height: 8),
        box(28, width: 220),
        const SizedBox(height: 18),
        for (var i = 0; i < 4; i++) ...[
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  box(20, width: 160),
                  const SizedBox(height: 8),
                  box(14, width: 120),
                  const SizedBox(height: 6),
                  box(14, width: 200),
                ],
              ),
            ),
          ),
        ],
      ],
    );

    if (reduce) return list;
    return FadeTransition(opacity: _pulse, child: list);
  }
}
