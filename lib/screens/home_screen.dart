import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/motion.dart';
import '../models/tutor_types.dart';
import '../state/tutor_controller.dart';
import 'chat_tab.dart';
import 'practice_tab.dart';
import 'saved_phrases_screen.dart';
import 'settings_screen.dart';
import 'terms_screen.dart';
import 'today_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeShowUpdateNotice();
    });
  }

  Future<void> _maybeShowUpdateNotice() async {
    if (!mounted) return;
    final controller = context.read<TutorController>();
    if (!controller.shouldShowUpdateNotice) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        var acceptedTerms = false;
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final theme = Theme.of(ctx);
            return AlertDialog(
              icon: Icon(
                Icons.campaign_rounded,
                color: theme.colorScheme.primary,
                size: 32,
              ),
              title: const Text('Update & Terms Notice (v${TermsScreen.appVersion})'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "What's New & Fixed in This Update",
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...TermsScreen.latestReleaseChanges.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '• $item',
                          style: theme.textTheme.bodySmall?.copyWith(height: 1.35),
                        ),
                      ),
                    ),
                    const Divider(height: 20),
                    Text(
                      'Terms, Conditions & Precautions',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '• Google Gemini AI: Prompts & voice transcripts are sent to Google’s Gemini API using your personal key under Google’s Terms & Privacy Policy.\n'
                      '• Official Sources Only: Download updates exclusively from bhasavyas.vercel.app or official GitHub Releases.\n'
                      '• Local Data Safety: Your API key is encrypted on-device, and uninstalling removes local progress.\n'
                      '• AI Accuracy & Voice Packs: Translations/scores (1–10) are for practice only; regional voices require Google Speech Services packs.',
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.35),
                    ),
                    const SizedBox(height: 8),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      dense: true,
                      value: acceptedTerms,
                      onChanged: (val) =>
                          setDialogState(() => acceptedTerms = val ?? false),
                      title: const Text(
                        'I have read and agree to the Terms & Conditions and Precautions.',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MotionSpec.slideFadeRoute(const TermsScreen()),
                    );
                  },
                  child: const Text('Read Full Terms'),
                ),
                FilledButton(
                  onPressed: acceptedTerms
                      ? () {
                          Navigator.of(ctx).pop();
                          controller.markUpdateNoticeSeen();
                        }
                      : null,
                  child: const Text('Continue'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      context.read<TutorController>().pauseAudioOnBackground();
    }
  }

  void _navigateToTab(int idx) {
    setState(() => _selectedIndex = idx);
  }

  void _showLanguagePicker(BuildContext context, TutorController controller) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Text(
                'Choose Language',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              ...TutorLanguage.values.map((lang) {
                final selected = lang == controller.language;
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  selected: selected,
                  leading: CircleAvatar(
                    backgroundColor: selected
                        ? Theme.of(ctx).colorScheme.primary
                        : Theme.of(ctx).colorScheme.surfaceContainerHighest,
                    foregroundColor: selected
                        ? Colors.white
                        : Theme.of(ctx).colorScheme.onSurface,
                    child: Text(
                      lang.nativeLabel.characters.first,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  title: Text('${lang.displayName} (${lang.nativeLabel})'),
                  trailing: selected
                      ? Icon(
                          Icons.check_circle_rounded,
                          color: Theme.of(ctx).colorScheme.primary,
                        )
                      : null,
                  onTap: () {
                    controller.setLanguage(lang);
                    Navigator.of(ctx).pop();
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TutorController>();
    final colorScheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: _selectedIndex == 0 && !controller.isListening,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (controller.isListening) {
          controller.cancelListening();
          return;
        }
        if (_selectedIndex != 0) {
          _navigateToTab(0);
        }
      },
      child: Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Text(
              'BhasaVyas',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
            ),
            const SizedBox(width: 10),
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _showLanguagePicker(context, controller),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${controller.language.nativeLabel} • ${controller.language.displayName}',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: colorScheme.primary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MotionSpec.slideFadeRoute(const SettingsScreen()),
              );
            },
            icon: const Icon(Icons.settings_rounded),
            tooltip: 'Settings',
          ),
        ],
      ),
      body: Column(
        children: [
          if (controller.isOffline)
            Material(
              color: colorScheme.tertiaryContainer.withValues(alpha: 0.7),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Row(
                  children: [
                    Icon(
                      Icons.wifi_off_rounded,
                      size: 16,
                      color: colorScheme.onTertiaryContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Offline — AI tutor paused. Offline Phrasebook is ready.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onTertiaryContainer,
                            ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _navigateToTab(3),
                      child: const Text('Phrasebook'),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: AnimatedSwitcher(
              duration: MotionSpec.duration(
                  context, const Duration(milliseconds: 200)),
              child: KeyedSubtree(
                key: ValueKey(_selectedIndex),
                child: switch (_selectedIndex) {
                  0 => TodayTab(onNavigateTab: _navigateToTab),
                  1 => const ChatTab(),
                  2 => const PracticeTab(),
                  _ => const SavedPhrasesScreen(),
                },
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _navigateToTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.wb_sunny_outlined),
            selectedIcon: Icon(Icons.wb_sunny_rounded),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon: Icon(Icons.chat_bubble_rounded),
            label: 'Tutor',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon: Icon(Icons.auto_stories_rounded),
            label: 'Practice',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmarks_outlined),
            selectedIcon: Icon(Icons.bookmarks_rounded),
            label: 'Phrasebook',
          ),
        ],
      ),
      ),
    );
  }
}
