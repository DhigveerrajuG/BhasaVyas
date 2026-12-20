import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/tutor_types.dart';
import '../state/tutor_controller.dart';
import '../widgets/message_bubble.dart';
import '../widgets/voice_chat_input.dart';

class RoleplayChatScreen extends StatefulWidget {
  final RoleplayScenario scenario;

  const RoleplayChatScreen({super.key, required this.scenario});

  @override
  State<RoleplayChatScreen> createState() => _RoleplayChatScreenState();
}

class _RoleplayChatScreenState extends State<RoleplayChatScreen> {
  final ScrollController _scrollController = ScrollController();
  int _lastItemCount = 0;
  bool _showSettingHint = true;
  bool _loadingHints = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _showReplyHints(TutorController controller) async {
    if (_loadingHints) return;
    setState(() => _loadingHints = true);
    try {
      final hints = await controller.getRoleplayHints(widget.scenario);
      if (!mounted) return;
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Text(
                'Suggested Replies',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Tap a suggestion to send it in the roleplay, or listen first.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              if (hints.isEmpty)
                const Text('No hints available right now. Try again!')
              else
                ...hints.asMap().entries.map((entry) {
                  final hint = entry.value;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      title: Text(
                        hint.nativeScript,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text('${hint.transliteration}\n${hint.meaning}'),
                      isThreeLine: true,
                      trailing: IconButton(
                        icon: const Icon(Icons.volume_up_rounded),
                        onPressed: () => controller.speakMessage(
                          messageId: 'rp_hint_${entry.key}',
                          text: hint.nativeScript,
                          slow: false,
                        ),
                      ),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        controller.sendChatMessage(
                          text: hint.nativeScript,
                          isVoiceMessage: false,
                          roleplay: widget.scenario,
                        );
                      },
                    ),
                  );
                }),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingHints = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TutorController>();
    final messages = controller.getRoleplayMessages(widget.scenario);
    final currentCount = messages.length + (controller.isSending ? 1 : 0);

    if (currentCount != _lastItemCount) {
      _lastItemCount = currentCount;
      _scrollToBottom();
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.scenario.title, style: const TextStyle(fontSize: 16)),
            Text(
              'AI: ${widget.scenario.aiCharacter} • ${controller.language.nativeLabel}',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _loadingHints || !controller.hasApiKey
                ? null
                : () => _showReplyHints(controller),
            icon: _loadingHints
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.lightbulb_outline_rounded),
            tooltip: 'Suggest a reply',
          ),
          IconButton(
            onPressed: () => controller.resetRoleplay(widget.scenario),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Restart Roleplay',
          ),
        ],
      ),
      body: Column(
        children: [
          if (_showSettingHint)
            Material(
              color: Theme.of(context)
                  .colorScheme
                  .surfaceContainerHighest
                  .withValues(alpha: 0.55),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
                child: Row(
                  children: [
                    Icon(
                      widget.scenario.icon,
                      size: 16,
                      color: widget.scenario.accentColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.scenario.locationContext,
                        style: Theme.of(context).textTheme.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => setState(() => _showSettingHint = false),
                      icon: const Icon(Icons.close_rounded, size: 16),
                      tooltip: 'Hide hint',
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(vertical: 10),
              itemCount: currentCount,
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
                final msg = messages[index];
                return MessageBubble(
                  message: msg,
                  onRetry: msg.isError && index == messages.length - 1
                      ? () => controller.retryLastMessage(
                            roleplay: widget.scenario,
                          )
                      : null,
                );
              },
            ),
          ),
          VoiceChatInput(roleplay: widget.scenario),
        ],
      ),
    );
  }
}
