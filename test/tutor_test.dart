import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bheeshma/data/local_storage.dart';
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

  testWidgets('OnboardingScreen requires Terms checkbox before continuing', (tester) async {
    final controller = TutorController();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: const MaterialApp(home: OnboardingScreen()),
      ),
    );

    await tester.scrollUntilVisible(find.text('Continue'), 200);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    final skipFinder = find.widgetWithText(
      TextButton,
      'Skip for now (Explore Offline Phrasebook)',
    );
    await tester.ensureVisible(skipFinder);
    expect(tester.widget<TextButton>(skipFinder).onPressed, isNull);

    final checkboxFinder = find.byType(CheckboxListTile);
    await tester.ensureVisible(checkboxFinder);
    await tester.tap(checkboxFinder);
    await tester.pump();

    expect(tester.widget<TextButton>(skipFinder).onPressed, isNotNull);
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

  group('Backup, Slow TTS, and Delete All Local Data', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('exportBackupJson excludes API key and importBackupJson restores progress', () async {
      final storage = LocalStorage();
      await storage.setApiKey('AQ.secret_test_key');
      final controller = TutorController(storage: storage);
      await controller.init();

      await controller.setLanguage(TutorLanguage.tamil);
      await controller.setProficiencyLevel(ProficiencyLevel.intermediate);
      await controller.setDefaultSlowTts(true);
      await controller.toggleSavedPhrase(
        nativeScript: 'வணக்கம்',
        transliteration: 'Vanakkam',
        meaning: 'Hello',
      );
      await controller.recordPracticeToday();

      final exported = controller.exportBackupJson();
      expect(exported.contains('AQ.secret_test_key'), isFalse);

      final decoded = jsonDecode(exported) as Map<String, dynamic>;
      expect(decoded['language'], 'tamil');
      expect(decoded['level'], 'intermediate');
      expect(decoded['streakCount'], 1);

      final restoredController = TutorController(storage: LocalStorage());
      SharedPreferences.setMockInitialValues({});
      await restoredController.init();
      final count = await restoredController.importBackupJson(exported);
      expect(count, 1);
      expect(restoredController.language, TutorLanguage.tamil);
      expect(restoredController.level, ProficiencyLevel.intermediate);
      expect(restoredController.streakCount, 1);
      expect(restoredController.savedPhrases.length, 1);

      // Re-importing the same backup does not duplicate existing phrases.
      final duplicateCount = await restoredController.importBackupJson(exported);
      expect(duplicateCount, 0);
      expect(restoredController.savedPhrases.length, 1);
    });

    test('importBackupJson rejects oversized or invalid JSON', () async {
      final controller = TutorController(storage: LocalStorage());
      await controller.init();

      expect(
        () => controller.importBackupJson('not json'),
        throwsFormatException,
      );
      final oversized = '{"language":"${'a' * (513 * 1024)}"}';
      expect(
        () => controller.importBackupJson(oversized),
        throwsFormatException,
      );
    });

    test('deleteAllLocalData resets controller state and storage', () async {
      final storage = LocalStorage();
      final controller = TutorController(storage: storage);
      await controller.init();
      await controller.setDefaultSlowTts(true);
      await controller.toggleSavedPhrase(
        nativeScript: 'ನಮಸ್ಕಾರ',
        transliteration: 'Namaskara',
        meaning: 'Hello',
      );
      await controller.recordPracticeToday();

      await controller.deleteAllLocalData();

      expect(controller.savedPhrases, isEmpty);
      expect(controller.streakCount, 0);
      expect(controller.defaultSlowTts, isFalse);
      expect(await storage.getDefaultSlowTts(), isFalse);
      expect(await storage.getSavedPhrases(), isEmpty);
    });
  });
}
