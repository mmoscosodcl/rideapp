import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/auth/domain/entities/user_profile_entity.dart';
import 'package:rideapp/features/auth/domain/repositories/auth_repository.dart';
import 'package:rideapp/main.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository repository;
  late StreamController<AuthSession?> authController;
  late StreamController<UserProfileEntity?> profileController;

  const session = AuthSession(
    uid: 'uid-widget',
    email: 'rider.demo@rideapp.test',
    displayName: 'Manuel Rider',
  );

  const profile = UserProfileEntity(
    uid: 'uid-widget',
    email: 'rider.demo@rideapp.test',
    displayName: 'Manuel Rider',
    preferences: UserPreferences(
      locale: 'en',
      baseCurrency: 'USD',
      gpsPrivacyDefault: GpsPrivacy.cityOnly,
    ),
  );

  setUpAll(() {
    registerFallbackValue(session);
    registerFallbackValue(profile);
    registerFallbackValue(const UserPreferences());
  });

  setUp(() {
    repository = MockAuthRepository();
    authController = StreamController<AuthSession?>.broadcast();
    profileController = StreamController<UserProfileEntity?>.broadcast();

    when(() => repository.authStateChanges)
        .thenAnswer((_) => authController.stream);
    when(() => repository.watchUserProfile('uid-widget'))
        .thenAnswer((_) => profileController.stream);
    when(
      () => repository.ensureUserProfile(
        any(),
        fallbackDisplayName: any(named: 'fallbackDisplayName'),
        initialPreferences: any(named: 'initialPreferences'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => repository.updateUserPreferences(
        currentProfile: any(named: 'currentProfile'),
        preferences: any(named: 'preferences'),
      ),
    ).thenAnswer((_) async {});
  });

  tearDown(() async {
    await authController.close();
    await profileController.close();
  });

  testWidgets('redirects unauthenticated user to /auth and toggles EN -> ES',
      (tester) async {
    await tester.pumpWidget(RideApp(authRepository: repository));
    authController.add(null);
    await tester.pumpAndSettle();

    expect(find.text('Sign In'), findsWidgets);
    expect(find.text('Create Account'), findsOneWidget);

    await tester.tap(find.text('ES'));
    await tester.pumpAndSettle();

    expect(find.text('Iniciar Sesión'), findsWidgets);
    expect(find.text('Crear Cuenta'), findsOneWidget);
  });

  testWidgets(
      'routes authenticated user to Workspaces shell and switches Profile language to Spanish',
      (tester) async {
    await tester.pumpWidget(RideApp(authRepository: repository));
    authController.add(session);
    await tester.pump();
    profileController.add(profile);
    await tester.pumpAndSettle();

    expect(find.text('Workspaces'), findsWidgets);

    await tester.tap(find.byKey(const Key('nav_profile')));
    await tester.pumpAndSettle();

    expect(find.text('Manuel Rider'), findsOneWidget);
    expect(find.text('Synced with Cloud Firestore'), findsOneWidget);

    await tester.tap(find.byKey(const Key('profile_tab_preferences')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Español'));
    await tester.pumpAndSettle();

    expect(find.text('Preferencias'), findsOneWidget);
    expect(find.text('Idioma'), findsOneWidget);
    verify(
      () => repository.updateUserPreferences(
        currentProfile: profile,
        preferences: const UserPreferences(
          locale: 'es',
          baseCurrency: 'USD',
          gpsPrivacyDefault: GpsPrivacy.cityOnly,
        ),
      ),
    ).called(1);
  });
}
