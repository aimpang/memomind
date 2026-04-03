import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/stt_service.dart';
import '../services/whisper_service.dart';
import '../services/audio_recorder_service.dart';
import '../../settings/providers/settings_provider.dart';

final sttServiceProvider = Provider<SttService>((ref) => SttService());

final whisperServiceProvider = Provider<WhisperService?>((ref) {
  final apiKey = ref.watch(whisperApiKeyProvider);
  if (apiKey == null || apiKey.isEmpty) return null;
  return WhisperService(apiKey: apiKey);
});

final audioRecorderProvider = Provider<AudioRecorderService>((ref) {
  final recorder = AudioRecorderService();
  ref.onDispose(() => recorder.dispose());
  return recorder;
});

enum VoiceState { idle, listening, recording, processing, error }

class VoiceNotifier extends StateNotifier<VoiceState> {
  final SttService _sttService;
  final WhisperService? _whisperService;
  final AudioRecorderService _recorder;
  String _partialText = '';
  String? _lastError;
  bool _sttFailed = false;

  VoiceNotifier(this._sttService, this._whisperService, this._recorder)
      : super(VoiceState.idle);

  String get partialText => _partialText;
  String? get lastError => _lastError;
  bool get hasWhisper => _whisperService != null;

  /// Start native STT. Simultaneously records audio for Whisper fallback.
  Future<void> startListening({
    required void Function(String text, bool isFinal) onResult,
    void Function(String error)? onError,
  }) async {
    state = VoiceState.listening;
    _lastError = null;
    _partialText = '';
    _sttFailed = false;

    // Start audio recording in parallel (for Whisper fallback)
    if (_whisperService != null) {
      try {
        await _recorder.startRecording();
      } catch (_) {
        // Recording failed - STT only mode
      }
    }

    try {
      await _sttService.startListening(
        onResult: (text, isFinal) {
          _partialText = text;
          onResult(text, isFinal);
          if (isFinal) {
            state = VoiceState.idle;
          }
        },
        onError: (error) {
          _sttFailed = true;
          _lastError = error;
          onError?.call(error);
        },
      );
    } catch (e) {
      _sttFailed = true;
      _lastError = e.toString();
      state = VoiceState.error;
      onError?.call(_lastError!);
    }
  }

  /// Stop listening. If STT failed and Whisper is available, auto-fallback.
  Future<String?> stopListening() async {
    await _sttService.stopListening();
    final audioPath = await _recorder.stopRecording();

    // If STT failed or returned empty, try Whisper fallback
    if ((_sttFailed || _partialText.isEmpty) &&
        _whisperService != null &&
        audioPath != null) {
      return await transcribeWithWhisper(audioPath);
    }

    state = VoiceState.idle;
    return null; // STT handled it via callback
  }

  Future<String?> transcribeWithWhisper(String audioPath) async {
    if (_whisperService == null) return null;
    state = VoiceState.processing;

    try {
      final text = await _whisperService!.transcribe(audioPath);
      state = VoiceState.idle;
      return text;
    } catch (e) {
      _lastError = e.toString();
      state = VoiceState.error;
      return null;
    }
  }
}

final voiceNotifierProvider =
    StateNotifierProvider<VoiceNotifier, VoiceState>((ref) {
  final stt = ref.watch(sttServiceProvider);
  final whisper = ref.watch(whisperServiceProvider);
  final recorder = ref.watch(audioRecorderProvider);
  return VoiceNotifier(stt, whisper, recorder);
});
