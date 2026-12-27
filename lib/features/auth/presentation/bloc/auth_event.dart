import 'package:equatable/equatable.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/auth/domain/entities/user_profile_entity.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AuthSubscriptionRequested extends AuthEvent {
  const AuthSubscriptionRequested();
}

class AuthSessionChanged extends AuthEvent {
  const AuthSessionChanged(this.session);

  final AuthSession? session;

  @override
  List<Object?> get props => [session];
}

class AuthProfileChanged extends AuthEvent {
  const AuthProfileChanged(this.profile);

  final UserProfileEntity? profile;

  @override
  List<Object?> get props => [profile];
}

class AuthSignInWithEmailRequested extends AuthEvent {
  const AuthSignInWithEmailRequested({
    required this.email,
    required this.password,
  });

  final String email;
  final String password;

  @override
  List<Object?> get props => [email, password];
}

class AuthRegisterWithEmailRequested extends AuthEvent {
  const AuthRegisterWithEmailRequested({
    required this.displayName,
    required this.email,
    required this.password,
    this.initialPreferences = const UserPreferences(),
  });

  final String displayName;
  final String email;
  final String password;
  final UserPreferences initialPreferences;

  @override
  List<Object?> get props => [displayName, email, password, initialPreferences];
}

class AuthSignInWithGoogleRequested extends AuthEvent {
  const AuthSignInWithGoogleRequested();
}

class AuthSignInAnonymouslyRequested extends AuthEvent {
  const AuthSignInAnonymouslyRequested();
}

class AuthSignOutRequested extends AuthEvent {
  const AuthSignOutRequested();
}

class AuthProfileUpdateRequested extends AuthEvent {
  const AuthProfileUpdateRequested({
    required this.displayName,
    this.age,
    this.location,
    this.phone,
  });

  final String displayName;
  final int? age;
  final String? location;
  final String? phone;

  @override
  List<Object?> get props => [displayName, age, location, phone];
}

class AuthPreferencesUpdateRequested extends AuthEvent {
  const AuthPreferencesUpdateRequested(this.preferences);

  final UserPreferences preferences;

  @override
  List<Object?> get props => [preferences];
}

class AuthFeedbackCleared extends AuthEvent {
  const AuthFeedbackCleared();
}
