import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bheeshma/data/local_storage.dart';
import 'package:bheeshma/data/offline_phrases.dart';
import 'package:bheeshma/data/roleplay_scenarios.dart';
import 'package:bheeshma/models/tutor_types.dart';
import 'package:bheeshma/screens/home_screen.dart';
import 'package:bheeshma/screens/onboarding_screen.dart';
import 'package:bheeshma/screens/roleplay_chat_screen.dart';
import 'package:bheeshma/screens/saved_phrases_screen.dart';
import 'package:bheeshma/services/gemini_service.dart';
import 'package:bheeshma/state/tutor_controller.dart';

/// In-memory fake for flutter_secure_storage, which has no implementation in
/// the widget test environment and would otherwise hang on platform calls.
class FakeSecureStorage extends FlutterSecureStorage {
  final Map<String, String> _data = {};

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async =>
      _data[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value != null) _data[key] = value;
  }

  @override
  Future<void> delete({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _data.remove(key);
  }
}


Future<void> pumpFrames(WidgetTester tester, {int frames = 12}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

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

  group('LocalStorage round-trip serialization', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('ChatMessage free chat history round-trips all fields', () async {
      final storage = LocalStorage();
      final messages = [
        ChatMessage(
          id: 'm1',
          text: 'Namaskara',
          isUser: true,
          isVoiceMessage: true,
          timestamp: DateTime(2024, 5, 1, 10, 30),
        ),
        ChatMessage(
          id: 'm2',
          text: 'Hello back',
          isUser: false,
          timestamp: DateTime(2024, 5, 1, 10, 31),
          ttsText: 'Hello tts',
          pronunciationFeedback:
              const PronunciationFeedback(score: 8, tip: 'Nice vowels'),
          isError: true,
        ),
      ];
      await storage.saveFreeChatHistory(messages);
      final loaded = await storage.getFreeChatHistory();

      expect(loaded.length, 2);
      expect(loaded[0].id, 'm1');
      expect(loaded[0].isUser, isTrue);
      expect(loaded[0].isVoiceMessage, isTrue);
      expect(loaded[0].timestamp, DateTime(2024, 5, 1, 10, 30));
      expect(loaded[1].ttsText, 'Hello tts');
      expect(loaded[1].pronunciationFeedback?.score, 8);
      expect(loaded[1].pronunciationFeedback?.tip, 'Nice vowels');
      expect(loaded[1].isError, isTrue);
    });

    test('Roleplay history round-trips independently per scenario', () async {
      final storage = LocalStorage();
      await storage.saveRoleplayHistory('kannada_auto_rickshaw', [
        ChatMessage(
          id: 'r1',
          text: 'Auto chat',
          isUser: false,
          timestamp: DateTime(2024, 5, 2),
        ),
      ]);
      final loaded = await storage.getRoleplayHistory('kannada_auto_rickshaw');
      expect(loaded.length, 1);
      expect(loaded.first.text, 'Auto chat');
      expect(await storage.getRoleplayHistory('kannada_city_bus'), isEmpty);
      expect(await storage.getSavedRoleplayIds(),
          contains('kannada_auto_rickshaw'));
    });

    test('SavedPhrase round-trips SM-2 fields', () async {
      final storage = LocalStorage();
      final savedAt = DateTime(2024, 4, 20, 8);
      final nextReview = DateTime(2024, 4, 23, 8);
      final phrase = SavedPhrase(
        id: 'sp1',
        language: TutorLanguage.hindi,
        nativeScript: 'नमस्ते',
        transliteration: 'Namaste',
        meaning: 'Hello',
        savedAt: savedAt,
        repetitions: 2,
        intervalDays: 3,
        easeFactor: 2.6,
        nextReviewAt: nextReview,
      );
      await storage.saveSavedPhrases([phrase]);
      final loaded = await storage.getSavedPhrases();

      expect(loaded.length, 1);
      final p = loaded.first;
      expect(p.id, 'sp1');
      expect(p.language, TutorLanguage.hindi);
      expect(p.nativeScript, 'नमस्ते');
      expect(p.transliteration, 'Namaste');
      expect(p.meaning, 'Hello');
      expect(p.savedAt, savedAt);
      expect(p.repetitions, 2);
      expect(p.intervalDays, 3);
      expect(p.easeFactor, closeTo(2.6, 0.0001));
      expect(p.nextReviewAt, nextReview);
    });

    test('DailyLesson cache round-trips vocabulary, phrases, and quiz',
        () async {
      final storage = LocalStorage();
      const lesson = DailyLesson(
        dateKey: '2024-05-01',
        language: TutorLanguage.kannada,
        level: ProficiencyLevel.intermediate,
        topicTitle: 'Morning Chai',
        vocabulary: [
          LessonItem(
            nativeScript: 'ಚಹಾ',
            transliteration: 'chaha',
            meaning: 'tea',
            usageNote: 'Used everywhere',
          ),
        ],
        phrases: [
          LessonItem(
            nativeScript: 'ಒಂದು ಚಹಾ ಕೊಡಿ',
            transliteration: 'ondu chaha kodi',
            meaning: 'Give one tea',
          ),
        ],
        speakingQuizPhrase: LessonItem(
          nativeScript: 'ನಮಸ್ಕಾರ',
          transliteration: 'namaskara',
          meaning: 'hello',
        ),
      );
      await storage.saveDailyLesson(lesson);
      final loaded = await storage.getCachedDailyLesson(
        dateKey: '2024-05-01',
        language: TutorLanguage.kannada,
        level: ProficiencyLevel.intermediate,
      );

      expect(loaded, isNotNull);
      expect(loaded!.topicTitle, 'Morning Chai');
      expect(loaded.dateKey, '2024-05-01');
      expect(loaded.vocabulary.length, 1);
      expect(loaded.vocabulary.first.usageNote, 'Used everywhere');
      expect(loaded.phrases.first.transliteration, 'ondu chaha kodi');
      expect(loaded.speakingQuizPhrase.nativeScript, 'ನಮಸ್ಕಾರ');

      // Different key/date/level returns nothing.
      final missing = await storage.getCachedDailyLesson(
        dateKey: '2024-05-02',
        language: TutorLanguage.kannada,
        level: ProficiencyLevel.intermediate,
      );
      expect(missing, isNull);
    });
  });

  group('GeminiService retry and fallback', () {
    final successBody = jsonEncode({
      'candidates': [
        {
          'content': {
            'parts': [
              {'text': '{"reply": "Hi there", "tts_lines": "Hi"}'}
            ]
          }
        }
      ]
    });

    Future<Exception?> trySend(GeminiService service) async {
      try {
        await service.sendMessage(
          apiKey: 'key',
          language: TutorLanguage.kannada,
          level: ProficiencyLevel.beginner,
          history: const [],
          userText: 'hi',
          isVoiceMessage: false,
        );
        return null;
      } on Exception catch (e) {
        return e;
      }
    }

    test('succeeds on first model with 200 and parses reply', () async {
      final urls = <String>[];
      final service = GeminiService(
        client: MockClient((request) async {
          urls.add(request.url.toString());
          return http.Response(successBody, 200);
        }),
      );
      final response = await service.sendMessage(
        apiKey: 'key',
        language: TutorLanguage.kannada,
        level: ProficiencyLevel.beginner,
        history: const [],
        userText: 'hi',
        isVoiceMessage: false,
      );
      expect(response.reply, 'Hi there');
      expect(response.ttsLines, 'Hi');
      expect(urls.length, 1);
      expect(urls.first, contains('gemini-3.5-flash-lite'));
    });

    test('falls back from 503 on first model to second model', () async {
      final urls = <String>[];
      final service = GeminiService(
        client: MockClient((request) async {
          urls.add(request.url.toString());
          if (request.url.toString().contains('gemini-3.5-flash-lite')) {
            return http.Response('{"error": {"message": "overloaded"}}', 503);
          }
          return http.Response(successBody, 200);
        }),
      );
      final response = await service.sendMessage(
        apiKey: 'key',
        language: TutorLanguage.kannada,
        level: ProficiencyLevel.beginner,
        history: const [],
        userText: 'hi',
        isVoiceMessage: false,
      );
      expect(response.reply, 'Hi there');
      expect(urls.any((u) => u.contains('gemini-3.5-flash-lite')), isTrue);
      expect(urls.any((u) => u.contains('gemini-3.8-flash')), isTrue);
    }, timeout: const Timeout(Duration(seconds: 30)));

    test('retries 429 on the same model before falling back', () async {
      final urls = <String>[];
      final service = GeminiService(
        client: MockClient((request) async {
          urls.add(request.url.toString());
          return http.Response('{"error": {"message": "rate limited"}}', 429);
        }),
      );
      final error = await trySend(service);
      expect(error, isNotNull);
      expect(error.toString(), contains('429'));
      final liteCount =
          urls.where((u) => u.contains('gemini-3.5-flash-lite')).length;
      final flashCount =
          urls.where((u) => u.contains('gemini-3.8-flash')).length;
      // Each model gets up to 2 attempts.
      expect(liteCount, 2);
      expect(flashCount, 2);
    }, timeout: const Timeout(Duration(seconds: 30)));

    test('404 on first model moves to fallback model', () async {
      final urls = <String>[];
      final service = GeminiService(
        client: MockClient((request) async {
          urls.add(request.url.toString());
          if (request.url.toString().contains('gemini-3.5-flash-lite')) {
            return http.Response('{"error": {"message": "not found"}}', 404);
          }
          return http.Response(successBody, 200);
        }),
      );
      final response = await service.sendMessage(
        apiKey: 'key',
        language: TutorLanguage.kannada,
        level: ProficiencyLevel.beginner,
        history: const [],
        userText: 'hi',
        isVoiceMessage: false,
      );
      expect(response.reply, 'Hi there');
      final liteCount =
          urls.where((u) => u.contains('gemini-3.5-flash-lite')).length;
      expect(liteCount, 1, reason: '404 should not retry the same model');
    }, timeout: const Timeout(Duration(seconds: 30)));

    for (final code in [400, 403]) {
      test('fast-fails on $code without retry or fallback', () async {
        var callCount = 0;
        final service = GeminiService(
          client: MockClient((request) async {
            callCount++;
            return http.Response('{"error": {"message": "bad request"}}', code);
          }),
        );
        final error = await trySend(service);
        expect(error, isNotNull);
        expect(error.toString(), contains('$code'));
        expect(callCount, 1);
      }, timeout: const Timeout(Duration(seconds: 30)));
    }
  });

  group('SavedPhrasesScreen widget tests', () {
    Future<TutorController> buildControllerWithSaved() async {
      SharedPreferences.setMockInitialValues({});
      final controller = TutorController(
        storage: LocalStorage(secureStorage: FakeSecureStorage()),
      );
      // toggleSavedPhrase inserts at the front, so add the second card first.
      await controller.toggleSavedPhrase(
        nativeScript: 'ಧನ್ಯವಾದ',
        transliteration: 'Dhanyavada',
        meaning: 'Thank you',
      );
      await controller.toggleSavedPhrase(
        nativeScript: 'ನಮಸ್ಕಾರ',
        transliteration: 'Namaskara',
        meaning: 'Hello',
      );
      return controller;
    }

    testWidgets('tap reveals meaning and swipe right advances flashcard',
        (tester) async {
      final controller = await buildControllerWithSaved();
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: controller,
          child: const MaterialApp(home: Scaffold(body: SavedPhrasesScreen())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ನಮಸ್ಕಾರ'), findsOneWidget);
      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.text('Hello'), findsNothing);

      // Tap to reveal meaning.
      await tester.tap(find.text('ನಮಸ್ಕಾರ'));
      await tester.pumpAndSettle();
      expect(find.text('Hello'), findsOneWidget);
      expect(find.text('Namaskara'), findsOneWidget);
      expect(find.text('Listen'), findsOneWidget);

      // Swipe right (remembered). The phrase is no longer due, so the deck
      // shrinks to the remaining due phrase.
      await tester.fling(
        find.byType(Dismissible),
        const Offset(300, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('Due Today (1)'), findsOneWidget);
      expect(find.text('1 / 1'), findsOneWidget);
      expect(find.text('ಧನ್ಯವಾದ'), findsOneWidget);
      expect(controller.savedPhrases.length, 2);
      final reviewed =
          controller.savedPhrases.firstWhere((p) => p.nativeScript == 'ನಮಸ್ಕಾರ');
      expect(reviewed.repetitions, 1);
      expect(reviewed.intervalDays, 1);
    });

    testWidgets('swipe left marks practice again and advances card',
        (tester) async {
      final controller = await buildControllerWithSaved();
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: controller,
          child: const MaterialApp(home: Scaffold(body: SavedPhrasesScreen())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 / 2'), findsOneWidget);
      await tester.fling(
        find.byType(Dismissible),
        const Offset(-300, 0),
        1000,
      );
      await tester.pumpAndSettle();
      // Swipe left (practice again) resets repetitions and keeps a 1-day
      // interval; the deck now only contains the other due phrase.
      expect(find.text('1 / 1'), findsOneWidget);
      expect(find.text('ಧನ್ಯವಾದ'), findsOneWidget);
      final retried =
          controller.savedPhrases.firstWhere((p) => p.nativeScript == 'ನಮಸ್ಕಾರ');
      expect(retried.repetitions, 0);
      expect(retried.intervalDays, 1);
    });
  });

  group('RoleplayChatScreen reply hints', () {
    testWidgets('lightbulb opens bottom sheet with suggested replies',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final hintsBody = jsonEncode({
        'candidates': [
          {
            'content': {
              'parts': [
                {
                  'text': jsonEncode({
                    'hints': [
                      {
                        'native_script': 'ಎಷ್ಟು ಆಗುತ್ತೆ?',
                        'transliteration': 'Eshtu aagutte?',
                        'meaning': 'How much will it be?'
                      },
                      {
                        'native_script': 'ಸ್ವಲ್ಪ ಕಡಿಮೆ ಮಾಡಿ',
                        'transliteration': 'swalpa kadime maadi',
                        'meaning': 'Please reduce it a bit'
                      }
                    ]
                  })
                }
              ]
            }
          }
        ]
      });
      final gemini = GeminiService(
        client: MockClient(
          (request) async => http.Response.bytes(utf8.encode(hintsBody), 200, headers: {'content-type': 'application/json; charset=utf-8'}),
        ),
      );
      final controller = TutorController(
        storage: LocalStorage(secureStorage: FakeSecureStorage()),
        gemini: gemini,
      );
      await controller.saveApiKey('test-key');
      final scenario = getRoleplaysForLanguage(TutorLanguage.kannada).first;
      await controller.startRoleplayIfNeeded(scenario);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: controller,
          child: MaterialApp(home: RoleplayChatScreen(scenario: scenario)),
        ),
      );
      await pumpFrames(tester);

      await tester.tap(find.byTooltip('Suggest a reply'));
      await pumpFrames(tester);

      expect(find.text('Suggested Replies'), findsOneWidget);
      expect(find.text('ಎಷ್ಟು ಆಗುತ್ತೆ?'), findsOneWidget);
      expect(find.text('ಸ್ವಲ್ಪ ಕಡಿಮೆ ಮಾಡಿ'), findsOneWidget);
    }, timeout: const Timeout(Duration(seconds: 30)));

    testWidgets('tapping a hint dismisses sheet and sends it as user message',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final hintsBody = jsonEncode({
        'candidates': [
          {
            'content': {
              'parts': [
                {
                  'text': jsonEncode({
                    'hints': [
                      {
                        'native_script': 'ಎಷ್ಟು ಆಗುತ್ತೆ?',
                        'transliteration': 'Eshtu aagutte?',
                        'meaning': 'How much will it be?'
                      }
                    ]
                  })
                }
              ]
            }
          }
        ]
      });
      final chatBody = jsonEncode({
        'candidates': [
          {
            'content': {
              'parts': [
                {'text': '{"reply": "ಮೂವತ್ತು ರೂಪಾಯಿ", "tts_lines": "ಮೂವತ್ತು"}'}
              ]
            }
          }
        ]
      });
      var requestCount = 0;
      final gemini = GeminiService(
        client: MockClient((request) async {
          requestCount++;
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final hasSystemInstruction = body.containsKey('systemInstruction');
          return http.Response.bytes(
            utf8.encode(hasSystemInstruction ? chatBody : hintsBody),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      final controller = TutorController(
        storage: LocalStorage(secureStorage: FakeSecureStorage()),
        gemini: gemini,
      );
      await controller.saveApiKey('test-key');
      final scenario = getRoleplaysForLanguage(TutorLanguage.kannada).first;
      await controller.startRoleplayIfNeeded(scenario);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: controller,
          child: MaterialApp(home: RoleplayChatScreen(scenario: scenario)),
        ),
      );
      await pumpFrames(tester);

      await tester.tap(find.byTooltip('Suggest a reply'));
      await pumpFrames(tester);
      expect(find.text('Suggested Replies'), findsOneWidget);

      await tester.tap(find.text('ಎಷ್ಟು ಆಗುತ್ತೆ?'));
      await pumpFrames(tester);

      // Sheet dismissed and the hint text is sent as a user message.
      expect(find.text('Suggested Replies'), findsNothing);
      expect(find.text('ಎಷ್ಟು ಆಗುತ್ತೆ?'), findsOneWidget);
      expect(requestCount, greaterThanOrEqualTo(2));
    }, timeout: const Timeout(Duration(seconds: 30)));
  });
}
