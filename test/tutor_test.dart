import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:bheeshma/data/offline_phrases.dart';
import 'package:bheeshma/data/roleplay_scenarios.dart';
import 'package:bheeshma/models/tutor_types.dart';
import 'package:bheeshma/screens/home_screen.dart';
import 'package:bheeshma/state/tutor_controller.dart';

void main() {
  test('All 5 languages and 7 roleplay scenarios are defined', () {
    expect(TutorLanguage.values.length, 5);
    expect(TutorLanguage.values, containsAll([
      TutorLanguage.kannada,
      TutorLanguage.hindi,
      TutorLanguage.tamil,
      TutorLanguage.malayalam,
      TutorLanguage.telugu,
    ]));

    expect(kKarnatakaRoleplays.length, 7);
    for (final lang in TutorLanguage.values) {
      expect(kOfflineSurvivalPhrases[lang]?.length, 6);
    }
    expect(kKarnatakaRoleplays.map((e) => e.id), containsAll([
      'auto_rickshaw',
      'bmtc_bus',
      'house_help',
      'landlord',
      'darshini_hotel',
      'vegetable_market',
      'office_small_talk',
    ]));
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
