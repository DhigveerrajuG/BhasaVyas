import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/tutor_controller.dart';

/// Reusable Listen (1.0x) and 0.75x Slow playback buttons for any phrase.
class AudioPlayRow extends StatelessWidget {
  final String messageId;
  final String text;
  final VoidCallback? onPlay;

  const AudioPlayRow({
    super.key,
    required this.messageId,
    required this.text,
    this.onPlay,
  });

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TutorController>();
    final defaultSlow = controller.defaultSlowTts;
    final isPrimaryPlaying = controller.activeSpeakingId == messageId &&
        controller.isSlowSpeaking == defaultSlow;
    final isSlow =
        controller.activeSpeakingId == messageId && controller.isSlowSpeaking;

    return Wrap(
      spacing: 4,
      children: [
        TextButton.icon(
          onPressed: () {
            onPlay?.call();
            controller.speakMessage(
              messageId: messageId,
              text: text,
              slow: defaultSlow,
            );
          },
          icon: Icon(
            isPrimaryPlaying ? Icons.stop_rounded : Icons.volume_up_rounded,
            size: 18,
          ),
          label: Text(isPrimaryPlaying ? 'Stop' : 'Listen'),
        ),
        TextButton.icon(
          onPressed: () {
            onPlay?.call();
            controller.speakMessage(
              messageId: messageId,
              text: text,
              slow: true,
            );
          },
          icon: Icon(
            isSlow ? Icons.stop_rounded : Icons.slow_motion_video_rounded,
            size: 18,
          ),
          label: Text(isSlow ? 'Stop' : '0.75x Slow'),
        ),
      ],
    );
  }
}
