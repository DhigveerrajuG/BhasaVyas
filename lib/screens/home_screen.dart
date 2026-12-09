import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/tutor_types.dart';
import '../state/tutor_controller.dart';
import 'chat_tab.dart';
import 'daily_lesson_tab.dart';
import 'roleplays_tab.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  static const _tabs = <Widget>[
    ChatTab(),
    DailyLessonTab(),
    RoleplaysTab(),
  ];

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TutorController>();
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Row(
          children: [
            Expanded(
              child: SegmentedButton<TutorLanguage>(
                showSelectedIcon: false,
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: WidgetStateProperty.all(
                    const EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
                segments: const [
                  ButtonSegment(
                    value: TutorLanguage.kannada,
                    label: Text('ಕನ್ನಡ', style: TextStyle(fontSize: 13)),
                  ),
                  ButtonSegment(
                    value: TutorLanguage.hindi,
                    label: Text('हिन्दी', style: TextStyle(fontSize: 13)),
                  ),
                ],
                selected: {controller.language},
                onSelectionChanged: (selection) {
                  controller.setLanguage(selection.first);
                },
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(20),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<ProficiencyLevel>(
                  value: controller.level,
                  isDense: true,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                  items: ProficiencyLevel.values
                      .map(
                        (lvl) => DropdownMenuItem(
                          value: lvl,
                          child: Text(lvl.label),
                        ),
                      )
                      .toList(),
                  onChanged: (lvl) {
                    if (lvl != null) controller.setProficiencyLevel(lvl);
                  },
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: controller.toggleAutoSpeak,
            icon: Icon(
              controller.autoSpeak
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_rounded,
            ),
            tooltip: controller.autoSpeak
                ? 'Auto-Speak Replies: ON'
                : 'Auto-Speak Replies: OFF',
          ),
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
            icon: const Icon(Icons.settings_rounded),
            tooltip: 'Settings',
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: _tabs,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon: Icon(Icons.chat_bubble_rounded),
            label: 'Free Chat',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon: Icon(Icons.auto_stories_rounded),
            label: 'Daily Lesson',
          ),
          NavigationDestination(
            icon: Icon(Icons.theater_comedy_outlined),
            selectedIcon: Icon(Icons.theater_comedy_rounded),
            label: 'Roleplays',
          ),
        ],
      ),
    );
  }
}
