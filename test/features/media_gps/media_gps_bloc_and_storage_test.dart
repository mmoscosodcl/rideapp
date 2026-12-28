import 'dart:io';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/media_gps/data/repositories/local_media_storage_repository.dart';
import 'package:rideapp/features/media_gps/domain/entities/captured_media_asset.dart';
import 'package:rideapp/features/media_gps/domain/entities/spatial_metadata.dart';
import 'package:rideapp/features/media_gps/domain/repositories/camera_repository.dart';
import 'package:rideapp/features/media_gps/domain/repositories/location_repository.dart';
import 'package:rideapp/features/media_gps/presentation/bloc/media_gps_bloc.dart';
import 'package:rideapp/features/media_gps/presentation/bloc/media_gps_event.dart';
import 'package:rideapp/features/media_gps/presentation/bloc/media_gps_state.dart';

class MockCameraRepository extends Mock implements CameraRepository {}

class MockLocationRepository extends Mock implements LocationRepository {}

void main() {
  group('LocalMediaStorageRepository', () {
    late Directory tempDir;
    late LocalMediaStorageRepository repo;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('rideapp_media_test_');
      repo = LocalMediaStorageRepository(directoryProvider: () async => tempDir);
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('persists clean + watermarked dual media files, manifest, and deletes cleanly', () async {
      final cleanBytes = Uint8List.fromList([1, 2, 3, 4]);
      final watermarkedBytes = Uint8List.fromList([9, 8, 7, 6, 5]);

      final pair = await repo.saveDualMedia(
        assetId: 'asset_01',
        cleanBytes: cleanBytes,
        watermarkedBytes: watermarkedBytes,
      );

      expect(pair.isLocalOnly, isTrue);
      expect(await File(pair.cleanPath).readAsBytes(), cleanBytes);
      expect(await File(pair.watermarkedPath).readAsBytes(), watermarkedBytes);

      final record = CapturedMediaAsset(
        id: 'asset_01',
        cleanPath: pair.cleanPath,
        watermarkedPath: pair.watermarkedPath,
        metadata: SpatialMetadata(
          lat: -33.45,
          lng: -70.67,
          timestampUtc: DateTime.utc(2026, 12, 28, 12, 0),
          geohash: '66j8',
          addressText: 'Santiago, Chile',
          privacy: GpsPrivacy.cityOnly,
        ),
        capturedAtUtc: DateTime.utc(2026, 12, 28, 12, 0),
      );
      await repo.saveAssetRecord(record);

      final loaded = await repo.listAssets();
      expect(loaded.length, 1);
      expect(loaded.single.id, 'asset_01');
      expect(loaded.single.metadata.privacy, GpsPrivacy.cityOnly);

      await repo.deleteAsset('asset_01');
      expect(await repo.listAssets(), isEmpty);
      expect(await File(pair.cleanPath).exists(), isFalse);
      expect(await File(pair.watermarkedPath).exists(), isFalse);
    });
  });

  group('MediaGpsBloc', () {
    late Directory tempDir;
    late MockCameraRepository cameraRepo;
    late MockLocationRepository locationRepo;
    late LocalMediaStorageRepository storageRepo;

    final rawMeta = SpatialMetadata(
      lat: -33.44889,
      lng: -70.66927,
      accuracy: 3.5,
      altitude: 570.0,
      timestampUtc: DateTime.utc(2026, 12, 28, 13, 0),
      geohash: '66j8d5f',
      streetAddress: 'Av. Providencia 1200',
      city: 'Santiago',
      stateRegion: 'RM',
      country: 'Chile',
      addressText: 'Av. Providencia 1200, Santiago, RM, Chile',
      privacy: GpsPrivacy.exact,
    );

    setUpAll(() {
      registerFallbackValue(GpsPrivacy.exact);
    });

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('rideapp_bloc_media_');
      cameraRepo = MockCameraRepository();
      locationRepo = MockLocationRepository();
      storageRepo = LocalMediaStorageRepository(
        directoryProvider: () async => tempDir,
      );

      when(() => cameraRepo.loadSampleAsset(any())).thenAnswer(
        (_) async => PickedMediaResult(
          bytes: Uint8List.fromList([10, 20, 30]),
          sourceLabel: 'sample',
        ),
      );
      when(
        () => locationRepo.getCurrentSpatialMetadata(
          defaultPrivacy: any(named: 'defaultPrivacy'),
        ),
      ).thenAnswer((_) async => rawMeta);
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    blocTest<MediaGpsBloc, MediaGpsState>(
      'captures sample photo with GPS, switches Exact -> CityOnly -> Stripped, and saves locally',
      build: () => MediaGpsBloc(
        cameraRepository: cameraRepo,
        locationRepository: locationRepo,
        storageRepository: storageRepo,
      ),
      act: (bloc) async {
        bloc.add(
          const MediaGpsCaptureRequested(
            source: MediaCaptureSource.sample,
            initialPrivacy: GpsPrivacy.exact,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(const MediaGpsPrivacyChanged(GpsPrivacy.cityOnly));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const MediaGpsPrivacyChanged(GpsPrivacy.stripped));
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          MediaGpsDualAssetSaved(
            watermarkedBytes: Uint8List.fromList([99, 98, 97]),
          ),
        );
      },
      wait: const Duration(milliseconds: 150),
      verify: (bloc) {
        final state = bloc.state;
        expect(state.status, MediaGpsStatus.ready);
        expect(state.activePrivacy, GpsPrivacy.stripped);
        expect(state.redactedMetadata?.lat, isNull);
        expect(state.redactedMetadata?.addressText, isNull);
        expect(state.savedAssets.length, 1);
        expect(state.successMessage, 'saved_local');
      },
    );
  });
}
