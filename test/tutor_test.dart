import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:bheeshma/data/offline_phrases.dart';
import 'package:bheeshma/data/roleplay_scenarios.dart';
import 'package:bheeshma/models/tutor_types.dart';
import 'package:bheeshma/screens/home_screen.dart';
import 'package:bheeshma/state/tutor_controller.dart';

void main() {
  test('All 5 languages have adaptive roleplays and offline phrases', () {
    expect(TutorLanguage.values.length, 5);
    for (final lang in TutorLanguage.values) {
      final scenarios = getRoleplaysForLanguage(lang);
      expect(scenarios.length, 7);
      expect(scenarios.map((e) => e.id), containsAll([
        'auto_rickshaw',
        'city_bus',
        'house_help',
        'landlord',
        'local_food',
        'vegetable_market',
        'office_small_talk',
      ]));
      expect(kOfflineSurvivalPhrases[lang]?.length, 6);
    }

    expect(
      getRoleplaysForLanguage(TutorLanguage.kannada)[1].title,
      'BMTC bus travel',
    );
    expect(
      getRoleplaysForLanguage(TutorLanguage.tamil)[1].title,
      'MTC bus travel',
    );
    expect(
      getRoleplaysForLanguage(TutorLanguage.telugu)[1].title,
      'TSRTC / Metro travel',
    );
  });

  testWidgets('HomeScreen renders BhasaVyas header, language pill, and 3 tabs', (tester) async {
    final controller = TutorController();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: const MaterialApp(home: HomeScreen()),
      ),
    );

    expect(find.text('BhasaVyas'), findsOneWidget);
    expect(find.text('ಕನ್ನಡ • Kannada'), findsOneWidget);
    expect(find.text('Free Chat'), findsOneWidget);
    expect(find.text('Daily Lesson'), findsOneWidget);
    expect(find.text('Roleplays'), findsOneWidget);
  });
}
