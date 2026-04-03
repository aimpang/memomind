import 'package:speech_to_text/speech_to_text.dart' as stt;

typedef SttErrorCallback = void Function(String error);

class SttService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isInitialized = false;
  SttErrorCallback? _onError;

  Future<bool> initialize({SttErrorCallback? onError}) async {
    _onError = onError;
    if (_isInitialized) return true;
    _isInitialized = await _speech.initialize(
      onError: (error) {
        _onError?.call(error.errorMsg);
      },
    );
    return _isInitialized;
  }

  bool get isListening => _speech.isListening;
  bool get isAvailable => _isInitialized;

  Future<void> startListening({
    required void Function(String text, bool isFinal) onResult,
    SttErrorCallback? onError,
    String localeId = 'en_US',
  }) async {
    _onError = onError;
    if (!_isInitialized) {
      final available = await initialize(onError: onError);
      if (!available) {
        onError?.call('Speech recognition not available on this device');
        throw Exception('Speech recognition not available');
      }
    }

    await _speech.listen(
      onResult: (result) {
        onResult(result.recognizedWords, result.finalResult);
      },
      localeId: localeId,
      listenMode: stt.ListenMode.dictation,
      partialResults: true,
      cancelOnError: false,
    );
  }

  Future<void> stopListening() async {
    await _speech.stop();
  }

  Future<List<stt.LocaleName>> getLocales() async {
    if (!_isInitialized) await initialize();
    return _speech.locales();
  }
}
