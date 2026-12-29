import 'dart:async';
import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../data/local_storage.dart';
import '../models/tutor_types.dart';
import '../screens/terms_screen.dart';
import '../services/gemini_service.dart';
import '../services/notification_service.dart';
import '../services/speech_service.dart';

enum SpeechInputMode {
  targetLanguage,
  englishIndia,
}

class TutorController extends ChangeNotifier {
  static const List<String> availableModels = [
    'gemini-3.5-flash-lite',
    'gemini-3.8-flash',
  ];

  final LocalStorage _storage;
  final GeminiService _gemini;
  final SpeechService speech;
  final NotificationService _notifications;

  TutorController({
    LocalStorage? storage,
    GeminiService? gemini,
    SpeechService? speechService,
    NotificationService? notificationService,
  })  : _storage = storage ?? LocalStorage(),
        _gemini = gemini ?? GeminiService(),
        speech = speechService ?? SpeechService(),
        _notifications = notificationService ?? NotificationService();

  TutorLanguage _language = TutorLanguage.kannada;
  ProficiencyLevel _level = ProficiencyLevel.beginner;
  SpeechInputMode _speechInputMode = SpeechInputMode.targetLanguage;
  bool _autoSpeak = true;
  bool _defaultSlowTts = false;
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
  bool _hasCompletedOnboarding = false;
  final List<String> _practiceDates = [];
  final List<int> _pronunciationScores = [];
  final List<String> _recentWeakTips = [];
  bool _reminderEnabled = false;
  int _reminderHour = 8;
  int _reminderMinute = 30;
  String? _lastSeenAppVersion;
  String? _lastSeenTermsRevision;
  bool _isLoadingLesson = false;
  String? _lessonError;

  bool _isSending = false;
  bool _isListening = false;
  bool _isOffline = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  double _soundLevel = 0.0;
  String _liveTranscript = '';
  String? _activeSpeakingId;
  bool _isSlowSpeaking = false;

  TutorLanguage get language => _language;
  ProficiencyLevel get level => _level;
  SpeechInputMode get speechInputMode => _speechInputMode;
  bool get autoSpeak => _autoSpeak;
  bool get defaultSlowTts => _defaultSlowTts;
  String get apiKey => _apiKey;
  String get selectedModel => _selectedModel;
  bool get hasApiKey => _apiKey.trim().isNotEmpty;

  List<ChatMessage> get freeChatMessages => List.unmodifiable(_freeChatMessages);
  List<SavedPhrase> get savedPhrases => List.unmodifiable(_savedPhrases);
  List<SavedPhrase> get dueReviewPhrases =>
      _savedPhrases.where((p) => p.isDueForReview).toList();
  int get streakCount => _streakCount;
  bool get isTodayLessonCompleted => _isTodayLessonCompleted;
  int? get todayBestQuizScore => _todayBestQuizScore;
  bool get hasCompletedOnboarding => _hasCompletedOnboarding;
  bool get shouldShowUpdateNotice =>
      _hasCompletedOnboarding &&
      (_lastSeenAppVersion != TermsScreen.appVersion ||
          _lastSeenTermsRevision != TermsScreen.currentRevision);
  bool get reminderEnabled => _reminderEnabled;
  int get reminderHour => _reminderHour;
  int get reminderMinute => _reminderMinute;
  int get activeRoleplaysCount => _savedRoleplayIds.length;

  double? get averagePronunciationScore {
    if (_pronunciationScores.isEmpty) return null;
    final sum = _pronunciationScores.reduce((a, b) => a + b);
    return sum / _pronunciationScores.length;
  }

  /// Returns 7 booleans representing the last 7 days (oldest to today).
  List<bool> get last7DaysActivity {
    final now = DateTime.now();
    return List.generate(7, (i) {
      final d = now.subtract(Duration(days: 6 - i));
      final key =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      return _practiceDates.contains(key);
    });
  }

  DailyLesson? get dailyLesson => _dailyLesson;
  bool get isLoadingLesson => _isLoadingLesson;
  String? get lessonError => _lessonError;

  bool get isSending => _isSending;
  bool get isListening => _isListening;
  bool get isOffline => _isOffline;
  double get soundLevel => _soundLevel;
  String get liveTranscript => _liveTranscript;
  String? get activeSpeakingId => _activeSpeakingId;
  bool get isSlowSpeaking => _isSlowSpeaking;

  String get activeSttLocale => switch (_speechInputMode) {
        SpeechInputMode.targetLanguage => _language.sttLocale,
        SpeechInputMode.englishIndia => 'en-IN',
      };

  Future<void> init() async {
    _apiKey = await _storage.getApiKey();
    _language = await _storage.getLanguage();
    _level = await _storage.getLevel();
    _autoSpeak = await _storage.getAutoSpeak();
    _defaultSlowTts = await _storage.getDefaultSlowTts();

    final savedModel = await _storage.getSelectedModel();
    if (savedModel != null && availableModels.contains(savedModel)) {
      _selectedModel = savedModel;
    }

    final inputModeName = await _storage.getSpeechInputMode();
    if (inputModeName == SpeechInputMode.englishIndia.name) {
      _speechInputMode = SpeechInputMode.englishIndia;
    }

    _freeChatMessages.addAll(await _storage.getFreeChatHistory());
    _savedPhrases.addAll(await _storage.getSavedPhrases());
    _savedRoleplayIds.addAll(await _storage.getSavedRoleplayIds());
    final (streak, lastDate) = await _storage.getStreak();
    _streakCount = streak;
    _lastPracticeDate = lastDate;
    _hasCompletedOnboarding = await _storage.getOnboardingCompleted() ||
        _apiKey.trim().isNotEmpty;
    _practiceDates.addAll(await _storage.getPracticeDates());
    _pronunciationScores.addAll(await _storage.getPronunciationScores());
    _recentWeakTips.addAll(await _storage.getRecentWeakTips());
    _reminderEnabled = await _storage.getReminderEnabled();
    final (rHour, rMin) = await _storage.getReminderTime();
    _reminderHour = rHour;
    _reminderMinute = rMin;
    final (seenVer, seenTerms) = await _storage.getLastSeenNotice();
    _lastSeenAppVersion = seenVer;
    _lastSeenTermsRevision = seenTerms;

    _seedWelcomeMessage();
    await _loadCachedDailyLesson();
    await _initConnectivity();
    notifyListeners();
  }

  Future<void> _initConnectivity() async {
    try {
      final connectivity = Connectivity();
      final current = await connectivity.checkConnectivity();
      _isOffline = current.every((r) => r == ConnectivityResult.none);
      _connectivitySub = connectivity.onConnectivityChanged.listen((results) {
        final offline = results.every((r) => r == ConnectivityResult.none);
        if (offline != _isOffline) {
          _isOffline = offline;
          notifyListeners();
        }
      });
    } on MissingPluginException {
      _isOffline = false;
    } catch (_) {}
  }

  Future<void> pauseAudioOnBackground() async {
    if (_activeSpeakingId != null) {
      await speech.stopSpeaking();
      _activeSpeakingId = null;
    }
    if (_isListening) {
      await speech.cancelListening();
      _isListening = false;
      _soundLevel = 0.0;
      _liveTranscript = '';
    }
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    _hasCompletedOnboarding = true;
    await markUpdateNoticeSeen();
    await _storage.setOnboardingCompleted(true);
  }

  Future<void> markUpdateNoticeSeen() async {
    _lastSeenAppVersion = TermsScreen.appVersion;
    _lastSeenTermsRevision = TermsScreen.currentRevision;
    notifyListeners();
    await _storage.saveLastSeenNotice(
      appVersion: TermsScreen.appVersion,
      termsRevision: TermsScreen.currentRevision,
    );
  }

  Future<bool> setReminderEnabled(bool enabled) async {
    if (enabled) {
      final granted = await _notifications.requestPermission();
      if (!granted) return false;
      await _notifications.scheduleDailyReminder(
        hour: _reminderHour,
        minute: _reminderMinute,
        languageName: _language.displayName,
      );
    } else {
      await _notifications.cancelDailyReminder();
    }
    _reminderEnabled = enabled;
    notifyListeners();
    await _storage.setReminderEnabled(enabled);
    return true;
  }

  Future<void> setReminderTime(int hour, int minute) async {
    _reminderHour = hour;
    _reminderMinute = minute;
    notifyListeners();
    await _storage.setReminderTime(hour, minute);
    if (_reminderEnabled) {
      await _notifications.scheduleDailyReminder(
        hour: hour,
        minute: minute,
        languageName: _language.displayName,
      );
    }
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
    await _storage.setLanguage(newLang);

    _freeChatMessages.add(_buildWelcomeMessage(newLang));
    await _storage.saveFreeChatHistory(_freeChatMessages);
    _dailyLesson = null;
    notifyListeners();
    await _loadCachedDailyLesson();
  }

  Future<void> setProficiencyLevel(ProficiencyLevel newLevel) async {
    if (_level == newLevel) return;
    _level = newLevel;
    await _storage.setLevel(newLevel);
    _dailyLesson = null;
    notifyListeners();
    await _loadCachedDailyLesson();
  }

  Future<void> toggleSpeechInputMode() async {
    _speechInputMode = _speechInputMode == SpeechInputMode.targetLanguage
        ? SpeechInputMode.englishIndia
        : SpeechInputMode.targetLanguage;
    notifyListeners();
    await _storage.setSpeechInputMode(_speechInputMode.name);
  }

  Future<void> toggleAutoSpeak() async {
    _autoSpeak = !_autoSpeak;
    if (!_autoSpeak) {
      await speech.stopSpeaking();
      _activeSpeakingId = null;
    }
    notifyListeners();
    await _storage.setAutoSpeak(_autoSpeak);
  }

  Future<void> saveApiKey(String key) async {
    _apiKey = key.trim();
    await _storage.setApiKey(_apiKey);
    notifyListeners();
  }

  Future<void> setSelectedModel(String model) async {
    if (!availableModels.contains(model) || _selectedModel == model) return;
    _selectedModel = model;
    notifyListeners();
    await _storage.setSelectedModel(model);
  }

  Future<String?> testApiKey(String key) =>
      _gemini.testApiKey(key, preferredModel: _selectedModel);

  Future<void> recordPracticeToday() async {
    final today = _todayKey();
    if (_lastPracticeDate == today) return;

    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final yesterdayKey =
        '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';

    _streakCount = (_lastPracticeDate == yesterdayKey) ? _streakCount + 1 : 1;
    _lastPracticeDate = today;
    if (!_practiceDates.contains(today)) {
      _practiceDates.add(today);
    }
    notifyListeners();
    await _storage.saveStreak(_streakCount, today);
    await _storage.addPracticeDate(today);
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
    final idx = _savedPhrases.indexWhere((p) => p.nativeScript.trim() == key);
    if (idx >= 0) {
      _savedPhrases.removeAt(idx);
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
    await _storage.saveSavedPhrases(_savedPhrases);
  }

  Future<void> removeSavedPhrase(String id) async {
    _savedPhrases.removeWhere((p) => p.id == id);
    notifyListeners();
    await _storage.saveSavedPhrases(_savedPhrases);
  }

  Future<void> reviewSavedPhrase({
    required String id,
    required bool remembered,
  }) async {
    final idx = _savedPhrases.indexWhere((p) => p.id == id);
    if (idx < 0) return;
    _savedPhrases[idx] = _savedPhrases[idx].recordReview(remembered: remembered);
    notifyListeners();
    await _storage.saveSavedPhrases(_savedPhrases);
  }

  Future<List<LessonItem>> getRoleplayHints(RoleplayScenario scenario) async {
    final msgs = getRoleplayMessages(scenario);
    final lastAi = msgs.lastWhere(
      (m) => !m.isUser && !m.isError,
      orElse: () => ChatMessage(
        id: 'fallback',
        text: scenario.locationContext,
        isUser: false,
        timestamp: DateTime.now(),
      ),
    );
    return _gemini.suggestRoleplayHints(
      apiKey: _apiKey,
      language: _language,
      level: _level,
      scenario: scenario,
      lastAiMessage: lastAi.text,
      preferredModel: _selectedModel,
    );
  }

  String _roleplayKey(String scenarioId) => '${_language.name}_$scenarioId';

  bool hasRoleplayHistory(String scenarioId) {
    final key = _roleplayKey(scenarioId);
    return (_roleplayChats[key]?.length ?? 0) > 1 ||
        _savedRoleplayIds.contains(key);
  }

  List<ChatMessage> getRoleplayMessages(RoleplayScenario scenario) =>
      List.unmodifiable(_roleplayChats[_roleplayKey(scenario.id)] ?? []);

  Future<void> startRoleplayIfNeeded(RoleplayScenario scenario) async {
    final key = _roleplayKey(scenario.id);
    if ((_roleplayChats[key] ?? []).isNotEmpty) return;

    final saved = await _storage.getRoleplayHistory(key);
    if (saved.isNotEmpty) {
      _roleplayChats[key] = saved;
      notifyListeners();
      return;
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

    _roleplayChats[key] = [
      ChatMessage(
        id: 'rp_open_${key}_${DateTime.now().millisecondsSinceEpoch}',
        isUser: false,
        timestamp: DateTime.now(),
        text: '''Roleplay started: ${scenario.title} (${scenario.aiCharacter}).

$openNative
$openTranslit
$openMeaning''',
        ttsText: openNative,
      ),
    ];
    notifyListeners();
  }

  Future<void> resetRoleplay(RoleplayScenario scenario) async {
    final key = _roleplayKey(scenario.id);
    _roleplayChats.remove(key);
    _savedRoleplayIds.remove(key);
    await _storage.clearRoleplayHistory(key);
    await startRoleplayIfNeeded(scenario);
  }

  Future<void> clearFreeChat() async {
    _freeChatMessages.clear();
    _seedWelcomeMessage();
    notifyListeners();
    await _storage.saveFreeChatHistory(_freeChatMessages);
  }

  Future<void> setDefaultSlowTts(bool value) async {
    _defaultSlowTts = value;
    notifyListeners();
    await _storage.setDefaultSlowTts(value);
  }

  /// Exports learning progress (excluding the API key) as JSON.
  String exportBackupJson() {
    return const JsonEncoder.withIndent('  ').convert({
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'language': _language.name,
      'level': _level.name,
      'streakCount': _streakCount,
      'lastPracticeDate': _lastPracticeDate,
      'practiceDates': _practiceDates,
      'pronunciationScores': _pronunciationScores,
      'savedPhrases': _savedPhrases.map((p) => p.toJson()).toList(),
    });
  }

  /// Restores learning progress from a JSON backup exported by [exportBackupJson].
  Future<int> importBackupJson(String rawJson) async {
    if (rawJson.length > 512 * 1024) {
      throw const FormatException('Backup exceeds 512 KB size limit.');
    }
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup format.');
    }
    final langName = decoded['language'] as String?;
    if (langName != null) {
      _language = TutorLanguage.values.firstWhere(
        (e) => e.name == langName,
        orElse: () => _language,
      );
      await _storage.setLanguage(_language);
    }
    final levelName = decoded['level'] as String?;
    if (levelName != null) {
      _level = ProficiencyLevel.values.firstWhere(
        (e) => e.name == levelName,
        orElse: () => _level,
      );
      await _storage.setLevel(_level);
    }

    final dateRegex = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    final streakRaw = decoded['streakCount'];
    final lastDateRaw = decoded['lastPracticeDate'];
    if (streakRaw is int && streakRaw > _streakCount) {
      _streakCount = streakRaw.clamp(0, 36500);
      if (lastDateRaw is String && dateRegex.hasMatch(lastDateRaw)) {
        _lastPracticeDate = lastDateRaw;
      }
    }

    final datesRaw = decoded['practiceDates'];
    if (datesRaw is List) {
      for (final d in datesRaw.take(60)) {
        if (d is String && dateRegex.hasMatch(d) && !_practiceDates.contains(d)) {
          _practiceDates.add(d);
        }
      }
      if (_practiceDates.length > 60) {
        _practiceDates.removeRange(0, _practiceDates.length - 60);
      }
    }

    final scoresRaw = decoded['pronunciationScores'];
    if (scoresRaw is List && _pronunciationScores.isEmpty) {
      for (final s in scoresRaw.take(20)) {
        if (s is int) {
          _pronunciationScores.add(s.clamp(1, 10));
        }
      }
    }

    await _storage.restoreProgress(
      streakCount: _streakCount,
      lastPracticeDate: _lastPracticeDate,
      practiceDates: _practiceDates,
      pronunciationScores: _pronunciationScores,
    );

    final phrasesRaw = decoded['savedPhrases'];
    var restoredCount = 0;
    if (phrasesRaw is List) {
      final existingIds = _savedPhrases.map((p) => p.id).toSet();
      for (final item in phrasesRaw.take(500)) {
        if (item is Map) {
          final phrase = SavedPhrase.fromJson(Map<String, dynamic>.from(item));
          if (!existingIds.contains(phrase.id)) {
            _savedPhrases.add(phrase);
            existingIds.add(phrase.id);
            restoredCount++;
          }
        }
      }
      await _storage.saveSavedPhrases(_savedPhrases);
    }
    notifyListeners();
    return restoredCount;
  }

  Future<void> deleteAllLocalData() async {
    await speech.stopSpeaking();
    await _notifications.cancelDailyReminder();
    await _storage.clearAllData();
    _apiKey = '';
    _freeChatMessages.clear();
    _roleplayChats.clear();
    _savedPhrases.clear();
    _savedRoleplayIds.clear();
    _streakCount = 0;
    _lastPracticeDate = null;
    _practiceDates.clear();
    _pronunciationScores.clear();
    _recentWeakTips.clear();
    _dailyLesson = null;
    _isTodayLessonCompleted = false;
    _todayBestQuizScore = null;
    _defaultSlowTts = false;
    _reminderEnabled = false;
    _seedWelcomeMessage();
    notifyListeners();
  }

  Future<void> sendChatMessage({
    required String text,
    required bool isVoiceMessage,
    RoleplayScenario? roleplay,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _isSending) return;

    final rpKey = roleplay == null ? null : _roleplayKey(roleplay.id);
    final targetList = rpKey == null
        ? _freeChatMessages
        : _roleplayChats.putIfAbsent(rpKey, () => []);

    targetList.add(
      ChatMessage(
        id: 'u_${DateTime.now().microsecondsSinceEpoch}',
        text: trimmed,
        isUser: true,
        isVoiceMessage: isVoiceMessage,
        timestamp: DateTime.now(),
      ),
    );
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

      if (rpKey == null) {
        await _storage.saveFreeChatHistory(_freeChatMessages);
      } else {
        _savedRoleplayIds.add(rpKey);
        await _storage.saveRoleplayHistory(rpKey, targetList);
      }
      if (response.pronunciationFeedback != null) {
        final fb = response.pronunciationFeedback!;
        _pronunciationScores.add(fb.score);
        await _storage.addPronunciationScore(fb.score);
        if (fb.score < 8) {
          _recentWeakTips.add(fb.tip);
          if (_recentWeakTips.length > 5) _recentWeakTips.removeAt(0);
          await _storage.addWeakTip(fb.tip);
        }
      }
      await recordPracticeToday();

      if (_autoSpeak) {
        final toSpeak = (aiMessage.ttsText ?? aiMessage.text).trim();
        if (toSpeak.isNotEmpty) {
          speakMessage(
            messageId: aiMessage.id,
            text: toSpeak,
            slow: _defaultSlowTts,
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
    final targetList = roleplay == null
        ? _freeChatMessages
        : _roleplayChats[_roleplayKey(roleplay.id)];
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
          _soundLevel = ((level + 2.0) / 12.0).clamp(0.0, 1.0);
          notifyListeners();
        },
        onAutoDone: (finalWords) async {
          if (!_isListening) return;
          _isListening = false;
          _soundLevel = 0.0;
          final captured =
              finalWords.isNotEmpty ? finalWords : _liveTranscript.trim();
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

  Future<void> _loadCachedDailyLesson() async {
    final today = _todayKey();
    final savedScore = await _storage.getDailyLessonScore(
      dateKey: today,
      language: _language,
      level: _level,
    );
    _isTodayLessonCompleted = savedScore != null;
    _todayBestQuizScore = savedScore;

    final cached = await _storage.getCachedDailyLesson(
      dateKey: today,
      language: _language,
      level: _level,
    );
    if (cached != null) {
      _dailyLesson = cached;
      _lessonError = null;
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
        focusTips: _recentWeakTips,
        recentRoleplays: _savedRoleplayIds.take(3).toList(),
      );
      _dailyLesson = lesson;
      await _storage.saveDailyLesson(lesson);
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
    _pronunciationScores.add(feedback.score);
    await _storage.addPronunciationScore(feedback.score);
    if (feedback.score < 8) {
      _recentWeakTips.add(feedback.tip);
      if (_recentWeakTips.length > 5) _recentWeakTips.removeAt(0);
      await _storage.addWeakTip(feedback.tip);
    }
    final prefsScore = (_todayBestQuizScore == null ||
            feedback.score > _todayBestQuizScore!)
        ? feedback.score
        : _todayBestQuizScore!;
    _isTodayLessonCompleted = true;
    _todayBestQuizScore = prefsScore;
    await _storage.saveDailyLessonScore(
      dateKey: _todayKey(),
      language: _language,
      level: _level,
      score: prefsScore,
    );
    notifyListeners();
    return feedback;
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    speech.dispose();
    super.dispose();
  }
}
