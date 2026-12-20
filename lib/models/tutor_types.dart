import 'package:material_ui/material_ui.dart';

enum TutorLanguage {
  kannada,
  hindi,
  tamil,
  malayalam,
  telugu;

  String get displayName => switch (this) {
        TutorLanguage.kannada => 'Kannada',
        TutorLanguage.hindi => 'Hindi',
        TutorLanguage.tamil => 'Tamil',
        TutorLanguage.malayalam => 'Malayalam',
        TutorLanguage.telugu => 'Telugu',
      };

  String get nativeLabel => switch (this) {
        TutorLanguage.kannada => 'ಕನ್ನಡ',
        TutorLanguage.hindi => 'हिन्दी',
        TutorLanguage.tamil => 'தமிழ்',
        TutorLanguage.malayalam => 'മലയാളം',
        TutorLanguage.telugu => 'తెలుగు',
      };

  String get ttsLocale => switch (this) {
        TutorLanguage.kannada => 'kn-IN',
        TutorLanguage.hindi => 'hi-IN',
        TutorLanguage.tamil => 'ta-IN',
        TutorLanguage.malayalam => 'ml-IN',
        TutorLanguage.telugu => 'te-IN',
      };

  String get sttLocale => ttsLocale;

  String get dialectContext => switch (this) {
        TutorLanguage.kannada =>
          'spoken Karnataka Kannada (Bengaluru/Mysuru everyday conversational style)',
        TutorLanguage.hindi => 'natural everyday conversational Hindi',
        TutorLanguage.tamil =>
          'natural everyday spoken Tamil (Chennai/Tamil Nadu conversational style)',
        TutorLanguage.malayalam =>
          'natural everyday spoken Malayalam (Kerala conversational style)',
        TutorLanguage.telugu =>
          'natural everyday spoken Telugu (Hyderabad/Andhra/Telangana conversational style)',
      };

  List<String> get starterPrompts => [
        'Translate "Where is the nearest metro?" to $displayName',
        'Teach me 3 polite $displayName greetings',
        'How do I ask for the price in $displayName?',
      ];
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
  final int score;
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
      tip: (json['pronunciation_tip'] ?? 'Keep practicing clear vowel endings!')
          .toString(),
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
  final String category;
  final Color accentColor;
  final IconData icon;
  final String aiCharacter;
  final String locationContext;

  const RoleplayScenario({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.accentColor,
    required this.icon,
    required this.aiCharacter,
    required this.locationContext,
  });
}

class SavedPhrase {
  final String id;
  final TutorLanguage language;
  final String nativeScript;
  final String transliteration;
  final String meaning;
  final DateTime savedAt;
  final int repetitions;
  final int intervalDays;
  final double easeFactor;
  final DateTime nextReviewAt;

  SavedPhrase({
    required this.id,
    required this.language,
    required this.nativeScript,
    required this.transliteration,
    required this.meaning,
    required this.savedAt,
    this.repetitions = 0,
    this.intervalDays = 0,
    this.easeFactor = 2.5,
    DateTime? nextReviewAt,
  }) : nextReviewAt = nextReviewAt ?? savedAt;

  bool get isDueForReview => !DateTime.now().isBefore(nextReviewAt);

  SavedPhrase recordReview({required bool remembered}) {
    final int nextReps;
    final int nextInterval;
    final double nextEase;

    if (remembered) {
      nextReps = repetitions + 1;
      nextInterval = switch (nextReps) {
        1 => 1,
        2 => 3,
        _ => (intervalDays * easeFactor).round().clamp(3, 90),
      };
      nextEase = (easeFactor + 0.1).clamp(1.3, 3.0);
    } else {
      nextReps = 0;
      nextInterval = 1;
      nextEase = (easeFactor - 0.2).clamp(1.3, 3.0);
    }

    return SavedPhrase(
      id: id,
      language: language,
      nativeScript: nativeScript,
      transliteration: transliteration,
      meaning: meaning,
      savedAt: savedAt,
      repetitions: nextReps,
      intervalDays: nextInterval,
      easeFactor: nextEase,
      nextReviewAt: DateTime.now().add(Duration(days: nextInterval)),
    );
  }

  factory SavedPhrase.fromJson(Map<String, dynamic> json) {
    final langName = (json['language'] ?? '').toString();
    final lang = TutorLanguage.values.firstWhere(
      (e) => e.name == langName,
      orElse: () => TutorLanguage.kannada,
    );
    final savedAt = DateTime.tryParse((json['saved_at'] ?? '').toString()) ??
        DateTime.now();
    return SavedPhrase(
      id: (json['id'] ?? '').toString(),
      language: lang,
      nativeScript: (json['native_script'] ?? '').toString(),
      transliteration: (json['transliteration'] ?? '').toString(),
      meaning: (json['meaning'] ?? '').toString(),
      savedAt: savedAt,
      repetitions: (json['repetitions'] as num?)?.toInt() ?? 0,
      intervalDays: (json['interval_days'] as num?)?.toInt() ?? 0,
      easeFactor: (json['ease_factor'] as num?)?.toDouble() ?? 2.5,
      nextReviewAt: DateTime.tryParse((json['next_review_at'] ?? '').toString()) ??
          savedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'language': language.name,
        'native_script': nativeScript,
        'transliteration': transliteration,
        'meaning': meaning,
        'saved_at': savedAt.toIso8601String(),
        'repetitions': repetitions,
        'interval_days': intervalDays,
        'ease_factor': easeFactor,
        'next_review_at': nextReviewAt.toIso8601String(),
      };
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
  final List<LessonItem> vocabulary;
  final List<LessonItem> phrases;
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
                'native_script': switch (language) {
                  TutorLanguage.kannada => 'ನಮಸ್ಕಾರ, ಹೇಗಿದ್ದೀರಾ?',
                  TutorLanguage.hindi => 'नमस्ते, आप कैसे हैं?',
                  TutorLanguage.tamil => 'வணக்கம், எப்படி இருக்கிறீர்கள்?',
                  TutorLanguage.malayalam => 'നമസ്കാരം, സുഖമാണോ?',
                  TutorLanguage.telugu => 'నమస్కారం, ఎలా ఉన్నారు?',
                },
                'transliteration': switch (language) {
                  TutorLanguage.kannada => 'Namaskara, hegiddira?',
                  TutorLanguage.hindi => 'Namaste, aap kaise hain?',
                  TutorLanguage.tamil => 'Vanakkam, eppadi irukkireergal?',
                  TutorLanguage.malayalam => 'Namaskaram, sughamaano?',
                  TutorLanguage.telugu => 'Namaskaram, ela unnaru?',
                },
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
