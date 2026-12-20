import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/tutor_types.dart';

class GeminiResponse {
  final String reply;
  final String? ttsLines;
  final PronunciationFeedback? pronunciationFeedback;

  const GeminiResponse({
    required this.reply,
    this.ttsLines,
    this.pronunciationFeedback,
  });
}

class GeminiService {
  final http.Client? _client;

  GeminiService({http.Client? client}) : _client = client;

  static const List<String> _models = [
    'gemini-3.5-flash-lite',
    'gemini-3.8-flash',
  ];

  Future<http.Response> _postGenerateContent({
    required String apiKey,
    required Map<String, dynamic> body,
    String? preferredModel,
  }) async {
    final modelOrder = <String>[
      if (preferredModel != null && preferredModel.isNotEmpty) preferredModel,
      ..._models.where((m) => m != preferredModel),
    ];
    http.Response? lastResponse;
    final headers = {
      'Content-Type': 'application/json',
      'x-goog-api-key': apiKey.trim(),
    };
    final encodedBody = jsonEncode(body);

    for (final model in modelOrder) {
      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
      );
      for (var attempt = 0; attempt < 2; attempt++) {
        final client = _client;
        final Future<http.Response> request = client != null
            ? client.post(url, headers: headers, body: encodedBody)
            : http.post(url, headers: headers, body: encodedBody);
        final response =
            await request.timeout(const Duration(seconds: 30));

        if (response.statusCode == 200) {
          return response;
        }
        // Fail fast on auth/bad-request errors (do not retry/fallback).
        if (response.statusCode != 503 &&
            response.statusCode != 429 &&
            response.statusCode != 404) {
          return response;
        }
        if (response.statusCode == 404) {
          lastResponse ??= response;
          break; // Try next fallback model without overwriting a 503/429.
        }
        lastResponse = response;
        if (attempt == 0) {
          await Future<void>.delayed(const Duration(milliseconds: 1500));
        }
      }
    }
    return lastResponse!;
  }

  String _buildSystemInstruction({
    required TutorLanguage language,
    required ProficiencyLevel level,
    RoleplayScenario? roleplay,
  }) {
    final langName = language.displayName;
    final nativeName = language.nativeLabel;
    final dialect = language.dialectContext;

    final roleplayBlock = roleplay == null
        ? 'Mode: Free Chat Language Tutor.'
        : '''
Mode: Interactive Local Roleplay.
Your Character: ${roleplay.aiCharacter}.
Setting: ${roleplay.locationContext}
Stay in character during the conversation while still acting as a supportive $langName tutor.''';

    return '''
You are BhasaVyas, an interactive voice, translation, and language tutor for $langName ($nativeName).
Target dialect: $dialect.
Learner proficiency: ${level.label}. ${level.promptGuidance}
$roleplayBlock

STRICT RULES (NEVER BREAK THESE):
1. LANGUAGE & TRANSLATION SCOPE: You are an exclusive language tutor and translator for Kannada, Hindi, Tamil, Malayalam, Telugu, and English. ALWAYS help with general conversation, grammar questions, and ANY translation requests (translating words, sentences, or phrases between English and $langName, or between these Indian languages). Politely decline only completely unrelated topics (such as coding, math, or general trivia) and steer back to language practice.
2. REQUIRED 3-LINE PHRASE FORMAT: Every $langName phrase or sentence you teach or say MUST be formatted in three clear lines:
   Line 1: Native Script ($nativeName)
   Line 2: English Transliteration (e.g., Nimma hesaru enu?)
   Line 3: English Meaning (e.g., What is your name?)
3. TONE & STYLE: Keep replies warm, encouraging, concise, and natural to $dialect.
4. MANDATORY FOLLOW-UP: End EVERY message with a follow-up question or practice prompt in $langName (also formatted in the 3-line format above) so the learner can reply.
''';
  }

  Future<GeminiResponse> sendMessage({
    required String apiKey,
    required TutorLanguage language,
    required ProficiencyLevel level,
    required List<ChatMessage> history,
    required String userText,
    required bool isVoiceMessage,
    RoleplayScenario? roleplay,
    String? preferredModel,
  }) async {
    if (apiKey.trim().isEmpty) {
      throw Exception('Missing Gemini API key. Please add your key in Settings.');
    }

    final systemInstruction = _buildSystemInstruction(
      language: language,
      level: level,
      roleplay: roleplay,
    );

    final contents = <Map<String, dynamic>>[];
    // Include recent conversation turns (up to last 12 messages) without
    // assistant/model prefilling: always start on a user turn and alternate.
    final recentHistory =
        history.length > 12 ? history.sublist(history.length - 12) : history;
    for (final msg in recentHistory) {
      if (msg.isError || msg.text.trim().isEmpty) continue;
      final role = msg.isUser ? 'user' : 'model';
      if (contents.isEmpty && role != 'user') continue;
      if (contents.isNotEmpty && contents.last['role'] == role) continue;
      contents.add({
        'role': role,
        'parts': [
          {'text': msg.text}
        ],
      });
    }
    if (contents.isNotEmpty && contents.last['role'] == 'user') {
      contents.removeLast();
    }

    final promptText = isVoiceMessage
        ? '''
The learner spoke this via microphone (transcribed speech): "$userText"
(Note: They may speak in ${language.displayName}, Kanglish/Hinglish, or English.)

Respond in JSON with this exact schema:
{
  "reply": "<Your full encouraging tutor reply following all STRICT RULES, including the 3-line format for every ${language.displayName} phrase and ending with a 3-line follow-up prompt>",
  "tts_lines": "<Only the ${language.displayName} native-script sentences from your reply, separated by spaces, so text-to-speech can read them clearly>",
  "pronunciation_score": <integer from 1 to 10 evaluating clarity, word choice, and naturalness of what they spoke>,
  "pronunciation_tip": "<1 concise sentence naming specific syllables or words to improve>"
}'''
        : '''
The learner typed: "$userText"

Respond in JSON with this exact schema:
{
  "reply": "<Your full encouraging tutor reply following all STRICT RULES, including the 3-line format for every ${language.displayName} phrase and ending with a 3-line follow-up prompt>",
  "tts_lines": "<Only the ${language.displayName} native-script sentences from your reply, separated by spaces, so text-to-speech can read them clearly>"
}''';

    contents.add({
      'role': 'user',
      'parts': [
        {'text': promptText}
      ],
    });

    final body = {
      'systemInstruction': {
        'parts': [
          {'text': systemInstruction}
        ]
      },
      'contents': contents,
      'generationConfig': {
        'responseMimeType': 'application/json',
      },
    };

    final response = await _postGenerateContent(
      apiKey: apiKey,
      body: body,
      preferredModel: preferredModel,
    );

    if (response.statusCode != 200) {
      throw Exception(_extractErrorMessage(response));
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final rawText = _extractCandidateText(decoded);
    final parsed = _tryParseJsonMap(rawText);

    if (parsed != null && parsed['reply'] != null) {
      return GeminiResponse(
        reply: parsed['reply'].toString().trim(),
        ttsLines: parsed['tts_lines']?.toString().trim(),
        pronunciationFeedback: isVoiceMessage
            ? PronunciationFeedback.fromJson(parsed)
            : null,
      );
    }

    return GeminiResponse(
      reply: rawText.trim(),
      ttsLines: rawText.trim(),
      pronunciationFeedback: isVoiceMessage
          ? const PronunciationFeedback(
              score: 7,
              tip: 'Try speaking a bit slower and emphasize each vowel ending.',
            )
          : null,
    );
  }

  Future<DailyLesson> generateDailyLesson({
    required String apiKey,
    required TutorLanguage language,
    required ProficiencyLevel level,
    required String dateKey,
    String? preferredModel,
    List<String> focusTips = const [],
    List<String> recentRoleplays = const [],
  }) async {
    if (apiKey.trim().isEmpty) {
      throw Exception('Missing Gemini API key. Please add your key in Settings.');
    }

    final personalization = [
      if (focusTips.isNotEmpty)
        'Recent pronunciation focus areas to reinforce: ${focusTips.join("; ")}.',
      if (recentRoleplays.isNotEmpty)
        'Recent roleplay situations the learner practiced: ${recentRoleplays.join(", ")}.',
    ].join('\n');

    final prompt = '''
Generate a fresh 5-minute daily bite-sized ${language.displayName} (${language.nativeLabel}) lesson for a ${level.label} learner.
Dialect: ${language.dialectContext}.
${level.promptGuidance}
$personalization

Return valid JSON with this exact schema:
{
  "topic_title": "<Short practical theme, e.g., Morning Chai & Greetings>",
  "vocabulary": [
    {
      "native_script": "<word in ${language.nativeLabel}>",
      "transliteration": "<English transliteration>",
      "meaning": "<English meaning>",
      "usage_note": "<very short 4-8 word tip>"
    }
  ],
  "phrases": [
    {
      "native_script": "<phrase in ${language.nativeLabel}>",
      "transliteration": "<English transliteration>",
      "meaning": "<English meaning>",
      "usage_note": "<when to use it>"
    }
  ],
  "speaking_quiz": {
    "native_script": "<1 short practical sentence to repeat aloud>",
    "transliteration": "<English transliteration>",
    "meaning": "<English meaning>"
  }
}
Requirements:
- "vocabulary" MUST have exactly 5 items.
- "phrases" MUST have exactly 2 items.
''';

    final body = {
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': prompt}
          ]
        }
      ],
      'generationConfig': {
        'responseMimeType': 'application/json',
      },
    };

    final response = await _postGenerateContent(
      apiKey: apiKey,
      body: body,
      preferredModel: preferredModel,
    );

    if (response.statusCode != 200) {
      throw Exception(_extractErrorMessage(response));
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final rawText = _extractCandidateText(decoded);
    final parsed = _tryParseJsonMap(rawText);
    if (parsed == null) {
      throw Exception('Could not parse daily lesson response from Gemini.');
    }

    return DailyLesson.fromJson(
      parsed,
      dateKey: dateKey,
      language: language,
      level: level,
    );
  }

  Future<List<LessonItem>> suggestRoleplayHints({
    required String apiKey,
    required TutorLanguage language,
    required ProficiencyLevel level,
    required RoleplayScenario scenario,
    required String lastAiMessage,
    String? preferredModel,
  }) async {
    if (apiKey.trim().isEmpty) {
      throw Exception('Missing Gemini API key. Please add your key in Settings.');
    }

    final prompt = '''
The learner is in a ${language.displayName} (${language.nativeLabel}) roleplay: ${scenario.title} with ${scenario.aiCharacter}.
Level: ${level.label}.
The character just said:
"$lastAiMessage"

Suggest 2 natural, helpful replies the learner can say next.
Return valid JSON:
{
  "hints": [
    {
      "native_script": "<reply in ${language.nativeLabel}>",
      "transliteration": "<English transliteration>",
      "meaning": "<English meaning>"
    }
  ]
}''';

    final body = {
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': prompt}
          ]
        }
      ],
      'generationConfig': {
        'responseMimeType': 'application/json',
      },
    };

    final response = await _postGenerateContent(
      apiKey: apiKey,
      body: body,
      preferredModel: preferredModel,
    );
    if (response.statusCode != 200) {
      throw Exception(_extractErrorMessage(response));
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final parsed = _tryParseJsonMap(_extractCandidateText(decoded));
    final rawHints = (parsed?['hints'] as List<dynamic>? ?? []);
    return rawHints
        .map((e) => LessonItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .take(2)
        .toList();
  }

  Future<PronunciationFeedback> evaluateQuizAttempt({
    required String apiKey,
    required TutorLanguage language,
    required LessonItem target,
    required String spokenText,
    String? preferredModel,
  }) async {
    if (apiKey.trim().isEmpty) {
      throw Exception('Missing Gemini API key. Please add your key in Settings.');
    }

    final prompt = '''
The learner is practicing ${language.displayName} (${language.nativeLabel}).
Target phrase:
- Native: ${target.nativeScript}
- Transliteration: ${target.transliteration}
- Meaning: ${target.meaning}

What the microphone transcribed: "$spokenText"

Evaluate their attempt and return JSON:
{
  "pronunciation_score": <integer 1 to 10>,
  "pronunciation_tip": "<1-2 encouraging sentences naming specific syllables or words to improve>"
}''';

    final body = {
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': prompt}
          ]
        }
      ],
      'generationConfig': {
        'responseMimeType': 'application/json',
      },
    };

    final response = await _postGenerateContent(
      apiKey: apiKey,
      body: body,
      preferredModel: preferredModel,
    );

    if (response.statusCode != 200) {
      throw Exception(_extractErrorMessage(response));
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final rawText = _extractCandidateText(decoded);
    final parsed = _tryParseJsonMap(rawText);
    if (parsed == null) {
      return const PronunciationFeedback(
        score: 7,
        tip: 'Good effort! Focus on clear syllable stress and try once more.',
      );
    }
    return PronunciationFeedback.fromJson(parsed);
  }

  /// Returns `null` if the key is valid, or an error message if Gemini rejected it.
  Future<String?> testApiKey(String apiKey, {String? preferredModel}) async {
    final response = await _postGenerateContent(
      apiKey: apiKey,
      preferredModel: preferredModel,
      body: {
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': 'Reply with OK'}
            ]
          }
        ],
      },
    );
    if (response.statusCode == 200) return null;
    return _extractErrorMessage(response);
  }

  String _extractCandidateText(Map<String, dynamic> decoded) {
    final candidates = decoded['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw Exception('No response returned from Gemini.');
    }
    final content = candidates.first['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>?;
    if (parts == null || parts.isEmpty) {
      throw Exception('Empty response parts from Gemini.');
    }
    return (parts.first['text'] ?? '').toString();
  }

  Map<String, dynamic>? _tryParseJsonMap(String raw) {
    try {
      final cleaned = raw
          .replaceAll(RegExp(r'^```json\s*', multiLine: true), '')
          .replaceAll(RegExp(r'^```\s*', multiLine: true), '')
          .trim();
      final decoded = jsonDecode(cleaned);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return null;
  }

  String _extractErrorMessage(http.Response response) {
    try {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final err = decoded['error'] as Map<String, dynamic>?;
      if (err != null && err['message'] != null) {
        return 'Gemini API (${response.statusCode}): ${err['message']}';
      }
    } catch (_) {}
    return 'Gemini API error (${response.statusCode}).';
  }
}
