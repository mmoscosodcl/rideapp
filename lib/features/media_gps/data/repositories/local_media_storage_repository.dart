import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:rideapp/features/media_gps/domain/entities/captured_media_asset.dart';
import 'package:rideapp/features/media_gps/domain/repositories/media_storage_repository.dart';

typedef StorageDirectoryProvider = Future<Directory> Function();

/// Local on-device Dual Media Pipeline storage adapter (Spark-free).
///
/// Persists clean high-resolution originals + watermarked PNG derivatives under
/// `<appDocs>/rideapp_media/` along with a JSON metadata manifest.
class LocalMediaStorageRepository implements MediaStorageRepository {
  LocalMediaStorageRepository({StorageDirectoryProvider? directoryProvider})
      : _directoryProvider =
            directoryProvider ?? getApplicationDocumentsDirectory;

  final StorageDirectoryProvider _directoryProvider;

  static const String _folderName = 'rideapp_media';
  static const String _manifestFileName = 'manifest.json';

  Future<Directory> _ensureMediaDir() async {
    final root = await _directoryProvider();
    final dir = Directory('${root.path}${Platform.pathSeparator}$_folderName');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _manifestFile() async {
    final dir = await _ensureMediaDir();
    return File('${dir.path}${Platform.pathSeparator}$_manifestFileName');
  }

  @override
  Future<StoredMediaPair> saveDualMedia({
    required String assetId,
    required Uint8List cleanBytes,
    required Uint8List watermarkedBytes,
  }) async {
    final dir = await _ensureMediaDir();
    final cleanFile = File(
      '${dir.path}${Platform.pathSeparator}${assetId}_clean.jpg',
    );
    final watermarkedFile = File(
      '${dir.path}${Platform.pathSeparator}${assetId}_watermarked.png',
    );

    await cleanFile.writeAsBytes(cleanBytes, flush: true);
    await watermarkedFile.writeAsBytes(watermarkedBytes, flush: true);

    return StoredMediaPair(
      cleanPath: cleanFile.path,
      watermarkedPath: watermarkedFile.path,
      isLocalOnly: true,
    );
  }

  @override
  Future<List<CapturedMediaAsset>> listAssets() async {
    final file = await _manifestFile();
    if (!await file.exists()) {
      return const <CapturedMediaAsset>[];
    }
    try {
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <CapturedMediaAsset>[];
      final assets = decoded
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => CapturedMediaAsset.fromMap(Map<String, dynamic>.from(m)))
          .toList();
      assets.sort((a, b) => b.capturedAtUtc.compareTo(a.capturedAtUtc));
      return assets;
    } catch (_) {
      return const <CapturedMediaAsset>[];
    }
  }

  @override
  Future<void> saveAssetRecord(CapturedMediaAsset asset) async {
    final existing = (await listAssets())
        .where((item) => item.id != asset.id)
        .toList();
    existing.insert(0, asset);
    await _writeManifest(existing);
  }

  @override
  Future<void> deleteAsset(String assetId) async {
    final existing = await listAssets();
    CapturedMediaAsset? target;
    final remaining = <CapturedMediaAsset>[];
    for (final item in existing) {
      if (item.id == assetId) {
        target = item;
      } else {
        remaining.add(item);
      }
    }
    if (target != null) {
      await _deleteIfExists(target.cleanPath);
      await _deleteIfExists(target.watermarkedPath);
    }
    await _writeManifest(remaining);
  }

  Future<void> _deleteIfExists(String path) async {
    if (path.isEmpty) return;
    final f = File(path);
    if (await f.exists()) {
      await f.delete();
    }
  }

  Future<void> _writeManifest(List<CapturedMediaAsset> assets) async {
    final file = await _manifestFile();
    final encoded = jsonEncode(assets.map((a) => a.toMap()).toList());
    await file.writeAsString(encoded, flush: true);
  }
}
