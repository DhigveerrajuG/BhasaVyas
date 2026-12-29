import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';

class SpeechService {
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _sttInitialized = false;
  bool _ttsInitialized = false;
  List<LocaleName>? _availableLocales;
  ValueChanged<String>? _statusHandler;
  VoidCallback? _errorHandler;
  Timer? _doneDelayTimer;

  Future<PermissionStatus> checkMicrophonePermission() async {
    return Permission.microphone.status;
  }

  Future<bool> ensureMicrophonePermission() async {
    var status = await Permission.microphone.status;
    if (status.isGranted) return true;
    status = await Permission.microphone.request();
    return status.isGranted;
  }

  Future<bool> initStt() async {
    if (_sttInitialized) return true;
    try {
      _sttInitialized = await _stt.initialize(
        onError: (err) {
          debugPrint('STT error: ${err.errorMsg}');
          _errorHandler?.call();
        },
        onStatus: (status) {
          debugPrint('STT status: $status');
          _statusHandler?.call(status);
        },
      );
      if (_sttInitialized) {
        _availableLocales = await _stt.locales();
      }
      return _sttInitialized;
    } catch (e) {
      debugPrint('STT init failed: $e');
      return false;
    }
  }

  String _resolveLocale(String requested) {
    final locales = _availableLocales;
    if (locales == null || locales.isEmpty) return requested;

    final normalizedRequested = requested.replaceAll('_', '-').toLowerCase();
    for (final loc in locales) {
      if (loc.localeId.replaceAll('_', '-').toLowerCase() ==
          normalizedRequested) {
        return loc.localeId;
      }
    }
    // Fallback to Indian English or English if the specific Indic pack is missing
    for (final fallback in ['en-IN', 'en_IN', 'en-US', 'en_US']) {
      for (final loc in locales) {
        if (loc.localeId.toLowerCase() == fallback.toLowerCase()) {
          return loc.localeId;
        }
      }
    }
    return requested;
  }

  Future<void> startListening({
    required String localeId,
    required ValueChanged<String> onResult,
    ValueChanged<String>? onAutoDone,
    ValueChanged<double>? onSoundLevel,
  }) async {
    final ready = await initStt();
    if (!ready) {
      throw Exception('Speech recognition is not available on this device.');
    }
    await _tts.stop();
    _doneDelayTimer?.cancel();
    if (_stt.isListening) {
      await _stt.stop();
    }

    var lastWords = '';
    var hasStartedListening = false;
    var completed = false;

    void scheduleFinish() {
      if (completed) return;
      _doneDelayTimer?.cancel();
      // Give Android's SpeechRecognizer 300ms to deliver the final onResult
      // before finalizing and sending the transcript.
      _doneDelayTimer = Timer(const Duration(milliseconds: 300), () {
        if (completed) return;
        completed = true;
        _statusHandler = null;
        _errorHandler = null;
        onAutoDone?.call(lastWords.trim());
      });
    }

    _statusHandler = (status) {
      if (status == 'listening') {
        hasStartedListening = true;
      } else if (status == 'done' ||
          (status == 'notListening' && hasStartedListening)) {
        scheduleFinish();
      }
    };
    _errorHandler = () {
      if (hasStartedListening || lastWords.isNotEmpty) {
        scheduleFinish();
      }
    };

    final effectiveLocale = _resolveLocale(localeId);
    await _stt.listen(
      listenOptions: SpeechListenOptions(
        localeId: effectiveLocale,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        listenMode: ListenMode.dictation,
        partialResults: true,
        cancelOnError: false,
      ),
      onSoundLevelChange: (level) => onSoundLevel?.call(level),
      onResult: (result) {
        if (result.recognizedWords.isNotEmpty) {
          lastWords = result.recognizedWords;
          onResult(lastWords);
        }
        if (result.finalResult) {
          scheduleFinish();
        }
      },
    );
  }

  Future<void> stopListening() async {
    _doneDelayTimer?.cancel();
    _statusHandler = null;
    _errorHandler = null;
    if (_stt.isListening) {
      await _stt.stop();
    }
  }

  Future<void> cancelListening() async {
    _doneDelayTimer?.cancel();
    _statusHandler = null;
    _errorHandler = null;
    await _stt.cancel();
  }

  Future<void> _initTts() async {
    if (_ttsInitialized) return;
    await _tts.awaitSpeakCompletion(true);
    _ttsInitialized = true;
  }

  /// Speaks [text] in [locale] (`kn-IN`, `hi-IN`, `ta-IN`, `ml-IN`, `te-IN`).
  /// In flutter_tts, 0.50 is natural conversational speed on Android/iOS,
  /// so 0.75x slow speed corresponds to 0.375.
  Future<void> speak({
    required String text,
    required String locale,
    required bool slow,
    VoidCallback? onComplete,
  }) async {
    await _initTts();
    await _tts.stop();
    await _tts.setLanguage(locale);
    await _tts.setPitch(1.0);
    await _tts.setSpeechRate(slow ? 0.375 : 0.50);
    _tts.setCompletionHandler(() {
      onComplete?.call();
    });
    _tts.setCancelHandler(() {
      onComplete?.call();
    });
    await _tts.speak(text);
  }

  Future<void> stopSpeaking() async {
    try {
      await _tts.stop();
    } on MissingPluginException {
      // Ignore when running in headless tests without platform TTS.
    }
  }

  void dispose() {
    _doneDelayTimer?.cancel();
    _stt.cancel();
    _tts.stop();
  }
}
