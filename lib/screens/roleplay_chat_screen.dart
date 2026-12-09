import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/tutor_types.dart';
import '../state/tutor_controller.dart';
import '../widgets/message_bubble.dart';
import '../widgets/voice_chat_input.dart';

class RoleplayChatScreen extends StatelessWidget {
  final RoleplayScenario scenario;

  const RoleplayChatScreen({super.key, required this.scenario});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TutorController>();
    final messages = controller.getRoleplayMessages(scenario);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(scenario.title, style: const TextStyle(fontSize: 16)),
            Text(
              'AI: ${scenario.aiCharacter} • ${controller.language.nativeLabel}',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => controller.resetRoleplay(scenario),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Restart Roleplay',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 10),
              itemCount: messages.length + (controller.isSending ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == messages.length) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 10),
                        Text('Character is replying...'),
                      ],
                    ),
                  );
                }
                return MessageBubble(message: messages[index]);
              },
            ),
          ),
          VoiceChatInput(roleplay: scenario),
        ],
      ),
    );
  }
}
