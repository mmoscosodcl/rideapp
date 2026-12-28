import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:rideapp/features/media_gps/domain/repositories/camera_repository.dart';

class DeviceCameraRepository implements CameraRepository {
  DeviceCameraRepository({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PickedMediaResult?> pickFromCamera() async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 92,
      maxWidth: 2048,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return PickedMediaResult(
      bytes: bytes,
      sourceLabel: 'camera',
      originalFileName: file.name,
    );
  }

  @override
  Future<PickedMediaResult?> pickFromGallery() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 92,
      maxWidth: 2048,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return PickedMediaResult(
      bytes: bytes,
      sourceLabel: 'gallery',
      originalFileName: file.name,
    );
  }

  @override
  Future<PickedMediaResult> loadSampleAsset(String assetPath) async {
    final data = await rootBundle.load(assetPath);
    final bytes = data.buffer.asUint8List();
    return PickedMediaResult(
      bytes: bytes,
      sourceLabel: 'sample',
      originalFileName: assetPath.split('/').last,
    );
  }
}
