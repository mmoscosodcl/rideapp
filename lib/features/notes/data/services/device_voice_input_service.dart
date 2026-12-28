import 'package:rideapp/features/notes/domain/repositories/voice_input_service.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// On-device bilingual (`en`/`es`) speech-to-text implementation that purges
/// transient buffers immediately upon finalization.
class DeviceVoiceInputService implements VoiceInputService {
  DeviceVoiceInputService({SpeechToText? speechToText})
      : _speech = speechToText ?? SpeechToText();

  final SpeechToText _speech;
  bool _initialized = false;
  String _transientBuffer = '';

  @override
  bool get isListening => _speech.isListening;

  @override
  Future<bool> initialize() async {
    if (_initialized) return true;
    try {
      _initialized = await _speech.initialize();
      return _initialized;
    } catch (_) {
      return false;
    }
  }

  String _resolveLocaleId(String languageCode) {
    return languageCode == 'es' ? 'es_ES' : 'en_US';
  }

  @override
  Future<void> startListening({
    required String languageCode,
    required void Function(String recognizedWords, bool isFinal) onResult,
    void Function(String error)? onError,
  }) async {
    final ready = await initialize();
    if (!ready) {
      onError?.call('unavailable');
      return;
    }
    _transientBuffer = '';
    await _speech.listen(
      listenOptions: SpeechListenOptions(
        localeId: _resolveLocaleId(languageCode),
        partialResults: true,
        cancelOnError: true,
      ),
      onResult: (result) {
        _transientBuffer = result.recognizedWords;
        onResult(_transientBuffer, result.finalResult);
        if (result.finalResult) {
          _purgeBuffer();
        }
      },
    );
  }

  void _purgeBuffer() {
    _transientBuffer = '';
  }

  @override
  Future<void> stopAndPurge() async {
    try {
      if (_speech.isListening) {
        await _speech.stop();
      }
      await _speech.cancel();
    } catch (_) {
      // Ignore cleanup exceptions on devices without speech services.
    } finally {
      _purgeBuffer();
    }
  }
}
