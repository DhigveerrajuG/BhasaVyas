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
  bool _holdingMic = false;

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

  Future<void> _onMicHoldStart(TutorController controller) async {
    if (controller.isSending) return;
    setState(() => _holdingMic = true);
    final started = await controller.startHoldToSpeak();
    if (!started && mounted) {
      setState(() => _holdingMic = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Microphone permission is required to speak.'),
          action: SnackBarAction(
            label: 'Settings',
            onPressed: openAppSettings,
          ),
        ),
      );
    }
  }

  Future<void> _onMicHoldEnd(TutorController controller) async {
    if (!_holdingMic) return;
    setState(() => _holdingMic = false);
    final spoken = await controller.stopHoldToSpeak();
    if (spoken.isNotEmpty) {
      await controller.sendChatMessage(
        text: spoken,
        isVoiceMessage: true,
        roleplay: widget.roleplay,
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No speech detected. Hold the mic button while speaking.'),
          duration: Duration(seconds: 2),
        ),
      );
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
          top: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (controller.isListening)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.graphic_eq_rounded, color: colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        controller.liveTranscript.isEmpty
                            ? 'Listening (${isTargetLangInput ? controller.language.displayName : "English / Kanglish / Hinglish"})...'
                            : controller.liveTranscript,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _textController,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendTypedMessage(controller),
                    decoration: InputDecoration(
                      hintText:
                          'Type in ${controller.language.displayName} or English...',
                      filled: true,
                      fillColor: colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.45),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: controller.isSending
                      ? null
                      : () => _sendTypedMessage(controller),
                  icon: const Icon(Icons.send_rounded),
                  tooltip: 'Send message',
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                ActionChip(
                  avatar: const Icon(Icons.translate_rounded, size: 16),
                  label: Text(
                    isTargetLangInput
                        ? 'Mic: ${controller.language.displayName}'
                        : 'Mic: Kanglish / Hinglish',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  onPressed: controller.toggleSpeechInputMode,
                  tooltip: 'Switch microphone recognition language',
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onLongPressStart: (_) => _onMicHoldStart(controller),
                    onLongPressEnd: (_) => _onMicHoldEnd(controller),
                    onLongPressCancel: () => _onMicHoldEnd(controller),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      height: 52,
                      decoration: BoxDecoration(
                        color: controller.isListening
                            ? colorScheme.error
                            : colorScheme.primary,
                        borderRadius: BorderRadius.circular(26),
                        boxShadow: [
                          BoxShadow(
                            color: (controller.isListening
                                    ? colorScheme.error
                                    : colorScheme.primary)
                                .withValues(alpha: 0.28),
                            blurRadius: controller.isListening ? 14 : 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            controller.isListening
                                ? Icons.mic_rounded
                                : Icons.mic_none_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            controller.isListening
                                ? 'Release to Send'
                                : 'Hold to Speak',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
