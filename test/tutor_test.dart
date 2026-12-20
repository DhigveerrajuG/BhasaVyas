import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:bheeshma/data/offline_phrases.dart';
import 'package:bheeshma/data/roleplay_scenarios.dart';
import 'package:bheeshma/models/tutor_types.dart';
import 'package:bheeshma/screens/home_screen.dart';
import 'package:bheeshma/screens/onboarding_screen.dart';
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

  testWidgets('HomeScreen renders BhasaVyas header, language pill, and 4 tabs', (tester) async {
    final controller = TutorController();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: const MaterialApp(home: HomeScreen()),
      ),
    );

    expect(find.text('BhasaVyas'), findsOneWidget);
    expect(find.text('ಕನ್ನಡ • Kannada'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Tutor'), findsOneWidget);
    expect(find.text('Practice'), findsOneWidget);
    expect(find.text('Phrasebook'), findsOneWidget);
  });

  testWidgets('OnboardingScreen renders welcome and Continue button', (tester) async {
    final controller = TutorController();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: const MaterialApp(home: OnboardingScreen()),
      ),
    );

    expect(find.text('Welcome to BhasaVyas'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Continue'), 200);
    expect(find.text('Continue'), findsOneWidget);
  });

  test('SavedPhrase SM-2 spaced repetition updates intervals', () {
    final phrase = SavedPhrase(
      id: '1',
      language: TutorLanguage.kannada,
      nativeScript: 'ನಮಸ್ಕಾರ',
      transliteration: 'Namaskara',
      meaning: 'Hello',
      savedAt: DateTime.now().subtract(const Duration(days: 1)),
    );
    expect(phrase.isDueForReview, isTrue);

    final firstReview = phrase.recordReview(remembered: true);
    expect(firstReview.repetitions, 1);
    expect(firstReview.intervalDays, 1);
    expect(firstReview.isDueForReview, isFalse);

    final secondReview = firstReview.recordReview(remembered: true);
    expect(secondReview.repetitions, 2);
    expect(secondReview.intervalDays, 3);

    final missed = secondReview.recordReview(remembered: false);
    expect(missed.repetitions, 0);
    expect(missed.intervalDays, 1);
  });
}
