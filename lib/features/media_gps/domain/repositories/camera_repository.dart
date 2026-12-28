import 'dart:typed_data';

class PickedMediaResult {
  const PickedMediaResult({
    required this.bytes,
    required this.sourceLabel,
    this.originalFileName,
  });

  final Uint8List bytes;
  final String sourceLabel;
  final String? originalFileName;
}

/// Domain contract for capturing or selecting raw media bytes.
abstract class CameraRepository {
  Future<PickedMediaResult?> pickFromCamera();

  Future<PickedMediaResult?> pickFromGallery();

  Future<PickedMediaResult> loadSampleAsset(String assetPath);
}
