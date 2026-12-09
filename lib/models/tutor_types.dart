import 'package:flutter/material.dart';

enum TutorLanguage {
  kannada,
  hindi;

  String get displayName => switch (this) {
        TutorLanguage.kannada => 'Kannada',
        TutorLanguage.hindi => 'Hindi',
      };

  String get nativeLabel => switch (this) {
        TutorLanguage.kannada => 'ಕನ್ನಡ',
        TutorLanguage.hindi => 'हिन्दी',
      };

  String get ttsLocale => switch (this) {
        TutorLanguage.kannada => 'kn-IN',
        TutorLanguage.hindi => 'hi-IN',
      };

  String get sttLocale => switch (this) {
        TutorLanguage.kannada => 'kn-IN',
        TutorLanguage.hindi => 'hi-IN',
      };

  String get dialectContext => switch (this) {
        TutorLanguage.kannada => 'spoken Karnataka Kannada (Bengaluru/Mysuru everyday conversational style)',
        TutorLanguage.hindi => 'natural everyday conversational Hindi',
      };
}

enum ProficiencyLevel {
  beginner,
  intermediate,
  conversational;

  String get label => switch (this) {
        ProficiencyLevel.beginner => 'Beginner',
        ProficiencyLevel.intermediate => 'Intermediate',
        ProficiencyLevel.conversational => 'Conversational',
      };

  String get promptGuidance => switch (this) {
        ProficiencyLevel.beginner =>
          'Keep sentences very short (3-6 words), use everyday survival vocabulary, and explain gently.',
        ProficiencyLevel.intermediate =>
          'Use natural everyday sentences (6-12 words) with polite/casual variations and common idioms.',
        ProficiencyLevel.conversational =>
          'Speak at a natural native-like pace with realistic local expressions, contractions, and rich follow-up questions.',
      };
}

class PronunciationFeedback {
  final int score; // 1 to 10
  final String tip;

  const PronunciationFeedback({
    required this.score,
    required this.tip,
  });

  factory PronunciationFeedback.fromJson(Map<String, dynamic> json) {
    final rawScore = json['pronunciation_score'];
    final parsedScore = rawScore is num ? rawScore.round().clamp(1, 10) : 7;
    return PronunciationFeedback(
      score: parsedScore,
      tip: (json['pronunciation_tip'] ?? 'Keep practicing clear vowel endings!').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'pronunciation_score': score,
        'pronunciation_tip': tip,
      };
}

class ChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final bool isVoiceMessage;
  final DateTime timestamp;
  final String? ttsText;
  final PronunciationFeedback? pronunciationFeedback;
  final bool isError;

  const ChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    this.isVoiceMessage = false,
    required this.timestamp,
    this.ttsText,
    this.pronunciationFeedback,
    this.isError = false,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final fb = json['pronunciation_feedback'];
    return ChatMessage(
      id: (json['id'] ?? '').toString(),
      text: (json['text'] ?? '').toString(),
      isUser: json['is_user'] == true,
      isVoiceMessage: json['is_voice_message'] == true,
      timestamp: DateTime.tryParse((json['timestamp'] ?? '').toString()) ??
          DateTime.now(),
      ttsText: json['tts_text']?.toString(),
      pronunciationFeedback: fb is Map<String, dynamic>
          ? PronunciationFeedback.fromJson(fb)
          : null,
      isError: json['is_error'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'is_user': isUser,
        'is_voice_message': isVoiceMessage,
        'timestamp': timestamp.toIso8601String(),
        if (ttsText != null) 'tts_text': ttsText,
        if (pronunciationFeedback != null)
          'pronunciation_feedback': pronunciationFeedback!.toJson(),
        'is_error': isError,
      };
}

class RoleplayScenario {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final String aiCharacter;
  final String locationContext;

  const RoleplayScenario({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.aiCharacter,
    required this.locationContext,
  });
}

class LessonItem {
  final String nativeScript;
  final String transliteration;
  final String meaning;
  final String? usageNote;

  const LessonItem({
    required this.nativeScript,
    required this.transliteration,
    required this.meaning,
    this.usageNote,
  });

  factory LessonItem.fromJson(Map<String, dynamic> json) {
    return LessonItem(
      nativeScript: (json['native_script'] ?? '').toString(),
      transliteration: (json['transliteration'] ?? '').toString(),
      meaning: (json['meaning'] ?? '').toString(),
      usageNote: json['usage_note']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'native_script': nativeScript,
        'transliteration': transliteration,
        'meaning': meaning,
        if (usageNote != null) 'usage_note': usageNote,
      };
}

class DailyLesson {
  final String dateKey;
  final TutorLanguage language;
  final ProficiencyLevel level;
  final String topicTitle;
  final List<LessonItem> vocabulary; // 5 words
  final List<LessonItem> phrases; // 2 phrases
  final LessonItem speakingQuizPhrase;

  const DailyLesson({
    required this.dateKey,
    required this.language,
    required this.level,
    required this.topicTitle,
    required this.vocabulary,
    required this.phrases,
    required this.speakingQuizPhrase,
  });

  factory DailyLesson.fromJson(
    Map<String, dynamic> json, {
    required String dateKey,
    required TutorLanguage language,
    required ProficiencyLevel level,
  }) {
    final vocabList = (json['vocabulary'] as List<dynamic>? ?? [])
        .map((e) => LessonItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final phraseList = (json['phrases'] as List<dynamic>? ?? [])
        .map((e) => LessonItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final quizMap = json['speaking_quiz'] as Map<String, dynamic>? ??
        (phraseList.isNotEmpty
            ? phraseList.first.toJson()
            : {
                'native_script': language == TutorLanguage.kannada ? 'ನಮಸ್ಕಾರ, ಹೇಗಿದ್ದೀರಾ?' : 'नमस्ते, आप कैसे हैं?',
                'transliteration': language == TutorLanguage.kannada ? 'Namaskara, hegiddira?' : 'Namaste, aap kaise hain?',
                'meaning': 'Hello, how are you?',
              });

    return DailyLesson(
      dateKey: dateKey,
      language: language,
      level: level,
      topicTitle: (json['topic_title'] ?? 'Everyday Essentials').toString(),
      vocabulary: vocabList,
      phrases: phraseList,
      speakingQuizPhrase: LessonItem.fromJson(quizMap),
    );
  }

  Map<String, dynamic> toJson() => {
        'topic_title': topicTitle,
        'vocabulary': vocabulary.map((e) => e.toJson()).toList(),
        'phrases': phrases.map((e) => e.toJson()).toList(),
        'speaking_quiz': speakingQuizPhrase.toJson(),
      };
}
