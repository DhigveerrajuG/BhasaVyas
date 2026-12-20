import 'package:material_ui/material_ui.dart';
import 'daily_lesson_tab.dart';
import 'roleplays_tab.dart';

enum _PracticeMode { dailyLesson, roleplays }

class PracticeTab extends StatefulWidget {
  const PracticeTab({super.key});

  @override
  State<PracticeTab> createState() => _PracticeTabState();
}

class _PracticeTabState extends State<PracticeTab> {
  _PracticeMode _mode = _PracticeMode.dailyLesson;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<_PracticeMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: _PracticeMode.dailyLesson,
                  icon: Icon(Icons.auto_stories_rounded, size: 18),
                  label: Text('Daily Lesson'),
                ),
                ButtonSegment(
                  value: _PracticeMode.roleplays,
                  icon: Icon(Icons.theater_comedy_rounded, size: 18),
                  label: Text('Roleplays'),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (sel) => setState(() => _mode = sel.first),
            ),
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: _mode == _PracticeMode.dailyLesson ? 0 : 1,
            children: const [
              DailyLessonTab(),
              RoleplaysTab(),
            ],
          ),
        ),
      ],
    );
  }
}
