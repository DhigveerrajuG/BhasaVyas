import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/tutor_types.dart';
import '../state/tutor_controller.dart';
import '../widgets/message_bubble.dart';
import '../widgets/voice_chat_input.dart';
import 'settings_screen.dart';

class ChatTab extends StatefulWidget {
  const ChatTab({super.key});

  @override
  State<ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends State<ChatTab> {
  final ScrollController _scrollController = ScrollController();
  int _lastItemCount = 0;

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

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TutorController>();
    final messages = controller.freeChatMessages;
    final currentCount = messages.length + (controller.isSending ? 1 : 0);

    if (currentCount != _lastItemCount) {
      _lastItemCount = currentCount;
      _scrollToBottom();
    }

    if (!controller.hasApiKey) {
      return _OnboardingEmptyState(
        language: controller.language,
        onOpenSettings: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const SettingsScreen()),
          );
        },
      );
    }

    return Column(
      children: [
        _ProficiencyChipBar(
          current: controller.level,
          onSelect: controller.setProficiencyLevel,
          onRefresh: controller.clearFreeChat,
        ),
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(vertical: 10),
            itemCount: currentCount,
            itemBuilder: (context, index) {
              if (index == messages.length) {
                return const _TypingIndicator();
              }
              final msg = messages[index];
              return MessageBubble(
                message: msg,
                onRetry: msg.isError && index == messages.length - 1
                    ? () => controller.retryLastMessage()
                    : null,
              );
            },
          ),
        ),
        const VoiceChatInput(),
      ],
    );
  }
}

class _ProficiencyChipBar extends StatelessWidget {
  final ProficiencyLevel current;
  final ValueChanged<ProficiencyLevel> onSelect;
  final VoidCallback onRefresh;

  const _ProficiencyChipBar({
    required this.current,
    required this.onSelect,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.35),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ProficiencyLevel.values.map((lvl) {
                  final selected = lvl == current;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(lvl.label),
                      selected: selected,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => onSelect(lvl),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded, size: 20),
            tooltip: 'New Chat',
          ),
        ],
      ),
    );
  }
}

class _OnboardingEmptyState extends StatelessWidget {
  final TutorLanguage language;
  final VoidCallback onOpenSettings;

  const _OnboardingEmptyState({
    required this.language,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Card(
          elevation: 0,
          color: colorScheme.primaryContainer.withValues(alpha: 0.35),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    'assets/icon/app_icon.png',
                    width: 68,
                    height: 68,
                    errorBuilder: (_, __, ___) => CircleAvatar(
                      radius: 30,
                      backgroundColor: colorScheme.primary,
                      child: const Icon(
                        Icons.record_voice_over_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Welcome to BhasaVyas',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Your personal AI voice & text tutor for ${language.displayName} (${language.nativeLabel}) and 4 more Indian languages.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onOpenSettings,
                  icon: const Icon(Icons.key_rounded),
                  label: const Text('Add Gemini API Key to Start'),
                ),
              ],
            ),
          ),
        ),
      ),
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
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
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
