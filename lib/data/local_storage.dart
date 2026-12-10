import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/tutor_types.dart';

/// Encapsulates all local SharedPreferences persistence for BhasaVyas.
class LocalStorage {
  static const _kApiKey = 'gemini_api_key';
  static const _kLanguage = 'tutor_language';
  static const _kLevel = 'proficiency_level';
  static const _kAutoSpeak = 'auto_speak_replies';
  static const _kSpeechInputMode = 'speech_input_mode';
  static const _kSelectedModel = 'selected_gemini_model';
  static const _kFreeChatHistory = 'free_chat_history';
  static const _kRoleplayPrefix = 'roleplay_history_';
  static const _kSavedPhrases = 'saved_phrases';
  static const _kStreakCount = 'daily_streak_count';
  static const _kLastPracticeDate = 'last_practice_date';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<String> getApiKey() async =>
      (await _prefs).getString(_kApiKey) ?? '';

  Future<void> setApiKey(String value) async =>
      (await _prefs).setString(_kApiKey, value);

  Future<TutorLanguage> getLanguage() async {
    final name = (await _prefs).getString(_kLanguage);
    return TutorLanguage.values.firstWhere(
      (e) => e.name == name,
      orElse: () => TutorLanguage.kannada,
    );
  }

  Future<void> setLanguage(TutorLanguage lang) async =>
      (await _prefs).setString(_kLanguage, lang.name);

  Future<ProficiencyLevel> getLevel() async {
    final name = (await _prefs).getString(_kLevel);
    return ProficiencyLevel.values.firstWhere(
      (e) => e.name == name,
      orElse: () => ProficiencyLevel.beginner,
    );
  }

  Future<void> setLevel(ProficiencyLevel level) async =>
      (await _prefs).setString(_kLevel, level.name);

  Future<bool> getAutoSpeak() async =>
      (await _prefs).getBool(_kAutoSpeak) ?? true;

  Future<void> setAutoSpeak(bool value) async =>
      (await _prefs).setBool(_kAutoSpeak, value);

  Future<String?> getSpeechInputMode() async =>
      (await _prefs).getString(_kSpeechInputMode);

  Future<void> setSpeechInputMode(String mode) async =>
      (await _prefs).setString(_kSpeechInputMode, mode);

  Future<String?> getSelectedModel() async =>
      (await _prefs).getString(_kSelectedModel);

  Future<void> setSelectedModel(String model) async =>
      (await _prefs).setString(_kSelectedModel, model);

  Future<List<ChatMessage>> getFreeChatHistory() async {
    final raw = (await _prefs).getString(_kFreeChatHistory);
    return _decodeMessages(raw);
  }

  Future<void> saveFreeChatHistory(List<ChatMessage> messages) async {
    final trimmed =
        messages.length > 40 ? messages.sublist(messages.length - 40) : messages;
    await (await _prefs).setString(
      _kFreeChatHistory,
      jsonEncode(trimmed.map((m) => m.toJson()).toList()),
    );
  }

  Future<Set<String>> getSavedRoleplayIds() async {
    final prefs = await _prefs;
    return prefs
        .getKeys()
        .where((k) => k.startsWith(_kRoleplayPrefix))
        .map((k) => k.substring(_kRoleplayPrefix.length))
        .toSet();
  }

  Future<List<ChatMessage>> getRoleplayHistory(String scenarioId) async {
    final raw = (await _prefs).getString('$_kRoleplayPrefix$scenarioId');
    return _decodeMessages(raw);
  }

  Future<void> saveRoleplayHistory(
    String scenarioId,
    List<ChatMessage> messages,
  ) async {
    final trimmed =
        messages.length > 40 ? messages.sublist(messages.length - 40) : messages;
    await (await _prefs).setString(
      '$_kRoleplayPrefix$scenarioId',
      jsonEncode(trimmed.map((m) => m.toJson()).toList()),
    );
  }

  Future<void> clearRoleplayHistory(String scenarioId) async =>
      (await _prefs).remove('$_kRoleplayPrefix$scenarioId');

  Future<List<SavedPhrase>> getSavedPhrases() async {
    final raw = (await _prefs).getString(_kSavedPhrases);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => SavedPhrase.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSavedPhrases(List<SavedPhrase> phrases) async {
    await (await _prefs).setString(
      _kSavedPhrases,
      jsonEncode(phrases.map((p) => p.toJson()).toList()),
    );
  }

  Future<(int, String?)> getStreak() async {
    final prefs = await _prefs;
    return (prefs.getInt(_kStreakCount) ?? 0, prefs.getString(_kLastPracticeDate));
  }

  Future<void> saveStreak(int count, String dateKey) async {
    final prefs = await _prefs;
    await prefs.setInt(_kStreakCount, count);
    await prefs.setString(_kLastPracticeDate, dateKey);
  }

  Future<DailyLesson?> getCachedDailyLesson({
    required String dateKey,
    required TutorLanguage language,
    required ProficiencyLevel level,
  }) async {
    final key = 'daily_lesson_${dateKey}_${language.name}_${level.name}';
    final raw = (await _prefs).getString(key);
    if (raw == null) return null;
    try {
      return DailyLesson.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
        dateKey: dateKey,
        language: language,
        level: level,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveDailyLesson(DailyLesson lesson) async {
    final key =
        'daily_lesson_${lesson.dateKey}_${lesson.language.name}_${lesson.level.name}';
    await (await _prefs).setString(key, jsonEncode(lesson.toJson()));
  }

  Future<int?> getDailyLessonScore({
    required String dateKey,
    required TutorLanguage language,
    required ProficiencyLevel level,
  }) async {
    final key = 'daily_lesson_score_${dateKey}_${language.name}_${level.name}';
    return (await _prefs).getInt(key);
  }

  Future<void> saveDailyLessonScore({
    required String dateKey,
    required TutorLanguage language,
    required ProficiencyLevel level,
    required int score,
  }) async {
    final key = 'daily_lesson_score_${dateKey}_${language.name}_${level.name}';
    await (await _prefs).setInt(key, score);
  }

  List<ChatMessage> _decodeMessages(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }
}
