import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';

class SpeechService {
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _sttInitialized = false;
  bool _ttsInitialized = false;
  ValueChanged<String>? _statusHandler;
  VoidCallback? _errorHandler;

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
      return _sttInitialized;
    } catch (e) {
      debugPrint('STT init failed: $e');
      return false;
    }
  }

  Future<void> startListening({
    required String localeId,
    required ValueChanged<String> onResult,
    VoidCallback? onAutoDone,
  }) async {
    final ready = await initStt();
    if (!ready) {
      throw Exception('Speech recognition is not available on this device.');
    }
    await _tts.stop();
    if (_stt.isListening) {
      await _stt.stop();
    }

    var completed = false;
    void notifyDoneOnce() {
      if (completed) return;
      completed = true;
      _statusHandler = null;
      _errorHandler = null;
      onAutoDone?.call();
    }

    _statusHandler = (status) {
      if (status == 'done' || status == 'notListening') {
        notifyDoneOnce();
      }
    };
    _errorHandler = notifyDoneOnce;

    await _stt.listen(
      localeId: localeId,
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 2),
      listenOptions: SpeechListenOptions(
        listenMode: ListenMode.confirmation,
        partialResults: true,
        cancelOnError: true,
      ),
      onResult: (result) {
        onResult(result.recognizedWords);
        if (result.finalResult) {
          notifyDoneOnce();
        }
      },
    );
  }

  Future<void> stopListening() async {
    _statusHandler = null;
    _errorHandler = null;
    if (_stt.isListening) {
      await _stt.stop();
    }
  }

  Future<void> cancelListening() async {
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
    await _tts.stop();
  }

  void dispose() {
    _stt.cancel();
    _tts.stop();
  }
}
