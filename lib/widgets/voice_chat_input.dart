import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../models/tutor_types.dart';
import '../state/tutor_controller.dart';

class VoiceChatInput extends StatefulWidget {
  final RoleplayScenario? roleplay;

  const VoiceChatInput({super.key, this.roleplay});

  @override
  State<VoiceChatInput> createState() => _VoiceChatInputState();
}

class _VoiceChatInputState extends State<VoiceChatInput> {
  final TextEditingController _textController = TextEditingController();
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _textController.addListener(() {
      final nonEmpty = _textController.text.trim().isNotEmpty;
      if (nonEmpty != _hasText) {
        setState(() => _hasText = nonEmpty);
      }
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _sendTypedMessage(TutorController controller) async {
    final text = _textController.text.trim();
    if (text.isEmpty || controller.isSending) return;
    _textController.clear();
    await controller.sendChatMessage(
      text: text,
      isVoiceMessage: false,
      roleplay: widget.roleplay,
    );
  }

  Future<void> _toggleTapToSpeak(TutorController controller) async {
    if (controller.isSending) return;

    if (!controller.isListening) {
      final started = await controller.startListening(
        onAutoComplete: (spoken) async {
          if (!mounted) return;
          if (spoken.isNotEmpty) {
            await controller.sendChatMessage(
              text: spoken,
              isVoiceMessage: true,
              roleplay: widget.roleplay,
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('No speech detected. Tap the mic and speak clearly.'),
                duration: Duration(seconds: 2),
              ),
            );
          }
        },
      );
      if (!started && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Microphone permission is required to speak.'),
            action: SnackBarAction(
              label: 'Settings',
              onPressed: openAppSettings,
            ),
          ),
        );
      }
    } else {
      final spoken = await controller.stopListening();
      if (spoken.isNotEmpty) {
        await controller.sendChatMessage(
          text: spoken,
          isVoiceMessage: true,
          roleplay: widget.roleplay,
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No speech detected. Tap the mic and speak clearly.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TutorController>();
    final colorScheme = Theme.of(context).colorScheme;
    final isTargetLangInput =
        controller.speechInputMode == SpeechInputMode.targetLanguage;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          top: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.45)),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: SafeArea(
        top: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: controller.isListening
              ? _buildListeningBar(context, controller, isTargetLangInput)
              : _buildCompactInputPill(context, controller, isTargetLangInput),
        ),
      ),
    );
  }

  Widget _buildListeningBar(
    BuildContext context,
    TutorController controller,
    bool isTargetLangInput,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: colorScheme.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: controller.cancelListening,
            icon: const Icon(Icons.close_rounded),
            tooltip: 'Cancel',
          ),
          Semantics(
            label: 'Listening to your voice',
            liveRegion: true,
            child: _SoundLevelWaveform(
              level: controller.soundLevel,
              color: colorScheme.error,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              controller.liveTranscript.isEmpty
                  ? 'Listening (${isTargetLangInput ? controller.language.displayName : "English / Hinglish"})...'
                  : controller.liveTranscript,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => _toggleTapToSpeak(controller),
            icon: const Icon(Icons.stop_rounded, size: 20),
            label: const Text('Send'),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactInputPill(
    BuildContext context,
    TutorController controller,
    bool isTargetLangInput,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: controller.toggleSpeechInputMode,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isTargetLangInput ? controller.language.nativeLabel : 'EN',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.primary,
                    ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: TextField(
              controller: _textController,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _sendTypedMessage(controller),
              decoration: InputDecoration(
                hintText:
                    'Chat or translate to ${controller.language.displayName}...',
                isDense: true,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 10,
                ),
              ),
            ),
          ),
          if (_hasText)
            IconButton.filled(
              onPressed: controller.isSending
                  ? null
                  : () => _sendTypedMessage(controller),
              icon: const Icon(Icons.arrow_upward_rounded, size: 20),
              tooltip: 'Send message',
            )
          else
            IconButton.filled(
              onPressed: controller.isSending
                  ? null
                  : () => _toggleTapToSpeak(controller),
              icon: const Icon(Icons.mic_rounded, size: 22),
              tooltip: 'Tap to speak',
            ),
        ],
      ),
    );
  }
}

class _SoundLevelWaveform extends StatelessWidget {
  final double level;
  final Color color;

  const _SoundLevelWaveform({required this.level, required this.color});

  @override
  Widget build(BuildContext context) {
    const multipliers = [0.45, 0.8, 1.0, 0.75, 0.5];
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: multipliers.map((m) {
        final height = 6.0 + (18.0 * level * m);
        return AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          width: 3.5,
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }).toList(),
    );
  }
}
