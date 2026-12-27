import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rideapp/core/errors/failures.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/auth/domain/entities/user_profile_entity.dart';
import 'package:rideapp/features/auth/domain/repositories/auth_repository.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_event.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_state.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository repository;
  late StreamController<AuthSession?> authController;
  late StreamController<UserProfileEntity?> profileController;

  const testSession = AuthSession(
    uid: 'uid-1',
    email: 'rider.demo@rideapp.test',
    displayName: 'Manuel Rider',
  );

  const testProfile = UserProfileEntity(
    uid: 'uid-1',
    email: 'rider.demo@rideapp.test',
    displayName: 'Manuel Rider',
    preferences: UserPreferences(
      locale: 'en',
      baseCurrency: 'USD',
      gpsPrivacyDefault: GpsPrivacy.cityOnly,
    ),
  );

  setUpAll(() {
    registerFallbackValue(testSession);
    registerFallbackValue(testProfile);
    registerFallbackValue(const UserPreferences());
  });

  setUp(() {
    repository = MockAuthRepository();
    authController = StreamController<AuthSession?>.broadcast();
    profileController = StreamController<UserProfileEntity?>.broadcast();

    when(() => repository.authStateChanges)
        .thenAnswer((_) => authController.stream);
    when(() => repository.watchUserProfile('uid-1'))
        .thenAnswer((_) => profileController.stream);
    when(
      () => repository.ensureUserProfile(
        any(),
        fallbackDisplayName: any(named: 'fallbackDisplayName'),
        initialPreferences: any(named: 'initialPreferences'),
      ),
    ).thenAnswer((_) async {});
  });

  tearDown(() async {
    await authController.close();
    await profileController.close();
  });

  group('AuthBloc', () {
    blocTest<AuthBloc, AuthState>(
      'emits unauthenticated when auth stream yields null',
      build: () => AuthBloc(authRepository: repository),
      act: (bloc) async {
        bloc.add(const AuthSubscriptionRequested());
        await Future<void>.delayed(Duration.zero);
        authController.add(null);
      },
      expect: () => [
        const AuthState(status: AuthStatus.unauthenticated),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits authenticated and loads profile stream when user signs in',
      build: () => AuthBloc(authRepository: repository),
      act: (bloc) async {
        bloc.add(const AuthSubscriptionRequested());
        await Future<void>.delayed(Duration.zero);
        authController.add(testSession);
        await Future<void>.delayed(Duration.zero);
        profileController.add(testProfile);
      },
      expect: () => [
        const AuthState(
          status: AuthStatus.authenticated,
          session: testSession,
        ),
        const AuthState(
          status: AuthStatus.authenticated,
          session: testSession,
          profile: testProfile,
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits errorMessage when email sign-in throws AuthFailure',
      setUp: () {
        when(
          () => repository.signInWithEmailAndPassword(
            email: 'bad@rideapp.test',
            password: 'wrongpassword',
          ),
        ).thenThrow(const AuthFailure('Invalid credentials', code: 'invalid'));
      },
      build: () => AuthBloc(authRepository: repository),
      act: (bloc) => bloc.add(
        const AuthSignInWithEmailRequested(
          email: 'bad@rideapp.test',
          password: 'wrongpassword',
        ),
      ),
      expect: () => [
        const AuthState(isSubmitting: true),
        const AuthState(
          isSubmitting: false,
          errorMessage: 'Invalid credentials',
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'persists user preferences and emits preferences_saved infoMessage',
      setUp: () {
        when(
          () => repository.updateUserPreferences(
            currentProfile: testProfile,
            preferences: const UserPreferences(
              locale: 'es',
              baseCurrency: 'CLP',
              gpsPrivacyDefault: GpsPrivacy.stripped,
            ),
          ),
        ).thenAnswer((_) async {});
      },
      seed: () => const AuthState(
        status: AuthStatus.authenticated,
        session: testSession,
        profile: testProfile,
      ),
      build: () => AuthBloc(authRepository: repository),
      act: (bloc) => bloc.add(
        const AuthPreferencesUpdateRequested(
          UserPreferences(
            locale: 'es',
            baseCurrency: 'CLP',
            gpsPrivacyDefault: GpsPrivacy.stripped,
          ),
        ),
      ),
      expect: () => [
        const AuthState(
          status: AuthStatus.authenticated,
          session: testSession,
          profile: testProfile,
          isSubmitting: true,
        ),
        const AuthState(
          status: AuthStatus.authenticated,
          session: testSession,
          profile: testProfile,
          isSubmitting: false,
          infoMessage: 'preferences_saved',
        ),
      ],
      verify: (_) {
        verify(
          () => repository.updateUserPreferences(
            currentProfile: testProfile,
            preferences: const UserPreferences(
              locale: 'es',
              baseCurrency: 'CLP',
              gpsPrivacyDefault: GpsPrivacy.stripped,
            ),
          ),
        ).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'calls signOut on AuthSignOutRequested',
      setUp: () {
        when(() => repository.signOut()).thenAnswer((_) async {});
      },
      build: () => AuthBloc(authRepository: repository),
      act: (bloc) => bloc.add(const AuthSignOutRequested()),
      expect: () => [
        const AuthState(isSubmitting: true),
        const AuthState(isSubmitting: false),
      ],
      verify: (_) {
        verify(() => repository.signOut()).called(1);
      },
    );
  });
}
