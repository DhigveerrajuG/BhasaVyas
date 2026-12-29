import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/tutor_types.dart';

/// Encapsulates all local persistence for BhasaVyas, storing the Gemini API key
/// in encrypted platform storage (Android Keystore / iOS Keychain).
class LocalStorage {
  final FlutterSecureStorage _secureStorage;

  LocalStorage({FlutterSecureStorage? secureStorage})
      : _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );
  static const _kApiKey = 'gemini_api_key';
  static const _kLanguage = 'tutor_language';
  static const _kLevel = 'proficiency_level';
  static const _kAutoSpeak = 'auto_speak_replies';
  static const _kDefaultSlowTts = 'tts_default_slow';
  static const _kSpeechInputMode = 'speech_input_mode';
  static const _kSelectedModel = 'selected_gemini_model';
  static const _kFreeChatHistory = 'free_chat_history';
  static const _kRoleplayPrefix = 'roleplay_history_';
  static const _kSavedPhrases = 'saved_phrases';
  static const _kStreakCount = 'daily_streak_count';
  static const _kLastPracticeDate = 'last_practice_date';
  static const _kOnboardingCompleted = 'onboarding_completed';
  static const _kPracticeDates = 'practice_dates_list';
  static const _kPronunciationScores = 'pronunciation_scores_list';
  static const _kReminderEnabled = 'daily_reminder_enabled';
  static const _kReminderHour = 'daily_reminder_hour';
  static const _kReminderMinute = 'daily_reminder_minute';
  static const _kRecentWeakTips = 'recent_weak_tips';
  static const _kLastSeenAppVersion = 'last_seen_app_version';
  static const _kLastSeenTermsRevision = 'last_seen_terms_revision';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<String> getApiKey() async {
    try {
      final secure = await _secureStorage.read(key: _kApiKey);
      if (secure != null && secure.isNotEmpty) return secure;

      final prefs = await _prefs;
      final legacy = prefs.getString(_kApiKey) ?? '';
      if (legacy.isNotEmpty) {
        await _secureStorage.write(key: _kApiKey, value: legacy);
        await prefs.remove(_kApiKey);
      }
      return legacy;
    } on MissingPluginException {
      if (kReleaseMode) rethrow;
      return (await _prefs).getString(_kApiKey) ?? '';
    }
  }

  Future<void> setApiKey(String value) async {
    final trimmed = value.trim();
    try {
      if (trimmed.isEmpty) {
        await _secureStorage.delete(key: _kApiKey);
      } else {
        await _secureStorage.write(key: _kApiKey, value: trimmed);
      }
      await (await _prefs).remove(_kApiKey);
    } on MissingPluginException {
      if (kReleaseMode) rethrow;
      if (trimmed.isEmpty) {
        await (await _prefs).remove(_kApiKey);
      } else {
        await (await _prefs).setString(_kApiKey, trimmed);
      }
    }
  }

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

  Future<bool> getOnboardingCompleted() async =>
      (await _prefs).getBool(_kOnboardingCompleted) ?? false;

  Future<void> setOnboardingCompleted(bool value) async =>
      (await _prefs).setBool(_kOnboardingCompleted, value);

  Future<List<String>> getPracticeDates() async =>
      (await _prefs).getStringList(_kPracticeDates) ?? [];

  Future<void> addPracticeDate(String dateKey) async {
    final prefs = await _prefs;
    final list = List<String>.from(prefs.getStringList(_kPracticeDates) ?? []);
    if (!list.contains(dateKey)) {
      list.add(dateKey);
      if (list.length > 30) {
        list.removeRange(0, list.length - 30);
      }
      await prefs.setStringList(_kPracticeDates, list);
    }
  }

  Future<List<int>> getPronunciationScores() async {
    final raw = (await _prefs).getStringList(_kPronunciationScores) ?? [];
    return raw.map((e) => int.tryParse(e) ?? 0).where((e) => e > 0).toList();
  }

  Future<void> addPronunciationScore(int score) async {
    final prefs = await _prefs;
    final list =
        List<String>.from(prefs.getStringList(_kPronunciationScores) ?? []);
    list.add(score.toString());
    if (list.length > 20) {
      list.removeRange(0, list.length - 20);
    }
    await prefs.setStringList(_kPronunciationScores, list);
  }

  Future<void> restoreProgress({
    int? streakCount,
    String? lastPracticeDate,
    List<String>? practiceDates,
    List<int>? pronunciationScores,
  }) async {
    final prefs = await _prefs;
    if (streakCount != null) {
      await prefs.setInt(_kStreakCount, streakCount);
    }
    if (lastPracticeDate != null) {
      await prefs.setString(_kLastPracticeDate, lastPracticeDate);
    }
    if (practiceDates != null) {
      await prefs.setStringList(_kPracticeDates, practiceDates);
    }
    if (pronunciationScores != null) {
      await prefs.setStringList(
        _kPronunciationScores,
        pronunciationScores.map((s) => s.toString()).toList(),
      );
    }
  }

  Future<bool> getReminderEnabled() async =>
      (await _prefs).getBool(_kReminderEnabled) ?? false;

  Future<void> setReminderEnabled(bool value) async =>
      (await _prefs).setBool(_kReminderEnabled, value);

  Future<(int, int)> getReminderTime() async {
    final prefs = await _prefs;
    return (
      prefs.getInt(_kReminderHour) ?? 8,
      prefs.getInt(_kReminderMinute) ?? 30,
    );
  }

  Future<void> setReminderTime(int hour, int minute) async {
    final prefs = await _prefs;
    await prefs.setInt(_kReminderHour, hour);
    await prefs.setInt(_kReminderMinute, minute);
  }

  Future<List<String>> getRecentWeakTips() async =>
      (await _prefs).getStringList(_kRecentWeakTips) ?? [];

  Future<void> addWeakTip(String tip) async {
    final trimmed = tip.trim();
    if (trimmed.isEmpty) return;
    final prefs = await _prefs;
    final list = List<String>.from(prefs.getStringList(_kRecentWeakTips) ?? []);
    list.remove(trimmed);
    list.add(trimmed);
    if (list.length > 5) {
      list.removeRange(0, list.length - 5);
    }
    await prefs.setStringList(_kRecentWeakTips, list);
  }

  Future<(String?, String?)> getLastSeenNotice() async {
    final prefs = await _prefs;
    return (
      prefs.getString(_kLastSeenAppVersion),
      prefs.getString(_kLastSeenTermsRevision),
    );
  }

  Future<void> saveLastSeenNotice({
    required String appVersion,
    required String termsRevision,
  }) async {
    final prefs = await _prefs;
    await prefs.setString(_kLastSeenAppVersion, appVersion);
    await prefs.setString(_kLastSeenTermsRevision, termsRevision);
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

  Future<bool> getDefaultSlowTts() async =>
      (await _prefs).getBool(_kDefaultSlowTts) ?? false;

  Future<void> setDefaultSlowTts(bool value) async =>
      (await _prefs).setBool(_kDefaultSlowTts, value);

  Future<void> clearAllData() async {
    try {
      await _secureStorage.delete(key: _kApiKey);
    } on MissingPluginException {
      // Ignore in test environments without platform secure storage.
    }
    await (await _prefs).clear();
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
