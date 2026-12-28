import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/core/services/sync_queue_bloc.dart';
import 'package:rideapp/core/services/sync_queue_service.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/auth/domain/entities/user_profile_entity.dart';
import 'package:rideapp/features/auth/domain/repositories/auth_repository.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_state.dart';
import 'package:rideapp/features/media_gps/data/repositories/local_media_storage_repository.dart';
import 'package:rideapp/features/media_gps/domain/entities/spatial_metadata.dart';
import 'package:rideapp/features/media_gps/domain/repositories/camera_repository.dart';
import 'package:rideapp/features/media_gps/domain/repositories/location_repository.dart';
import 'package:rideapp/features/media_gps/presentation/bloc/media_gps_bloc.dart';
import 'package:rideapp/features/media_gps/presentation/widgets/media_capture_preview_sheet.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockCameraRepository extends Mock implements CameraRepository {}

class MockLocationRepository extends Mock implements LocationRepository {}

void main() {
  late Directory tempDir;
  late MockAuthRepository authRepo;
  late MockCameraRepository cameraRepo;
  late MockLocationRepository locationRepo;

  // Minimal valid 1x1 transparent PNG bytes for clean in-memory Image.memory rendering.
  final tinyPng = Uint8List.fromList(const <int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
    0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
    0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
    0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
  ]);

  final rawMeta = SpatialMetadata(
    lat: -33.44889,
    lng: -70.66927,
    accuracy: 4.0,
    altitude: 570.0,
    timestampUtc: DateTime.utc(2026, 12, 28, 12, 45),
    geohash: '66j8d5f',
    streetAddress: 'Av. Apoquindo 3500',
    city: 'Santiago',
    stateRegion: 'RM',
    country: 'Chile',
    addressText: 'Av. Apoquindo 3500, Santiago, RM, Chile',
    privacy: GpsPrivacy.exact,
  );

  setUpAll(() {
    registerFallbackValue(GpsPrivacy.exact);
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('rideapp_widget_media_');
    authRepo = MockAuthRepository();
    cameraRepo = MockCameraRepository();
    locationRepo = MockLocationRepository();

    when(() => authRepo.authStateChanges)
        .thenAnswer((_) => const Stream.empty());
    when(() => cameraRepo.loadSampleAsset(any())).thenAnswer(
      (_) async => PickedMediaResult(bytes: tinyPng, sourceLabel: 'sample'),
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

  testWidgets(
      'MediaCapturePreviewSheet loads photo and live-toggles Exact -> City Only -> No Location Data',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    const profile = UserProfileEntity(
      uid: 'u1',
      email: 'rider@test.com',
      displayName: 'Manuel Rider',
      preferences: UserPreferences(gpsPrivacyDefault: GpsPrivacy.exact),
    );

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>(
            create: (_) => AuthBloc(authRepository: authRepo)
              ..emit(
                const AuthState(
                  status: AuthStatus.authenticated,
                  session: AuthSession(uid: 'u1'),
                  profile: profile,
                ),
              ),
          ),
          BlocProvider<MediaGpsBloc>(
            create: (_) => MediaGpsBloc(
              cameraRepository: cameraRepo,
              locationRepository: locationRepo,
              storageRepository: LocalMediaStorageRepository(
                directoryProvider: () async => tempDir,
              ),
            ),
          ),
          BlocProvider<SyncQueueBloc>(
            create: (_) => SyncQueueBloc(queueService: SyncQueueService()),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MediaCapturePreviewSheet(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Load sample photo with GPS fix
    await tester.tap(find.text('Sample Ride Photo'));
    await tester.pumpAndSettle();

    // 1. Exact Location
    expect(find.text('EXACT GPS'), findsOneWidget);
    expect(find.text('-33.44889, -70.66927'), findsOneWidget);
    expect(find.text('66j8d5f'), findsOneWidget);
    expect(find.text('Av. Apoquindo 3500, Santiago, RM, Chile'), findsNWidgets(2));

    // 2. City Only
    await tester.tap(find.text('City Only'));
    await tester.pumpAndSettle();
    expect(find.text('CITY ONLY'), findsOneWidget);
    expect(find.text('-33.45, -70.67'), findsOneWidget);
    expect(find.text('66j9'), findsOneWidget);
    expect(find.text('Santiago, RM, Chile'), findsNWidgets(2));

    // 3. No Location Data (Stripped)
    await tester.tap(find.text('No Location Data'));
    await tester.pumpAndSettle();
    expect(find.text('NO GPS DATA'), findsOneWidget);
    expect(find.text('Location data stripped'), findsOneWidget);
    expect(find.text('Redacted'), findsNWidgets(4));
  });
}
