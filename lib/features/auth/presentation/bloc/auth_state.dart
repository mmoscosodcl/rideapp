import 'package:equatable/equatable.dart';
import 'package:rideapp/features/auth/domain/entities/user_profile_entity.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.session,
    this.profile,
    this.isSubmitting = false,
    this.errorMessage,
    this.infoMessage,
  });

  final AuthStatus status;
  final AuthSession? session;
  final UserProfileEntity? profile;
  final bool isSubmitting;
  final String? errorMessage;
  final String? infoMessage;

  bool get isAuthenticated => status == AuthStatus.authenticated;

  AuthState copyWith({
    AuthStatus? status,
    AuthSession? session,
    bool clearSession = false,
    UserProfileEntity? profile,
    bool clearProfile = false,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
    String? infoMessage,
    bool clearInfo = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      session: clearSession ? null : (session ?? this.session),
      profile: clearProfile ? null : (profile ?? this.profile),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        session,
        profile,
        isSubmitting,
        errorMessage,
        infoMessage,
      ];
}
