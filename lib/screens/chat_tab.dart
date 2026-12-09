import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/tutor_controller.dart';
import '../widgets/message_bubble.dart';
import '../widgets/voice_chat_input.dart';
import 'settings_screen.dart';

class ChatTab extends StatelessWidget {
  const ChatTab({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TutorController>();
    final messages = controller.freeChatMessages;

    return Column(
      children: [
        if (!controller.hasApiKey)
          MaterialBanner(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            content: const Text(
              'Add your Gemini API key in Settings to start chatting with your tutor.',
            ),
            leading: const Icon(Icons.key_rounded),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                },
                child: const Text('Open Settings'),
              ),
            ],
          ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 10),
            itemCount: messages.length + (controller.isSending ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == messages.length) {
                return const _TypingIndicator();
              }
              return MessageBubble(message: messages[index]);
            },
          ),
        ),
        const VoiceChatInput(),
      ],
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Tutor is thinking...',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
