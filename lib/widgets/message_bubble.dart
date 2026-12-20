import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/motion.dart';
import '../models/tutor_types.dart';
import '../state/tutor_controller.dart';

class MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final VoidCallback? onRetry;

  const MessageBubble({super.key, required this.message, this.onRetry});

  static final RegExp _indicRegex = RegExp(r'[\u0900-\u0D7F]');

  @override
  Widget build(BuildContext context) {
    final content = _buildBubble(context);
    if (MotionSpec.reduceMotion(context)) return content;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - t)),
          child: child,
        ),
      ),
      child: content,
    );
  }

  Widget _buildBubble(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final controller = context.watch<TutorController>();

    if (message.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.78,
          ),
          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: colorScheme.primary,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(4),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (message.isVoiceMessage)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.mic_rounded,
                        size: 13,
                        color: colorScheme.onPrimary.withValues(alpha: 0.85),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Voice',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onPrimary.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              Text(
                message.text,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onPrimary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final isSpeakingNormal =
        controller.activeSpeakingId == message.id && !controller.isSlowSpeaking;
    final isSpeakingSlow =
        controller.activeSpeakingId == message.id && controller.isSlowSpeaking;
    final speakableText = (message.ttsText ?? message.text).trim();

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.90,
        ),
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: message.isError
              ? colorScheme.errorContainer
              : colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(18),
          ),
          border: Border.all(
            color: message.isError
                ? colorScheme.error.withValues(alpha: 0.35)
                : colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.pronunciationFeedback != null) ...[
              _PronunciationCard(feedback: message.pronunciationFeedback!),
              const SizedBox(height: 10),
            ],
            if (message.isError) ...[
              SelectableText(
                message.text,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onErrorContainer,
                  height: 1.45,
                ),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: colorScheme.onErrorContainer,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                  ),
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Retry'),
                ),
              ],
            ] else
              _FormattedTutorBody(text: message.text),
            if (!message.isError && speakableText.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _AudioButton(
                    icon: isSpeakingNormal
                        ? Icons.stop_circle_rounded
                        : Icons.volume_up_rounded,
                    label: isSpeakingNormal ? 'Stop' : 'Listen',
                    active: isSpeakingNormal,
                    onTap: () => controller.speakMessage(
                      messageId: message.id,
                      text: speakableText,
                      slow: false,
                    ),
                  ),
                  _AudioButton(
                    icon: isSpeakingSlow
                        ? Icons.stop_circle_rounded
                        : Icons.slow_motion_video_rounded,
                    label: isSpeakingSlow ? 'Stop' : '0.75x Slow',
                    active: isSpeakingSlow,
                    onTap: () => controller.speakMessage(
                      messageId: message.id,
                      text: speakableText,
                      slow: true,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FormattedTutorBody extends StatelessWidget {
  final String text;

  const _FormattedTutorBody({required this.text});

  @override
  Widget build(BuildContext context) {
    final content = _buildBubble(context);
    if (MotionSpec.reduceMotion(context)) return content;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - t)),
          child: child,
        ),
      ),
      child: content,
    );
  }

  Widget _buildBubble(BuildContext context) {
    final blocks = text
        .split(RegExp(r'\n\s*\n'))
        .map((b) => b.trim())
        .where((b) => b.isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < blocks.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _buildBlock(context, blocks[i]),
        ],
      ],
    );
  }

  Widget _buildBlock(BuildContext context, String block) {
    final lines = block
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    if (lines.length == 3 && MessageBubble._indicRegex.hasMatch(lines[0])) {
      return _ThreeLinePhraseCard(
        nativeScript: lines[0],
        transliteration: lines[1],
        meaning: lines[2],
      );
    }

    return SelectableText(
      block,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.48),
    );
  }
}

class _ThreeLinePhraseCard extends StatelessWidget {
  final String nativeScript;
  final String transliteration;
  final String meaning;

  const _ThreeLinePhraseCard({
    required this.nativeScript,
    required this.transliteration,
    required this.meaning,
  });

  @override
  Widget build(BuildContext context) {
    final content = _buildBubble(context);
    if (MotionSpec.reduceMotion(context)) return content;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - t)),
          child: child,
        ),
      ),
      child: content,
    );
  }

  Widget _buildBubble(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final controller = context.watch<TutorController>();
    final saved = controller.isPhraseSaved(nativeScript);
    final phraseId = 'phrase_card_${nativeScript.hashCode}';
    final isPlaying =
        controller.activeSpeakingId == phraseId && !controller.isSlowSpeaking;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      decoration: BoxDecoration(
        color: colorScheme.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
        border: Border(
          left: BorderSide(color: colorScheme.secondary, width: 3.5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(
                  nativeScript,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 3),
                SelectableText(
                  transliteration,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  meaning,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => controller.speakMessage(
              messageId: phraseId,
              text: nativeScript,
              slow: false,
            ),
            icon: Icon(
              isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded,
              size: 20,
              color: isPlaying ? colorScheme.primary : colorScheme.onSurfaceVariant,
            ),
            tooltip: isPlaying ? 'Stop' : 'Play phrase',
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => controller.toggleSavedPhrase(
              nativeScript: nativeScript,
              transliteration: transliteration,
              meaning: meaning,
            ),
            icon: Icon(
              saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              size: 20,
              color: saved ? colorScheme.secondary : colorScheme.onSurfaceVariant,
            ),
            tooltip: saved ? 'Remove bookmark' : 'Save phrase',
          ),
        ],
      ),
    );
  }
}

class _AudioButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _AudioButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = _buildBubble(context);
    if (MotionSpec.reduceMotion(context)) return content;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - t)),
          child: child,
        ),
      ),
      child: content,
    );
  }

  Widget _buildBubble(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: active
          ? colorScheme.primaryContainer
          : colorScheme.surface.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: active ? colorScheme.primary : colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: active
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PronunciationCard extends StatelessWidget {
  final PronunciationFeedback feedback;

  const _PronunciationCard({required this.feedback});

  @override
  Widget build(BuildContext context) {
    final content = _buildBubble(context);
    if (MotionSpec.reduceMotion(context)) return content;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - t)),
          child: child,
        ),
      ),
      child: content,
    );
  }

  Widget _buildBubble(BuildContext context) {
    final theme = Theme.of(context);
    final score = feedback.score;
    final Color badgeColor = score >= 8
        ? Colors.green.shade700
        : score >= 5
            ? Colors.orange.shade700
            : Colors.red.shade700;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: badgeColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$score/10',
              style: theme.textTheme.labelMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pronunciation & Fluency',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: badgeColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  feedback.tip,
                  style: theme.textTheme.bodySmall?.copyWith(height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
