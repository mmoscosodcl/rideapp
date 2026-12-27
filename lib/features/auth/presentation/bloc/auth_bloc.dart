import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rideapp/core/errors/failures.dart';
import 'package:rideapp/features/auth/domain/entities/user_profile_entity.dart';
import 'package:rideapp/features/auth/domain/repositories/auth_repository.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_event.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required AuthRepository authRepository})
      : _authRepository = authRepository,
        super(const AuthState()) {
    on<AuthSubscriptionRequested>(_onSubscriptionRequested);
    on<AuthSessionChanged>(_onSessionChanged);
    on<AuthProfileChanged>(_onProfileChanged);
    on<AuthSignInWithEmailRequested>(_onSignInWithEmail);
    on<AuthRegisterWithEmailRequested>(_onRegisterWithEmail);
    on<AuthSignInWithGoogleRequested>(_onSignInWithGoogle);
    on<AuthSignInAnonymouslyRequested>(_onSignInAnonymously);
    on<AuthSignOutRequested>(_onSignOut);
    on<AuthProfileUpdateRequested>(_onProfileUpdate);
    on<AuthPreferencesUpdateRequested>(_onPreferencesUpdate);
    on<AuthFeedbackCleared>(_onFeedbackCleared);
  }

  final AuthRepository _authRepository;
  StreamSubscription<AuthSession?>? _authSub;
  StreamSubscription<UserProfileEntity?>? _profileSub;

  Future<void> _onSubscriptionRequested(
    AuthSubscriptionRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _authSub?.cancel();
    _authSub = _authRepository.authStateChanges.listen(
      (session) => add(AuthSessionChanged(session)),
    );
  }

  Future<void> _onSessionChanged(
    AuthSessionChanged event,
    Emitter<AuthState> emit,
  ) async {
    final session = event.session;
    await _profileSub?.cancel();
    _profileSub = null;

    if (session == null) {
      emit(
        state.copyWith(
          status: AuthStatus.unauthenticated,
          clearSession: true,
          clearProfile: true,
          isSubmitting: false,
          clearError: true,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        status: AuthStatus.authenticated,
        session: session,
        isSubmitting: false,
        clearError: true,
      ),
    );

    if (!session.isAnonymous) {
      try {
        await _authRepository.ensureUserProfile(session);
      } catch (_) {
        // Non-fatal here; stream subscription below will reflect Firestore state.
      }
      _profileSub = _authRepository.watchUserProfile(session.uid).listen(
            (profile) => add(AuthProfileChanged(profile)),
            onError: (_) {},
          );
    }
  }

  void _onProfileChanged(
    AuthProfileChanged event,
    Emitter<AuthState> emit,
  ) {
    emit(state.copyWith(profile: event.profile));
  }

  Future<void> _onSignInWithEmail(
    AuthSignInWithEmailRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearError: true, clearInfo: true));
    try {
      await _authRepository.signInWithEmailAndPassword(
        email: event.email,
        password: event.password,
      );
      emit(state.copyWith(isSubmitting: false));
    } on Failure catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: e.message));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: '$e'));
    }
  }

  Future<void> _onRegisterWithEmail(
    AuthRegisterWithEmailRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearError: true, clearInfo: true));
    try {
      await _authRepository.registerWithEmailAndPassword(
        displayName: event.displayName,
        email: event.email,
        password: event.password,
        initialPreferences: event.initialPreferences,
      );
      emit(state.copyWith(isSubmitting: false));
    } on Failure catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: e.message));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: '$e'));
    }
  }

  Future<void> _onSignInWithGoogle(
    AuthSignInWithGoogleRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearError: true, clearInfo: true));
    try {
      await _authRepository.signInWithGoogle();
      emit(state.copyWith(isSubmitting: false));
    } on Failure catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: e.message));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: '$e'));
    }
  }

  Future<void> _onSignInAnonymously(
    AuthSignInAnonymouslyRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearError: true, clearInfo: true));
    try {
      await _authRepository.signInAnonymously();
      emit(state.copyWith(isSubmitting: false));
    } on Failure catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: e.message));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: '$e'));
    }
  }

  Future<void> _onSignOut(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearError: true, clearInfo: true));
    try {
      await _authRepository.signOut();
      emit(state.copyWith(isSubmitting: false));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: '$e'));
    }
  }

  Future<void> _onProfileUpdate(
    AuthProfileUpdateRequested event,
    Emitter<AuthState> emit,
  ) async {
    final current = state.profile;
    if (current == null) return;
    emit(state.copyWith(isSubmitting: true, clearError: true, clearInfo: true));
    try {
      await _authRepository.updateUserProfile(
        currentProfile: current,
        displayName: event.displayName,
        age: event.age,
        location: event.location,
        phone: event.phone,
      );
      emit(
        state.copyWith(
          isSubmitting: false,
          infoMessage: 'profile_updated',
        ),
      );
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: '$e'));
    }
  }

  Future<void> _onPreferencesUpdate(
    AuthPreferencesUpdateRequested event,
    Emitter<AuthState> emit,
  ) async {
    final current = state.profile;
    if (current == null) return;
    emit(state.copyWith(isSubmitting: true, clearError: true, clearInfo: true));
    try {
      await _authRepository.updateUserPreferences(
        currentProfile: current,
        preferences: event.preferences,
      );
      emit(
        state.copyWith(
          isSubmitting: false,
          infoMessage: 'preferences_saved',
        ),
      );
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: '$e'));
    }
  }

  void _onFeedbackCleared(
    AuthFeedbackCleared event,
    Emitter<AuthState> emit,
  ) {
    emit(state.copyWith(clearError: true, clearInfo: true));
  }

  @override
  Future<void> close() async {
    await _authSub?.cancel();
    await _profileSub?.cancel();
    return super.close();
  }
}
