import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/tutor_types.dart';
import '../services/gemini_service.dart';
import '../services/speech_service.dart';

enum SpeechInputMode {
  targetLanguage,
  englishIndia,
}

class TutorController extends ChangeNotifier {
  static const _kApiKeyPref = 'gemini_api_key';
  static const _kLanguagePref = 'tutor_language';
  static const _kLevelPref = 'proficiency_level';
  static const _kAutoSpeakPref = 'auto_speak_replies';
  static const _kSpeechInputModePref = 'speech_input_mode';
  static const _kFreeChatHistoryPref = 'free_chat_history';
  static const _kRoleplayHistoryPrefix = 'roleplay_history_';
  static const _kSavedPhrasesPref = 'saved_phrases';
  static const _kStreakCountPref = 'daily_streak_count';
  static const _kLastPracticeDatePref = 'last_practice_date';
  static const _kSelectedModelPref = 'selected_gemini_model';

  static const List<String> availableModels = [
    'gemini-3.5-flash-lite',
    'gemini-3.8-flash',
  ];

  final GeminiService _gemini = GeminiService();
  final SpeechService speech = SpeechService();

  TutorLanguage _language = TutorLanguage.kannada;
  ProficiencyLevel _level = ProficiencyLevel.beginner;
  SpeechInputMode _speechInputMode = SpeechInputMode.targetLanguage;
  bool _autoSpeak = true;
  String _apiKey = '';
  String _selectedModel = availableModels.first;

  final List<ChatMessage> _freeChatMessages = [];
  final Map<String, List<ChatMessage>> _roleplayChats = {};
  final List<SavedPhrase> _savedPhrases = [];
  final Set<String> _savedRoleplayIds = {};

  DailyLesson? _dailyLesson;
  int _streakCount = 0;
  String? _lastPracticeDate;
  bool _isTodayLessonCompleted = false;
  int? _todayBestQuizScore;
  bool _isLoadingLesson = false;
  String? _lessonError;

  bool _isSending = false;
  bool _isListening = false;
  double _soundLevel = 0.0;
  String _liveTranscript = '';
  String? _activeSpeakingId;
  bool _isSlowSpeaking = false;

  TutorLanguage get language => _language;
  ProficiencyLevel get level => _level;
  SpeechInputMode get speechInputMode => _speechInputMode;
  bool get autoSpeak => _autoSpeak;
  String get apiKey => _apiKey;
  String get selectedModel => _selectedModel;
  bool get hasApiKey => _apiKey.trim().isNotEmpty;

  List<ChatMessage> get freeChatMessages => List.unmodifiable(_freeChatMessages);
  List<SavedPhrase> get savedPhrases => List.unmodifiable(_savedPhrases);
  int get streakCount => _streakCount;
  bool get isTodayLessonCompleted => _isTodayLessonCompleted;
  int? get todayBestQuizScore => _todayBestQuizScore;
  DailyLesson? get dailyLesson => _dailyLesson;
  bool get isLoadingLesson => _isLoadingLesson;
  String? get lessonError => _lessonError;

  bool get isSending => _isSending;
  bool get isListening => _isListening;
  double get soundLevel => _soundLevel;
  String get liveTranscript => _liveTranscript;
  String? get activeSpeakingId => _activeSpeakingId;
  bool get isSlowSpeaking => _isSlowSpeaking;

  String get activeSttLocale => switch (_speechInputMode) {
        SpeechInputMode.targetLanguage => _language.sttLocale,
        SpeechInputMode.englishIndia => 'en-IN',
      };

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _apiKey = prefs.getString(_kApiKeyPref) ?? '';
    final langName = prefs.getString(_kLanguagePref);
    _language = TutorLanguage.values.firstWhere(
      (e) => e.name == langName,
      orElse: () => TutorLanguage.kannada,
    );
    final levelName = prefs.getString(_kLevelPref);
    _level = ProficiencyLevel.values.firstWhere(
      (e) => e.name == levelName,
      orElse: () => ProficiencyLevel.beginner,
    );
    _autoSpeak = prefs.getBool(_kAutoSpeakPref) ?? true;
    final savedModel = prefs.getString(_kSelectedModelPref);
    if (savedModel != null && availableModels.contains(savedModel)) {
      _selectedModel = savedModel;
    }
    final inputModeName = prefs.getString(_kSpeechInputModePref);
    if (inputModeName == SpeechInputMode.englishIndia.name) {
      _speechInputMode = SpeechInputMode.englishIndia;
    }

    _loadSavedFreeChat(prefs);
    _loadSavedPhrases(prefs);
    _loadStreak(prefs);
    for (final key in prefs.getKeys()) {
      if (key.startsWith(_kRoleplayHistoryPrefix)) {
        _savedRoleplayIds.add(key.substring(_kRoleplayHistoryPrefix.length));
      }
    }
    _seedWelcomeMessage();
    await _loadCachedDailyLesson();
    notifyListeners();
  }

  void _loadSavedPhrases(SharedPreferences prefs) {
    final raw = prefs.getString(_kSavedPhrasesPref);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      _savedPhrases.addAll(
        list.map((e) => SavedPhrase.fromJson(Map<String, dynamic>.from(e as Map))),
      );
    } catch (_) {}
  }

  void _loadStreak(SharedPreferences prefs) {
    _streakCount = prefs.getInt(_kStreakCountPref) ?? 0;
    _lastPracticeDate = prefs.getString(_kLastPracticeDatePref);
  }

  Future<void> recordPracticeToday() async {
    final today = _todayKey();
    if (_lastPracticeDate == today) return;

    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final yesterdayKey =
        '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';

    if (_lastPracticeDate == yesterdayKey) {
      _streakCount += 1;
    } else {
      _streakCount = 1;
    }
    _lastPracticeDate = today;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kStreakCountPref, _streakCount);
    await prefs.setString(_kLastPracticeDatePref, today);
  }

  bool isPhraseSaved(String nativeScript) {
    final key = nativeScript.trim();
    return _savedPhrases.any((p) => p.nativeScript.trim() == key);
  }

  Future<void> toggleSavedPhrase({
    required String nativeScript,
    required String transliteration,
    required String meaning,
  }) async {
    final key = nativeScript.trim();
    final existingIdx = _savedPhrases.indexWhere((p) => p.nativeScript.trim() == key);
    if (existingIdx >= 0) {
      _savedPhrases.removeAt(existingIdx);
    } else {
      _savedPhrases.insert(
        0,
        SavedPhrase(
          id: 'sp_${DateTime.now().microsecondsSinceEpoch}',
          language: _language,
          nativeScript: nativeScript.trim(),
          transliteration: transliteration.trim(),
          meaning: meaning.trim(),
          savedAt: DateTime.now(),
        ),
      );
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kSavedPhrasesPref,
      jsonEncode(_savedPhrases.map((p) => p.toJson()).toList()),
    );
  }

  Future<void> removeSavedPhrase(String id) async {
    _savedPhrases.removeWhere((p) => p.id == id);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kSavedPhrasesPref,
      jsonEncode(_savedPhrases.map((p) => p.toJson()).toList()),
    );
  }

  bool hasRoleplayHistory(String scenarioId) =>
      (_roleplayChats[scenarioId]?.length ?? 0) > 1 ||
      _savedRoleplayIds.contains(scenarioId);

  void _loadSavedFreeChat(SharedPreferences prefs) {
    final raw = prefs.getString(_kFreeChatHistoryPref);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      _freeChatMessages.addAll(
        list.map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e as Map))),
      );
    } catch (_) {}
  }

  Future<void> _saveFreeChat() async {
    final prefs = await SharedPreferences.getInstance();
    final toSave = _freeChatMessages.length > 40
        ? _freeChatMessages.sublist(_freeChatMessages.length - 40)
        : _freeChatMessages;
    await prefs.setString(
      _kFreeChatHistoryPref,
      jsonEncode(toSave.map((m) => m.toJson()).toList()),
    );
  }

  Future<void> _saveRoleplayChat(String scenarioId) async {
    final prefs = await SharedPreferences.getInstance();
    final list = _roleplayChats[scenarioId] ?? [];
    final toSave = list.length > 40 ? list.sublist(list.length - 40) : list;
    await prefs.setString(
      '$_kRoleplayHistoryPrefix$scenarioId',
      jsonEncode(toSave.map((m) => m.toJson()).toList()),
    );
  }

  void _seedWelcomeMessage() {
    if (_freeChatMessages.isNotEmpty) return;
    _freeChatMessages.add(_buildWelcomeMessage(_language));
  }

  ChatMessage _buildWelcomeMessage(TutorLanguage lang) {
    final (greetingNative, greetingTranslit, questionNative, questionTranslit) =
        switch (lang) {
      TutorLanguage.kannada => (
          'ನಮಸ್ಕಾರ! ಕನ್ನಡ ಕಲಿಯಲು ಸ್ವಾಗತ.',
          'Namaskara! Kannada kaliyalu swagata.',
          'ನಿಮ್ಮ ಹೆಸರು ಏನು?',
          'Nimma hesaru enu?',
        ),
      TutorLanguage.hindi => (
          'नमस्ते! हिन्दी सीखने में आपका स्वागत है।',
          'Namaste! Hindi seekhne mein aapka swagat hai.',
          'आपका नाम क्या है?',
          'Aapka naam kya hai?',
        ),
      TutorLanguage.tamil => (
          'வணக்கம்! தமிழ் கற்க வரவேற்கிறோம்.',
          'Vanakkam! Tamil karka varaverkirom.',
          'உங்கள் பெயர் என்ன?',
          'Ungal peyar enna?',
        ),
      TutorLanguage.malayalam => (
          'നമസ്കാരം! മലയാളം പഠിക്കാൻ സ്വാഗതം.',
          'Namaskaram! Malayalam padikkan swagatham.',
          'നിങ്ങളുടെ പേര് എന്താണ്?',
          'Ningalude peru enthanu?',
        ),
      TutorLanguage.telugu => (
          'నమస్కారం! తెలుగు నేర్చుకోవడానికి స్వాగతం.',
          'Namaskaram! Telugu nerchukovadaniki swagatam.',
          'మీ పేరు ఏమిటి?',
          'Mee peru emiti?',
        ),
    };

    return ChatMessage(
      id: 'welcome_${lang.name}_${DateTime.now().millisecondsSinceEpoch}',
      isUser: false,
      timestamp: DateTime.now(),
      ttsText: '$greetingNative $questionNative',
      text: '''Welcome to BhasaVyas! Let's practice everyday spoken ${lang.displayName}.

$greetingNative
$greetingTranslit
Hello! Welcome to learning ${lang.displayName}.

$questionNative
$questionTranslit
What is your name?''',
    );
  }

  Future<void> setLanguage(TutorLanguage newLang) async {
    if (_language == newLang) return;
    _language = newLang;
    await speech.stopSpeaking();
    _activeSpeakingId = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLanguagePref, newLang.name);

    _freeChatMessages.add(_buildWelcomeMessage(newLang));
    _dailyLesson = null;
    notifyListeners();
    await _loadCachedDailyLesson();
  }

  Future<void> setProficiencyLevel(ProficiencyLevel newLevel) async {
    if (_level == newLevel) return;
    _level = newLevel;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLevelPref, newLevel.name);
    _dailyLesson = null;
    notifyListeners();
    await _loadCachedDailyLesson();
  }

  Future<void> toggleSpeechInputMode() async {
    _speechInputMode = _speechInputMode == SpeechInputMode.targetLanguage
        ? SpeechInputMode.englishIndia
        : SpeechInputMode.targetLanguage;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSpeechInputModePref, _speechInputMode.name);
  }

  Future<void> toggleAutoSpeak() async {
    _autoSpeak = !_autoSpeak;
    if (!_autoSpeak) {
      await speech.stopSpeaking();
      _activeSpeakingId = null;
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAutoSpeakPref, _autoSpeak);
  }

  Future<void> saveApiKey(String key) async {
    _apiKey = key.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kApiKeyPref, _apiKey);
    notifyListeners();
  }

  Future<void> setSelectedModel(String model) async {
    if (!availableModels.contains(model) || _selectedModel == model) return;
    _selectedModel = model;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSelectedModelPref, model);
  }

  Future<String?> testApiKey(String key) =>
      _gemini.testApiKey(key, preferredModel: _selectedModel);

  List<ChatMessage> getRoleplayMessages(RoleplayScenario scenario) {
    return List.unmodifiable(_roleplayChats[scenario.id] ?? []);
  }

  Future<void> startRoleplayIfNeeded(RoleplayScenario scenario) async {
    if ((_roleplayChats[scenario.id] ?? []).isNotEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_kRoleplayHistoryPrefix${scenario.id}');
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        if (list.isNotEmpty) {
          _roleplayChats[scenario.id] = list
              .map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
          notifyListeners();
          return;
        }
      } catch (_) {}
    }

    final (openNative, openTranslit, openMeaning) = switch (_language) {
      TutorLanguage.kannada => (
          'ನಮಸ್ಕಾರ! ಹೇಗೆ ಸಹಾಯ ಮಾಡಲಿ?',
          'Namaskara! Hege sahaya madali?',
          'Hello! How can I help you?',
        ),
      TutorLanguage.hindi => (
          'नमस्ते! बताइए, क्या मदद करूँ?',
          'Namaste! Bataiye, kya madad karoon?',
          'Hello! Tell me, how can I help you?',
        ),
      TutorLanguage.tamil => (
          'வணக்கம்! எப்படி உதவலாம்?',
          'Vanakkam! Eppadi udhavalaam?',
          'Hello! How can I help you?',
        ),
      TutorLanguage.malayalam => (
          'നമസ്കാരം! എങ്ങനെ സഹായിക്കാം?',
          'Namaskaram! Engane sahayikkam?',
          'Hello! How can I help you?',
        ),
      TutorLanguage.telugu => (
          'నమస్కారం! ఎలా సహాయం చేయాలి?',
          'Namaskaram! Ela sahayam cheyali?',
          'Hello! How can I help you?',
        ),
    };

    final opening =
        '''Roleplay started: ${scenario.title} (${scenario.aiCharacter}).

$openNative
$openTranslit
$openMeaning''';

    _roleplayChats[scenario.id] = [
      ChatMessage(
        id: 'rp_open_${scenario.id}_${DateTime.now().millisecondsSinceEpoch}',
        isUser: false,
        timestamp: DateTime.now(),
        text: opening,
        ttsText: openNative,
      ),
    ];
    notifyListeners();
  }

  void resetRoleplay(RoleplayScenario scenario) {
    _roleplayChats.remove(scenario.id);
    _savedRoleplayIds.remove(scenario.id);
    SharedPreferences.getInstance().then(
      (prefs) => prefs.remove('$_kRoleplayHistoryPrefix${scenario.id}'),
    );
    startRoleplayIfNeeded(scenario);
  }

  Future<void> clearFreeChat() async {
    _freeChatMessages.clear();
    _seedWelcomeMessage();
    notifyListeners();
    await _saveFreeChat();
  }

  Future<void> sendChatMessage({
    required String text,
    required bool isVoiceMessage,
    RoleplayScenario? roleplay,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _isSending) return;

    final targetList = roleplay == null
        ? _freeChatMessages
        : _roleplayChats.putIfAbsent(roleplay.id, () => []);

    final userMsg = ChatMessage(
      id: 'u_${DateTime.now().microsecondsSinceEpoch}',
      text: trimmed,
      isUser: true,
      isVoiceMessage: isVoiceMessage,
      timestamp: DateTime.now(),
    );
    targetList.add(userMsg);
    _isSending = true;
    notifyListeners();

    try {
      final response = await _gemini.sendMessage(
        apiKey: _apiKey,
        language: _language,
        level: _level,
        history: targetList.sublist(0, targetList.length - 1),
        userText: trimmed,
        isVoiceMessage: isVoiceMessage,
        roleplay: roleplay,
        preferredModel: _selectedModel,
      );

      final aiMessage = ChatMessage(
        id: 'ai_${DateTime.now().microsecondsSinceEpoch}',
        text: response.reply,
        isUser: false,
        timestamp: DateTime.now(),
        ttsText: response.ttsLines ?? response.reply,
        pronunciationFeedback: response.pronunciationFeedback,
      );
      targetList.add(aiMessage);

      if (roleplay == null) {
        await _saveFreeChat();
      } else {
        _savedRoleplayIds.add(roleplay.id);
        await _saveRoleplayChat(roleplay.id);
      }
      await recordPracticeToday();

      if (_autoSpeak) {
        final toSpeak = (aiMessage.ttsText ?? aiMessage.text).trim();
        if (toSpeak.isNotEmpty) {
          // Speak immediately like ChatGPT Voice mode
          speakMessage(
            messageId: aiMessage.id,
            text: toSpeak,
            slow: false,
          );
        }
      }
    } catch (e) {
      targetList.add(
        ChatMessage(
          id: 'err_${DateTime.now().microsecondsSinceEpoch}',
          text: e.toString().replaceFirst('Exception: ', ''),
          isUser: false,
          timestamp: DateTime.now(),
          isError: true,
        ),
      );
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  Future<void> retryLastMessage({RoleplayScenario? roleplay}) async {
    if (_isSending) return;
    final targetList =
        roleplay == null ? _freeChatMessages : _roleplayChats[roleplay.id];
    if (targetList == null || targetList.isEmpty) return;

    while (targetList.isNotEmpty && targetList.last.isError) {
      targetList.removeLast();
    }
    if (targetList.isEmpty || !targetList.last.isUser) {
      notifyListeners();
      return;
    }

    final lastUserMsg = targetList.removeLast();
    notifyListeners();
    await sendChatMessage(
      text: lastUserMsg.text,
      isVoiceMessage: lastUserMsg.isVoiceMessage,
      roleplay: roleplay,
    );
  }

  Future<bool> startListening({
    ValueChanged<String>? onAutoComplete,
  }) async {
    final granted = await speech.ensureMicrophonePermission();
    if (!granted) return false;

    _liveTranscript = '';
    _soundLevel = 0.0;
    _isListening = true;
    notifyListeners();

    try {
      await speech.startListening(
        localeId: activeSttLocale,
        onResult: (words) {
          _liveTranscript = words;
          notifyListeners();
        },
        onSoundLevel: (level) {
          // Normalize typical speech_to_text dB range (-2..10) into 0..1
          _soundLevel = ((level + 2.0) / 12.0).clamp(0.0, 1.0);
          notifyListeners();
        },
        onAutoDone: (finalWords) async {
          if (!_isListening) return;
          _isListening = false;
          _soundLevel = 0.0;
          final captured = finalWords.isNotEmpty
              ? finalWords
              : _liveTranscript.trim();
          _liveTranscript = '';
          notifyListeners();
          await speech.stopListening();
          onAutoComplete?.call(captured);
        },
      );
      return true;
    } catch (_) {
      _isListening = false;
      _soundLevel = 0.0;
      notifyListeners();
      return false;
    }
  }

  Future<String> stopListening() async {
    await speech.stopListening();
    _isListening = false;
    _soundLevel = 0.0;
    final captured = _liveTranscript.trim();
    _liveTranscript = '';
    notifyListeners();
    return captured;
  }

  Future<void> cancelListening() async {
    await speech.cancelListening();
    _isListening = false;
    _soundLevel = 0.0;
    _liveTranscript = '';
    notifyListeners();
  }

  Future<void> speakMessage({
    required String messageId,
    required String text,
    required bool slow,
  }) async {
    if (_activeSpeakingId == messageId && _isSlowSpeaking == slow) {
      await speech.stopSpeaking();
      _activeSpeakingId = null;
      notifyListeners();
      return;
    }

    _activeSpeakingId = messageId;
    _isSlowSpeaking = slow;
    notifyListeners();

    await speech.speak(
      text: text,
      locale: _language.ttsLocale,
      slow: slow,
      onComplete: () {
        if (_activeSpeakingId == messageId) {
          _activeSpeakingId = null;
          notifyListeners();
        }
      },
    );
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  String _lessonCacheKey() =>
      'daily_lesson_${_todayKey()}_${_language.name}_${_level.name}';

  String _lessonScoreKey() =>
      'daily_lesson_score_${_todayKey()}_${_language.name}_${_level.name}';

  Future<void> _loadCachedDailyLesson() async {
    final prefs = await SharedPreferences.getInstance();
    final savedScore = prefs.getInt(_lessonScoreKey());
    _isTodayLessonCompleted = savedScore != null;
    _todayBestQuizScore = savedScore;

    final raw = prefs.getString(_lessonCacheKey());
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _dailyLesson = DailyLesson.fromJson(
          decoded,
          dateKey: _todayKey(),
          language: _language,
          level: _level,
        );
        _lessonError = null;
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> fetchDailyLesson({bool forceRefresh = false}) async {
    if (_isLoadingLesson) return;
    if (!forceRefresh && _dailyLesson != null) return;

    _isLoadingLesson = true;
    _lessonError = null;
    notifyListeners();

    try {
      final lesson = await _gemini.generateDailyLesson(
        apiKey: _apiKey,
        language: _language,
        level: _level,
        dateKey: _todayKey(),
        preferredModel: _selectedModel,
      );
      _dailyLesson = lesson;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lessonCacheKey(), jsonEncode(lesson.toJson()));
    } catch (e) {
      _lessonError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoadingLesson = false;
      notifyListeners();
    }
  }

  Future<PronunciationFeedback> evaluateSpeakingQuiz({
    required LessonItem target,
    required String spokenText,
  }) async {
    final feedback = await _gemini.evaluateQuizAttempt(
      apiKey: _apiKey,
      language: _language,
      target: target,
      spokenText: spokenText,
      preferredModel: _selectedModel,
    );
    await recordPracticeToday();
    final prefs = await SharedPreferences.getInstance();
    final best = (_todayBestQuizScore == null ||
            feedback.score > _todayBestQuizScore!)
        ? feedback.score
        : _todayBestQuizScore!;
    _isTodayLessonCompleted = true;
    _todayBestQuizScore = best;
    await prefs.setInt(_lessonScoreKey(), best);
    notifyListeners();
    return feedback;
  }

  @override
  void dispose() {
    speech.dispose();
    super.dispose();
  }
}
