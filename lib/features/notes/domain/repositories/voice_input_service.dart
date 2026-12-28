/// Abstraction for on-device speech-to-text streaming (Blueprint Section 2.B).
///
/// Implementations must never persist raw audio files; any in-memory buffers
/// are purged immediately upon finalization or stop.
abstract class VoiceInputService {
  bool get isListening;

  Future<bool> initialize();

  Future<void> startListening({
    required String languageCode,
    required void Function(String recognizedWords, bool isFinal) onResult,
    void Function(String error)? onError,
  });

  /// Stops capture and purges transient buffers immediately.
  Future<void> stopAndPurge();
}
