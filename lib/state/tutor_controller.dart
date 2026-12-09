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

  final GeminiService _gemini = GeminiService();
  final SpeechService speech = SpeechService();

  TutorLanguage _language = TutorLanguage.kannada;
  ProficiencyLevel _level = ProficiencyLevel.beginner;
  SpeechInputMode _speechInputMode = SpeechInputMode.targetLanguage;
  String _apiKey = '';

  final List<ChatMessage> _freeChatMessages = [];
  final Map<String, List<ChatMessage>> _roleplayChats = {};

  DailyLesson? _dailyLesson;
  bool _isLoadingLesson = false;
  String? _lessonError;

  bool _isSending = false;
  bool _isListening = false;
  String _liveTranscript = '';
  String? _activeSpeakingId;
  bool _isSlowSpeaking = false;

  TutorLanguage get language => _language;
  ProficiencyLevel get level => _level;
  SpeechInputMode get speechInputMode => _speechInputMode;
  String get apiKey => _apiKey;
  bool get hasApiKey => _apiKey.trim().isNotEmpty;

  List<ChatMessage> get freeChatMessages => List.unmodifiable(_freeChatMessages);
  DailyLesson? get dailyLesson => _dailyLesson;
  bool get isLoadingLesson => _isLoadingLesson;
  String? get lessonError => _lessonError;

  bool get isSending => _isSending;
  bool get isListening => _isListening;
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
    if (langName == TutorLanguage.hindi.name) {
      _language = TutorLanguage.hindi;
    }
    final levelName = prefs.getString(_kLevelPref);
    _level = ProficiencyLevel.values.firstWhere(
      (e) => e.name == levelName,
      orElse: () => ProficiencyLevel.beginner,
    );

    _seedWelcomeMessage();
    await _loadCachedDailyLesson();
    notifyListeners();
  }

  void _seedWelcomeMessage() {
    if (_freeChatMessages.isNotEmpty) return;
    _freeChatMessages.add(_buildWelcomeMessage(_language));
  }

  ChatMessage _buildWelcomeMessage(TutorLanguage lang) {
    if (lang == TutorLanguage.kannada) {
      return ChatMessage(
        id: 'welcome_kn_${DateTime.now().millisecondsSinceEpoch}',
        isUser: false,
        timestamp: DateTime.now(),
        ttsText: 'ನಮಸ್ಕಾರ! ಕನ್ನಡ ಕಲಿಯಲು ಸ್ವಾಗತ. ನಿಮ್ಮ ಹೆಸರು ಏನು?',
        text: '''Namaskara! Welcome to your Kannada tutor. Let's practice everyday spoken Karnataka Kannada!

ನಮಸ್ಕಾರ! ಕನ್ನಡ ಕಲಿಯಲು ಸ್ವಾಗತ.
Namaskara! Kannada kaliyalu swagata.
Hello! Welcome to learning Kannada.

ನಿಮ್ಮ ಹೆಸರು ಏನು?
Nimma hesaru enu?
What is your name?''',
      );
    }
    return ChatMessage(
      id: 'welcome_hi_${DateTime.now().millisecondsSinceEpoch}',
      isUser: false,
      timestamp: DateTime.now(),
      ttsText: 'नमस्ते! हिन्दी सीखने में आपका स्वागत है। आपका नाम क्या है?',
      text: '''Namaste! Welcome to your Hindi tutor. Let's practice natural conversational Hindi!

नमस्ते! हिन्दी सीखने में आपका स्वागत है।
Namaste! Hindi seekhne mein aapka swagat hai.
Hello! Welcome to learning Hindi.

आपका नाम क्या है?
Aapka naam kya hai?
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

  void toggleSpeechInputMode() {
    _speechInputMode = _speechInputMode == SpeechInputMode.targetLanguage
        ? SpeechInputMode.englishIndia
        : SpeechInputMode.targetLanguage;
    notifyListeners();
  }

  Future<void> saveApiKey(String key) async {
    _apiKey = key.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kApiKeyPref, _apiKey);
    notifyListeners();
  }

  Future<bool> testApiKey(String key) => _gemini.testApiKey(key);

  List<ChatMessage> getRoleplayMessages(RoleplayScenario scenario) {
    return List.unmodifiable(_roleplayChats[scenario.id] ?? []);
  }

  void startRoleplayIfNeeded(RoleplayScenario scenario) {
    if ((_roleplayChats[scenario.id] ?? []).isNotEmpty) return;
    final opening = _language == TutorLanguage.kannada
        ? '''Roleplay started: ${scenario.title} (${scenario.aiCharacter}).

ನಮಸ್ಕಾರ! ಎಲ್ಲಿಗೆ ಹೋಗಬೇಕು?
Namaskara! Ellige hogabeku?
Hello! Where do you want to go? / How can I help you?'''
        : '''Roleplay started: ${scenario.title} (${scenario.aiCharacter}).

नमस्ते! बताइए, क्या मदद करूँ?
Namaste! Bataiye, kya madad karoon?
Hello! Tell me, how can I help you?''';

    _roleplayChats[scenario.id] = [
      ChatMessage(
        id: 'rp_open_${scenario.id}_${DateTime.now().millisecondsSinceEpoch}',
        isUser: false,
        timestamp: DateTime.now(),
        text: opening,
        ttsText: _language == TutorLanguage.kannada
            ? 'ನಮಸ್ಕಾರ! ಎಲ್ಲಿಗೆ ಹೋಗಬೇಕು?'
            : 'नमस्ते! बताइए, क्या मदद करूँ?',
      ),
    ];
    notifyListeners();
  }

  void resetRoleplay(RoleplayScenario scenario) {
    _roleplayChats.remove(scenario.id);
    startRoleplayIfNeeded(scenario);
  }

  void clearFreeChat() {
    _freeChatMessages.clear();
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
      );

      targetList.add(
        ChatMessage(
          id: 'ai_${DateTime.now().microsecondsSinceEpoch}',
          text: response.reply,
          isUser: false,
          timestamp: DateTime.now(),
          ttsText: response.ttsLines ?? response.reply,
          pronunciationFeedback: response.pronunciationFeedback,
        ),
      );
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

  Future<bool> startHoldToSpeak() async {
    final granted = await speech.ensureMicrophonePermission();
    if (!granted) return false;

    _liveTranscript = '';
    _isListening = true;
    notifyListeners();

    try {
      await speech.startListening(
        localeId: activeSttLocale,
        onResult: (words) {
          _liveTranscript = words;
          notifyListeners();
        },
      );
      return true;
    } catch (_) {
      _isListening = false;
      notifyListeners();
      return false;
    }
  }

  Future<String> stopHoldToSpeak() async {
    await speech.stopListening();
    _isListening = false;
    final captured = _liveTranscript.trim();
    _liveTranscript = '';
    notifyListeners();
    return captured;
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

  Future<void> _loadCachedDailyLesson() async {
    final prefs = await SharedPreferences.getInstance();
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
        notifyListeners();
      } catch (_) {}
    }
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
  }) {
    return _gemini.evaluateQuizAttempt(
      apiKey: _apiKey,
      language: _language,
      target: target,
      spokenText: spokenText,
    );
  }

  @override
  void dispose() {
    speech.dispose();
    super.dispose();
  }
}
